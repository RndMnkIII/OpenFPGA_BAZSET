library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Shared 40 MHz clock. Register both enables so SDRAM sees a clean
-- single-bit pulse, not a combinational decode of a changing phase word.
-- Free-run during ROM load and game reset (SDRAM initialization uses CE).
entity m62_clock_enable is
 port (clk: in std_logic; hires: in std_logic; pixel_ce, cpu_ce: out std_logic);
end entity;
architecture rtl of m62_clock_enable is
 signal phase: unsigned(9 downto 0) := (others=>'0');
 signal pixel_q,cpu_q,cpu_phase: std_logic := '0';
begin
 pixel_ce <= pixel_q;
 cpu_ce <= cpu_q;
 process(clk)
  variable total: unsigned(9 downto 0);
 begin
  if rising_edge(clk) then
   if hires='1' then total:=phase+to_unsigned(125,10);
   else total:=phase+to_unsigned(96,10);end if;
   pixel_q<='0'; cpu_q<='0';
   if total>=to_unsigned(625,10) then
    phase<=total-to_unsigned(625,10);
    pixel_q<='1';cpu_q<=cpu_phase;cpu_phase<=not cpu_phase;
   else
    phase<=total;
   end if;
  end if;
 end process;
end architecture;
