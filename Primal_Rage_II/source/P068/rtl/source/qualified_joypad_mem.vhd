library IEEE;
use IEEE.std_logic_1164.all;  
use IEEE.numeric_std.all; 

entity joypad_mem is
   port 
   (
      clk1x                : in  std_logic;
      clk2x                : in  std_logic;
      clk2xIndex           : in  std_logic;
      ce                   : in  std_logic;
      reset                : in  std_logic;
      
      memcard_available    : in  std_logic;
      mem_request          : out std_logic := '0';
      mem_BURSTCNT         : out std_logic_vector(7 downto 0) := (others => '0'); 
      mem_ADDR             : out std_logic_vector(19 downto 0) := (others => '0');                       
      mem_DIN              : out std_logic_vector(63 downto 0) := (others => '0');
      mem_BE               : out std_logic_vector(7 downto 0) := (others => '0'); 
      mem_WE               : out std_logic := '0';
      mem_RD               : out std_logic := '0';
      mem_ack              : in  std_logic;
      mem_DOUT             : in  std_logic_vector(63 downto 0);
      mem_DOUT_READY       : in  std_logic;
      
      selected             : in  std_logic;
      actionNext           : in  std_logic := '0';
      transmitting         : in  std_logic := '0';
      transmitValue        : in  std_logic_vector(7 downto 0);
      
      isActive             : out std_logic := '0';
      slotIdle             : in  std_logic;
      
      receiveValid         : out std_logic;
      receiveBuffer        : out std_logic_vector(7 downto 0);
      ack                  : out std_logic
   );
end entity;

architecture arch of joypad_mem is
begin
   -- Fixed native ZN board hardwires memcard_available low. The upstream
   -- protocol resets continuously and its independent memory FSM never leaves
   -- MEMIDLE: no request, response, or active-device indication can be made.
   mem_request  <= '0';
   mem_BURSTCNT <= (others => '0');
   mem_ADDR     <= (others => '0');
   mem_DIN      <= (others => '0');
   mem_BE       <= (others => '0');
   mem_WE       <= '0';
   mem_RD       <= '0';

   process(clk1x)
   begin
      if rising_edge(clk1x) then
         -- synthesis translate_off
         assert memcard_available = '0'
           report "fixed PR2 board does not provide PSX memory cards" severity failure;
         -- synthesis translate_on
         -- Retain native simulation initialization (receive/ack are undefined
         -- before this first edge, and zero forever afterward).
         isActive      <= '0';
         receiveValid  <= '0';
         receiveBuffer <= x"00";
         ack           <= '0';
      end if;
   end process;
end architecture;
