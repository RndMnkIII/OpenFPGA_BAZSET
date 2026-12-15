library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
architecture behavioral of spram is
 type mem_t is array(0 to 2**widthad_a-1) of std_logic_vector(width_a-1 downto 0);
begin
 process(clock) variable m:mem_t:=(others=>(others=>'0')); variable i:integer;
 begin if rising_edge(clock) then i:=to_integer(unsigned(address)); if wren='1' then m(i):=data;end if;q<=m(i);end if;end process;
end;
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
architecture behavioral of dpram is
 type mem_t is array(0 to 2**widthad_a-1) of std_logic_vector(width_a-1 downto 0);
begin
 process(clock_a,clock_b) variable m:mem_t:=(others=>(others=>'0')); variable i:integer;
 begin
 if rising_edge(clock_a) then i:=to_integer(unsigned(address_a));if wren_a='1' then m(i):=data_a;end if;q_a<=m(i);end if;
 if rising_edge(clock_b) then i:=to_integer(unsigned(address_b));if wren_b='1' then m(i):=data_b;end if;q_b<=m(i);end if;
 end process;
end;
library ieee; use ieee.std_logic_1164.all;
architecture behavioral of sprom is begin q<=(others=>'0');end;
