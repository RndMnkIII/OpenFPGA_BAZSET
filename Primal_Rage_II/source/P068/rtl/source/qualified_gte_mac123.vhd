library IEEE;
use IEEE.std_logic_1164.all;  
use IEEE.numeric_std.all; 
use STD.textio.all;

library altera_mf;
use altera_mf.altera_mf_components.all;

use work.pGTE.all;

entity gte_mac123_precomputed is
   port 
   (
      clk2x          : in  std_logic;
      MACreq         : in  tMAC123req;
      precomputed    : in std_logic;
      mac_result     : out signed(31 downto 0);
      mac_writeback  : out std_logic := '0';
      ir_result      : out signed(15 downto 0);
      ir_writeback   : out std_logic := '0';
      macLast        : out signed(44 downto 0);
      macShifted     : out signed(31 downto 0);
      flagMacUF      : out std_logic;
      flagMacOF      : out std_logic;
      flagIR         : out std_logic
   );
end entity;

architecture arch of gte_mac123_precomputed is
   
   constant MINVAL      : signed(44 downto 0) := '1' & x"80000000000";
   constant MAXVAL      : signed(44 downto 0) := '0' & x"7FFFFFFFFFF";
   
   signal macResult_1   : signed(44 downto 0);
   signal saveShifted_1 : std_logic;
   -- DSP computes only low-addend portion plus/minus variable product;
   -- high correction preserves modulo-2**45 arithmetic exactly.
   signal prior45,aWide,computed : signed(44 downto 0);
   signal bA,bB : signed(17 downto 0);
   signal dspBits : std_logic_vector(34 downto 0);
   signal highTerm : signed(27 downto 0);
   signal highCarry : std_logic;
   -- DSP high correction split at the exact 18-bit DSP high width.
   -- All upper-ten candidates are independent of the DSP output and
   -- calculated in parallel with the low sum.
   signal correctionLow : unsigned(19 downto 0);
   signal preUpperTerm, preUpperBase, preUpperPlus, preUpperMinus : unsigned(9 downto 0);
   signal preUpperPlusWide : unsigned(10 downto 0);
   signal upperResult : unsigned(9 downto 0);
   signal upperUsePlus,upperUseMinus : std_logic;

   
   signal checkOvf      : std_logic := '0';
   
   signal IRshift_1     : std_logic; 
   signal IRshiftFlag_1 : std_logic; 
   signal satIR_1       : std_logic; 
   signal satIRFlag_1   : std_logic; 

