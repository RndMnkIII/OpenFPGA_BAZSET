library IEEE;
use IEEE.std_logic_1164.all;  
use IEEE.numeric_std.all;     

entity divider is
   port 
   (
      clk       : in  std_logic;
      start     : in  std_logic;
      done      : out std_logic := '0';
      busy      : out std_logic := '0';
      dividend  : in  signed;
      divisor   : in  signed;
      quotient  : out signed;
      remainder : out signed
   );
end entity;

architecture arch of divider is

   -- One carry chain for conditional negation. XOR mask followed by
   -- carry-in neg: extra low bit 1 + neg generates exactly that carry.
   function neg_if(v : unsigned; neg : std_logic) return unsigned is
      variable mask : unsigned(v'range);
      variable carry : unsigned(v'length downto 0) := (others=>'0');
      variable wide : unsigned(v'length downto 0);
   begin
      -- synthesis translate_off
      -- Preserve original simulator U values before first START when sign=0.
      if neg='0' and is_x(std_logic_vector(v)) then return v; end if;
      -- synthesis translate_on
      mask := (others=>neg);
      carry(0) := neg;
      wide := ((v xor mask) & '1') + carry;
      return wide(wide'left downto 1);
   end function;

   -- One carry chain with conditional complement and carry-in. The extra
   -- low bit encodes the carry: 1 + subtract, then discard the low bit.
   function add_sub(a,b : unsigned; subtract : std_logic) return unsigned is
      variable mask : unsigned(a'range);
      variable wide : unsigned(a'length downto 0);
   begin
      mask := (others=>subtract);
      wide := (a & '1') + ((b xor mask) & subtract);
      return wide(wide'left downto 1);
   end function;

   constant bits_per_cycle : integer := 1;
   
   signal dividend_shift : unsigned(dividend'length-1 downto 0);
   signal divisor_u     : unsigned(divisor'length downto 0);
   signal quotient_u    : unsigned(quotient'length downto 0) := (others => '0');
   signal Trial         : unsigned (divisor'left + 1 downto divisor'right);
   signal QPointer      : integer range quotient_u'range;
   signal done_buffer   : std_logic := '0';
   
   signal sign_dividend : std_logic := '0';
   signal sign_divisor  : std_logic := '0';

begin 
   
   -- Production CPU interface is descending, zero-based (33 bits).
   assert dividend'right=0 and not dividend'ascending
      report "PR2 divider input bit indexing requires descending zero-based dividend" severity failure;
   process (clk) is
      variable QPointerNew : integer range quotient_u'range;
      variable AkkuNew     : unsigned (divisor'left + 1 downto divisor'right);
      variable Rdy_i       : std_logic;
      variable Q_bits      : std_logic_vector(bits_per_cycle-1 downto 0);
      variable TrialNew    : unsigned (AkkuNew'range);
      variable trial_sign  : std_logic;
      variable divisor_raw : unsigned (AkkuNew'range);
   begin
      if rising_edge(clk) then

         done_buffer <= '0';
         busy        <= '0';
         
         -- == Initialize loop ===============================================
         if start = '1' then
            
            busy    <= '1';
            
            dividend_shift <= neg_if(unsigned(dividend),dividend(dividend'left));
            -- Raw signed divisor sign-extended by one: avoid standalone ABS.
            divisor_raw := unsigned(resize(divisor,divisor_raw'length));
            divisor_u   <= divisor_raw;
            TrialNew    := neg_if(divisor_raw,not divisor(divisor'left));
            
            sign_dividend <= dividend(dividend'left);
            sign_divisor  <= divisor(divisor'left);
            
            QPointerNew := quotient_u'left;
            Rdy_i       := '0';
            AkkuNew     := (others => '0');
         -- == Repeat for every Digit in Q ===================================
         elsif Rdy_i = '0' then
            busy    <= '1';
            TrialNew := Trial;
            QPointerNew := QPointer;        
            
            for i in 1 to bits_per_cycle loop
             
               -- Calculate output digit and new Akku ---------------------------
               -- Trial already equals Akku - divisor, modulo accumulator width.
               trial_sign := TrialNew(TrialNew'left);
               Q_bits(bits_per_cycle-i) := not trial_sign;
               TrialNew := shift_left(TrialNew,1);
               -- ---------------------------------------------------------------
               -- MSB first. After all original bits have shifted out,
               -- the register contains zeros, exactly as the old pointer.
               TrialNew(TrialNew'right) := dividend_shift(dividend_shift'left);
               dividend_shift <= shift_left(dividend_shift,1);
               -- T_next = (2*T+b) - D if current trial nonnegative,
               -- otherwise (2*T+b) + D. Single conditional carry chain.
               TrialNew := add_sub(TrialNew,divisor_u,(not trial_sign) xor sign_divisor);
               -- Only remainder output needs restored accumulator (GPU never
               -- consumes it). Preserve every original remainder cycle too.
               AkkuNew := add_sub(TrialNew,divisor_u,sign_divisor);
               -- ---------------------------------------------------------------
               if QPointerNew > quotient'right then                 -- Has this been the last cycle?
                  QPointerNew := QPointerNew - 1;               -- NO : Prepare next cycle
               else                                       -- 
                  Rdy_i := '1';                             -- YES: work done
                  done_buffer <= '1';
               end if;
               
            end loop; 
            
            quotient_u(QPointer downto QPointer-(bits_per_cycle-1)) <= unsigned(Q_bits);
         end if;

         QPointer  <= QPointerNew;
         Trial     <= TrialNew;
         
         quotient <= signed(neg_if(quotient_u(quotient'left downto 0),sign_dividend xor sign_divisor));
         remainder <= signed(neg_if(AkkuNew(remainder'left + 1 downto remainder'right + 1),sign_dividend));
         
         done <= done_buffer;
            
      end if;
      
      
      
   end process;
   

end architecture;





