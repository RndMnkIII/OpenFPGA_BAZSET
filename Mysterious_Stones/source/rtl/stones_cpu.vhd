library ieee;
use ieee.std_logic_1164.all;
entity stones_cpu is port(
 Mode: in std_logic_vector(1 downto 0);
 Res_n,Enable,Clk,Rdy,Abort_n,IRQ_n,NMI_n,SO_n: in std_logic;
 DI: in std_logic_vector(7 downto 0);
 DO: out std_logic_vector(7 downto 0);
 R_W_n,Sync: out std_logic;
 A: out std_logic_vector(23 downto 0));
end; architecture rtl of stones_cpu is begin
 cpu: entity work.T65 port map(Mode=>Mode,Res_n=>Res_n,Enable=>Enable,Clk=>Clk,Rdy=>Rdy,Abort_n=>Abort_n,IRQ_n=>IRQ_n,NMI_n=>NMI_n,SO_n=>SO_n,DI=>DI,DO=>DO,R_W_n=>R_W_n,Sync=>Sync,A=>A,EF=>open,MF=>open,XF=>open,ML_n=>open,VP_n=>open,VDA=>open,VPA=>open,Regs=>open,DEBUG=>open,NMI_ack=>open);
end;