begin 

   -- Native mac_result and macShifted were registered on exactly the
   -- same trigger and edge as macResult_1. Keep one full result register
   -- and its single selection bit; expose equivalent overlapping slices.
   mac_result <= macResult_1(43 downto 12) when saveShifted_1='1' else macResult_1(31 downto 0);
   macShifted <= macResult_1(43 downto 12);

   prior45 <= resize(macResult_1(43 downto 0),45);
   aWide <= MACreq.add or prior45 when MACreq.useResult='1' and MACreq.swap='0' else MACreq.add;

   -- The only swapped operation is fixed-minus-prior, with both
   -- native variable operands zero. Reuse multiplier1 for prior_low17 * 1.
   bA <= resize(MACreq.mul1(15 downto 0),18) or signed('0' & prior45(16 downto 0))
      when MACreq.swap='1' else resize(MACreq.mul1(15 downto 0),18);
   -- Native selector10 encodes the sign-corrected coefficient in the
   -- registered request. The fixed swapped case uses -1 instead.
   bB <= resize(MACreq.mul2(16 downto 0),18) or to_signed(-1,18)
      when MACreq.swap='1' else resize(MACreq.mul2(16 downto 0),18);

   lowMAC : altmult_add
      generic map(
         width_a=>18,width_b=>18,width_result=>35,number_of_multipliers=>2,
         representation_a=>"SIGNED",representation_b=>"SIGNED",
         port_signa=>"PORT_UNUSED",port_signb=>"PORT_UNUSED",
         input_register_a0=>"UNREGISTERED",input_register_a1=>"UNREGISTERED",
         input_register_b0=>"UNREGISTERED",input_register_b1=>"UNREGISTERED",
         multiplier_register0=>"UNREGISTERED",multiplier_register1=>"UNREGISTERED",
         addnsub_multiplier_register1=>"UNREGISTERED",
         addnsub_multiplier_pipeline_register1=>"UNREGISTERED",
         signed_pipeline_register_a=>"UNREGISTERED",signed_pipeline_register_b=>"UNREGISTERED",
         addnsub_multiplier_pipeline_register3=>"UNREGISTERED",
         accum_sload_pipeline_register=>"UNREGISTERED",
         output_register=>"UNREGISTERED",
         multiplier1_direction=>"ADD",port_addnsub1=>"PORT_UNUSED",port_addnsub3=>"PORT_UNUSED",
         dedicated_multiplier_circuitry=>"YES",intended_device_family=>"Cyclone V",
         lpm_type=>"altmult_add"
      )
      port map(
         dataa=>std_logic_vector(bA) & ('0' & std_logic_vector(aWide(16 downto 0))),
         datab=>std_logic_vector(bB) & std_logic_vector(to_signed(1,18)),
         result=>dspBits
      );

   -- Non-swap: DSP high = floor((A_low +/- product)/2**17).
   -- Swap: DSP high is either -1 or 0, so A_hi - prior_hi + DSP_hi
   -- uses one complement adder and highCarry=1 only if no borrow.
   highTerm <= not prior45(44 downto 17) when MACreq.swap='1'
      else resize(signed(dspBits(34 downto 17)),28);
   highCarry <= '1' when MACreq.swap='1' and dspBits(34)='0' else '0';
   correctionLow <= ('0' & unsigned(aWide(34 downto 17)) & '1') +
                    ('0' & unsigned(highTerm(17 downto 0)) & highCarry);

   -- In nonswap mode highTerm is sign-extended from exactly 18 bits;
   -- upper 10 correction bits are therefore all-zero or all-one.
   -- Swap instead supplies the complemented prior upper ten.
   preUpperTerm <= unsigned(not prior45(44 downto 35)) when MACreq.swap='1'
      else (others=>'0');
   preUpperBase <= unsigned(aWide(44 downto 35)) + preUpperTerm;
   preUpperPlusWide <= (unsigned(aWide(44 downto 35)) & '1') + (preUpperTerm & '1');
   preUpperPlus <= preUpperPlusWide(10 downto 1);
   preUpperMinus <= unsigned(aWide(44 downto 35)) - 1;

   upperUsePlus <= correctionLow(19) and (MACreq.swap or not dspBits(34));
   upperUseMinus <= (not correctionLow(19)) and (not MACreq.swap) and dspBits(34);
   upperResult <= preUpperPlus when upperUsePlus='1' else
                  preUpperMinus when upperUseMinus='1' else preUpperBase;
   computed <= signed(std_logic_vector(upperResult) &
                      std_logic_vector(correctionLow(18 downto 1)) & dspBits(16 downto 0));

   flagMacUF <= '1' when (checkOvf = '1' and macResult_1 < MINVAL) else '0';
   flagMacOF <= '1' when (checkOvf = '1' and macResult_1 > MAXVAL) else '0';

   process (clk2x)
      variable invProduct : signed(44 downto 0);
      variable sumWide : unsigned(45 downto 0);
      variable macResult : signed(44 downto 0);
      variable addVal    : signed(44 downto 0);
      variable IRresult  : signed(31 downto 0);
      variable originalMul2 : signed(17 downto 0);
   begin
      if rising_edge(clk2x) then
      
         mac_writeback  <= '0';
         ir_writeback   <= '0';
         checkOvf       <= '0';
         
         if (MACreq.trigger = '1') then
            macLast   <= macResult_1;
         
            -- Native flat request selectors ensure that fixed products have a
            -- zero multiply operand, and non-swap accumulation has zero addend.
            -- Only selector 12 subtracts the prior result from the fixed addend.
            -- Normalize both subtract cases to A-B and gate mutually-exclusive
            -- data rather than carrying two 45-bit multiplexers and inverters.
            -- synthesis translate_off
            originalMul2 := resize(MACreq.mul2(16 downto 0),18);
            if MACreq.sub='1' and MACreq.swap='0' then originalMul2 := -originalMul2; end if;
            assert MACreq.mul1 = resize(MACreq.mul1(15 downto 0),32)
               and originalMul2 = resize(originalMul2(15 downto 0),18)
               and MACreq.mul2=resize(MACreq.mul2(16 downto 0),32)
               report "GTE variable operand invariant" severity failure;
            assert precomputed /= '1' or MACreq.mul1 = 0 or MACreq.mul2 = 0
               report "GTE fixed operand not zero" severity failure;
            assert MACreq.useResult /= '1' or MACreq.swap = '1' or MACreq.add = 0
               report "GTE normal accumulate nonzero add field" severity failure;
            assert MACreq.swap /= '1' or (MACreq.sub = '1' and MACreq.useResult = '1'
               and precomputed = '1') report "GTE swap invariant" severity failure;
            assert MACreq.swap/='1' or (MACreq.mul1=0 and MACreq.mul2=0)
               report "GTE DSP swap fixed zero operands" severity failure;
            macResult := resize(MACreq.mul1(15 downto 0) * originalMul2(15 downto 0),45);
            addVal := MACreq.add;
            if MACreq.useResult = '1' then
               if MACreq.swap = '1' then
                  macResult := macResult or resize(macResult_1(43 downto 0),45);
               else
                  addVal := addVal or resize(macResult_1(43 downto 0),45);
               end if;
            end if;

            invProduct := (others => MACreq.sub);
            sumWide := (unsigned(addVal) & '1') + (unsigned(macResult xor invProduct) & MACreq.sub);
            macResult := signed(sumWide(45 downto 1));
            
            assert computed=macResult report "GTE fused DSP exact MAC mismatch"
               severity failure;
            -- synthesis translate_on
            macResult_1   <= computed;
            
            saveShifted_1 <= MACreq.saveShifted;
            mac_writeback <= '1';
            
            checkOvf <= '1';
            
            if (MACreq.useIR) then
               ir_writeback <= '1';
            end if;
            
            IRshift_1     <= MACreq.IRshift;  
            IRshiftFlag_1 <= MACreq.IRshiftFlag;  
            satIR_1       <= MACreq.satIR;    
            satIRFlag_1   <= MACreq.satIRFlag;
            
         end if;
         
      end if;
   end process;
   
   process (macResult_1, ir_writeback, IRshift_1, IRshiftFlag_1, satIR_1, satIRFlag_1)
      variable negRaw, negShift, underRaw, underShift, overRaw, overShift : std_logic;
      variable negData, underData, overData, negFlag, underFlag, overFlag : std_logic;
   begin
      flagIR <= '0';
      ir_result <= (others=>'0');
      negRaw := macResult_1(31);
      negShift := macResult_1(43);
      underRaw := '0'; overRaw := '0'; underShift := '0'; overShift := '0';
      if negRaw='1' and macResult_1(31 downto 15) /= -1 then underRaw := '1'; end if;
      if negRaw='0' and macResult_1(31 downto 15) /= 0 then overRaw := '1'; end if;
      if negShift='1' and macResult_1(43 downto 27) /= -1 then underShift := '1'; end if;
      if negShift='0' and macResult_1(43 downto 27) /= 0 then overShift := '1'; end if;
      if ir_writeback='1' then
         if IRshift_1='1' then
            ir_result <= macResult_1(27 downto 12);
            negData := negShift; underData := underShift; overData := overShift;
         else
            ir_result <= macResult_1(15 downto 0);
            negData := negRaw; underData := underRaw; overData := overRaw;
         end if;
         if satIR_1='1' and negData='1' then ir_result <= (others=>'0');
         elsif underData='1' then ir_result <= x"8000";
         elsif overData='1' then ir_result <= x"7FFF"; end if;

         if IRshiftFlag_1='1' then
            negFlag := negShift; underFlag := underShift; overFlag := overShift;
         else
            negFlag := negRaw; underFlag := underRaw; overFlag := overRaw;
         end if;
         flagIR <= (satIRFlag_1 and negFlag) or underFlag or overFlag;
      end if;
   end process;
end architecture;
