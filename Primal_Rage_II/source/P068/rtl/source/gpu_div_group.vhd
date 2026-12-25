library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.pGPU.all;
entity gpu_div_group is
 port(clk : in std_logic; line_group : in std_logic;
      d1,d2,d3,d4,d5,d6 : inout div_type);
end entity;
architecture rtl of gpu_div_group is
   type a25 is array(0 to 5) of unsigned(19 downto 0);
   type a26 is array(0 to 5) of unsigned(20 downto 0);
   type a45 is array(0 to 5) of unsigned(44 downto 0);
   type a46 is array(0 to 2) of unsigned(45 downto 0);
   type a33 is array(3 to 5) of unsigned(32 downto 0);
   type short_result_t is array(3 to 5) of signed(32 downto 0);
   type long_result_t is array(0 to 2) of signed(44 downto 0);
   type s25 is array(0 to 5) of signed(24 downto 0);
   type s45 is array(0 to 5) of signed(44 downto 0);
   signal divStart,active,doneBits,qSign : std_logic_vector(0 to 5) := (others=>'0');
   signal nums : s45;
   signal rawD : s25;
   signal result : s45;
   signal resultLong : long_result_t := (others=>(others=>'0'));
   signal resultShort : short_result_t := (others=>(others=>'0'));
   signal shortPair : a33 := (others=>(others=>'0'));
   signal shortMagnitude : a33;
   signal shortSigned : short_result_t;
   signal oldBit,lastBit : std_logic_vector(0 to 5) := (others=>'0');
   signal pairReg : a46 := (others=>(others=>'0'));
   signal trial : a26 := (others=>(others=>'0'));
   type a5 is array(0 to 5) of std_logic_vector(4 downto 0);
   signal zeroDelay : a5 := (others=>(others=>'0'));
   signal quotientBit : std_logic_vector(0 to 5);
   signal mag : a25;
   signal outputMagnitude : a45;
   signal outputSigned : s45;
   signal initNeg : a26;
   signal common, commonNext : unsigned(19 downto 0) := (others=>'0');
   signal narrow1,narrow2,narrow1Next,narrow2Next : unsigned(12 downto 0) := (others=>'0');
   type mode_t is (EDGE,LINE,GRAD);
   signal mode,modeNext : mode_t := GRAD;
   signal count : integer range 0 to 46 := 0;
   signal pending : std_logic := '0';
   function neg_if(v : unsigned; neg : std_logic) return unsigned is
      variable mask : unsigned(v'range);
      variable wide : unsigned(v'length downto 0);
   begin
      mask := (others=>neg);
      wide := ((v xor mask) & '1') + unsigned'(0=>neg);
      return wide(wide'left downto 1);
   end function;
   function add_sub(a,b : unsigned; subtract : std_logic) return unsigned is
      variable mask : unsigned(a'range);
      variable wide : unsigned(a'length downto 0);
   begin
      mask := (others=>subtract);
      wide := (a & '1') + ((b xor mask) & subtract);
      return wide(wide'left downto 1);
   end function;
begin
   divStart(0) <= d1.start;
   nums(0) <= d1.dividend;
   rawD(0) <= d1.divisor;
   d1.done <= doneBits(0);
   d1.quotient <= result(0);
   d1.remainder <= (others=>'0');
   divStart(1) <= d2.start;
   nums(1) <= d2.dividend;
   rawD(1) <= d2.divisor;
   d2.done <= doneBits(1);
   d2.quotient <= result(1);
   d2.remainder <= (others=>'0');
   divStart(2) <= d3.start;
   nums(2) <= d3.dividend;
   rawD(2) <= d3.divisor;
   d3.done <= doneBits(2);
   d3.quotient <= result(2);
   d3.remainder <= (others=>'0');
   divStart(3) <= d4.start;
   nums(3) <= d4.dividend;
   rawD(3) <= d4.divisor;
   d4.done <= doneBits(3);
   d4.quotient <= result(3);
   d4.remainder <= (others=>'0');
   divStart(4) <= d5.start;
   nums(4) <= d5.dividend;
   rawD(4) <= d5.divisor;
   d5.done <= doneBits(4);
   d5.quotient <= result(4);
   d5.remainder <= (others=>'0');
   divStart(5) <= d6.start;
   nums(5) <= d6.dividend;
   rawD(5) <= d6.divisor;
   d6.done <= doneBits(5);
   d6.quotient <= result(5);
   d6.remainder <= (others=>'0');
   -- At every real group START, lane 0 starts. Lanes 0..2 always
   -- start; lane 3 distinguishes edge group from a gradient group.
   modeNext <= LINE when line_group='1' else EDGE when divStart(3)='0' else GRAD;
   commonNext <= unsigned(rawD(0)(19 downto 0));
   narrow1Next <= unsigned(rawD(1)(12 downto 0));
   narrow2Next <= unsigned(rawD(5)(12 downto 0)) when modeNext=LINE else unsigned(rawD(2)(12 downto 0));
   mag(0) <= common;
   mag(1) <= resize(narrow1,20) when mode=EDGE else common;
   mag(2) <= resize(narrow2,20) when mode=EDGE else common;
   mag(3) <= common;
   mag(4) <= common;
   mag(5) <= resize(narrow2,20) when mode=LINE else common;
   -- Force one shared initial negated magnitude for each actual denominator,
   -- rather than replicate 6 independent sign/initialization networks.
   initNeg(0) <= neg_if(unsigned(resize(rawD(0)(19 downto 0),21)),not rawD(0)(19));
   initNeg(1) <= 0 - resize(narrow1Next,21) when modeNext=EDGE else initNeg(0);
   initNeg(2) <= 0 - resize(narrow2Next,21) when modeNext=EDGE else initNeg(0);
   initNeg(3) <= initNeg(0);
   initNeg(4) <= initNeg(0);
   initNeg(5) <= 0 - resize(narrow2Next,21) when modeNext=LINE else initNeg(0);

   quotient_bits : for i in 0 to 5 generate
       quotientBit(i) <= not zeroDelay(i)(4) when mag(i)=0 else not trial(i)(20);
   end generate;
   output_lanes : for i in 0 to 2 generate
      outputMagnitude(i) <= pairReg(i)(44 downto 0) when pending='1' else pairReg(i)(43 downto 0) & oldBit(i);
      outputSigned(i) <= signed(neg_if(outputMagnitude(i),qSign(i)));
      result(i) <= resultLong(i);
   end generate;
   short_lanes : for i in 3 to 5 generate
      shortMagnitude(i)(32) <= '1' when mag(i)=0 else '0';
      shortMagnitude(i)(31 downto 0) <= shortPair(i)(31 downto 0) when pending='1' else shortPair(i)(30 downto 0) & oldBit(i);
      shortSigned(i) <= signed(neg_if(shortMagnitude(i),qSign(i)));
      result(i) <= resize(resultShort(i),45);
   end generate;
   process(clk)
      variable t : unsigned(20 downto 0);
   begin
      if rising_edge(clk) then
         doneBits <= (others=>'0');
         if pending='1' then doneBits <= active; end if;
         if pending='1' or (count=1 and divStart(0)/='1') then
            for i in 0 to 5 loop
               if active(i)='1' then
                  if i<3 then resultLong(i)<=outputSigned(i);
                  else resultShort(i)<=shortSigned(i); end if;
               end if;
            end loop;
         end if;
         pending <= '0';
         if divStart(0)='1' then
            -- synthesis translate_off
            assert divStart(1)='1' and divStart(2)='1' report "invalid divider group prefix" severity failure;
            if modeNext=LINE then
                assert divStart="111111" report "invalid line group" severity failure;
                for i in 1 to 4 loop assert rawD(i)=rawD(0) report "line denominator not shared" severity failure; end loop;
                assert rawD(5)(24 downto 13)=0 report "line D5 out of bounds" severity failure;
            elsif modeNext=EDGE then
                assert divStart="111000" report "invalid edge group" severity failure;
                for i in 0 to 2 loop assert rawD(i)(24 downto 13)=0 report "edge divisor out of bounds" severity failure; end loop;
            else
                assert divStart="111111" or divStart="111100" report "invalid gradient group" severity failure;
                for i in 1 to 5 loop if divStart(i)='1' then assert rawD(i)=rawD(0) report "gradient denominator not shared" severity failure; end if; end loop;
            end if;
            for i in 0 to 5 loop
                if divStart(i)='1' then
                    assert rawD(i)=resize(rawD(i)(19 downto 0),25)
                        report "GPU divisor outside cull-proven signed20" severity failure;
                    if i>=3 then
                        assert nums(i)=resize(nums(i)(31 downto 0),45)
                            report "GPU short numerator outside cull-proven signed32" severity failure;
                    end if;
                end if;
            end loop;
            -- synthesis translate_on
            active <= divStart;
            mode <= modeNext;
            common <= commonNext;
            narrow1 <= narrow1Next;
            narrow2 <= narrow2Next;
            count <= 46;
            for i in 0 to 5 loop
               if divStart(i)='1' then
                  if i<3 then pairReg(i) <= '0' & neg_if(unsigned(nums(i)),nums(i)(44));
                  else shortPair(i) <= '0' & neg_if(unsigned(nums(i)(31 downto 0)),nums(i)(44)); end if;
                  qSign(i) <= nums(i)(44) xor rawD(i)(24);
                  oldBit(i) <= lastBit(i);
                  trial(i) <= initNeg(i);
                  zeroDelay(i) <= (others=>'0');
               end if;
            end loop;
         elsif count>0 then
            count <= count-1;
            if count=1 then pending<='1'; end if;
            for i in 0 to 5 loop
               if active(i)='1' and (i<3 or count<=33) then
                 -- The initial 0 was already represented by -D. Shift out
                 -- next dividend bit, shift in old trial's quotient digit.
                 -- On final iteration incoming bit is irrelevant (trial dead).
                 t := shift_left(trial(i),1);
                 zeroDelay(i) <= zeroDelay(i)(3 downto 0) & trial(i)(20);
                 if i<3 then
                    t(0) := pairReg(i)(44);
                    pairReg(i) <= pairReg(i)(44 downto 0) & quotientBit(i);
                 else
                    t(0) := shortPair(i)(31);
                    shortPair(i) <= shortPair(i)(31 downto 0) & quotientBit(i);
                 end if;
                 trial(i) <= add_sub(t,unsigned(resize(signed(mag(i)),21)),(not trial(i)(20)) xor mag(i)(19));
                 if count=1 then
                    -- Original output one clock before DONE = all quotient
                    -- bits except LSB, which retains previous magnitude bit.
                    lastBit(i) <= quotientBit(i);
                 end if;
               end if;
            end loop;
         end if;
      end if;
   end process;
end architecture;
