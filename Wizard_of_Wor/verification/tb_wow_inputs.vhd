library ieee;
use ieee.std_logic_1164.all;
library std;
use std.env.all;
entity tb_wow_inputs is end;
architecture test of tb_wow_inputs is
 signal col,r: std_logic_vector(7 downto 0):=x"01";
 signal u1,d1,l1,r1,a1,b1,s1,c1,u2,d2,l2,r2,a2,b2,s2,c2: std_logic:='0';
 signal ar:std_logic:='1';
begin
 dut:entity work.gorf_input_matrix port map(col=>col,p1_up=>u1,p1_down=>d1,p1_left=>l1,p1_right=>r1,p1_fire=>a1,p1_button2=>b1,p1_start=>s1,p1_coin=>c1,p1_slam=>'0',p2_up=>u2,p2_down=>d2,p2_left=>l2,p2_right=>r2,p2_fire=>a2,p2_button2=>b2,p2_start=>s2,p2_coin=>c2,speech_on=>'1',upright=>'1',service_n=>'1',frame_advance_n=>'1',speech_status=>ar,dip_coin_lives=>x"EF",row_value=>r);
 process begin
 wait for 1 ns; assert r=x"FF" severity failure;
 c1<='1';wait for 1 ns;assert r=x"FE" severity failure;c1<='0';
 s1<='1';wait for 1 ns;assert r=x"DF" severity failure;s1<='0';
 s2<='1';wait for 1 ns;assert r=x"BF" severity failure;s2<='0';
 c2<='1';wait for 1 ns;assert r=x"FD" severity failure;c2<='0';
 col<=x"04";wait for 1 ns;assert r=x"EF" severity failure;
 a1<='1';wait for 1 ns;assert r=x"CF" severity failure;a1<='0';
 b1<='1';wait for 1 ns;assert r=x"FF" severity failure;b1<='0';
 u1<='1';wait for 1 ns;assert r=x"EE" severity failure;u1<='0';
 col<=x"02";wait for 1 ns;assert r=x"EF" severity failure;
 a2<='1';wait for 1 ns;assert r=x"CF" severity failure;a2<='0';
 b2<='1';wait for 1 ns;assert r=x"FF" severity failure;b2<='0';
 r2<='1';wait for 1 ns;assert r=x"E7" severity failure;r2<='0';
 col<=x"08";wait for 1 ns;assert r=x"EF" severity failure;
 report "PASS: Wizard of Wor coin/start/fire/tilt/DIP/direction matrix";stop;
 end process;
end;
