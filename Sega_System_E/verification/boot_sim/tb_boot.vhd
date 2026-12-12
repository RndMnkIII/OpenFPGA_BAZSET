library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all;
use std.textio.all;
entity tb_boot is generic (romfile:string:="../private_roms/transfrm.rom"; frames:integer:=2); end;
architecture sim of tb_boot is
 type binfile is file of character;
 type rom_t is array(0 to 303107) of std_logic_vector(7 downto 0);
 impure function load return rom_t is file f:binfile open read_mode is romfile;variable c:character;variable m:rom_t;
 begin for i in m'range loop read(f,c);m(i):=std_logic_vector(to_unsigned(character'pos(c),8));end loop;return m;end;
 constant rom:rom_t:=load;
 signal clk:std_logic:='0';signal rst,loading,lwe:std_logic:='1';
 signal la:std_logic_vector(18 downto 0):=(others=>'0');signal ld:std_logic_vector(7 downto 0):=(others=>'0');
 signal ra:std_logic_vector(23 downto 0);signal rd,ce,hs,vs,hb,vb,vertical:std_logic;
 signal data:std_logic_vector(7 downto 0):=(others=>'0');signal rgb:std_logic_vector(11 downto 0);signal al,ar:std_logic_vector(15 downto 0);
begin
 clk<=not clk after 9312 ps;
 dut:entity work.systeme_board port map(clk_sys=>clk,reset=>rst,load_active=>loading,load_we=>lwe,load_addr=>la,load_data=>ld,
   rom_rd=>rd,rom_addr=>ra,rom_data=>data,p1=>x"00",p2=>x"00",paddle1=>x"80",paddle2=>x"00",pedal=>x"00",
   pause_btn=>'0',menu_pause=>'0',pixel_ce=>ce,hsync=>hs,vsync=>vs,hblank=>hb,vblank=>vb,vertical_game=>vertical,color=>rgb,audio_l=>al,audio_r=>ar);
 -- Independent ROM model, one cycle latency. SDRAM command model qualified separately.
 process(clk) variable i:integer;
 begin if rising_edge(clk) then if not is_x(ra) then i:=to_integer(unsigned(ra));if i<294912 then data<=rom(i);else data<=x"ff";end if;end if;end if;end process;
 process
 begin
  wait for 100 ns;wait until falling_edge(clk);
  for i in 294912 to 303107 loop la<=std_logic_vector(to_unsigned(i,19));ld<=rom(i);wait until falling_edge(clk);end loop;
  lwe<='0';loading<='0';rst<='0';
  report "ROM metadata loaded";
  wait;
 end process;
 process(clk) variable old_vb:std_logic:='0';variable f,pixels,whites,blacks,changes:integer:=0;variable prev:std_logic_vector(11 downto 0):=(others=>'0');variable started:boolean:=false;
 begin if rising_edge(clk) and rst='0' and ce='1' then
  if old_vb='1' and vb='0' then
   if started then
    f:=f+1;report "FRAME "&integer'image(f)&" PIXELS="&integer'image(pixels)&" WHITE="&integer'image(whites)&" BLACK="&integer'image(blacks)&" COLOR_CHANGES="&integer'image(changes);
    if f=frames then std.env.stop;end if;
   end if;
   started:=true;pixels:=0;whites:=0;blacks:=0;changes:=0;
  end if;
  if hb='0' and vb='0' then
   pixels:=pixels+1;if rgb=x"fff" then whites:=whites+1;elsif rgb=x"000" then blacks:=blacks+1;end if;
   if prev/=rgb then changes:=changes+1;end if;prev:=rgb;
  end if;
  old_vb:=vb;
 end if;end process;
end;
