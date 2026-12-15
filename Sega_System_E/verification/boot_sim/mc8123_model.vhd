library ieee;use ieee.std_logic_1164.all;use ieee.numeric_std.all;
entity MC8123_rom_decrypt is port(clk,m1:in std_logic;a:in std_logic_vector(15 downto 0);d:out std_logic_vector(7 downto 0);
 prog_d:in std_logic_vector(7 downto 0);key_a:out std_logic_vector(12 downto 0);key_d:in std_logic_vector(7 downto 0));end;
architecture exact_lut of MC8123_rom_decrypt is
 type bf is file of character;type lut_t is array(0 to 131071) of std_logic_vector(7 downto 0);
 impure function load return lut_t is file f:bf open read_mode is "mc8123_lut.bin";variable c:character;variable m:lut_t;
 begin for i in m'range loop read(f,c);m(i):=std_logic_vector(to_unsigned(character'pos(c),8));end loop;return m;end;
 constant lut:lut_t:=load;
begin
 key_a<=(not m1)&a(15 downto 10)&a(8)&a(6)&a(4)&a(2 downto 0);
 process(clk) variable i:integer;
 begin if rising_edge(clk) then
  if not is_x(m1&key_d&prog_d) then i:=to_integer(unsigned(m1&key_d&prog_d));d<=lut(i);else d<=(others=>'X');end if;
 end if;end process;
end;
