library IEEE;
use IEEE.std_logic_1164.all;  
use IEEE.numeric_std.all; 
use STD.textio.all;

use work.pGTE.all;

entity gte is
   port 
   (
      boot_debug : out std_logic_vector(63 downto 0) := (others => '0');
      clk1x                : in  std_logic;
      clk2x                : in  std_logic;
      clk2xIndex           : in  std_logic;
      ce                   : in  std_logic;
      reset                : in  std_logic;
      
      WIDESCREEN           : in  std_logic_vector(1 downto 0);
      TURBO                : in  std_logic;
      
      gte_busy             : out std_logic;
      gte_readAddr         : in  unsigned(5 downto 0);
      gte_readData         : out unsigned(31 downto 0);
      gte_readEna          : in  std_logic;
      gte_writeAddr_in     : in  unsigned(5 downto 0);
      gte_writeData_in     : in  unsigned(31 downto 0);
      gte_writeEna_in      : in  std_logic; 
      gte_cmdData          : in  unsigned(31 downto 0);
      gte_cmdEna           : in  std_logic;
      
      loading_savestate    : in  std_logic;
      SS_reset             : in  std_logic;
      SS_DataWrite         : in  std_logic_vector(31 downto 0);
      SS_Adr               : in  unsigned(5 downto 0);
      SS_wren              : in  std_logic;
      SS_rden              : in  std_logic;
      SS_DataRead          : out std_logic_vector(31 downto 0);
      SS_idle              : out std_logic;
      
      debug_firstGTE       : out std_logic
   );
end entity;

architecture arch of gte is
   
   -- input
   signal gte_writeAddr : unsigned(5 downto 0);
   signal gte_writeData : unsigned(31 downto 0);
   signal gte_writeEna  : std_logic;

   -- One asynchronous read port and one synchronous write port.
   signal shadowRead : unsigned(31 downto 0);
   signal shadowSel,ringRead,otherRead : unsigned(31 downto 0);
   attribute keep : boolean;
   attribute keep of ringRead : signal is true;
   signal shadowValid : std_logic_vector(63 downto 0) := (others=>'0');
   signal shadowWriteData : unsigned(31 downto 0);
   signal shadowWriteEnable : std_logic;
   
   -- GTE data regs
   signal REG_V0X  : signed(15 downto 0);
   signal REG_V0Y  : signed(15 downto 0);
   signal REG_V0Z  : signed(15 downto 0);
   signal REG_V1X  : signed(15 downto 0);
   signal REG_V1Y  : signed(15 downto 0);
   signal REG_V1Z  : signed(15 downto 0);
   signal REG_V2X  : signed(15 downto 0);
   signal REG_V2Y  : signed(15 downto 0);
   signal REG_V2Z  : signed(15 downto 0);
   signal REG_RGBC : unsigned(31 downto 0);
   signal REG_OTZ  : unsigned(15 downto 0);
   signal REG_IR0  : signed(15 downto 0);
   signal REG_IR1  : signed(15 downto 0);
   signal REG_IR2  : signed(15 downto 0);
   signal REG_IR3  : signed(15 downto 0);
   signal REG_SX0  : signed(15 downto 0);
   signal REG_SY0  : signed(15 downto 0);
   signal REG_SX1  : signed(15 downto 0);
   signal REG_SY1  : signed(15 downto 0);
   signal REG_SX2  : signed(15 downto 0);
   signal REG_SY2  : signed(15 downto 0);
   signal REG_SZ0  : unsigned(15 downto 0);
   signal REG_SZ1  : unsigned(15 downto 0);
   signal REG_SZ2  : unsigned(15 downto 0);
   signal REG_SZ3  : unsigned(15 downto 0);
   signal REG_RGB0 : unsigned(31 downto 0);
   signal REG_RGB1 : unsigned(31 downto 0);
   signal REG_RGB2 : unsigned(31 downto 0);
   signal REG_RES1 : unsigned(31 downto 0);
   signal REG_MAC0 : signed(31 downto 0);
   signal REG_MAC1 : signed(31 downto 0);
   signal REG_MAC2 : signed(31 downto 0);
   signal REG_MAC3 : signed(31 downto 0);
   signal REG_IRGB : unsigned(14 downto 0);
   signal REG_ORGB : unsigned(14 downto 0);
   signal REG_LZCS : signed(31 downto 0);
   signal REG_LZCR : signed(31 downto 0);
   
   -- GTE control regs
   signal REG_RT11  : signed(15 downto 0);
   signal REG_RT12  : signed(15 downto 0);
   signal REG_RT13  : signed(15 downto 0);
   signal REG_RT21  : signed(15 downto 0);
   signal REG_RT22  : signed(15 downto 0);
   signal REG_RT23  : signed(15 downto 0);
   signal REG_RT31  : signed(15 downto 0);
   signal REG_RT32  : signed(15 downto 0);
   signal REG_RT33  : signed(15 downto 0);
   signal REG_TR0   : unsigned(31 downto 0);
   signal REG_TR1   : unsigned(31 downto 0);
   signal REG_TR2   : unsigned(31 downto 0);
   signal REG_LL11  : signed(15 downto 0);
   signal REG_LL12  : signed(15 downto 0);
   signal REG_LL13  : signed(15 downto 0);
   signal REG_LL21  : signed(15 downto 0);
   signal REG_LL22  : signed(15 downto 0);
   signal REG_LL23  : signed(15 downto 0);
   signal REG_LL31  : signed(15 downto 0);
   signal REG_LL32  : signed(15 downto 0);
   signal REG_LL33  : signed(15 downto 0);
   signal REG_BK0   : unsigned(31 downto 0);
   signal REG_BK1   : unsigned(31 downto 0);
   signal REG_BK2   : unsigned(31 downto 0);
   signal REG_LC11  : signed(15 downto 0);
   signal REG_LC12  : signed(15 downto 0);
   signal REG_LC13  : signed(15 downto 0);
   signal REG_LC21  : signed(15 downto 0);
   signal REG_LC22  : signed(15 downto 0);
   signal REG_LC23  : signed(15 downto 0);
   signal REG_LC31  : signed(15 downto 0);
   signal REG_LC32  : signed(15 downto 0);
   signal REG_LC33  : signed(15 downto 0);
   signal REG_FC0   : unsigned(31 downto 0);
   signal REG_FC1   : unsigned(31 downto 0);
   signal REG_FC2   : unsigned(31 downto 0);
   signal REG_OFX   : unsigned(31 downto 0);
   signal REG_OFY   : unsigned(31 downto 0);
   signal REG_H     : signed(15 downto 0);
   signal REG_DQA   : signed(15 downto 0);
   signal REG_DQB   : unsigned(31 downto 0);
   signal REG_ZSF3  : signed(15 downto 0);
   signal REG_ZSF4  : signed(15 downto 0);
   signal REG_FLAG  : unsigned(31 downto 0);
   
   -- widescreen
   -- PR2 native circular data FIFOs: independent asynchronous CPU and
   -- compute reads; one falling-edge pending write per FIFO.
   signal rgbHead,xyHead,zHead : unsigned(1 downto 0) := (others=>'0');
   signal rgbValid,xyValid,zValid : std_logic_vector(3 downto 0) := (others=>'0');
   signal rgbPendingAddr,xyPendingAddr,zPendingAddr : unsigned(1 downto 0);
   signal rgbPendingData,xyPendingData : std_logic_vector(31 downto 0);
   signal zPendingData : std_logic_vector(15 downto 0);
   signal rgbPendingWE,xyPendingWE,zPendingWE : std_logic := '0';
   signal rgbCPU,xyCPU : unsigned(31 downto 0);
   signal zCPU,zCompute : unsigned(15 downto 0);
   signal rgbOldest : unsigned(23 downto 0);
   signal xCompute,yCompute : signed(15 downto 0);
   signal fifoInitialized : std_logic := '0';

   function ring3(head,offset : unsigned(1 downto 0)) return unsigned is
   begin
      -- Four address bits, a single Boolean truth table per output bit.
      case std_logic_vector(head) & std_logic_vector(offset) is
      when "0000" | "0011" | "0110" | "1001" | "1100" => return "00";
      when "0001" | "0100" | "0111" | "1010" | "1101" => return "01";
      when "0010" | "0101" | "1000" | "1011" | "1110" => return "10";
      when "1111" => return "11";
      when others => return "XX";
      end case;
   end function;
   function ringNext3(head : unsigned(1 downto 0)) return unsigned is
   begin
      if head="00" then return "01"; elsif head="01" then return "10";
      elsif head="10" or head="11" then return "00"; else return "XX"; end if;
   end function;

   signal IR1aspect     : signed(16 downto 0);
   signal IR1aspect_1   : signed(16 downto 0);
   signal IR1aspect_2   : signed(16 downto 0);
  
   -- calculation
   type tstate is
   (
      IDLE,
      CALC_RTPS,
      CALC_NCLIP,
      CALC_OP,
      CALC_DPCS,
      CALC_INTPL,
      CALC_MVMVA,
      CALC_NCDS,
      CALC_CDP,
      CALC_NCDT,
      CALC_NCCS,
      CALC_CC,
      CALC_NCS,
      CALC_NCT,
      CALC_SQR,
      CALC_DPCL,
      CALC_DPCT,
      CALC_AVSZ3,
      CALC_AVSZ4,
      CALC_RTPT,
      CALC_GPF,
      CALC_GPL,
      CALC_NCCT
   );
   signal state : tstate := IDLE;
   -- Production command endpoint and repeating-batch step microcode.
   -- Capture only when accepting the original opcode, before the first step.
   type tCommandSteps is array(tstate) of integer range 0 to 63;
   constant terminalSteps : tCommandSteps := (
      CALC_RTPS=>25,
      CALC_NCLIP=>11,
      CALC_OP=>7,
      CALC_DPCS=>10,
      CALC_INTPL=>10,
      CALC_MVMVA=>10,
      CALC_NCDS=>33,
      CALC_CDP=>20,
      CALC_NCDT=>39,
      CALC_NCCS=>29,
      CALC_CC=>16,
      CALC_NCS=>22,
      CALC_NCT=>28,
      CALC_SQR=>5,
      CALC_DPCL=>10,
      CALC_DPCT=>10,
      CALC_AVSZ3=>5,
      CALC_AVSZ4=>7,
      CALC_RTPT=>41,
      CALC_GPF=>4,
      CALC_GPL=>5,
      CALC_NCCT=>37,
      IDLE=>63);
   constant repeatingSteps : tCommandSteps := (
      CALC_DPCT=>8,
      CALC_NCDT=>21,
      CALC_NCCT=>17,
      CALC_NCT=>12,
      others=>63);
   signal terminalStep,repeatingStep : integer range 0 to 63 := 63;

   -- Bank addresses/half selectors are predecoded at the existing microROM
   -- register edge. No post-ROM opcode range or integer divide/mod selector.
   type tMicroROM is array(0 to 255) of std_logic_vector(39 downto 0);
   constant microROM : tMicroROM := (
      1 => "0000000110001100001000001000001011000000",
      2 => "0000000111010000011000001000001011100000",
      3 => "0000001000010100101000001000001100000000",
      4 => "0000000110001100000010000000001100100000",
      6 => "0000000110001100001000010000001101000000",
      7 => "0000000111010000011000010000001101100000",
      8 => "0000001000010100101000010000001110000000",
      11 => "0000000110001100000000000000001110100000",
      13 => "0000000110001100000000000000001111000000",
      14 => "0000000110001100000100000000000110100000",
      17 => "0000000110001100000000000000000111000000",
      18 => "0000000110001100000000000000100000000000",
      32 => "0000000110001100001000000000000000100000",
      33 => "0000000111010000011000000000000001000000",
      34 => "0000001000010100101000000000000001100000",
      35 => "0000000110001100001000100010000010000000",
      36 => "0000000111010000011000100000000010100000",
      37 => "0000001000010100101000100000000011000000",
      38 => "0000000110001100001001000010000011100000",
      39 => "0000000111010000011001000000000100000000",
      40 => "0000001000010100101001000000000100100000",
      41 => "0000000110001100000000000010000000000000",
      44 => "0000000110001100000000000000000000000100",
      45 => "0000000110001100000000000000000000000101",
      46 => "0000000110001100000000000100000000000000",
      47 => "0000000110001100000000000000000000000110",
      48 => "0000000110001100000000000000000000000111",
      49 => "0000000110001100000000000100000000000000",
      50 => "0000000110001100000000000000000000000001",
      51 => "0000000110001100000000000000000000000010",
      52 => "0000000110001100000000000100000000000000",
      53 => "0000000110001100000000000000000000000011",
      64 => "0000000110001100001000000000000000100000",
      65 => "0000000111010000011000000000000001000000",
      66 => "0000001000010100101000000000000001100000",
      67 => "0000000110001100000000000010000000000000",
      76 => "0000000110001100000000000000000000000001",
      77 => "0000000110001100000000000000000000000010",
      78 => "0000000110001100000000000100000000000000",
      79 => "0000000110001100000000000000000000000011",
      80 => "0000000110001100000010000000001100100000",
      81 => "0000000110001100001000010000001101000000",
      82 => "0000000111010000011000010000001101100000",
      83 => "0000001000010100101000010000001110000000",
      86 => "0000000110001100000000000000001110100000",
      88 => "0000000110001100000000000000001111000000",
      89 => "0000000110001100000100000000000110100000",
      92 => "0000000110001100000000000000000111000000",
      93 => "0000000110001100000000000000100000000000",
      97 => "0000000110001100001000001000001011000000",
      98 => "0000000111010000011000001000001011100000",
      99 => "0000001000010100101000001000001100000000",
      100 => "0000000110001100000010000000001100100000",
      102 => "0000000110001100001000010000001101000000",
      103 => "0000000111010000011000010000001101100000",
      104 => "0000001000010100101000010000001110000000",
      107 => "0000000110001100000000000000001110100000",
      109 => "0000000110001100000000000000001111100000",
      110 => "0000000110001100000000000000100000000000",
      112 => "0000000110001100000010000000001100100000",
      113 => "0000000110001100001000010000001101000000",
      114 => "0000000111010000011000010000001101100000",
      115 => "0000001000010100101000010000001110000000",
      118 => "0000000110001100000000000000001110100000",
      120 => "0000000110001100000000000000001111100000",
      121 => "0000000110001100000000000000100000000000",
      129 => "0000000110001100001000001000001011000000",
      130 => "0000000111010000011000001000001011100000",
      131 => "0000001000010100101000001000001100000000",
      132 => "0000000110001100000010000000001100100000",
      134 => "0000000110001100001000010000001101000000",
      135 => "0000000111010000011000010000001101100000",
      136 => "0000001000010100101000010000001110000000",
      137 => "0000000110001100000000000000100000000000",
      144 => "0001000110001100000000000000000000001000",
      145 => "0010010110001100000000000000000000001001",
      146 => "0000100110001100000000000000000000001010",
      147 => "0010000110001100000000000000000000001011",
      148 => "0000010110001100000000000000000000001100",
      149 => "0001100110001100000000000000000000001101",
      152 => "0000000110001100000000000000000110000000",
      153 => "0000000110001100000100000000000110100000",
      156 => "0000000110001100000000000000000111000000",
      157 => "0000000110001100000000000000100000000000",
      160 => "0000000110001100000000000000000111100000",
      161 => "0000000110001100000100000000000110100000",
      164 => "0000000110001100000000000000000111000000",
      165 => "0000000110001100000000000000100000000000",
      169 => "0000000110001100000000000000001000000000",
      170 => "0000000110001100000000000000001001000000",
      171 => "0000000110001100000000000000001010000000",
      172 => "0000000110001100000000000000001010100000",
      176 => "0000000110001100000000000000001110100000",
      178 => "0000000110001100000000000000001111000000",
      179 => "0000000110001100000100000000000110100000",
      182 => "0000000110001100000000000000000111000000",
      183 => "0000000110001100000000000000100000000000",
      184 => "0000000110001100000000000000000000010001",
      185 => "0100000110001100000000000000000000010010",
      186 => "1000000110001100000000000000000000010011",
      187 => "1100000110001100000000000000000000010100",
      188 => "0000000110001100000000000001000000000000",
      192 => "0100000110001100000000000000000000001110",
      193 => "1000000110001100000000000000000000001111",
      194 => "1100000110001100000000000000000000010000",
      195 => "0000000110001100000000000001000000000000",
      197 => "0000000110001100000000000000010001000000",
      198 => "0000000110001100000000000000010001100000",
      199 => "0000000110001100000000000000100000000000",
      200 => "0000000000100001001000000000000101000000",
      201 => "0000000100000010001000000000000101100000",
      202 => "0000000110001100000000000000010000100000",
      203 => "0000000110001100000000000000100000000000",
      204 => "0000000110001100000000000000010000000000",
      others => "0000000110001100000000000000000000000000");
   type tMicroIndex is array(tstate) of std_logic_vector(13 downto 0);
   constant microIndex : tMicroIndex := (
      CALC_NCDS => "10000000000000",
      CALC_NCDT => "10000000000000",
      CALC_RTPT => "10000000100000",
      CALC_RTPS => "11000001000000",
      CALC_CDP => "11000001010000",
      CALC_NCCS => "11000001100000",
      CALC_NCCT => "11000001100000",
      CALC_CC => "11000001110000",
      CALC_NCS => "11000010000000",
      CALC_NCT => "11000010000000",
      CALC_NCLIP => "11100010010000",
      CALC_DPCS => "11100010011000",
      CALC_DPCT => "11100010011000",
      CALC_INTPL => "11100010100000",
      CALC_MVMVA => "11100010101000",
      CALC_DPCL => "11100010110000",
      CALC_AVSZ4 => "11100010111000",
      CALC_AVSZ3 => "11110011000000",
      CALC_GPL => "11110011000100",
      CALC_OP => "11111011001000",
      CALC_GPF => "11111011001010",
      CALC_SQR => "11111111001100",
      IDLE => "11111111111111"
   );
   attribute romstyle : string;
   attribute romstyle of microROM : constant is "M10K";
   -- Predecoded control fields use the same synchronous ROM address and
   -- register boundary as the original packed microinstruction. One bit
   -- per distinct one-hot selector OR group, normalized across MAC lanes.
   type tPackedCtrlROM is array(0 to 255) of std_logic_vector(54 downto 0);
   constant packedCtrlROM : tPackedCtrlROM := (
      0 => "1000000000000000000000000000000000000000000000000000000",
      1 => "0000100000000000000000000000000000000000000000000010000",
      2 => "0000110000000000000000000000000000000000000000000100000",
      3 => "0011111110000000000000000000000000000000000000001000000",
      4 => "0000100000010000001000000000000000000000000000000000000",
      6 => "0000110000000000000000000000000000000000000000010000000",
      7 => "0000110000000000000000000000000000000000000000100000000",
      8 => "0011111110000000000000000000000000000000000001000000000",
      11 => "0000100000000000000010000010000000000000000000000000000",
      13 => "0000100000010100000000000000000000000000000000000000000",
      14 => "0001110111110000001000000000000000000000000000000000000",
      17 => "0011101110000000010000000010000000000000000000000001000",
      32 => "0000100000000000001000000000000000000000000000000000001",
      33 => "0000110000000000000000000000000000000000000000000000010",
      34 => "0000111110000000000000000000000000000000000000000000100",
      35 => "0000100000000000001000000000000000000000000000000000001",
      36 => "0000110000000000000000000000000000000000000000000000010",
      37 => "0000111110000000000000000000000000000000000000000000100",
      38 => "0000100000000000001000000000000000000000000000000000001",
      39 => "0000110000000000000000000000000000000000000000000000010",
      40 => "0000111110000000000000000000000000000000000000000000100",
      44 => "0000000000000000000000000001010010010000010000000000000",
      45 => "0000000000000000000000000001010100010000100000000000000",
      47 => "0000000000000000000000000001010010010001000000000000000",
      48 => "0000000000000000000000000001010100010010000000000000000",
      50 => "0000000000000000000000000001010010010000000010000000000",
      51 => "0000000000000000000000000001010100010000000100000000000",
      53 => "0000000000000000000000000001010000010000001000000000000",
      64 => "0000100000000000001000000000000000000000000000000000001",
      65 => "0000110000000000000000000000000000000000000000000000010",
      66 => "0000111110000000000000000000000000000000000000000000100",
      76 => "0000000000000000000000000001010010010000000010000000000",
      77 => "0000000000000000000000000001010100010000000100000000000",
      79 => "0000000000000000000000000001010000010000001000000000000",
      80 => "0000100000010000001000000000000000000000000000000000000",
      81 => "0000110000000000000000000000000000000000000000010000000",
      82 => "0000110000000000000000000000000000000000000000100000000",
      83 => "0011111110000000000000000000000000000000000001000000000",
      86 => "0000100000000000000010000010000000000000000000000000000",
      88 => "0000100000010100000000000000000000000000000000000000000",
      89 => "0001110111110000001000000000000000000000000000000000000",
      92 => "0011101110000000010000000010000000000000000000000001000",
      96 => "1000000000000000000000000000000000000000000000000000000",
      97 => "0000100000000000000000000000000000000000000000000010000",
      98 => "0000110000000000000000000000000000000000000000000100000",
      99 => "0011111110000000000000000000000000000000000000001000000",
      100 => "0000100000010000001000000000000000000000000000000000000",
      102 => "0000110000000000000000000000000000000000000000010000000",
      103 => "0000110000000000000000000000000000000000000000100000000",
      104 => "0011111110000000000000000000000000000000000001000000000",
      107 => "0000100000000000000010000010000000000000000000000000000",
      109 => "0011101110010100000000000000000000000000000000000000000",
      112 => "0000100000010000001000000000000000000000000000000000000",
      113 => "0000110000000000000000000000000000000000000000010000000",
      114 => "0000110000000000000000000000000000000000000000100000000",
      115 => "0011111110000000000000000000000000000000000001000000000",
      118 => "0000100000000000000010000010000000000000000000000000000",
      120 => "0011101110010100000000000000000000000000000000000000000",
      128 => "1000000000000000000000000000000000000000000000000000000",
      129 => "0000100000000000000000000000000000000000000000000010000",
      130 => "0000110000000000000000000000000000000000000000000100000",
      131 => "0011111110000000000000000000000000000000000000001000000",
      132 => "0000100000010000001000000000000000000000000000000000000",
      134 => "0000110000000000000000000000000000000000000000010000000",
      135 => "0000110000000000000000000000000000000000000000100000000",
      136 => "0011111110000000000000000000000000000000000001000000000",
      144 => "0000000000000000000000000001000000000100000000000000000",
      145 => "0000000000000000000000000001100000000100000000000000000",
      146 => "0000000000000000000000000001100000000100000000000000000",
      147 => "0000000000000000000000000001101000000100000000000000000",
      148 => "0000000000000000000000000001101000000100000000000000000",
      149 => "0000000000000000000000000001111000000100000000000000000",
      152 => "0000100000010000100000000000000000000000000000000000000",
      153 => "0001110111110000001000000000000000000000000000000000000",
      156 => "0011101110000000010000000010000000000000000000000001000",
      160 => "0000100000010001000000000000000000000000000000000000000",
      161 => "0001110111110000001000000000000000000000000000000000000",
      164 => "0011101110000000010000000010000000000000000000000001000",
      168 => "0100000000000000000000000000000000000000000000000000000",
      169 => "0000100000010010000000000000000000000000000000000000000",
      170 => "0000110000000000000000000100000000000000000000000010000",
      171 => "0000110000000000000000001000000000000000000000000100000",
      172 => "0011111110000000000000010000000000000000000000001000000",
      176 => "0000100000000000000010000010000000000000000000000000000",
      178 => "0000100000010100000000000000000000000000000000000000000",
      179 => "0001110111110000001000000000000000000000000000000000000",
      182 => "0011101110000000010000000010000000000000000000000001000",
      184 => "0000000000000000000000000001010001001000000000000000000",
      185 => "0000000000000000000000000001110001001000000000000000000",
      186 => "0000000000000000000000000001110001001000000000000000000",
      187 => "0000000000000000000000000001110001001000000000000000000",
      192 => "0000000000000000000000000001010000101000000000000000000",
      193 => "0000000000000000000000000001110000101000000000000000000",
      194 => "0000000000000000000000000001110000101000000000000000000",
      197 => "0000100000011000000000000000000000000000000000000000000",
      198 => "0011111110000000000000000010000000000000000000000001000",
      200 => "0000100000000000000000100000000000000000000000000000000",
      201 => "0011111110100000000001000000000000000000000000000000000",
      202 => "0011101110000000000000000010000000000000000000000001000",
      204 => "0011101110000000000100000010000000000000000000000000000",
      others => (others=>'0'));
   attribute romstyle of packedCtrlROM : constant is "M10K";
   signal wideCtrlWord : std_logic_vector(54 downto 0) := (others=>'0');
   signal packedCtrlWord : std_logic_vector(52 downto 0);
   signal snapshotRead, batchRead : std_logic;

   signal wideMicroWord : std_logic_vector(39 downto 0) := "0000000110001100000000000000000000000000";
   signal microWord : std_logic_vector(14 downto 0);
   signal bankWord : std_logic_vector(24 downto 0);

   
   signal calcStep         : integer range 0 to 63;
   signal batchCount       : integer range 0 to 2;
   constant turbomode : std_logic := '0';
         
   signal cmdShift         : std_logic;
   signal cmdsatIR         : std_logic;
   signal cmdMM            : unsigned(1 downto 0);
   signal cmdMV            : unsigned(1 downto 0);
   signal cmdTV            : unsigned(1 downto 0);
   
   signal calcColor        : unsigned(23 downto 0);
   signal pushRGBfromMAC   : std_logic := '0';
   signal setOTZ           : std_logic := '0';
   signal pushSZandDivide  : std_logic := '0';
   signal pushSXY          : std_logic := '0';
   
   signal REG_IR2_1        : signed(15 downto 0);
   signal REG_IR2_2        : signed(15 downto 0);
   
   signal matrix00         : signed(15 downto 0);
   signal matrix01         : signed(15 downto 0);
   signal matrix02         : signed(15 downto 0);
   signal matrix10         : signed(15 downto 0);
   signal matrix11         : signed(15 downto 0);
   signal matrix12         : signed(15 downto 0);
   signal matrix20         : signed(15 downto 0);
   signal matrix21         : signed(15 downto 0);
   signal matrix22         : signed(15 downto 0);
            
   signal vector0          : signed(15 downto 0);
   signal vector1          : signed(15 downto 0);
   signal vector2          : signed(15 downto 0);
         
   signal translate0       : signed(31 downto 0);
   signal translate1       : signed(31 downto 0);
   signal translate2       : signed(31 downto 0);
   type tWord16 is record data : signed(15 downto 0); end record;
   type tWord32 is record data : signed(31 downto 0); end record;
   type tMatrixBank is array(0 to 8) of tWord16;
   type tVectorBank is array(0 to 2) of tWord16;
   type tTranslateBank is array(0 to 2) of tWord32;
   signal matrixBank : tMatrixBank;
   signal matrixLane : tVectorBank;
   signal vectorBank : tVectorBank;
   signal translateBank : tTranslateBank;

         
   signal shiftvalue       : signed(31 downto 0);
   
   -- MACs
   signal MAC0req          : tMAC0req;
   signal mac0_result      : signed(34 downto 0);
   signal mac0_writeback   : std_logic;
   signal ir0_result       : signed(15 downto 0);
   signal ir0_writeback    : std_logic;
   signal mac0Last         : signed(34 downto 0);
   signal flagMac0UF       : std_logic;
   signal flagMac0OF       : std_logic;
   signal flagIR0          : std_logic;
   
   signal MAC1req          : tMAC123req;
   signal MAC1fixed        : std_logic;
   signal mac1_result      : signed(31 downto 0);
   signal mac1_writeback   : std_logic;
   signal ir1_result       : signed(15 downto 0);
   signal ir1_writeback    : std_logic;
   signal mac1Last         : signed(44 downto 0);
   signal flagMac1UF       : std_logic;
   signal flagMac1OF       : std_logic;
   signal flagIR1          : std_logic;
   
   signal MAC2req          : tMAC123req;
   signal MAC2fixed        : std_logic;
   signal mac2_result      : signed(31 downto 0);
   signal mac2_writeback   : std_logic;
   signal ir2_result       : signed(15 downto 0);
   signal ir2_writeback    : std_logic;
   signal mac2Last         : signed(44 downto 0);
   signal flagMac2UF       : std_logic;
   signal flagMac2OF       : std_logic;
   signal flagIR2          : std_logic;
   
   signal MAC3req          : tMAC123req;
   signal MAC3fixed        : std_logic;
   signal mac3_result      : signed(31 downto 0);
   signal mac3_writeback   : std_logic;
   signal ir3_result       : signed(15 downto 0);
   signal ir3_writeback    : std_logic;
   signal mac3Last         : signed(44 downto 0);
   signal mac3Shifted      : signed(31 downto 0);
   signal flagMac3UF       : std_logic;
   signal flagMac3OF       : std_logic;
   signal flagIR3          : std_logic;
   
   -- divide
   signal div_trigger      : std_logic;
   signal div_lhs          : unsigned(15 downto 0);
   signal div_rhs          : unsigned(15 downto 0);
   signal div_result       : unsigned(16 downto 0);
   signal div_Error        : std_logic;
  
   -- debug
   signal debugCnt         : unsigned(31 downto 0);
   
   -- savestates
   signal SSreadAddr       : unsigned(5 downto 0);
   signal SSrden           : std_logic;
   signal SS_readData      : std_logic_vector(31 downto 0);
  
   signal boot_tap_gte_busy : std_logic;

   function fixed_gpl(data : signed(31 downto 0); shifted : std_logic) return signed is
   begin
      if shifted='1' then return shift_left(resize(data,45),12);
      else return resize(data,45); end if;
   end function;

   function gate_signed(sel : std_logic; data : signed) return signed is
   begin
      return data and (data'range => sel);
   end function;

    -- Timing repair: keep the asynchronous shadow-MLAB read on a direct
    -- output bypass instead of folding it into the large GTE register case mux.
    function is_shadow_read_addr(addr : unsigned(5 downto 0)) return boolean is
    begin
       case to_integer(addr) is
          when 0 | 1 | 2 | 3 | 4 | 5 | 6 | 23 | 30 |
               32 | 33 | 34 | 35 | 36 | 37 | 38 | 39 |
               40 | 41 | 42 | 43 | 44 | 45 | 46 | 47 |
               48 | 49 | 50 | 51 | 52 | 53 | 54 | 55 |
               56 | 57 | 58 | 59 | 60 | 61 | 62 => return true;
          when others => return false;
       end case;
    end function;

begin 

   -- P080 timing: same read values, grouped so MLAB outputs do not enter the wide register case.
   shadowSel <= (others=>'1') when is_shadow_read_addr(gte_readAddr) and shadowValid(to_integer(gte_readAddr))='1' else (others=>'0');
   process(all)
   begin
      otherRead <= (others=>'0');
                   case (to_integer(gte_readAddr)) is
                   when 07 => otherRead <= x"0000" & REG_OTZ;
                  when 08 => otherRead <= unsigned(resize(REG_IR0, 32));
                  when 09 => otherRead <= unsigned(resize(REG_IR1, 32));
                  when 10 => otherRead <= unsigned(resize(REG_IR2, 32));
                  when 11 => otherRead <= unsigned(resize(REG_IR3, 32));
                  when 24 => otherRead <= unsigned(REG_MAC0);
                  when 25 => otherRead <= unsigned(REG_MAC1);
                  when 26 => otherRead <= unsigned(REG_MAC2);
                  when 27 => otherRead <= unsigned(REG_MAC3);
                  when 28 | 29 => 
                     otherRead(31 downto 15) <= (others => '0');
                     if (REG_IR1 < 0) then otherRead( 4 downto  0) <= "00000"; elsif (REG_IR1(15 downto 7) > 31) then otherRead( 4 downto  0) <= "11111"; else otherRead( 4 downto  0) <= unsigned(REG_IR1(11 downto 7)); end if;
                     if (REG_IR2 < 0) then otherRead( 9 downto  5) <= "00000"; elsif (REG_IR2(15 downto 7) > 31) then otherRead( 9 downto  5) <= "11111"; else otherRead( 9 downto  5) <= unsigned(REG_IR2(11 downto 7)); end if;
                     if (REG_IR3 < 0) then otherRead(14 downto 10) <= "00000"; elsif (REG_IR3(15 downto 7) > 31) then otherRead(14 downto 10) <= "11111"; else otherRead(14 downto 10) <= unsigned(REG_IR3(11 downto 7)); end if;
                  when 31 => otherRead <= unsigned(REG_LZCR);
                  when 63 => otherRead <= REG_FLAG;
                  when others => null;
               end case;
   end process;
   gte_busy <= boot_tap_gte_busy;
   boot_debug(7 downto 0) <= std_logic_vector(to_unsigned(tstate'pos(state),8));
   boot_debug(8) <= boot_tap_gte_busy;
   boot_debug(9) <= gte_cmdEna;
   boot_debug(10) <= gte_readEna;
   boot_debug(11) <= gte_writeEna_in;
   boot_debug(12) <= ce;
   boot_debug(13) <= reset;
   boot_debug(14) <= SS_reset;
   boot_debug(31 downto 15) <= (others => '0');
   boot_debug(63 downto 32) <= std_logic_vector(gte_cmdData);


   microWord <= wideMicroWord(14 downto 0);
   bankWord <= wideMicroWord(39 downto 15);
   packedCtrlWord <= wideCtrlWord(52 downto 0);
   snapshotRead <= wideCtrlWord(53);
   batchRead <= wideCtrlWord(54);

   gte_writeAddr <= SS_Adr                 when (loading_savestate = '1') else gte_writeAddr_in;
   gte_writeData <= unsigned(SS_DataWrite) when (loading_savestate = '1') else gte_writeData_in;
   gte_writeEna  <= SS_wren                when (loading_savestate = '1') else gte_writeEna_in; 
   
   -- Static CPU-controlled fields only: all packed words reproduce native readback.
   process (all)
   begin
      shadowWriteData <= gte_writeData;
      shadowWriteEnable <= '0';
      if (reset = '0' or loading_savestate = '1') and
         (ce = '1' or loading_savestate = '1') and
         gte_writeEna = '1' and clk2xIndex = '1' then
         case to_integer(gte_writeAddr) is
            when 01 | 03 | 05 | 36 | 44 | 52 | 58 | 59 | 61 | 62 =>
               shadowWriteData <= unsigned(resize(signed(gte_writeData(15 downto 0)),32));
               shadowWriteEnable <= '1';
            when 00 | 02 | 04 | 06 | 23 | 30 | 32 | 33 | 34 | 35 | 37 | 38 | 39 |
                 40 | 41 | 42 | 43 | 45 | 46 | 47 | 48 | 49 | 50 | 51 | 53 | 54 | 55 | 56 | 57 | 60 =>
               shadowWriteEnable <= '1';
            when others => null;
         end case;
      end if;
   end process;

   -- Explicit native Cyclone V MLAB, using the falling write edge.
   -- Pending write is sampled on the original rising edge. The CPU read
   -- register samples OLD memory on that rising edge (same-address allowed);
   -- the change commits at the following falling edge and is visible on the
   -- next rising edge. No read-during-write ambiguity or CPU wait cycle.
   shadow_ram : block
      signal pendingWrite : std_logic := '0';
      signal pendingAddr : std_logic_vector(5 downto 0);
      signal pendingData : std_logic_vector(31 downto 0);
      signal shadowQ : std_logic_vector(31 downto 0);
      signal writeClock : std_logic;
   begin
      writeClock <= not clk2x;
      shadowRead <= unsigned(shadowQ);
      mem_shadow : entity work.RamMLAB
      generic map (width=>32, widthad=>6)
      port map (
         inclock=>writeClock, wren=>pendingWrite,
         data=>pendingData, wraddress=>pendingAddr,
         rdaddress=>std_logic_vector(gte_readAddr), q=>shadowQ
      );
      process (clk2x)
      begin
         if rising_edge(clk2x) then
            pendingWrite <= shadowWriteEnable;
            if shadowWriteEnable='1' then
               pendingAddr <= std_logic_vector(gte_writeAddr);
               pendingData <= std_logic_vector(shadowWriteData);
            end if;
            if reset='1' and loading_savestate='0' then
               shadowValid <= (others=>'0');
            elsif shadowWriteEnable='1' then
               shadowValid(to_integer(gte_writeAddr)) <= '1';
            end if;
         end if;
      end process;
   end block;


   -- PR2 compute register banks. Each bank addresses one component from one of
   -- 3 matrices/vectors/translation groups. CPU writes packed pairs to distinct
   -- component banks, and MVMVA captures all 9 coefficients, preserving original
   -- register-write and snapshot semantics even if CPU writes while busy.
   -- Same falling-edge write protocol as static CPU shadow.
   compute_banks : block
      type tVGroup is array(natural range <>) of std_logic_vector(3 downto 0);
      signal matValid : tVGroup(0 to 8) := (others=>(others=>'0'));
      -- synthesis translate_off
      signal vecValid : tVGroup(0 to 2) := (others=>(others=>'0'));
      -- synthesis translate_on
      signal trValid : tVGroup(0 to 2) := (others=>(others=>'0'));
      signal matWE : std_logic_vector(8 downto 0) := (others=>'0');
      -- Packed CPU matrix words replicated for the three independent MAC
      -- lane read ports. Existing coefficient banks remain for parallel
      -- MVMVA snapshot. Each write updates the exact same packed word.
      signal matWordWE : std_logic := '0';
      signal matWordValid : std_logic_vector(31 downto 0) := (others=>'0');
      signal pendingMatWordAddr : std_logic_vector(4 downto 0);
      type tIndices is array(0 to 2) of integer range 0 to 8;
      signal selectedIndex : tIndices;
      signal matrixLaneActive : std_logic;
      -- synthesis translate_off
      signal refLaneActive : std_logic;
      -- synthesis translate_on
      signal trWE : std_logic_vector(2 downto 0) := (others=>'0');
      -- synthesis translate_off
      signal vecWE : std_logic_vector(2 downto 0) := (others=>'0');
      -- synthesis translate_on
      signal pendingData : std_logic_vector(31 downto 0);
      signal pendingMatAddr,pendingTrAddr : std_logic_vector(1 downto 0);
      -- synthesis translate_off
      signal pendingVecAddr : std_logic_vector(1 downto 0);
      -- synthesis translate_on
      signal matRead,vecRead,trRead : std_logic_vector(1 downto 0);
      -- synthesis translate_off
      signal refMatRead,refVecRead,refTrRead : std_logic_vector(1 downto 0);
      -- synthesis translate_on
      signal writeClock : std_logic;
   begin
      writeClock <= not clk2x;
      process(all)
      begin
         matRead<=bankWord(1 downto 0);
         vecRead<=bankWord(3 downto 2);
         trRead<=bankWord(5 downto 4);
         if snapshotRead='1' then
            matRead<="00"; vecRead<="00"; trRead<="00";
            if cmdMM/="11" then matRead<=std_logic_vector(cmdMM); end if;
            if cmdMV/="11" then vecRead<=std_logic_vector(cmdMV); end if;
            if cmdTV/="11" then trRead<=std_logic_vector(cmdTV); end if;
         elsif batchRead='1' then
            vecRead<=std_logic_vector(to_unsigned(batchCount,2));
         end if;
      end process;
      -- synthesis translate_off
      process(all)
         variable code : integer range 0 to 63;
      begin
         code := to_integer(unsigned(microWord(10 downto 5)));
         refMatRead <= "00"; refVecRead <= "00"; refTrRead <= "00";
         if state=CALC_MVMVA and calcStep=0 then
            if cmdMM/="11" then refMatRead<=std_logic_vector(cmdMM); end if;
            if cmdMV/="11" then refVecRead<=std_logic_vector(cmdMV); end if;
            if cmdTV/="11" then refTrRead<=std_logic_vector(cmdTV); end if;
         else
            if code>=22 and code<=24 then refMatRead<="01";
            elsif code>=26 and code<=28 then refMatRead<="10"; end if;
            if code>=4 and code<=6 then refVecRead<="01";
            elsif code>=7 and code<=9 then refVecRead<="10"; end if;
            if code=13 then refTrRead<="10";
            elsif code=25 then refTrRead<="01"; end if;
            if calcStep=0 and (state=CALC_NCDS or state=CALC_NCDT or
               state=CALC_NCCS or state=CALC_NCCT or state=CALC_NCS or state=CALC_NCT) then
               refVecRead<=std_logic_vector(to_unsigned(batchCount,2));
            end if;
         end if;
      end process;
      process(clk2x)
      begin
         if rising_edge(clk2x) and fifoInitialized='1' then
            assert matRead=refMatRead and vecRead=refVecRead and trRead=refTrRead
              report "GTE registered bank read descriptor mismatch" severity failure;
         end if;
      end process;
      -- synthesis translate_on
      process(clk2x)
         variable a,groupID,componentID : integer range 0 to 63;
      begin
         if rising_edge(clk2x) then
            matWE <= (others=>'0'); trWE <= (others=>'0');
            -- synthesis translate_off
            vecWE <= (others=>'0');
            -- synthesis translate_on
            matWordWE<='0';
            if reset='1' and loading_savestate='0' then
               matValid<=(others=>(others=>'0'));
               matWordValid<=(others=>'0');
               -- synthesis translate_off
               vecValid<=(others=>(others=>'0'));
               -- synthesis translate_on
               trValid<=(others=>(others=>'0'));
            elsif shadowWriteEnable='1' then
               a:=to_integer(gte_writeAddr);
               pendingData<=std_logic_vector(gte_writeData);
               if a<6 then
                  null; -- architectural registers implement production writes
                  -- synthesis translate_off
                  groupID:=a/2;
                  pendingVecAddr<=std_logic_vector(to_unsigned(groupID,2));
                  if a mod 2=0 then
                     vecWE(0)<='1';vecWE(1)<='1';
                     vecValid(0)(groupID)<='1';vecValid(1)(groupID)<='1';
                  else vecWE(2)<='1';vecValid(2)(groupID)<='1'; end if;
                  -- synthesis translate_on
               elsif a>=32 and a<=55 then
                  groupID:=(a-32)/8;
                  componentID:=a mod 8;
                  if componentID<5 then
                     pendingMatWordAddr<=std_logic_vector(to_unsigned(groupID*8+componentID,5));
                     matWordValid(groupID*8+componentID)<='1'; matWordWE<='1';
                     pendingMatAddr<=std_logic_vector(to_unsigned(groupID,2));
                     componentID:=componentID*2;
                     matWE(componentID)<='1';matValid(componentID)(groupID)<='1';
                     if componentID<8 then
                        matWE(componentID+1)<='1';matValid(componentID+1)(groupID)<='1';
                     end if;
                  else
                     componentID:=componentID-5;
                     pendingTrAddr<=std_logic_vector(to_unsigned(groupID,2));
                     trWE(componentID)<='1';trValid(componentID)(groupID)<='1';
                  end if;
               end if;
            end if;
         end if;
      end process;
      matrixLaneActive<=bankWord(6);
      -- synthesis translate_off
      process(all)
         variable code : integer range 0 to 63;
      begin
         code:=to_integer(unsigned(microWord(10 downto 5)));
         refLaneActive<='1'; selectedIndex<=(0,3,6);
         case code is
            when 1 | 4 | 7 | 22 | 26 => selectedIndex<=(0,3,6);
            when 2 | 5 | 8 | 23 | 27 => selectedIndex<=(1,4,7);
            when 3 | 6 | 9 | 24 | 28 => selectedIndex<=(2,5,8);
            when 10 => selectedIndex<=(4,8,0);
            when 11 => selectedIndex<=(8,0,4);
            when others => refLaneActive<='0';
         end case;
      end process;
      -- synthesis translate_on
      matrixLanePorts : for k in 0 to 2 generate
         signal q : std_logic_vector(31 downto 0);
         signal addr : std_logic_vector(4 downto 0);
         signal loEnable,hiEnable : std_logic;
      begin
         addr<=matRead & bankWord(10+4*k downto 8+4*k);
         ram: entity work.RamMLAB generic map(width=>32,widthad=>5)
            port map(inclock=>writeClock,wren=>matWordWE,data=>pendingData,
               wraddress=>pendingMatWordAddr,rdaddress=>addr,q=>q);
         -- Half-select and valid qualification run in parallel, prior to data
         -- returning from the asynchronously addressed native RAM.
         loEnable<=matrixLaneActive and matWordValid(to_integer(unsigned(addr))) and not bankWord(7+4*k);
         hiEnable<=matrixLaneActive and matWordValid(to_integer(unsigned(addr))) and bankWord(7+4*k);
         matrixLane(k).data<=gate_signed(loEnable,signed(q(15 downto 0))) or
                              gate_signed(hiEnable,signed(q(31 downto 16)));
         -- synthesis translate_off
         process(clk2x)
         begin
            if rising_edge(clk2x) and fifoInitialized='1' then
               assert matrixLaneActive=refLaneActive
                  and to_integer(unsigned(bankWord(10+4*k downto 7+4*k)))=selectedIndex(k)
                  report "GTE registered matrix lane descriptor mismatch" severity failure;
               if matrixLaneActive='1' then
                  assert matrixLane(k).data=matrixBank(selectedIndex(k)).data report "GTE matrix lane replica" severity failure;
               end if;
            end if;
         end process;
         -- synthesis translate_on
      end generate;
      matBanks : for k in 0 to 8 generate
         signal q,w : std_logic_vector(15 downto 0);
      begin
         w<=pendingData(15 downto 0) when k mod 2=0 else pendingData(31 downto 16);
         ram : entity work.RamMLAB generic map(width=>16,widthad=>2)
            port map(inclock=>writeClock,wren=>matWE(k),data=>w,
               wraddress=>pendingMatAddr,rdaddress=>matRead,q=>q);
         matrixBank(k).data<=signed(q) when matValid(k)(to_integer(unsigned(matRead)))='1' else (others=>'0');
      end generate;
      -- Trial: architectural V0/V1/V2 registers already commit on rising clk2x
      -- (same pre-edge/next-edge values as the original pending falling write).
      -- No extra operand cycle: only the tiny compute-vector read port changes.
      process(all)
      begin
         case vecRead is
            when "00" => vectorBank(0).data<=REG_V0X;
                         vectorBank(1).data<=REG_V0Y;
                         vectorBank(2).data<=REG_V0Z;
            when "01" => vectorBank(0).data<=REG_V1X;
                         vectorBank(1).data<=REG_V1Y;
                         vectorBank(2).data<=REG_V1Z;
            when "10" => vectorBank(0).data<=REG_V2X;
                         vectorBank(1).data<=REG_V2Y;
                         vectorBank(2).data<=REG_V2Z;
            when others => vectorBank(0).data<=(others=>'0');
                           vectorBank(1).data<=(others=>'0');
                           vectorBank(2).data<=(others=>'0');
         end case;
      end process;
      -- synthesis translate_off
      -- Keep the actual old vendor storage only in simulation as an independent
      -- selected-port oracle. Compare BEFORE each rising sample (not after a
      -- rising write, where the new and old storage can differ for half a cycle).
      vecBanks_ref : for k in 0 to 2 generate
         signal q,w : std_logic_vector(15 downto 0);
         signal refData : signed(15 downto 0);
      begin
         w<=pendingData(31 downto 16) when k=1 else pendingData(15 downto 0);
         ram : entity work.RamMLAB generic map(width=>16,widthad=>2)
            port map(inclock=>writeClock,wren=>vecWE(k),data=>w,
               wraddress=>pendingVecAddr,rdaddress=>vecRead,q=>q);
         refData<=signed(q) when vecValid(k)(to_integer(unsigned(vecRead)))='1' else (others=>'0');
         process(clk2x)
         begin
            if rising_edge(clk2x) and fifoInitialized='1' then
               assert not is_x(std_logic_vector(refData)) and vectorBank(k).data=refData
                  report "GTE trial vector selected-port rising-edge mismatch lane=" & integer'image(k)
                  & " group=" & to_hstring(vecRead) severity failure;
            end if;
         end process;
      end generate;
      -- synthesis translate_on
      trBanks : for k in 0 to 2 generate
         signal q : std_logic_vector(31 downto 0);
      begin
         ram : entity work.RamMLAB generic map(width=>32,widthad=>2)
            port map(inclock=>writeClock,wren=>trWE(k),data=>pendingData,
               wraddress=>pendingTrAddr,rdaddress=>trRead,q=>q);
         translateBank(k).data<=signed(q) when trValid(k)(to_integer(unsigned(trRead)))='1' else (others=>'0');
      end generate;
   end block;

   circular_data : block
      signal fifoClock : std_logic;
      signal rgbAddrCPU,xyAddrCPU,zAddrCPU,xyAddrX,xyAddrY,zAddrCalc : unsigned(1 downto 0);
      signal rgbQCPU,xyQCPU : std_logic_vector(31 downto 0);
      signal rgbQOld : std_logic_vector(23 downto 0);
      signal xyQX,xyQY,zQCPU,zQCalc : std_logic_vector(15 downto 0);
      signal offCpu3,offX,offY,offZ : unsigned(1 downto 0);
      signal ringSelRGB,ringSelXY,ringSelZ : std_logic;
      -- synthesis translate_off
      signal refX,refY,refZ : unsigned(1 downto 0);
      -- synthesis translate_on
   begin
      fifoClock <= not clk2x;
      offCpu3 <= "10" when gte_readAddr(1 downto 0)="11" else gte_readAddr(1 downto 0);
      rgbAddrCPU <= ring3(rgbHead,offCpu3);
      xyAddrCPU <= ring3(xyHead,offCpu3);
      zAddrCPU <= zHead + gte_readAddr(1 downto 0);
      offX <= unsigned(bankWord(20 downto 19));
      offY <= unsigned(bankWord(22 downto 21));
      offZ <= unsigned(bankWord(24 downto 23));
      -- synthesis translate_off
      process(all)
         variable code : integer range 0 to 31;
      begin
         code:=to_integer(unsigned(microWord(4 downto 0)));
         refX<="00"; refY<="00"; refZ<="00";
         case code is
            when 8 | 11 => refX<="00";
            when 9 | 12 => refX<="01";
            when 10 | 13 => refX<="10";
            when others => null;
         end case;
         case code is
            when 8 | 13 => refY<="01";
            when 9 | 11 => refY<="10";
            when others => null;
         end case;
         case code is
            when 14 | 18 => refZ<="01";
            when 15 | 19 => refZ<="10";
            when 16 | 20 => refZ<="11";
            when others => null;
         end case;
      end process;
      process(clk2x)
      begin
         if rising_edge(clk2x) and fifoInitialized='1' then
            assert offX=refX and offY=refY and offZ=refZ
               report "GTE registered FIFO offset mismatch" severity failure;
         end if;
      end process;
      -- synthesis translate_on
      xyAddrX <= ring3(xyHead,offX);
      xyAddrY <= ring3(xyHead,offY);
      zAddrCalc <= zHead + offZ;

      ramRGBcpu: entity work.RamMLAB generic map(width=>32,widthad=>2)
        port map(inclock=>fifoClock,wren=>rgbPendingWE,data=>rgbPendingData,
          wraddress=>std_logic_vector(rgbPendingAddr),rdaddress=>std_logic_vector(rgbAddrCPU),q=>rgbQCPU);
      ramRGBold: entity work.RamMLAB generic map(width=>24,widthad=>2)
        port map(inclock=>fifoClock,wren=>rgbPendingWE,data=>rgbPendingData(23 downto 0),
          wraddress=>std_logic_vector(rgbPendingAddr),rdaddress=>std_logic_vector(rgbHead),q=>rgbQOld);
      ramXYcpu: entity work.RamMLAB generic map(width=>32,widthad=>2)
        port map(inclock=>fifoClock,wren=>xyPendingWE,data=>xyPendingData,
          wraddress=>std_logic_vector(xyPendingAddr),rdaddress=>std_logic_vector(xyAddrCPU),q=>xyQCPU);
      ramXcalc: entity work.RamMLAB generic map(width=>16,widthad=>2)
        port map(inclock=>fifoClock,wren=>xyPendingWE,data=>xyPendingData(15 downto 0),
          wraddress=>std_logic_vector(xyPendingAddr),rdaddress=>std_logic_vector(xyAddrX),q=>xyQX);
      ramYcalc: entity work.RamMLAB generic map(width=>16,widthad=>2)
        port map(inclock=>fifoClock,wren=>xyPendingWE,data=>xyPendingData(31 downto 16),
          wraddress=>std_logic_vector(xyPendingAddr),rdaddress=>std_logic_vector(xyAddrY),q=>xyQY);
      ramZcpu: entity work.RamMLAB generic map(width=>16,widthad=>2)
        port map(inclock=>fifoClock,wren=>zPendingWE,data=>zPendingData,
          wraddress=>std_logic_vector(zPendingAddr),rdaddress=>std_logic_vector(zAddrCPU),q=>zQCPU);
      ramZcalc: entity work.RamMLAB generic map(width=>16,widthad=>2)
        port map(inclock=>fifoClock,wren=>zPendingWE,data=>zPendingData,
          wraddress=>std_logic_vector(zPendingAddr),rdaddress=>std_logic_vector(zAddrCalc),q=>zQCalc);

      rgbCPU<=unsigned(rgbQCPU) when rgbValid(to_integer(rgbAddrCPU))='1' else (others=>'0');
      rgbOldest<=unsigned(rgbQOld) when rgbValid(to_integer(rgbHead))='1' else (others=>'0');
      xyCPU<=unsigned(xyQCPU) when xyValid(to_integer(xyAddrCPU))='1' else (others=>'0');
      xCompute<=signed(xyQX) when xyValid(to_integer(xyAddrX))='1' else (others=>'0');
      yCompute<=signed(xyQY) when xyValid(to_integer(xyAddrY))='1' else (others=>'0');
      zCPU<=unsigned(zQCPU) when zValid(to_integer(zAddrCPU))='1' else (others=>'0');
      ringSelRGB <= '1' when gte_readAddr(5 downto 2)="0101" and gte_readAddr(1 downto 0)/="11" and rgbValid(to_integer(rgbAddrCPU))='1' else '0'; -- 20..22
      ringSelXY  <= '1' when gte_readAddr(5 downto 2)="0011" and xyValid(to_integer(xyAddrCPU))='1' else '0'; -- 12..15
      ringSelZ   <= '1' when gte_readAddr(5 downto 2)="0100" and zValid(to_integer(zAddrCPU))='1' else '0';   -- 16..19
      gRing : for i in 0 to 31 generate
         gLow : if i<16 generate
            ringRead(i) <= (rgbQCPU(i) and ringSelRGB) or (xyQCPU(i) and ringSelXY) or (zQCPU(i) and ringSelZ);
         end generate;
         gHigh : if i>=16 generate
            ringRead(i) <= (rgbQCPU(i) and ringSelRGB) or (xyQCPU(i) and ringSelXY);
         end generate;
      end generate;
      zCompute<=unsigned(zQCalc) when zValid(to_integer(zAddrCalc))='1' else (others=>'0');

      -- Retain original FIFO registers only as reset/savestate reference and
      -- debug. Every asynchronously selected compute and CPU port is checked
      -- against its native original register before the consuming edge.
      -- synthesis translate_off
      process(clk2x)
      begin
         if rising_edge(clk2x) and fifoInitialized='1' then
            assert rgbOldest=REG_RGB0(23 downto 0) report "RGB ring oldest" severity failure;
            case to_integer(gte_readAddr) is
               when 12 => assert xyCPU=unsigned(REG_SY0 & REG_SX0) severity failure;
               when 13 => assert xyCPU=unsigned(REG_SY1 & REG_SX1) severity failure;
               when 14 | 15 => assert xyCPU=unsigned(REG_SY2 & REG_SX2) severity failure;
               when 16 => assert zCPU=REG_SZ0 severity failure;
               when 17 => assert zCPU=REG_SZ1 severity failure;
               when 18 => assert zCPU=REG_SZ2 severity failure;
               when 19 => assert zCPU=REG_SZ3 severity failure;
               when 20 => assert rgbCPU=REG_RGB0 severity failure;
               when 21 => assert rgbCPU=REG_RGB1 severity failure;
               when 22 => assert rgbCPU=REG_RGB2 severity failure;
               when others => null;
            end case;
            case to_integer(offX) is
               when 0 => assert xCompute=REG_SX0 severity failure;
               when 1 => assert xCompute=REG_SX1 severity failure;
               when others => assert xCompute=REG_SX2 severity failure;
            end case;
            case to_integer(offY) is
               when 0 => assert yCompute=REG_SY0 severity failure;
               when 1 => assert yCompute=REG_SY1 severity failure;
               when others => assert yCompute=REG_SY2 severity failure;
            end case;
            case to_integer(offZ) is
               when 0 => assert zCompute=REG_SZ0 severity failure;
               when 1 => assert zCompute=REG_SZ1 severity failure;
               when 2 => assert zCompute=REG_SZ2 severity failure;
               when others => assert zCompute=REG_SZ3 severity failure;
            end case;
         end if;
      end process;
      -- synthesis translate_on
   end block;

   process (clk2x)
      variable nextState : tstate;
      variable romIndex : std_logic_vector(13 downto 0);
      variable romAddr : unsigned(7 downto 0);
      variable nextStep : integer range 0 to 63;
      variable legacyNextState : tstate;
      variable legacyNextStep : integer range 0 to 63;
      variable oldBatchIncrement : std_logic;
      variable selA : integer range 0 to 31;
      variable selB : integer range 0 to 63;
      variable romSel0 : std_logic_vector(19 downto 0);
      variable romSel1 : std_logic_vector(34 downto 0);
      variable old_pushRGBfromMAC : std_logic;
      variable old_setOTZ : std_logic;
      variable old_pushSZandDivide : std_logic;
      variable old_pushSXY : std_logic;
      variable macSel0 : std_logic_vector(19 downto 0);
      variable macSel1 : std_logic_vector(34 downto 0);
      variable macSel2 : std_logic_vector(34 downto 0);
      variable macSel3 : std_logic_vector(34 downto 0);
      variable commonMul2 : signed(31 downto 0);
      variable packedCtrl : std_logic_vector(52 downto 0);
      variable leadCountData : unsigned(31 downto 0);
      variable leadGroup : unsigned(7 downto 0);
      variable leadBase : unsigned(1 downto 0);
      variable leadOffset : unsigned(2 downto 0);
      variable colorNewR     : unsigned(7 downto 0);
      variable colorNewG     : unsigned(7 downto 0);
      variable colorNewB     : unsigned(7 downto 0);
   begin
      if rising_edge(clk2x) then
         nextState := state;
         nextStep := calcStep;
         rgbPendingWE<='0'; xyPendingWE<='0'; zPendingWE<='0';
      
         -- Production PR2 always straps WIDESCREEN=00 and TURBO_COMP=0.
         -- Retain exact original registered unscaled aspect operand.
         IR1aspect <= resize(REG_IR1,17);
         -- synthesis translate_off
         assert WIDESCREEN="00" and TURBO='0'
            report "PR2 production GTE strap invariant" severity failure;
         -- synthesis translate_on
      

      
         if (reset = '1' and loading_savestate = '0') then

         
            nextState := IDLE;
         
            boot_tap_gte_busy <= '0';
            
            debugCnt <= (others => '0');

            REG_V0X  <= (others => '0');
            REG_V0Y  <= (others => '0');
            REG_V0Z  <= (others => '0');
            REG_V1X  <= (others => '0');
            REG_V1Y  <= (others => '0');
            REG_V1Z  <= (others => '0');
            REG_V2X  <= (others => '0');
            REG_V2Y  <= (others => '0');
            REG_V2Z  <= (others => '0');
            REG_RGBC <= (others => '0');
            REG_OTZ  <= (others => '0');
            REG_IR0  <= (others => '0');
            REG_IR1  <= (others => '0');
            REG_IR2  <= (others => '0');
            REG_IR3  <= (others => '0');
            REG_SX0  <= (others => '0');
            REG_SY0  <= (others => '0');
            REG_SX1  <= (others => '0');
            REG_SY1  <= (others => '0');
            REG_SX2  <= (others => '0');
            REG_SY2  <= (others => '0');
            REG_SZ0  <= (others => '0');
            REG_SZ1  <= (others => '0');
            REG_SZ2  <= (others => '0');
            REG_SZ3  <= (others => '0');
            REG_RGB0 <= (others => '0');
            REG_RGB1 <= (others => '0');
            REG_RGB2 <= (others => '0');
            rgbHead<=(others=>'0'); xyHead<=(others=>'0'); zHead<=(others=>'0');
            rgbValid<=(others=>'0'); xyValid<=(others=>'0'); zValid<=(others=>'0');
            fifoInitialized<='1';
            REG_RES1 <= (others => '0');
            REG_MAC0 <= (others => '0');
            REG_MAC1 <= (others => '0');
            REG_MAC2 <= (others => '0');
            REG_MAC3 <= (others => '0');
            REG_IRGB <= (others => '0');
            REG_ORGB <= (others => '0');
            REG_LZCS <= (others => '0');
            REG_LZCR <= (others => '0');
            
            REG_RT11 <= (others => '0');
            REG_RT12 <= (others => '0');
            REG_RT13 <= (others => '0');
            REG_RT21 <= (others => '0');
            REG_RT22 <= (others => '0');
            REG_RT23 <= (others => '0');
            REG_RT31 <= (others => '0');
            REG_RT32 <= (others => '0');
            REG_RT33 <= (others => '0');
            REG_TR0  <= (others => '0');
            REG_TR1  <= (others => '0');
            REG_TR2  <= (others => '0');
            REG_LL11 <= (others => '0');
            REG_LL12 <= (others => '0');
            REG_LL13 <= (others => '0');
            REG_LL21 <= (others => '0');
            REG_LL22 <= (others => '0');
            REG_LL23 <= (others => '0');
            REG_LL31 <= (others => '0');
            REG_LL32 <= (others => '0');
            REG_LL33 <= (others => '0');
            REG_BK0  <= (others => '0');
            REG_BK1  <= (others => '0');
            REG_BK2  <= (others => '0');
            REG_LC11 <= (others => '0');
            REG_LC12 <= (others => '0');
            REG_LC13 <= (others => '0');
            REG_LC21 <= (others => '0');
            REG_LC22 <= (others => '0');
            REG_LC23 <= (others => '0');
            REG_LC31 <= (others => '0');
            REG_LC32 <= (others => '0');
            REG_LC33 <= (others => '0');
            REG_FC0  <= (others => '0');
            REG_FC1  <= (others => '0');
            REG_FC2  <= (others => '0');
            REG_OFX  <= (others => '0');
            REG_OFY  <= (others => '0');
            REG_H    <= (others => '0');
            REG_DQA  <= (others => '0');
            REG_DQB  <= (others => '0');
            REG_ZSF3 <= (others => '0');
            REG_ZSF4 <= (others => '0');
            REG_FLAG <= (others => '0');
            
         elsif (ce = '1' or loading_savestate = '1') then
         
            oldBatchIncrement := '0';
            macSel0 := (others=>'0');
            macSel1 := (others=>'0');
            macSel2 := (others=>'0');
            macSel3 := (others=>'0');
            
            div_trigger     <= '0';
            old_pushRGBfromMAC := '0';
            old_setOTZ := '0';
            old_pushSZandDivide := '0';
            old_pushSXY := '0';
            
            if (gte_readEna = '1') then
                -- P080: exactly one source is selected; the MLAB outputs pass one keep-LUT and this OR.
                gte_readData <= (shadowRead and shadowSel) or ringRead or otherRead;
            end if;
         
            if (gte_writeEna = '1' and clk2xIndex = '1') then

            
               case (to_integer(gte_writeAddr)) is
                  when 00 => REG_V0X <= signed(gte_writeData(15 downto 0)); REG_V0Y <= signed(gte_writeData(31 downto 16));
                  when 01 => REG_V0Z <= signed(gte_writeData(15 downto 0));
                  when 02 => REG_V1X <= signed(gte_writeData(15 downto 0)); REG_V1Y <= signed(gte_writeData(31 downto 16));
                  when 03 => REG_V1Z <= signed(gte_writeData(15 downto 0));
                  when 04 => REG_V2X <= signed(gte_writeData(15 downto 0)); REG_V2Y <= signed(gte_writeData(31 downto 16));
                  when 05 => REG_V2Z <= signed(gte_writeData(15 downto 0));
                  when 06 => REG_RGBC <= gte_writeData;
                  when 07 => REG_OTZ  <= gte_writeData(15 downto 0);
                  when 08 => REG_IR0  <= signed(gte_writeData(15 downto 0));
                  when 09 => REG_IR1  <= signed(gte_writeData(15 downto 0));
                  when 10 => REG_IR2  <= signed(gte_writeData(15 downto 0));
                  when 11 => REG_IR3  <= signed(gte_writeData(15 downto 0));
                  when 12 => REG_SX0  <= signed(gte_writeData(15 downto 0)); REG_SY0 <= signed(gte_writeData(31 downto 16));
                     xyPendingAddr<=ring3(xyHead,to_unsigned(0,2)); xyPendingData<=std_logic_vector(gte_writeData);
                     xyPendingWE<='1'; xyValid(to_integer(ring3(xyHead,to_unsigned(0,2))))<='1';
                  when 13 => REG_SX1  <= signed(gte_writeData(15 downto 0)); REG_SY1 <= signed(gte_writeData(31 downto 16));
                     xyPendingAddr<=ring3(xyHead,to_unsigned(1,2)); xyPendingData<=std_logic_vector(gte_writeData);
                     xyPendingWE<='1'; xyValid(to_integer(ring3(xyHead,to_unsigned(1,2))))<='1';
                  when 14 => REG_SX2  <= signed(gte_writeData(15 downto 0)); REG_SY2 <= signed(gte_writeData(31 downto 16));
                     xyPendingAddr<=ring3(xyHead,to_unsigned(2,2)); xyPendingData<=std_logic_vector(gte_writeData);
                     xyPendingWE<='1'; xyValid(to_integer(ring3(xyHead,to_unsigned(2,2))))<='1';
                  when 15 => 
                     if (loading_savestate = '0') then
                        REG_SX2  <= signed(gte_writeData(15 downto 0)); REG_SY2 <= signed(gte_writeData(31 downto 16));
                        REG_SX1  <= REG_SX2; REG_SY1 <= REG_SY2;
                        REG_SX0  <= REG_SX1; REG_SY0 <= REG_SY1;
                        xyPendingAddr<=xyHead; xyPendingData<=std_logic_vector(gte_writeData);
                        xyPendingWE<='1'; xyValid(to_integer(xyHead))<='1';
                        xyHead<=ringNext3(xyHead);
                     end if;
                  when 16 => REG_SZ0  <= gte_writeData(15 downto 0);
                     zPendingAddr<=zHead+to_unsigned(0,2); zPendingData<=std_logic_vector(gte_writeData(15 downto 0));
                     zPendingWE<='1'; zValid(to_integer(zHead+to_unsigned(0,2)))<='1';
                  when 17 => REG_SZ1  <= gte_writeData(15 downto 0);
                     zPendingAddr<=zHead+to_unsigned(1,2); zPendingData<=std_logic_vector(gte_writeData(15 downto 0));
                     zPendingWE<='1'; zValid(to_integer(zHead+to_unsigned(1,2)))<='1';
                  when 18 => REG_SZ2  <= gte_writeData(15 downto 0);
                     zPendingAddr<=zHead+to_unsigned(2,2); zPendingData<=std_logic_vector(gte_writeData(15 downto 0));
                     zPendingWE<='1'; zValid(to_integer(zHead+to_unsigned(2,2)))<='1';
                  when 19 => REG_SZ3  <= gte_writeData(15 downto 0);
                     zPendingAddr<=zHead+to_unsigned(3,2); zPendingData<=std_logic_vector(gte_writeData(15 downto 0));
                     zPendingWE<='1'; zValid(to_integer(zHead+to_unsigned(3,2)))<='1';
                  when 20 => REG_RGB0 <= gte_writeData;
                     rgbPendingAddr<=ring3(rgbHead,to_unsigned(0,2)); rgbPendingData<=std_logic_vector(gte_writeData);
                     rgbPendingWE<='1'; rgbValid(to_integer(ring3(rgbHead,to_unsigned(0,2))))<='1';
                  when 21 => REG_RGB1 <= gte_writeData;
                     rgbPendingAddr<=ring3(rgbHead,to_unsigned(1,2)); rgbPendingData<=std_logic_vector(gte_writeData);
                     rgbPendingWE<='1'; rgbValid(to_integer(ring3(rgbHead,to_unsigned(1,2))))<='1';
                  when 22 => REG_RGB2 <= gte_writeData;
                     rgbPendingAddr<=ring3(rgbHead,to_unsigned(2,2)); rgbPendingData<=std_logic_vector(gte_writeData);
                     rgbPendingWE<='1'; rgbValid(to_integer(ring3(rgbHead,to_unsigned(2,2))))<='1';
                  when 23 => REG_RES1 <= gte_writeData;
                  when 24 => REG_MAC0 <= signed(gte_writeData);
                  when 25 => REG_MAC1 <= signed(gte_writeData);
                  when 26 => REG_MAC2 <= signed(gte_writeData);
                  when 27 => REG_MAC3 <= signed(gte_writeData);
                  when 28 => 
                     REG_IRGB <= gte_writeData(14 downto 0);
                     if (loading_savestate = '0') then
                        REG_IR1  <= signed("0000" & gte_writeData( 4 downto  0) & "0000000");
                        REG_IR2  <= signed("0000" & gte_writeData( 9 downto  5) & "0000000");
                        REG_IR3  <= signed("0000" & gte_writeData(14 downto 10) & "0000000");
                     end if;
                  when 29 => -- read only
                  when 30 =>
                     REG_LZCS <= signed(gte_writeData);
                     leadCountData := gte_writeData;
                     if (gte_writeData(31) = '1') then
                        leadCountData := not gte_writeData;
                     end if;
                     -- Choose an active byte, then priority-encode only that byte.
                     if leadCountData(31 downto 24) /= 0 then
                        leadGroup := leadCountData(31 downto 24); leadBase := "00";
                     elsif leadCountData(23 downto 16) /= 0 then
                        leadGroup := leadCountData(23 downto 16); leadBase := "01";
                     elsif leadCountData(15 downto 8) /= 0 then
                        leadGroup := leadCountData(15 downto 8); leadBase := "10";
                     else
                        leadGroup := leadCountData(7 downto 0); leadBase := "11";
                     end if;
                     leadOffset := (others=>'0');
                     for i in 0 to 7 loop
                        if leadGroup(i)='1' then leadOffset := to_unsigned(7-i,3); end if;
                     end loop;
                     if leadCountData=0 then REG_LZCR <= to_signed(32,32);
                     else REG_LZCR <= signed(resize(leadBase & leadOffset,32)); end if;
                     
                  when 31 => -- read only
                  when 32 => REG_RT11 <= signed(gte_writeData(15 downto 0)); REG_RT12 <= signed(gte_writeData(31 downto 16));
                  when 33 => REG_RT13 <= signed(gte_writeData(15 downto 0)); REG_RT21 <= signed(gte_writeData(31 downto 16));
                  when 34 => REG_RT22 <= signed(gte_writeData(15 downto 0)); REG_RT23 <= signed(gte_writeData(31 downto 16));
                  when 35 => REG_RT31 <= signed(gte_writeData(15 downto 0)); REG_RT32 <= signed(gte_writeData(31 downto 16));
                  when 36 => REG_RT33 <= signed(gte_writeData(15 downto 0));
                  when 37 => REG_TR0  <= gte_writeData;
                  when 38 => REG_TR1  <= gte_writeData;
                  when 39 => REG_TR2  <= gte_writeData;
                  when 40 => REG_LL11 <= signed(gte_writeData(15 downto 0)); REG_LL12 <= signed(gte_writeData(31 downto 16));
                  when 41 => REG_LL13 <= signed(gte_writeData(15 downto 0)); REG_LL21 <= signed(gte_writeData(31 downto 16));
                  when 42 => REG_LL22 <= signed(gte_writeData(15 downto 0)); REG_LL23 <= signed(gte_writeData(31 downto 16));
                  when 43 => REG_LL31 <= signed(gte_writeData(15 downto 0)); REG_LL32 <= signed(gte_writeData(31 downto 16));
                  when 44 => REG_LL33 <= signed(gte_writeData(15 downto 0));
                  when 45 => REG_BK0  <= gte_writeData;
                  when 46 => REG_BK1  <= gte_writeData;
                  when 47 => REG_BK2  <= gte_writeData;
                  when 48 => REG_LC11 <= signed(gte_writeData(15 downto 0)); REG_LC12 <= signed(gte_writeData(31 downto 16));
                  when 49 => REG_LC13 <= signed(gte_writeData(15 downto 0)); REG_LC21 <= signed(gte_writeData(31 downto 16));
                  when 50 => REG_LC22 <= signed(gte_writeData(15 downto 0)); REG_LC23 <= signed(gte_writeData(31 downto 16));
                  when 51 => REG_LC31 <= signed(gte_writeData(15 downto 0)); REG_LC32 <= signed(gte_writeData(31 downto 16));
                  when 52 => REG_LC33 <= signed(gte_writeData(15 downto 0));
                  when 53 => REG_FC0  <= gte_writeData;
                  when 54 => REG_FC1  <= gte_writeData;
                  when 55 => REG_FC2  <= gte_writeData;
                  when 56 => REG_OFX  <= gte_writeData;
                  when 57 => REG_OFY  <= gte_writeData;
                  when 58 => REG_H    <= signed(gte_writeData(15 downto 0));
                  when 59 => REG_DQA  <= signed(gte_writeData(15 downto 0));
                  when 60 => REG_DQB  <= gte_writeData;
                  when 61 => REG_ZSF3 <= signed(gte_writeData(15 downto 0));
                  when 62 => REG_ZSF4 <= signed(gte_writeData(15 downto 0));
                  when 63 => 
                     REG_FLAG(30 downto 12) <= gte_writeData(30 downto 12);
                     REG_FLAG(31) <= '0';
                     if ((gte_writeData(30 downto 12) and to_unsigned(16#7F87E#, 19)) > 0) then  -- bit 30..23 and 18..13
                        REG_FLAG(31) <= '1';
                     end if;
                  when others => null;
               end case;
            
            end if;
            
            -- calculation
            nextStep := calcStep + 1; 
            
            debug_firstGTE <= '0';
            
            case (state) is
            
               when IDLE =>
                  nextStep := 0;
                  batchCount <= 0;
                  if (gte_cmdEna = '1' and clk2xIndex = '1') then
                     boot_tap_gte_busy <= '1';
                     REG_FLAG <= (others => '0');
                     cmdShift <= gte_cmdData(19);
                     cmdsatIR <= gte_cmdData(10);
                     cmdMM    <= gte_cmdData(18 downto 17);
                     cmdMV    <= gte_cmdData(16 downto 15);
                     cmdTV    <= gte_cmdData(14 downto 13);
                     case (to_integer(gte_cmdData(5 downto 0))) is
                        when 16#01# => nextState := CALC_RTPS;
                        when 16#06# => nextState := CALC_NCLIP; 
                        when 16#0C# => nextState := CALC_OP; 
                        when 16#10# => nextState := CALC_DPCS; calcColor <= REG_RGBC(23 downto 0);
                        when 16#11# => nextState := CALC_INTPL;
                        when 16#12# => nextState := CALC_MVMVA;
                        when 16#13# => nextState := CALC_NCDS;
                        when 16#14# => nextState := CALC_CDP;
                        when 16#16# => nextState := CALC_NCDT;
                        when 16#1B# => nextState := CALC_NCCS;
                        when 16#1C# => nextState := CALC_CC;
                        when 16#1E# => nextState := CALC_NCS;
                        when 16#20# => nextState := CALC_NCT;
                        when 16#28# => nextState := CALC_SQR;
                        when 16#29# => nextState := CALC_DPCL;
                        when 16#2A# => nextState := CALC_DPCT; calcColor <= rgbOldest;
                        when 16#2D# => nextState := CALC_AVSZ3;
                        when 16#2E# => nextState := CALC_AVSZ4;
                        when 16#30# => nextState := CALC_RTPT;
                        when 16#3D# => nextState := CALC_GPF;
                        when 16#3E# => nextState := CALC_GPL;
                        when 16#3F# => nextState := CALC_NCCT;                        
                        when others => boot_tap_gte_busy <= '0';
                     end case;
                     
                     terminalStep <= terminalSteps(nextState);
                     repeatingStep <= repeatingSteps(nextState);
                     debugCnt <= debugCnt + 1;
                     if (debugCnt = 0) then
                        debug_firstGTE <= '1';
                     end if;
                     
                  elsif (clk2xIndex = '0') then
                     boot_tap_gte_busy <= '0';
                  end if;
                  
               when CALC_RTPS =>
                  case (calcStep) is
                     --                     mul1                        mul2                  add                           sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger
                     when 0 => macSel1 := (0=>'1', others=>'0'); 
                               macSel2 := (0=>'1', others=>'0'); 
                               macSel3 := (0=>'1', others=>'0');

                     when 1 => macSel1 := (1=>'1', others=>'0'); 
                               macSel2 := (1=>'1', others=>'0'); 
                               macSel3 := (1=>'1', others=>'0');
                                                                                                                            
                     when 2 => macSel1 := (2=>'1', others=>'0'); 
                               macSel2 := (2=>'1', others=>'0'); 
                               macSel3 := (2=>'1', others=>'0');

                     when 3 => old_pushSZandDivide := '1';

                              --             mul1                       mul2                    add         sub  swap useIR IRs cOvf uRes trigger
                     when 12 => macSel0 := (0=>'1', others=>'0'); 
                     when 13 => macSel0 := (1=>'1', others=>'0'); 
                     when 14 => old_pushSXY := '1';
                     when 15 => macSel0 := (2=>'1', others=>'0');
                               
                     when 17 => if (turbomode = '1') then nextState := IDLE; end if;
                     when 25 => nextState := IDLE;
                     when others => null;
                  end case;
                  
               when CALC_RTPT =>
                  case (calcStep) is
                     --                     mul1                        mul2                  add                           sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger
                              -- first round
                     when 0 => macSel1 := (0=>'1', others=>'0'); 
                               macSel2 := (0=>'1', others=>'0'); 
                               macSel3 := (0=>'1', others=>'0');                           
                               
                     when 1 => macSel1 := (1=>'1', others=>'0'); 
                               macSel2 := (1=>'1', others=>'0'); 
                               macSel3 := (1=>'1', others=>'0');
                                                                                                                            
                     when 2 => macSel1 := (2=>'1', others=>'0'); 
                               macSel2 := (2=>'1', others=>'0'); 
                               macSel3 := (2=>'1', others=>'0');

                     when 3 => old_pushSZandDivide := '1';
                               -- second round
                               macSel1 := (3=>'1', others=>'0'); 
                               macSel2 := (3=>'1', others=>'0'); 
                               macSel3 := (3=>'1', others=>'0');
                     
                     when 4 => macSel1 := (4=>'1', others=>'0'); 
                               macSel2 := (4=>'1', others=>'0'); 
                               macSel3 := (4=>'1', others=>'0');
                                                                                                                            
                     when 5 => macSel1 := (5=>'1', others=>'0'); 
                               macSel2 := (5=>'1', others=>'0'); 
                               macSel3 := (5=>'1', others=>'0');
                     when 6 => old_pushSZandDivide := '1'; IR1aspect_1 <= IR1aspect; REG_IR2_1 <= REG_IR2;
                               -- third round
                               macSel1 := (6=>'1', others=>'0'); 
                               macSel2 := (6=>'1', others=>'0'); 
                               macSel3 := (6=>'1', others=>'0');
                     
                     when 7 => macSel1 := (7=>'1', others=>'0'); 
                               macSel2 := (7=>'1', others=>'0'); 
                               macSel3 := (7=>'1', others=>'0');
                                                                                                                            
                     when 8 => macSel1 := (8=>'1', others=>'0'); 
                               macSel2 := (8=>'1', others=>'0'); 
                               macSel3 := (8=>'1', others=>'0');
                     when 9 => old_pushSZandDivide := '1'; IR1aspect_2 <= IR1aspect; REG_IR2_2 <= REG_IR2;

                              --             mul1                       mul2                    add         sub  swap useIR IRs cOvf uRes trigger
                              -- first round
                     when 12 => macSel0 := (3=>'1', others=>'0'); 
                     when 13 => macSel0 := (4=>'1', others=>'0'); 
                     when 14 => old_pushSXY := '1';
                     
                              -- second round
                     when 15 => macSel0 := (5=>'1', others=>'0'); 
                     when 16 => macSel0 := (6=>'1', others=>'0'); 
                     when 17 => old_pushSXY := '1';
                     
                              -- third round
                     when 18 => macSel0 := (0=>'1', others=>'0'); 
                     when 19 => macSel0 := (1=>'1', others=>'0'); 
                     when 20 => old_pushSXY := '1';
                     
                     -- only for third round
                     when 21 =>  macSel0 := (2=>'1', others=>'0');
                               
                     when 23 => if (turbomode = '1') then nextState := IDLE; end if;
                     when 41 => nextState := IDLE;
                     when others => null;
                  end case;
               
               when CALC_NCLIP =>
                  case (calcStep) is
                     --                                  mul1              mul2           add     sub  swap useIR IRs cOvf uRes trigger
                     when 0  => macSel0 := (7=>'1', others=>'0'); 
                     when 1  => macSel0 := (8=>'1', others=>'0'); 
                     when 2  => macSel0 := (9=>'1', others=>'0'); 
                     when 3  => macSel0 := (10=>'1', others=>'0'); 
                     when 4  => macSel0 := (11=>'1', others=>'0'); 
                     when 5  => macSel0 := (12=>'1', others=>'0'); 
                     when 7  => if (turbomode = '1') then nextState := IDLE; end if;
                     when 11 => nextState := IDLE;
                     when others => null;
                  end case;
                  
               when CALC_OP =>
                  case (calcStep) is
                     --                     mul1                        mul2                 add        sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger
                     when 0 => macSel1 := (9=>'1', others=>'0'); 
                               macSel2 := (9=>'1', others=>'0'); 
                               macSel3 := (9=>'1', others=>'0');  
                                                                                                              
                     when 1 => macSel1 := (10=>'1', others=>'0'); 
                               macSel2 := (10=>'1', others=>'0'); 
                               macSel3 := (10=>'1', others=>'0');
                     
                     when 3 => if (turbomode = '1') then nextState := IDLE; end if;
                     when 7 => nextState := IDLE;
                     when others => null;
                  end case;
                  
               when CALC_DPCS | CALC_DPCT =>
                  case (calcStep) is
                     --                     mul1                                            mul2                    add        sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger
                     when 0 => macSel1 := (11=>'1', others=>'0'); 
                               macSel2 := (11=>'1', others=>'0'); 
                               macSel3 := (11=>'1', others=>'0');  
                                                                                                              
                     when 1 => macSel1 := (12=>'1', others=>'0'); 
                               macSel2 := (12=>'1', others=>'0'); 
                               macSel3 := (12=>'1', others=>'0');
                     
                     when 4 => macSel1 := (13=>'1', others=>'0'); 
                               macSel2 := (13=>'1', others=>'0'); 
                               macSel3 := (13=>'1', others=>'0');
                     
                     when 5 => old_pushRGBfromMAC := '1';
                    
                     when 8 => 
                        if (state = CALC_DPCS or batchCount = 2) then
                           if (turbomode = '1') then
                              nextState := IDLE;
                           end if;
                        else
                           nextStep := 0;
                           oldBatchIncrement := '1';

                        end if;
                        
                     when 10 => nextState := IDLE;
                     when others => null;
                  end case;               
                  
               when CALC_INTPL =>
                  case (calcStep) is
                     --                     mul1                    mul2                    add        sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger
                     when 0 => macSel1 := (14=>'1', others=>'0'); 
                               macSel2 := (14=>'1', others=>'0'); 
                               macSel3 := (14=>'1', others=>'0');  
                                                                                                              
                     when 1 => macSel1 := (12=>'1', others=>'0'); 
                               macSel2 := (12=>'1', others=>'0'); 
                               macSel3 := (12=>'1', others=>'0');
                     
                     when 4 => macSel1 := (13=>'1', others=>'0'); 
                               macSel2 := (13=>'1', others=>'0'); 
                               macSel3 := (13=>'1', others=>'0');
                     
                     when 5 => old_pushRGBfromMAC := '1';
                    
                     when 8 => if (turbomode = '1') then nextState := IDLE; end if;
                     when 10 => nextState := IDLE;
                     when others => null;
                  end case;
                  
               when CALC_MVMVA =>
                  case (calcStep) is
                     when 0 =>
                        case (cmdMM) is
                           when "00" => matrix00 <= matrixBank(0).data; matrix01 <= matrixBank(1).data; matrix02 <= matrixBank(2).data;
                                        matrix10 <= matrixBank(3).data; matrix11 <= matrixBank(4).data; matrix12 <= matrixBank(5).data;
                                        matrix20 <= matrixBank(6).data; matrix21 <= matrixBank(7).data; matrix22 <= matrixBank(8).data;
                           when "01" => matrix00 <= matrixBank(0).data; matrix01 <= matrixBank(1).data; matrix02 <= matrixBank(2).data;
                                        matrix10 <= matrixBank(3).data; matrix11 <= matrixBank(4).data; matrix12 <= matrixBank(5).data;
                                        matrix20 <= matrixBank(6).data; matrix21 <= matrixBank(7).data; matrix22 <= matrixBank(8).data;
                           when "10" => matrix00 <= matrixBank(0).data; matrix01 <= matrixBank(1).data; matrix02 <= matrixBank(2).data;
                                        matrix10 <= matrixBank(3).data; matrix11 <= matrixBank(4).data; matrix12 <= matrixBank(5).data;
                                        matrix20 <= matrixBank(6).data; matrix21 <= matrixBank(7).data; matrix22 <= matrixBank(8).data;
                           when "11" => matrix00 <= to_signed(0, 16) - signed((x"0" & REG_RGBC(7 downto 0) & x"0")); 
                                        matrix01 <= signed(x"0" & REG_RGBC(7 downto 0) & x"0"); 
                                        matrix02 <= REG_IR0;
                                        matrix10 <= matrixBank(2).data; matrix11 <= matrixBank(2).data; matrix12 <= matrixBank(2).data;
                                        matrix20 <= matrixBank(4).data; matrix21 <= matrixBank(4).data; matrix22 <= matrixBank(4).data;
                           when others => null;
                        end case;
                        
                        case (cmdMV) is
                           when "00" => vector0 <= vectorBank(0).data; vector1 <= vectorBank(1).data; vector2 <= vectorBank(2).data;
                           when "01" => vector0 <= vectorBank(0).data; vector1 <= vectorBank(1).data; vector2 <= vectorBank(2).data;
                           when "10" => vector0 <= vectorBank(0).data; vector1 <= vectorBank(1).data; vector2 <= vectorBank(2).data;
                           when "11" => vector0 <= REG_IR1; vector1 <= REG_IR2; vector2 <= REG_IR3;
                           when others => null;
                        end case;
                        
                        case (cmdTV) is
                           when "00" => translate0 <= translateBank(0).data; translate1 <= translateBank(1).data; translate2 <= translateBank(2).data;
                           when "01" => translate0 <= translateBank(0).data; translate1 <= translateBank(1).data; translate2 <= translateBank(2).data;
                           when "10" => translate0 <= translateBank(0).data; translate1 <= translateBank(1).data; translate2 <= translateBank(2).data;
                           when "11" => translate0 <= x"00000000";     translate1 <= x"00000000";     translate2 <= x"00000000";
                           when others => null;
                        end case;
                     --                     mul1                    mul2                     add        sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger
                     when 1 => macSel1 := (15=>'1', others=>'0'); 
                               macSel2 := (15=>'1', others=>'0'); 
                               macSel3 := (15=>'1', others=>'0');  
                                                                 
                     when 2 =>                                   
                        if (cmdTV = "10") then -- buggy               
                               macSel1 := (16=>'1', others=>'0'); 
                               macSel2 := (16=>'1', others=>'0'); 
                               macSel3 := (16=>'1', others=>'0');
                        else
                               macSel1 := (17=>'1', others=>'0'); 
                               macSel2 := (17=>'1', others=>'0'); 
                               macSel3 := (17=>'1', others=>'0');
                        end if;
                               
                     when 3 => 
                        if (cmdTV = "10") then -- buggy
                               macSel1 := (18=>'1', others=>'0'); 
                               macSel2 := (18=>'1', others=>'0'); 
                               macSel3 := (18=>'1', others=>'0');
                        else                                     
                               macSel1 := (19=>'1', others=>'0'); 
                               macSel2 := (19=>'1', others=>'0'); 
                               macSel3 := (19=>'1', others=>'0');
                        end if;                                  
                                                                 
                     when 4 => macSel1 := (20=>'1', others=>'0');
                               macSel2 := (20=>'1', others=>'0');
                               macSel3 := (20=>'1', others=>'0');
                    
                     when 6 => if (turbomode = '1') then nextState := IDLE; end if;
                     when 10 => nextState := IDLE;
                     when others => null;
                  end case;
               
               when CALC_NCDS | CALC_NCDT =>
                  case (calcStep) is
                     when 0 =>
                        case (batchCount) is
                           when 0 => vector0 <= vectorBank(0).data; vector1 <= vectorBank(1).data; vector2 <= vectorBank(2).data;
                           when 1 => vector0 <= vectorBank(0).data; vector1 <= vectorBank(1).data; vector2 <= vectorBank(2).data;
                           when 2 => vector0 <= vectorBank(0).data; vector1 <= vectorBank(1).data; vector2 <= vectorBank(2).data;
                        end case;

                     --                     mul1                       mul2                                            add     sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger
                     when 1 => macSel1 := (21=>'1', others=>'0'); 
                               macSel2 := (21=>'1', others=>'0'); 
                               macSel3 := (21=>'1', others=>'0'); 
                                                                                                             
                     when 2 => macSel1 := (22=>'1', others=>'0');
                               macSel2 := (22=>'1', others=>'0');
                               macSel3 := (22=>'1', others=>'0');
                                                                                                             
                     when 3 => macSel1 := (23=>'1', others=>'0'); 
                               macSel2 := (23=>'1', others=>'0'); 
                               macSel3 := (23=>'1', others=>'0');
                                                                                                             
                     --  mat mul with color matrix                                                           
                     when 4 => macSel1 := (24=>'1', others=>'0'); 
                               macSel2 := (24=>'1', others=>'0'); 
                               macSel3 := (24=>'1', others=>'0'); 
                                                                                                             
                     when 6 => macSel1 := (25=>'1', others=>'0'); 
                               macSel2 := (25=>'1', others=>'0'); 
                               macSel3 := (25=>'1', others=>'0'); 
                                                                                                             
                     when 7 => macSel1 := (26=>'1', others=>'0');
                               macSel2 := (26=>'1', others=>'0');
                               macSel3 := (26=>'1', others=>'0');
                                                                                                             
                     when 8 => macSel1 := (27=>'1', others=>'0'); 
                               macSel2 := (27=>'1', others=>'0'); 
                               macSel3 := (27=>'1', others=>'0');

                     -- prepare IR for InterpolateColor
                     when 11 => macSel1 := (28=>'1', others=>'0'); 
                                macSel2 := (28=>'1', others=>'0'); 
                                macSel3 := (28=>'1', others=>'0'); 

                     when 13 => macSel1 := (29=>'1', others=>'0'); 
                                macSel2 := (29=>'1', others=>'0'); 
                                macSel3 := (29=>'1', others=>'0');

                     -- InterpolateColor
                     when 14 => macSel1 := (12=>'1', others=>'0'); 
                                macSel2 := (12=>'1', others=>'0'); 
                                macSel3 := (12=>'1', others=>'0');

                     when 17 => macSel1 := (13=>'1', others=>'0'); 
                                macSel2 := (13=>'1', others=>'0'); 
                                macSel3 := (13=>'1', others=>'0');

                     when 18 => old_pushRGBfromMAC := '1';       
                     
                     when 21 => 
                        if (state = CALC_NCDS or batchCount = 2) then
                           if (turbomode = '1') then 
                              nextState := IDLE; 
                           end if;
                        else
                           nextStep := 0;
                           oldBatchIncrement := '1';
                        end if;
                     
                     when 33 => if (state = CALC_NCDS) then nextState := IDLE; end if;
                     when 39 => nextState := IDLE;   
                     when others => null;
                  end case;        

            when CALC_CDP =>
                  case (calcStep) is
                     --                     mul1                       mul2                                            add     sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger                                                                          
                     --  mat mul with color matrix                                                           
                     when 0 => macSel1 := (24=>'1', others=>'0'); 
                               macSel2 := (24=>'1', others=>'0'); 
                               macSel3 := (24=>'1', others=>'0'); 
                                                                                                             
                     when 1 => macSel1 := (25=>'1', others=>'0'); 
                               macSel2 := (25=>'1', others=>'0'); 
                               macSel3 := (25=>'1', others=>'0'); 
                                                                                                             
                     when 2 => macSel1 := (26=>'1', others=>'0');
                               macSel2 := (26=>'1', others=>'0');
                               macSel3 := (26=>'1', others=>'0');
                                                                                                             
                     when 3 => macSel1 := (27=>'1', others=>'0'); 
                               macSel2 := (27=>'1', others=>'0'); 
                               macSel3 := (27=>'1', others=>'0');

                     -- prepare IR for InterpolateColor
                     when 6 => macSel1 := (28=>'1', others=>'0'); 
                               macSel2 := (28=>'1', others=>'0'); 
                               macSel3 := (28=>'1', others=>'0'); 

                     when 8 =>  macSel1 := (29=>'1', others=>'0'); 
                                macSel2 := (29=>'1', others=>'0'); 
                                macSel3 := (29=>'1', others=>'0');

                     -- InterpolateColor
                     when 9 =>  macSel1 := (12=>'1', others=>'0'); 
                                macSel2 := (12=>'1', others=>'0'); 
                                macSel3 := (12=>'1', others=>'0');

                     when 12 => macSel1 := (13=>'1', others=>'0'); 
                                macSel2 := (13=>'1', others=>'0'); 
                                macSel3 := (13=>'1', others=>'0');

                     when 13 => old_pushRGBfromMAC := '1';
                               
                     when 16 => if (turbomode = '1') then nextState := IDLE; end if;
                     when 20 => nextState := IDLE;
                     when others => null;
                  end case;   

            when CALC_NCCS | CALC_NCCT =>
                  case (calcStep) is
                     when 0 =>
                        case (batchCount) is
                           when 0 => vector0 <= vectorBank(0).data; vector1 <= vectorBank(1).data; vector2 <= vectorBank(2).data;
                           when 1 => vector0 <= vectorBank(0).data; vector1 <= vectorBank(1).data; vector2 <= vectorBank(2).data;
                           when 2 => vector0 <= vectorBank(0).data; vector1 <= vectorBank(1).data; vector2 <= vectorBank(2).data;
                        end case;

                     --                     mul1                       mul2                                            add     sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger
                     when 1 => macSel1 := (21=>'1', others=>'0'); 
                               macSel2 := (21=>'1', others=>'0'); 
                               macSel3 := (21=>'1', others=>'0'); 
                                                                                                             
                     when 2 => macSel1 := (22=>'1', others=>'0');
                               macSel2 := (22=>'1', others=>'0');
                               macSel3 := (22=>'1', others=>'0');
                                                                                                             
                     when 3 => macSel1 := (23=>'1', others=>'0'); 
                               macSel2 := (23=>'1', others=>'0'); 
                               macSel3 := (23=>'1', others=>'0');
                                                                                                             
                     --  mat mul with color matrix                                                           
                     when 4 => macSel1 := (24=>'1', others=>'0'); 
                               macSel2 := (24=>'1', others=>'0'); 
                               macSel3 := (24=>'1', others=>'0'); 
                                                                                                             
                     when 6 => macSel1 := (25=>'1', others=>'0'); 
                               macSel2 := (25=>'1', others=>'0'); 
                               macSel3 := (25=>'1', others=>'0'); 
                                                                                                             
                     when 7 => macSel1 := (26=>'1', others=>'0');
                               macSel2 := (26=>'1', others=>'0');
                               macSel3 := (26=>'1', others=>'0');
                                                                                                             
                     when 8 => macSel1 := (27=>'1', others=>'0'); 
                               macSel2 := (27=>'1', others=>'0'); 
                               macSel3 := (27=>'1', others=>'0');

                     -- prepare IR for InterpolateColor
                     when 11 => macSel1 := (28=>'1', others=>'0'); 
                                macSel2 := (28=>'1', others=>'0'); 
                                macSel3 := (28=>'1', others=>'0'); 

                     when 13 => macSel1 := (30=>'1', others=>'0');
                                macSel2 := (30=>'1', others=>'0');
                                macSel3 := (30=>'1', others=>'0');

                     when 14 => old_pushRGBfromMAC := '1';
                               
                     when 17 => 
                        if (state = CALC_NCCS or batchCount = 2) then
                           if (turbomode = '1') then 
                              nextState := IDLE; 
                           end if;
                        else
                           nextStep := 0;
                           oldBatchIncrement := '1';
                        end if;
                     
                     when 29 => if (state = CALC_NCCS) then nextState := IDLE; end if;
                     when 37 => nextState := IDLE;
                     when others => null;
                  end case;  
                  
               when CALC_CC =>
                  case (calcStep) is
                     --                     mul1                       mul2                                            add     sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger                                                                          
                     --  mat mul with color matrix                                                           
                     when 0 => macSel1 := (24=>'1', others=>'0'); 
                               macSel2 := (24=>'1', others=>'0'); 
                               macSel3 := (24=>'1', others=>'0'); 
                                                                                                             
                     when 1 => macSel1 := (25=>'1', others=>'0'); 
                               macSel2 := (25=>'1', others=>'0'); 
                               macSel3 := (25=>'1', others=>'0'); 
                                                                                                             
                     when 2 => macSel1 := (26=>'1', others=>'0');
                               macSel2 := (26=>'1', others=>'0');
                               macSel3 := (26=>'1', others=>'0');
                                                                                                             
                     when 3 => macSel1 := (27=>'1', others=>'0'); 
                               macSel2 := (27=>'1', others=>'0'); 
                               macSel3 := (27=>'1', others=>'0');

                     -- prepare IR for InterpolateColor
                     when 6 => macSel1 := (28=>'1', others=>'0'); 
                               macSel2 := (28=>'1', others=>'0'); 
                               macSel3 := (28=>'1', others=>'0'); 

                     when 8 => macSel1 := (30=>'1', others=>'0');
                               macSel2 := (30=>'1', others=>'0');
                               macSel3 := (30=>'1', others=>'0');

                     when 9 => old_pushRGBfromMAC := '1';
                               
                     when 12 => if (turbomode = '1') then nextState := IDLE; end if;
                     when 16 => nextState := IDLE;
                     when others => null;
                  end case; 

               when CALC_NCS | CALC_NCT =>
                  case (calcStep) is
                     when 0 =>
                        case (batchCount) is
                           when 0 => vector0 <= vectorBank(0).data; vector1 <= vectorBank(1).data; vector2 <= vectorBank(2).data;
                           when 1 => vector0 <= vectorBank(0).data; vector1 <= vectorBank(1).data; vector2 <= vectorBank(2).data;
                           when 2 => vector0 <= vectorBank(0).data; vector1 <= vectorBank(1).data; vector2 <= vectorBank(2).data;
                        end case;

                     --                     mul1                       mul2                                            add     sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger
                     when 1 => macSel1 := (21=>'1', others=>'0'); 
                               macSel2 := (21=>'1', others=>'0'); 
                               macSel3 := (21=>'1', others=>'0'); 
                                                                                                             
                     when 2 => macSel1 := (22=>'1', others=>'0');
                               macSel2 := (22=>'1', others=>'0');
                               macSel3 := (22=>'1', others=>'0');
                                                                                                             
                     when 3 => macSel1 := (23=>'1', others=>'0'); 
                               macSel2 := (23=>'1', others=>'0'); 
                               macSel3 := (23=>'1', others=>'0');
                                                                                                             
                     --  mat mul with color matrix                                                           
                     when 4 => macSel1 := (24=>'1', others=>'0'); 
                               macSel2 := (24=>'1', others=>'0'); 
                               macSel3 := (24=>'1', others=>'0'); 
                                                                                                             
                     when 6 => macSel1 := (25=>'1', others=>'0'); 
                               macSel2 := (25=>'1', others=>'0'); 
                               macSel3 := (25=>'1', others=>'0'); 
                                                                                                             
                     when 7 => macSel1 := (26=>'1', others=>'0');
                               macSel2 := (26=>'1', others=>'0');
                               macSel3 := (26=>'1', others=>'0');
                                                                                                             
                     when 8 => macSel1 := (27=>'1', others=>'0'); 
                               macSel2 := (27=>'1', others=>'0'); 
                               macSel3 := (27=>'1', others=>'0');

                     when 9 => old_pushRGBfromMAC := '1';
                               
                     when 12 => 
                        if (state = CALC_NCS or batchCount = 2) then
                           if (turbomode = '1') then 
                              nextState := IDLE; 
                           end if;
                        else
                           nextStep := 0;
                           oldBatchIncrement := '1';
                        end if;
                     when 22 => if (state = CALC_NCS) then nextState := IDLE; end if;
                     when 28 => nextState := IDLE;
                     when others => null;
                  end case;                  
                  
               when CALC_SQR =>
                  case (calcStep) is
                     --                     mul1                       mul2                    add     sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger
                     when 0 => macSel1 := (31=>'1', others=>'0'); 
                               macSel2 := (31=>'1', others=>'0'); 
                               macSel3 := (31=>'1', others=>'0'); 
                     when 2 => if (turbomode = '1') then nextState := IDLE; end if;
                     when 5 => nextState := IDLE;
                     when others => null;
                  end case;
                  
               when CALC_DPCL =>
                  case (calcStep) is
                     --                     mul1                       mul2                                            add     sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger
                     -- prepare IR for InterpolateColor
                     when 0  => macSel1 := (28=>'1', others=>'0'); 
                                macSel2 := (28=>'1', others=>'0'); 
                                macSel3 := (28=>'1', others=>'0'); 

                     when 2  => macSel1 := (29=>'1', others=>'0'); 
                                macSel2 := (29=>'1', others=>'0'); 
                                macSel3 := (29=>'1', others=>'0');

                     -- InterpolateColor
                     when 3  => macSel1 := (12=>'1', others=>'0'); 
                                macSel2 := (12=>'1', others=>'0'); 
                                macSel3 := (12=>'1', others=>'0');

                     when 6  => macSel1 := (13=>'1', others=>'0'); 
                                macSel2 := (13=>'1', others=>'0'); 
                                macSel3 := (13=>'1', others=>'0');

                     when 7  => old_pushRGBfromMAC := '1';
                     when 10 => nextState := IDLE;
                     when others => null;
                  end case;

               when CALC_AVSZ3 =>
                  case (calcStep) is
                     --                     mul1                            mul2            add     sub  swap useIR IRs cOvf uRes trigger
                     when 0 => macSel0 := (13=>'1', others=>'0'); 
                     when 1 => macSel0 := (14=>'1', others=>'0'); 
                     when 2 => macSel0 := (15=>'1', others=>'0'); 
                     when 3 => old_setOTZ := '1';
                     when 5 => nextState := IDLE;
                     when others => null;
                  end case;                  
               
               when CALC_AVSZ4 =>
                  case (calcStep) is
                     --                     mul1                            mul2            add     sub  swap useIR IRs cOvf uRes trigger
                     when 0 => macSel0 := (16=>'1', others=>'0'); 
                     when 1 => macSel0 := (17=>'1', others=>'0'); 
                     when 2 => macSel0 := (18=>'1', others=>'0'); 
                     when 3 => macSel0 := (19=>'1', others=>'0'); 
                     when 4 => old_setOTZ := '1';
                     when 7 => nextState := IDLE;
                     when others => null;
                  end case;  
            
               when CALC_GPF =>
                  case (calcStep) is
                     --                    mul1                       mul2                  add        sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger
                     when 0 => macSel1 := (32=>'1', others=>'0'); 
                               macSel2 := (32=>'1', others=>'0'); 
                               macSel3 := (32=>'1', others=>'0');

                     when 1 => old_pushRGBfromMAC := '1';
                     when 4 => nextState := IDLE;
                     when others => null;
                  end case;
               
               when CALC_GPL =>
                  case (calcStep) is
                     when 0 =>
                        if (cmdShift = '1') then 
                           shiftvalue <= x"00001000";
                        else
                           shiftvalue <= x"00000001";
                        end if;
                     --                    mul1                      mul2                   add        sub  swap    svSh  useIR    IRs    IRsF        satIR     satIRF  uRes trigger
                     when 1 => macSel1 := (33=>'1', others=>'0'); 
                               macSel2 := (33=>'1', others=>'0'); 
                               macSel3 := (33=>'1', others=>'0'); 
                     
                     when 2 => macSel1 := (34=>'1', others=>'0'); 
                               macSel2 := (34=>'1', others=>'0'); 
                               macSel3 := (34=>'1', others=>'0');

                     when 3 => old_pushRGBfromMAC := '1';
                     when 5 => nextState := IDLE;
                     when others => null;
                  end case;
            
            end case;
            
            -- Exact shared endpoint/outer-repeat control for normal production
            -- timing. Legacy per-state cases above are reference-only for
            -- nextState/nextStep and the repeat-increment marker.
            if state/=IDLE then
               -- synthesis translate_off
               legacyNextState := nextState;
               legacyNextStep := nextStep;
               -- synthesis translate_on
               nextState := state;
               nextStep := calcStep+1;
               if calcStep=terminalStep then
                  nextState := IDLE;
               elsif repeatingStep/=63 and calcStep=repeatingStep and batchCount<2 then
                  nextStep := 0;
                  batchCount <= batchCount+1;
                  if state=CALC_DPCT then calcColor <= rgbOldest; end if;
                  -- synthesis translate_off
                  assert oldBatchIncrement='1' report "GTE normal batch repeat expected" severity failure;
                  -- synthesis translate_on
               -- synthesis translate_off
               else
                  assert oldBatchIncrement='0' report "GTE normal batch repeat unexpected" severity failure;
               -- synthesis translate_on
               end if;
               -- synthesis translate_off
               assert legacyNextState=nextState and legacyNextStep=nextStep
                  report "GTE normal endpoint/repeat mismatch " & tstate'image(state) &
                     " step=" & integer'image(calcStep) severity failure;
               -- synthesis translate_on
            end if;

            -- Decode the packed microinstruction which was registered alongside state/step.
            selA := to_integer(unsigned(microWord(4 downto 0)));
            selB := to_integer(unsigned(microWord(10 downto 5)));
            if (selB=18 or selB=20) and cmdTV="10" then selB:=selB-1; end if;
            romSel0 := (others=>'0');
            romSel1 := (others=>'0');
            for k in 0 to 19 loop
               if selA=k+1 then romSel0(k):='1'; end if;
            end loop;
            for k in 0 to 34 loop
               if selB=k+1 then romSel1(k):='1'; end if;
            end loop;
            -- synthesis translate_off
            assert macSel0=romSel0 and macSel1=romSel1 and macSel2=romSel1 and macSel3=romSel1
               report "Packed GTE microcode selector mismatch " & tstate'image(state) & " step=" & integer'image(calcStep)
                & " old0=" & to_hstring(macSel0) & " new0=" & to_hstring(romSel0)
                & " old1=" & to_hstring(macSel1) & " new1=" & to_hstring(romSel1) severity failure;
            assert old_pushRGBfromMAC=microWord(11) report "Packed GTE pushRGBfromMAC mismatch" severity failure;
            assert old_setOTZ=microWord(12) report "Packed GTE setOTZ mismatch" severity failure;
            assert old_pushSZandDivide=microWord(13) report "Packed GTE pushSZandDivide mismatch" severity failure;
            assert old_pushSXY=microWord(14) report "Packed GTE pushSXY mismatch" severity failure;
            -- synthesis translate_on
            macSel0:=romSel0;
            macSel1:=romSel1;
            macSel2:=romSel1;
            macSel3:=romSel1;
            pushRGBfromMAC <= microWord(11);
            setOTZ <= microWord(12);
            pushSZandDivide <= microWord(13);
            pushSXY <= microWord(14);

            -- Group all selected operands by identical source and gate with one-hot state/step decode.
            -- synthesis translate_off
            assert macSel1 = macSel2 and macSel1 = macSel3
               report "MAC123 request select divergence" severity failure;
            -- synthesis translate_on
            packedCtrl := packedCtrlWord;
            if cmdTV="10" then
               case to_integer(unsigned(microWord(10 downto 5))) is
                  when 18 =>
                     packedCtrl(47) := '1';
                     packedCtrl(51) := '1';
                  when 20 =>
                     packedCtrl(49) := '0';
                  when others => null;
               end case;
            end if;
            -- synthesis translate_off
            assert packedCtrl(0)=(macSel1(0) or macSel1(3) or macSel1(6)) report "GTE packed control bit 0" severity failure;
            assert packedCtrl(1)=(macSel1(1) or macSel1(4) or macSel1(7)) report "GTE packed control bit 1" severity failure;
            assert packedCtrl(2)=(macSel1(2) or macSel1(5) or macSel1(8)) report "GTE packed control bit 2" severity failure;
            assert packedCtrl(3)=(macSel1(13) or macSel1(32) or macSel1(34)) report "GTE packed control bit 3" severity failure;
            assert packedCtrl(4)=(macSel1(16) or macSel1(17) or macSel1(21)) report "GTE packed control bit 4" severity failure;
            assert packedCtrl(5)=(macSel1(18) or macSel1(19) or macSel1(22)) report "GTE packed control bit 5" severity failure;
            assert packedCtrl(6)=(macSel1(20) or macSel1(23)) report "GTE packed control bit 6" severity failure;
            assert packedCtrl(7)=(macSel1(25)) report "GTE packed control bit 7" severity failure;
            assert packedCtrl(8)=(macSel1(26)) report "GTE packed control bit 8" severity failure;
            assert packedCtrl(9)=(macSel1(27)) report "GTE packed control bit 9" severity failure;
            assert packedCtrl(10)=(macSel0(0)) report "GTE packed control bit 10" severity failure;
            assert packedCtrl(11)=(macSel0(1)) report "GTE packed control bit 11" severity failure;
            assert packedCtrl(12)=(macSel0(2)) report "GTE packed control bit 12" severity failure;
            assert packedCtrl(13)=(macSel0(3)) report "GTE packed control bit 13" severity failure;
            assert packedCtrl(14)=(macSel0(4)) report "GTE packed control bit 14" severity failure;
            assert packedCtrl(15)=(macSel0(5)) report "GTE packed control bit 15" severity failure;
            assert packedCtrl(16)=(macSel0(6)) report "GTE packed control bit 16" severity failure;
            assert packedCtrl(17)=(macSel0(7) or macSel0(8) or macSel0(9) or macSel0(10) or macSel0(11) or macSel0(12)) report "GTE packed control bit 17" severity failure;
            assert packedCtrl(18)=(macSel0(13) or macSel0(14) or macSel0(15) or macSel0(16) or macSel0(17) or macSel0(18) or macSel0(19)) report "GTE packed control bit 18" severity failure;
            assert packedCtrl(19)=(macSel0(0) or macSel0(1) or macSel0(2) or macSel0(3) or macSel0(4) or macSel0(5) or macSel0(6)) report "GTE packed control bit 19" severity failure;
            assert packedCtrl(20)=(macSel0(13) or macSel0(14) or macSel0(15)) report "GTE packed control bit 20" severity failure;
            assert packedCtrl(21)=(macSel0(16) or macSel0(17) or macSel0(18) or macSel0(19)) report "GTE packed control bit 21" severity failure;
            assert packedCtrl(22)=(macSel0(0) or macSel0(3) or macSel0(5)) report "GTE packed control bit 22" severity failure;
            assert packedCtrl(23)=(macSel0(1) or macSel0(4) or macSel0(6)) report "GTE packed control bit 23" severity failure;
            assert packedCtrl(24)=(macSel0(10) or macSel0(11) or macSel0(12)) report "GTE packed control bit 24" severity failure;
            assert packedCtrl(25)=(macSel0(0) or macSel0(1) or macSel0(2) or macSel0(3) or macSel0(4) or macSel0(5) or macSel0(6) or macSel0(12) or macSel0(13) or macSel0(14) or macSel0(15) or macSel0(16) or macSel0(17) or macSel0(18) or macSel0(19)) report "GTE packed control bit 25" severity failure;
            assert packedCtrl(26)=(macSel0(8) or macSel0(9) or macSel0(10) or macSel0(11) or macSel0(12) or macSel0(14) or macSel0(15) or macSel0(17) or macSel0(18) or macSel0(19)) report "GTE packed control bit 26" severity failure;
            assert packedCtrl(27)=(macSel0(0) or macSel0(1) or macSel0(2) or macSel0(3) or macSel0(4) or macSel0(5) or macSel0(6) or macSel0(7) or macSel0(8) or macSel0(9) or macSel0(10) or macSel0(11) or macSel0(12) or macSel0(13) or macSel0(14) or macSel0(15) or macSel0(16) or macSel0(17) or macSel0(18) or macSel0(19)) report "GTE packed control bit 27" severity failure;
            assert packedCtrl(28)=(macSel1(13) or macSel1(28) or macSel1(31) or macSel1(32) or macSel1(34)) report "GTE packed control bit 28" severity failure;
            assert packedCtrl(29)=(macSel1(16) or macSel1(17)) report "GTE packed control bit 29" severity failure;
            assert packedCtrl(30)=(macSel1(18) or macSel1(19)) report "GTE packed control bit 30" severity failure;
            assert packedCtrl(31)=(macSel1(20)) report "GTE packed control bit 31" severity failure;
            assert packedCtrl(32)=(macSel1(9)) report "GTE packed control bit 32" severity failure;
            assert packedCtrl(33)=(macSel1(10)) report "GTE packed control bit 33" severity failure;
            assert packedCtrl(34)=(macSel1(28)) report "GTE packed control bit 34" severity failure;
            assert packedCtrl(35)=(macSel1(31)) report "GTE packed control bit 35" severity failure;
            assert packedCtrl(36)=(macSel1(0) or macSel1(3) or macSel1(6) or macSel1(12) or macSel1(24)) report "GTE packed control bit 36" severity failure;
            assert packedCtrl(37)=(macSel1(13)) report "GTE packed control bit 37" severity failure;
            assert packedCtrl(38)=(macSel1(11)) report "GTE packed control bit 38" severity failure;
            assert packedCtrl(39)=(macSel1(14)) report "GTE packed control bit 39" severity failure;
            assert packedCtrl(40)=(macSel1(15)) report "GTE packed control bit 40" severity failure;
            assert packedCtrl(41)=(macSel1(29) or macSel1(30)) report "GTE packed control bit 41" severity failure;
            assert packedCtrl(42)=(macSel1(33)) report "GTE packed control bit 42" severity failure;
            assert packedCtrl(43)=(macSel1(11) or macSel1(12) or macSel1(14) or macSel1(15) or macSel1(24) or macSel1(29) or macSel1(30) or macSel1(33)) report "GTE packed control bit 43" severity failure;
            assert packedCtrl(44)=(macSel1(10) or macSel1(12)) report "GTE packed control bit 44" severity failure;
            assert packedCtrl(45)=(macSel1(12)) report "GTE packed control bit 45" severity failure;
            assert packedCtrl(46)=(macSel1(2) or macSel1(5) or macSel1(8) or macSel1(10) or macSel1(12) or macSel1(13) or macSel1(20) or macSel1(23) or macSel1(27) or macSel1(30) or macSel1(31) or macSel1(32) or macSel1(34)) report "GTE packed control bit 46" severity failure;
            assert packedCtrl(47)=(macSel1(2) or macSel1(5) or macSel1(8) or macSel1(10) or macSel1(12) or macSel1(13) or macSel1(16) or macSel1(20) or macSel1(23) or macSel1(27) or macSel1(30) or macSel1(31) or macSel1(32) or macSel1(34)) report "GTE packed control bit 47" severity failure;
            assert packedCtrl(48)=(macSel1(2) or macSel1(5) or macSel1(8) or macSel1(10) or macSel1(13) or macSel1(20) or macSel1(23) or macSel1(27) or macSel1(30) or macSel1(31) or macSel1(32) or macSel1(34)) report "GTE packed control bit 48" severity failure;
            assert packedCtrl(49)=(macSel1(1) or macSel1(2) or macSel1(4) or macSel1(5) or macSel1(7) or macSel1(8) or macSel1(10) or macSel1(12) or macSel1(16) or macSel1(17) or macSel1(19) or macSel1(20) or macSel1(22) or macSel1(23) or macSel1(25) or macSel1(26) or macSel1(27) or macSel1(34)) report "GTE packed control bit 49" severity failure;
            assert packedCtrl(50)=(macSel1(0) or macSel1(1) or macSel1(2) or macSel1(3) or macSel1(4) or macSel1(5) or macSel1(6) or macSel1(7) or macSel1(8) or macSel1(9) or macSel1(10) or macSel1(11) or macSel1(12) or macSel1(13) or macSel1(14) or macSel1(15) or macSel1(16) or macSel1(17) or macSel1(18) or macSel1(19) or macSel1(20) or macSel1(21) or macSel1(22) or macSel1(23) or macSel1(24) or macSel1(25) or macSel1(26) or macSel1(27) or macSel1(28) or macSel1(29) or macSel1(30) or macSel1(31) or macSel1(32) or macSel1(33) or macSel1(34)) report "GTE packed control bit 50" severity failure;
            assert packedCtrl(51)=(macSel1(10) or macSel1(12) or macSel1(13) or macSel1(16) or macSel1(20) or macSel1(23) or macSel1(27) or macSel1(30) or macSel1(31) or macSel1(32) or macSel1(34)) report "GTE packed control bit 51" severity failure;
            assert packedCtrl(52)=(macSel1(10) or macSel1(13) or macSel1(20) or macSel1(23) or macSel1(27) or macSel1(30) or macSel1(31) or macSel1(32) or macSel1(34)) report "GTE packed control bit 52" severity failure;
            -- synthesis translate_on
            commonMul2 := gate_signed(packedCtrl(0), resize(vectorBank(0).data,32)) or
               gate_signed(packedCtrl(1), resize(vectorBank(1).data,32)) or
               gate_signed(packedCtrl(2), resize(vectorBank(2).data,32)) or
               gate_signed(packedCtrl(3), resize(REG_IR0,32)) or
               gate_signed(packedCtrl(4), resize(vector0,32)) or
               gate_signed(packedCtrl(5), resize(vector1,32)) or
               gate_signed(packedCtrl(6), resize(vector2,32)) or
               gate_signed(packedCtrl(7), resize(REG_IR1,32)) or
               gate_signed(packedCtrl(8), resize(REG_IR2,32)) or
               gate_signed(packedCtrl(9), resize(REG_IR3,32));
            MAC0req.mul1 <= gate_signed(packedCtrl(10), IR1aspect) or
               gate_signed(packedCtrl(11), resize(REG_IR2,17)) or
               gate_signed(packedCtrl(12), resize(REG_DQA,17)) or
               gate_signed(packedCtrl(13), IR1aspect_1) or
               gate_signed(packedCtrl(14), resize(REG_IR2_1,17)) or
               gate_signed(packedCtrl(15), IR1aspect_2) or
               gate_signed(packedCtrl(16), resize(REG_IR2_2,17)) or
               gate_signed(packedCtrl(17), resize(xCompute,17)) or
               gate_signed(packedCtrl(18), '0'&signed(zCompute));
            MAC0req.mul2 <= gate_signed(packedCtrl(19), '0'&signed(div_result)) or
               gate_signed(packedCtrl(17), resize(yCompute,18)) or
               gate_signed(packedCtrl(20), resize(REG_ZSF3,18)) or
               gate_signed(packedCtrl(21), resize(REG_ZSF4,18));
            MAC0req.add <= gate_signed(packedCtrl(22), signed(REG_OFX)) or
               gate_signed(packedCtrl(23), signed(REG_OFY)) or
               gate_signed(packedCtrl(12), signed(REG_DQB));
            MAC0req.sub <= packedCtrl(24);
            MAC0req.swap <= '0';
            MAC0req.useIR <= packedCtrl(12);
            MAC0req.IRshift <= packedCtrl(12);
            MAC0req.checkOvf <= packedCtrl(25);
            MAC0req.useResult <= packedCtrl(26);
            MAC0req.trigger <= packedCtrl(27);
            MAC1req.mul1 <= resize(matrixLane(0).data,32) or
               gate_signed(packedCtrl(28), resize(REG_IR1,32)) or
               gate_signed(packedCtrl(29), resize(matrix00,32)) or
               gate_signed(packedCtrl(30), resize(matrix01,32)) or
               gate_signed(packedCtrl(31), resize(matrix02,32));
            MAC1req.mul2 <= commonMul2 or
               gate_signed(packedCtrl(32), resize(REG_IR3,32)) or
               gate_signed(packedCtrl(33), resize(-resize(REG_IR2,17),32)) or
               gate_signed(packedCtrl(34), signed(x"000000"&REG_RGBC(7 downto 0))) or
               gate_signed(packedCtrl(35), resize(REG_IR1,32));
            MAC1req.add <= gate_signed(packedCtrl(36), shift_left(resize(translateBank(0).data,45),12)) or
               gate_signed(packedCtrl(37), mac1Last) or
               gate_signed(packedCtrl(38), resize(shift_left(resize(signed(x"000000"&calcColor(7 downto 0)),48),16),45)) or
               gate_signed(packedCtrl(39), shift_left(resize(resize(REG_IR1,32),45),12)) or
               gate_signed(packedCtrl(40), shift_left(resize(translate0,45),12)) or
               gate_signed(packedCtrl(41), shift_left(resize(mac1_result,45),4)) or
               gate_signed(packedCtrl(42), fixed_gpl(REG_MAC1, shiftvalue(12)));
            MAC1fixed <= packedCtrl(43);
            MAC1req.sub <= packedCtrl(44);
            MAC1req.swap <= packedCtrl(45);
            MAC1req.saveShifted <= (packedCtrl(46) and cmdShift);
            MAC1req.useIR <= packedCtrl(47);
            MAC1req.IRshift <= (packedCtrl(47) and cmdShift);
            MAC1req.IRshiftFlag <= (packedCtrl(47) and cmdShift);
            MAC1req.satIR <= (packedCtrl(48) and cmdsatIR);
            MAC1req.satIRFlag <= (packedCtrl(48) and cmdsatIR);
            MAC1req.useResult <= packedCtrl(49);
            MAC1req.trigger <= packedCtrl(50);
            MAC2req.mul1 <= resize(matrixLane(1).data,32) or
               gate_signed(packedCtrl(28), resize(REG_IR2,32)) or
               gate_signed(packedCtrl(29), resize(matrix10,32)) or
               gate_signed(packedCtrl(30), resize(matrix11,32)) or
               gate_signed(packedCtrl(31), resize(matrix12,32));
            MAC2req.mul2 <= commonMul2 or
               gate_signed(packedCtrl(32), resize(REG_IR1,32)) or
               gate_signed(packedCtrl(33), resize(-resize(REG_IR3,17),32)) or
               gate_signed(packedCtrl(34), signed(x"000000"&REG_RGBC(15 downto 8))) or
               gate_signed(packedCtrl(35), resize(REG_IR2,32));
            MAC2req.add <= gate_signed(packedCtrl(36), shift_left(resize(translateBank(1).data,45),12)) or
               gate_signed(packedCtrl(37), mac2Last) or
               gate_signed(packedCtrl(38), resize(shift_left(resize(signed(x"000000"&calcColor(15 downto 8)),48),16),45)) or
               gate_signed(packedCtrl(39), shift_left(resize(resize(REG_IR2,32),45),12)) or
               gate_signed(packedCtrl(40), shift_left(resize(translate1,45),12)) or
               gate_signed(packedCtrl(41), shift_left(resize(mac2_result,45),4)) or
               gate_signed(packedCtrl(42), fixed_gpl(REG_MAC2, shiftvalue(12)));
            MAC2fixed <= packedCtrl(43);
            MAC2req.sub <= packedCtrl(44);
            MAC2req.swap <= packedCtrl(45);
            MAC2req.saveShifted <= (packedCtrl(46) and cmdShift);
            MAC2req.useIR <= packedCtrl(47);
            MAC2req.IRshift <= (packedCtrl(47) and cmdShift);
            MAC2req.IRshiftFlag <= (packedCtrl(47) and cmdShift);
            MAC2req.satIR <= (packedCtrl(48) and cmdsatIR);
            MAC2req.satIRFlag <= (packedCtrl(48) and cmdsatIR);
            MAC2req.useResult <= packedCtrl(49);
            MAC2req.trigger <= packedCtrl(50);
            MAC3req.mul1 <= resize(matrixLane(2).data,32) or
               gate_signed(packedCtrl(28), resize(REG_IR3,32)) or
               gate_signed(packedCtrl(29), resize(matrix20,32)) or
               gate_signed(packedCtrl(30), resize(matrix21,32)) or
               gate_signed(packedCtrl(31), resize(matrix22,32));
            MAC3req.mul2 <= commonMul2 or
               gate_signed(packedCtrl(32), resize(REG_IR2,32)) or
               gate_signed(packedCtrl(33), resize(-resize(REG_IR1,17),32)) or
               gate_signed(packedCtrl(34), signed(x"000000"&REG_RGBC(23 downto 16))) or
               gate_signed(packedCtrl(35), resize(REG_IR3,32));
            MAC3req.add <= gate_signed(packedCtrl(36), shift_left(resize(translateBank(2).data,45),12)) or
               gate_signed(packedCtrl(37), mac3Last) or
               gate_signed(packedCtrl(38), resize(shift_left(resize(signed(x"000000"&calcColor(23 downto 16)),48),16),45)) or
               gate_signed(packedCtrl(39), shift_left(resize(resize(REG_IR3,32),45),12)) or
               gate_signed(packedCtrl(40), shift_left(resize(translate2,45),12)) or
               gate_signed(packedCtrl(41), shift_left(resize(mac3_result,45),4)) or
               gate_signed(packedCtrl(42), fixed_gpl(REG_MAC3, shiftvalue(12)));
            MAC3fixed <= packedCtrl(43);
            MAC3req.sub <= packedCtrl(44);
            MAC3req.swap <= packedCtrl(45);
            MAC3req.saveShifted <= (packedCtrl(46) and cmdShift);
            MAC3req.useIR <= packedCtrl(47);
            MAC3req.IRshift <= (packedCtrl(47) and cmdShift);
            MAC3req.IRshiftFlag <= packedCtrl(2) or
               (packedCtrl(51) and cmdShift);
            MAC3req.satIR <= (packedCtrl(48) and cmdsatIR);
            MAC3req.satIRFlag <= (packedCtrl(52) and cmdsatIR);
            MAC3req.useResult <= packedCtrl(49);
            MAC3req.trigger <= packedCtrl(50);

            -- push RGB from MAC
            if (pushRGBfromMAC = '1') then
               -- synthesis translate_off
               if gte_writeEna='1' and clk2xIndex='1' and to_integer(gte_writeAddr)>= 20
                  and to_integer(gte_writeAddr)<= 22 then
                  report "GTE ring simultaneous CPU/command pushRGBfromMAC" severity note;
               end if;
               -- synthesis translate_on
               rgbPendingAddr<=rgbHead; rgbPendingWE<='1';
               rgbValid<=rgbValid; rgbValid(to_integer(rgbHead))<='1';
               rgbHead<=ringNext3(rgbHead);
               if (mac1_result < 0) then
                  REG_FLAG(21) <= '1';
                  REG_RGB2(7 downto 0) <= (others => '0'); rgbPendingData(7 downto 0) <= (others => '0');
               elsif (unsigned(mac1_result(31 downto 4)) > 255) then
                  REG_FLAG(21) <= '1';
                  REG_RGB2(7 downto 0) <= (others => '1'); rgbPendingData(7 downto 0) <= (others => '1');
               else
                  REG_RGB2(7 downto 0) <= unsigned(mac1_result(11 downto 4)); rgbPendingData(7 downto 0) <= std_logic_vector(unsigned(mac1_result(11 downto 4)));
               end if;
               
               if (mac2_result < 0) then
                  REG_FLAG(20) <= '1';
                  REG_RGB2(15 downto 8) <= (others => '0'); rgbPendingData(15 downto 8) <= (others => '0');
               elsif (unsigned(mac2_result(31 downto 4)) > 255) then
                  REG_FLAG(20) <= '1';
                  REG_RGB2(15 downto 8) <= (others => '1'); rgbPendingData(15 downto 8) <= (others => '1');
               else
                  REG_RGB2(15 downto 8) <= unsigned(mac2_result(11 downto 4)); rgbPendingData(15 downto 8) <= std_logic_vector(unsigned(mac2_result(11 downto 4)));
               end if;
               
               if (mac3_result < 0) then
                  REG_FLAG(19) <= '1';
                  REG_RGB2(23 downto 16) <= (others => '0'); rgbPendingData(23 downto 16) <= (others => '0');
               elsif (unsigned(mac3_result(31 downto 4)) > 255) then
                  REG_FLAG(19) <= '1';
                  REG_RGB2(23 downto 16) <= (others => '1'); rgbPendingData(23 downto 16) <= (others => '1');
               else
                  REG_RGB2(23 downto 16) <= unsigned(mac3_result(11 downto 4)); rgbPendingData(23 downto 16) <= std_logic_vector(unsigned(mac3_result(11 downto 4)));
               end if;
               
               REG_RGB2(31 downto 24) <= REG_RGBC(31 downto 24); rgbPendingData(31 downto 24) <= std_logic_vector(REG_RGBC(31 downto 24));
               REG_RGB0 <= REG_RGB1; REG_RGB1 <= REG_RGB2;
            
            end if;
            
            -- set OTZ
            if (setOTZ = '1') then
               if (mac0_result < 0) then
                  REG_OTZ <= (others => '0');
                  REG_FLAG(18) <= '1'; REG_FLAG(31) <= '1';
               elsif (mac0_result(34 downto 12) > 16#FFFF#) then
                  REG_OTZ <= (others => '1');
                  REG_FLAG(18) <= '1'; REG_FLAG(31) <= '1';
               else
                  REG_OTZ <= unsigned(mac0_result(27 downto 12));
               end if;
            end if;
            
            -- push sz and start divide
            if (pushSZandDivide = '1') then
               -- synthesis translate_off
               if gte_writeEna='1' and clk2xIndex='1' and to_integer(gte_writeAddr)>= 16
                  and to_integer(gte_writeAddr)<= 19 then
                  report "GTE ring simultaneous CPU/command pushSZandDivide" severity note;
               end if;
               -- synthesis translate_on
               zPendingAddr<=zHead; zPendingWE<='1';
               zValid<=zValid; zValid(to_integer(zHead))<='1'; zHead<=zHead+1;
               div_trigger <= '1';
               div_lhs     <= unsigned(REG_H);
               if (mac3Shifted < 0) then
                  REG_FLAG(18) <= '1'; REG_FLAG(31) <= '1';
                  REG_SZ3      <= x"0000"; zPendingData <= x"0000";
                  div_rhs      <= x"0000";
               elsif (mac3Shifted > 16#FFFF#) then
                  REG_FLAG(18) <= '1'; REG_FLAG(31) <= '1';
                  REG_SZ3      <= x"FFFF"; zPendingData <= x"FFFF";
                  div_rhs      <= x"FFFF";
               else
                  REG_SZ3      <= unsigned(mac3Shifted(15 downto 0)); zPendingData <= std_logic_vector(unsigned(mac3Shifted(15 downto 0)));
                  div_rhs      <= unsigned(mac3Shifted(15 downto 0));
               end if;
               REG_SZ0 <= REG_SZ1; REG_SZ1 <= REG_SZ2; REG_SZ2 <= REG_SZ3;
            end if;
            
            -- push SXY
            if (pushSXY = '1') then
               -- synthesis translate_off
               if gte_writeEna='1' and clk2xIndex='1' and to_integer(gte_writeAddr)>= 12
                  and to_integer(gte_writeAddr)<= 15 then
                  report "GTE ring simultaneous CPU/command pushSXY" severity note;
               end if;
               -- synthesis translate_on
               xyPendingAddr<=xyHead; xyPendingWE<='1';
               xyValid<=xyValid; xyValid(to_integer(xyHead))<='1';
               xyHead<=ringNext3(xyHead);
               if (mac0Last(34 downto 16) < -1024) then
                  REG_SX2 <= to_signed(-1024, 16); xyPendingData(15 downto 0) <= std_logic_vector(to_signed(-1024, 16));
                  REG_FLAG(14) <= '1'; REG_FLAG(31) <= '1';
               elsif (mac0Last(34 downto 16) > 1023) then
                  REG_SX2 <= to_signed(1023, 16); xyPendingData(15 downto 0) <= std_logic_vector(to_signed(1023, 16));  
                  REG_FLAG(14) <= '1'; REG_FLAG(31) <= '1';                           
               else
                  REG_SX2 <= mac0Last(31 downto 16); xyPendingData(15 downto 0) <= std_logic_vector(mac0Last(31 downto 16));  
               end if;   
               if (mac0_result(34 downto 16) < -1024) then
                  REG_SY2 <= to_signed(-1024, 16); xyPendingData(31 downto 16) <= std_logic_vector(to_signed(-1024, 16));
                  REG_FLAG(13) <= '1'; REG_FLAG(31) <= '1';
               elsif (mac0_result(34 downto 16) > 1023) then
                  REG_SY2 <= to_signed(1023, 16); xyPendingData(31 downto 16) <= std_logic_vector(to_signed(1023, 16));   
                  REG_FLAG(13) <= '1'; REG_FLAG(31) <= '1';                           
               else
                  REG_SY2 <= mac0_result(31 downto 16); xyPendingData(31 downto 16) <= std_logic_vector(mac0_result(31 downto 16));  
               end if; 
               REG_SX0 <= REG_SX1; REG_SX1 <= REG_SX2;
               REG_SY0 <= REG_SY1; REG_SY1 <= REG_SY2;
            end if;
            
            -- writebacks
            if (mac0_writeback = '1') then REG_MAC0 <= mac0_result(31 downto 0); end if;
            if (mac1_writeback = '1') then REG_MAC1 <= mac1_result; end if;
            if (mac2_writeback = '1') then REG_MAC2 <= mac2_result; end if;
            if (mac3_writeback = '1') then REG_MAC3 <= mac3_result; end if;            
            
            if (ir0_writeback = '1') then REG_IR0 <= ir0_result; end if;
            if (ir1_writeback = '1') then REG_IR1 <= ir1_result; end if;
            if (ir2_writeback = '1') then REG_IR2 <= ir2_result; end if;
            if (ir3_writeback = '1') then REG_IR3 <= ir3_result; end if;
            
            -- flags
            if (flagMac0UF = '1') then REG_FLAG(15) <= '1'; REG_FLAG(31) <= '1'; end if;
            if (flagMac0OF = '1') then REG_FLAG(16) <= '1'; REG_FLAG(31) <= '1'; end if;            
            
            if (flagMac1UF = '1') then REG_FLAG(27) <= '1'; REG_FLAG(31) <= '1'; end if;
            if (flagMac1OF = '1') then REG_FLAG(30) <= '1'; REG_FLAG(31) <= '1'; end if;
            
            if (flagMac2UF = '1') then REG_FLAG(26) <= '1'; REG_FLAG(31) <= '1'; end if;
            if (flagMac2OF = '1') then REG_FLAG(29) <= '1'; REG_FLAG(31) <= '1'; end if;
            
            if (flagMac3UF = '1') then REG_FLAG(25) <= '1'; REG_FLAG(31) <= '1'; end if;
            if (flagMac3OF = '1') then REG_FLAG(28) <= '1'; REG_FLAG(31) <= '1'; end if;
            
            if (flagIR0 = '1') then REG_FLAG(12) <= '1'; end if;
            if (flagIR1 = '1') then REG_FLAG(24) <= '1'; REG_FLAG(31) <= '1'; end if;
            if (flagIR2 = '1') then REG_FLAG(23) <= '1'; REG_FLAG(31) <= '1'; end if;
            if (flagIR3 = '1') then REG_FLAG(22) <= '1'; end if;
            
            if (div_Error = '1') then REG_FLAG(17) <= '1'; REG_FLAG(31) <= '1'; end if;
         
         end if;
         
         state <= nextState;
         calcStep <= nextStep;
         -- Align microprogram blocks to 1/2/4/8/16/32-word boundaries.
         -- The base and step have disjoint set bits; OR replaces address addition.
         romIndex := microIndex(nextState);
         romAddr := x"FF";
         if (std_logic_vector(to_unsigned(nextStep,6)) and romIndex(13 downto 8)) = "000000" then
            romAddr := unsigned(romIndex(7 downto 0)) or to_unsigned(nextStep,8);
         end if;
         wideMicroWord <= microROM(to_integer(romAddr));
         wideCtrlWord <= packedCtrlROM(to_integer(romAddr));
      end if;
   end process;
   
   -- processing units
   igte_mac0 : entity work.gte_mac0
   port map
   (
      clk2x          => clk2x,         
      MAC0req        => MAC0req,       
      mac0_result    => mac0_result,   
      mac0_writeback => mac0_writeback,
      ir_result      => ir0_result,   
      ir_writeback   => ir0_writeback,
      mac0Last       => mac0Last,
      flagMac0UF     => flagMac0UF,
      flagMac0OF     => flagMac0OF,
      flagIR         => flagIR0
   );
   
   igte_mac1 : entity work.gte_mac123_precomputed
   port map
   (
      clk2x          => clk2x,         
      MACreq         => MAC1req,
      precomputed    => MAC1fixed,       
      mac_result     => mac1_result,   
      mac_writeback  => mac1_writeback,
      ir_result      => ir1_result,   
      ir_writeback   => ir1_writeback,
      macLast        => mac1Last,
      flagMacUF      => flagMac1UF,
      flagMacOF      => flagMac1OF,
      flagIR         => flagIR1
   );
   
   igte_mac2 : entity work.gte_mac123_precomputed
   port map
   (
      clk2x          => clk2x,         
      MACreq         => MAC2req,
      precomputed    => MAC2fixed,       
      mac_result     => mac2_result,   
      mac_writeback  => mac2_writeback,
      ir_result      => ir2_result,   
      ir_writeback   => ir2_writeback,
      macLast        => mac2Last,
      flagMacUF      => flagMac2UF,
      flagMacOF      => flagMac2OF,
      flagIR         => flagIR2
   );
   
   igte_mac3 : entity work.gte_mac123_precomputed
   port map
   (
      clk2x          => clk2x,         
      MACreq         => MAC3req,
      precomputed    => MAC3fixed,       
      mac_result     => mac3_result,   
      mac_writeback  => mac3_writeback,
      ir_result      => ir3_result,   
      ir_writeback   => ir3_writeback,
      macLast        => mac3Last,
      macShifted     => mac3Shifted,
      flagMacUF      => flagMac3UF,
      flagMacOF      => flagMac3OF,
      flagIR         => flagIR3
   );
   
   igte_UNRDivide : entity work.gte_UNRDivide
   port map
   (
      clk2x          => clk2x,        
      trigger        => div_trigger,
      lhs            => div_lhs,    
      rhs            => div_rhs,    
      result         => div_result, 
      divError       => div_Error  
   );

--##############################################################
--############################### savestates
--##############################################################

   process (clk2x)
   begin
      if (rising_edge(clk2x)) then
      
         SSreadAddr <= SS_Adr;
      
         case (to_integer(SSreadAddr)) is
            when 00 => SS_readData <= std_logic_vector(REG_V0Y & REG_V0X);       
            when 01 => SS_readData <= std_logic_vector(resize(REG_V0Z, 32));     
            when 02 => SS_readData <= std_logic_vector(REG_V1Y & REG_V1X);       
            when 03 => SS_readData <= std_logic_vector(resize(REG_V1Z, 32));     
            when 04 => SS_readData <= std_logic_vector(REG_V2Y & REG_V2X);       
            when 05 => SS_readData <= std_logic_vector(resize(REG_V2Z, 32));     
            when 06 => SS_readData <= std_logic_vector(REG_RGBC);                
            when 07 => SS_readData <= std_logic_vector(x"0000" & REG_OTZ);       
            when 08 => SS_readData <= std_logic_vector(resize(REG_IR0, 32));     
            when 09 => SS_readData <= std_logic_vector(resize(REG_IR1, 32));     
            when 10 => SS_readData <= std_logic_vector(resize(REG_IR2, 32));     
            when 11 => SS_readData <= std_logic_vector(resize(REG_IR3, 32));     
            when 12 => SS_readData <= std_logic_vector(REG_SY0 & REG_SX0);       
            when 13 => SS_readData <= std_logic_vector(REG_SY1 & REG_SX1);       
            when 14 => SS_readData <= std_logic_vector(REG_SY2 & REG_SX2);       
            when 15 => SS_readData <= x"00000000";       
            when 16 => SS_readData <= std_logic_vector(x"0000" & REG_SZ0);       
            when 17 => SS_readData <= std_logic_vector(x"0000" & REG_SZ1);       
            when 18 => SS_readData <= std_logic_vector(x"0000" & REG_SZ2);       
            when 19 => SS_readData <= std_logic_vector(x"0000" & REG_SZ3);       
            when 20 => SS_readData <= std_logic_vector(REG_RGB0);                
            when 21 => SS_readData <= std_logic_vector(REG_RGB1);                
            when 22 => SS_readData <= std_logic_vector(REG_RGB2);                
            when 23 => SS_readData <= std_logic_vector(REG_RES1);                
            when 24 => SS_readData <= std_logic_vector(REG_MAC0);                
            when 25 => SS_readData <= std_logic_vector(REG_MAC1);                
            when 26 => SS_readData <= std_logic_vector(REG_MAC2);                
            when 27 => SS_readData <= std_logic_vector(REG_MAC3);                
            when 28 => SS_readData <= std_logic_vector(x"0000" & '0' & REG_IRGB);
            when 29 => SS_readData <= std_logic_vector(x"0000" & '0' & REG_ORGB);
            when 30 => SS_readData <= std_logic_vector(REG_LZCS);                
            when 31 => SS_readData <= std_logic_vector(REG_LZCR);                
            when 32 => SS_readData <= std_logic_vector(REG_RT12 & REG_RT11);     
            when 33 => SS_readData <= std_logic_vector(REG_RT21 & REG_RT13);     
            when 34 => SS_readData <= std_logic_vector(REG_RT23 & REG_RT22);     
            when 35 => SS_readData <= std_logic_vector(REG_RT32 & REG_RT31);     
            when 36 => SS_readData <= std_logic_vector(resize(REG_RT33, 32));    
            when 37 => SS_readData <= std_logic_vector(REG_TR0);                 
            when 38 => SS_readData <= std_logic_vector(REG_TR1);                 
            when 39 => SS_readData <= std_logic_vector(REG_TR2);                 
            when 40 => SS_readData <= std_logic_vector(REG_LL12 & REG_LL11);     
            when 41 => SS_readData <= std_logic_vector(REG_LL21 & REG_LL13);     
            when 42 => SS_readData <= std_logic_vector(REG_LL23 & REG_LL22);     
            when 43 => SS_readData <= std_logic_vector(REG_LL32 & REG_LL31);     
            when 44 => SS_readData <= std_logic_vector(resize(REG_LL33, 32));    
            when 45 => SS_readData <= std_logic_vector(REG_BK0);                 
            when 46 => SS_readData <= std_logic_vector(REG_BK1);                 
            when 47 => SS_readData <= std_logic_vector(REG_BK2);                 
            when 48 => SS_readData <= std_logic_vector(REG_LC12 & REG_LC11);     
            when 49 => SS_readData <= std_logic_vector(REG_LC21 & REG_LC13);     
            when 50 => SS_readData <= std_logic_vector(REG_LC23 & REG_LC22);     
            when 51 => SS_readData <= std_logic_vector(REG_LC32 & REG_LC31);     
            when 52 => SS_readData <= std_logic_vector(resize(REG_LC33, 32));    
            when 53 => SS_readData <= std_logic_vector(REG_FC0);                 
            when 54 => SS_readData <= std_logic_vector(REG_FC1);                 
            when 55 => SS_readData <= std_logic_vector(REG_FC2);                 
            when 56 => SS_readData <= std_logic_vector(REG_OFX);                 
            when 57 => SS_readData <= std_logic_vector(REG_OFY);                 
            when 58 => SS_readData <= std_logic_vector(resize(REG_H, 32));       
            when 59 => SS_readData <= std_logic_vector(resize(REG_DQA, 32));     
            when 60 => SS_readData <= std_logic_vector(REG_DQB);                 
            when 61 => SS_readData <= std_logic_vector(resize(REG_ZSF3, 32));    
            when 62 => SS_readData <= std_logic_vector(resize(REG_ZSF4, 32));    
            when 63 => SS_readData <= std_logic_vector(REG_FLAG);                
            when others => null;
         end case;

      end if;
   end process;

   process (clk1x)
   begin
      if (rising_edge(clk1x)) then
      
         SS_idle <= '0';
         if (boot_tap_gte_busy = '0' and gte_cmdEna = '0' and gte_readEna = '0' and gte_writeEna_in = '0') then
            SS_idle <= '1';
         end if;
         
         SSrden <= SS_rden;
         if (SSrden = '1') then
            SS_DataRead <= SS_readData;
         end if;
      
      end if;
   end process;
   
   -- synthesis translate_off
   
   goutput : if 1 = 1 generate
      signal outputCount         : integer := 0;
   begin
   
      process
         file outfile            : text;
         variable f_status       : FILE_OPEN_STATUS;
         variable line_out       : line;
         variable regcheck       : integer range 0 to 3; 
         variable busy_1         : std_logic := '0'; 
         variable gte_writeEna_1 : std_logic := '0';
         variable gte_readEna_1  : std_logic := '0';
         variable gte_cmdEna_1   : std_logic := '0';
         
         variable outputCountNew : integer;
         
         variable var_V0X   : signed(15 downto 0)   := (others => '0');
         variable var_V0Y   : signed(15 downto 0)   := (others => '0');
         variable var_V0Z   : signed(15 downto 0)   := (others => '0');
         variable var_V1X   : signed(15 downto 0)   := (others => '0');
         variable var_V1Y   : signed(15 downto 0)   := (others => '0');
         variable var_V1Z   : signed(15 downto 0)   := (others => '0');
         variable var_V2X   : signed(15 downto 0)   := (others => '0');
         variable var_V2Y   : signed(15 downto 0)   := (others => '0');
         variable var_V2Z   : signed(15 downto 0)   := (others => '0');
         variable var_RGBC  : unsigned(31 downto 0) := (others => '0');
         variable var_OTZ   : unsigned(15 downto 0) := (others => '0');
         variable var_IR0   : signed(15 downto 0)   := (others => '0');
         variable var_IR1   : signed(15 downto 0)   := (others => '0');
         variable var_IR2   : signed(15 downto 0)   := (others => '0');
         variable var_IR3   : signed(15 downto 0)   := (others => '0');
         variable var_SX0   : signed(15 downto 0)   := (others => '0');
         variable var_SY0   : signed(15 downto 0)   := (others => '0');
         variable var_SX1   : signed(15 downto 0)   := (others => '0');
         variable var_SY1   : signed(15 downto 0)   := (others => '0');
         variable var_SX2   : signed(15 downto 0)   := (others => '0');
         variable var_SY2   : signed(15 downto 0)   := (others => '0');
         variable var_SZ0   : unsigned(15 downto 0) := (others => '0');
         variable var_SZ1   : unsigned(15 downto 0) := (others => '0');
         variable var_SZ2   : unsigned(15 downto 0) := (others => '0');
         variable var_SZ3   : unsigned(15 downto 0) := (others => '0');
         variable var_RGB0  : unsigned(31 downto 0) := (others => '0');
         variable var_RGB1  : unsigned(31 downto 0) := (others => '0');
         variable var_RGB2  : unsigned(31 downto 0) := (others => '0');
         variable var_RES1  : unsigned(31 downto 0) := (others => '0');
         variable var_MAC0  : signed(31 downto 0)   := (others => '0');
         variable var_MAC1  : signed(31 downto 0)   := (others => '0');
         variable var_MAC2  : signed(31 downto 0)   := (others => '0');
         variable var_MAC3  : signed(31 downto 0)   := (others => '0');
         variable var_IRGB  : unsigned(14 downto 0) := (others => '0');
         variable var_ORGB  : unsigned(14 downto 0) := (others => '0');
         variable var_LZCS  : signed(31 downto 0)   := (others => '0');
         variable var_LZCR  : signed(31 downto 0)   := (others => '0');
         variable var_RT11  : signed(15 downto 0)   := (others => '0');
         variable var_RT12  : signed(15 downto 0)   := (others => '0');
         variable var_RT13  : signed(15 downto 0)   := (others => '0');
         variable var_RT21  : signed(15 downto 0)   := (others => '0');
         variable var_RT22  : signed(15 downto 0)   := (others => '0');
         variable var_RT23  : signed(15 downto 0)   := (others => '0');
         variable var_RT31  : signed(15 downto 0)   := (others => '0');
         variable var_RT32  : signed(15 downto 0)   := (others => '0');
         variable var_RT33  : signed(15 downto 0)   := (others => '0');
         variable var_TR0   : unsigned(31 downto 0) := (others => '0');
         variable var_TR1   : unsigned(31 downto 0) := (others => '0');
         variable var_TR2   : unsigned(31 downto 0) := (others => '0');
         variable var_LL11  : signed(15 downto 0)   := (others => '0');
         variable var_LL12  : signed(15 downto 0)   := (others => '0');
         variable var_LL13  : signed(15 downto 0)   := (others => '0');
         variable var_LL21  : signed(15 downto 0)   := (others => '0');
         variable var_LL22  : signed(15 downto 0)   := (others => '0');
         variable var_LL23  : signed(15 downto 0)   := (others => '0');
         variable var_LL31  : signed(15 downto 0)   := (others => '0');
         variable var_LL32  : signed(15 downto 0)   := (others => '0');
         variable var_LL33  : signed(15 downto 0)   := (others => '0');
         variable var_BK0   : unsigned(31 downto 0) := (others => '0');
         variable var_BK1   : unsigned(31 downto 0) := (others => '0');
         variable var_BK2   : unsigned(31 downto 0) := (others => '0');
         variable var_LC11  : signed(15 downto 0)   := (others => '0');
         variable var_LC12  : signed(15 downto 0)   := (others => '0');
         variable var_LC13  : signed(15 downto 0)   := (others => '0');
         variable var_LC21  : signed(15 downto 0)   := (others => '0');
         variable var_LC22  : signed(15 downto 0)   := (others => '0');
         variable var_LC23  : signed(15 downto 0)   := (others => '0');
         variable var_LC31  : signed(15 downto 0)   := (others => '0');
         variable var_LC32  : signed(15 downto 0)   := (others => '0');
         variable var_LC33  : signed(15 downto 0)   := (others => '0');
         variable var_FC0   : unsigned(31 downto 0) := (others => '0');
         variable var_FC1   : unsigned(31 downto 0) := (others => '0');
         variable var_FC2   : unsigned(31 downto 0) := (others => '0');
         variable var_OFX   : unsigned(31 downto 0) := (others => '0');
         variable var_OFY   : unsigned(31 downto 0) := (others => '0');
         variable var_H     : signed(15 downto 0)   := (others => '0');
         variable var_DQA   : signed(15 downto 0)   := (others => '0');
         variable var_DQB   : unsigned(31 downto 0) := (others => '0');
         variable var_ZSF3  : signed(15 downto 0)   := (others => '0');
         variable var_ZSF4  : signed(15 downto 0)   := (others => '0');
         variable var_FLAG  : unsigned(31 downto 0) := (others => '0');
         
      begin
   
         file_open(f_status, outfile, "R:\\debug_gte_sim.txt", write_mode);
         file_close(outfile);
         
         file_open(f_status, outfile, "R:\\debug_gte_sim.txt", append_mode);
         
         while (true) loop
            
            wait until rising_edge(clk2x);
                        
            outputCountNew := outputCount;
                        
            regcheck := 0;
            
            if (gte_writeEna_1 = '1') then
               regcheck := 2;
            end if;
            
            if (boot_tap_gte_busy = '0' and busy_1 = '1') then
               regcheck := 3;
            end if;

            if (regcheck > 0) then
               if (var_V0X  /= REG_V0X or var_V0Y  /= REG_V0Y  ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("00 ")); write(line_out, to_hstring(std_logic_vector(REG_V0Y & REG_V0X)));        outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_V0X  := REG_V0X ; var_V0Y  := REG_V0Y ; end if;
               if (var_V0Z  /= REG_V0Z                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("01 ")); write(line_out, to_hstring(std_logic_vector(resize(REG_V0Z, 32))));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_V0Z  := REG_V0Z ; end if;
               if (var_V1X  /= REG_V1X or var_V1Y  /= REG_V1Y  ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("02 ")); write(line_out, to_hstring(std_logic_vector(REG_V1Y & REG_V1X)));        outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_V1X  := REG_V1X ; var_V1Y  := REG_V1Y ; end if;
               if (var_V1Z  /= REG_V1Z                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("03 ")); write(line_out, to_hstring(std_logic_vector(resize(REG_V1Z, 32))));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_V1Z  := REG_V1Z ; end if;
               if (var_V2X  /= REG_V2X or var_V2Y  /= REG_V2Y  ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("04 ")); write(line_out, to_hstring(std_logic_vector(REG_V2Y & REG_V2X)));        outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_V2X  := REG_V2X ; var_V2Y  := REG_V2Y ; end if;
               if (var_V2Z  /= REG_V2Z                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("05 ")); write(line_out, to_hstring(std_logic_vector(resize(REG_V2Z, 32))));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_V2Z  := REG_V2Z ; end if;
               if (var_RGBC /= REG_RGBC                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("06 ")); write(line_out, to_hstring(std_logic_vector(REG_RGBC)));                 outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_RGBC := REG_RGBC; end if;
               if (var_OTZ  /= REG_OTZ                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("07 ")); write(line_out, to_hstring(std_logic_vector(x"0000" & REG_OTZ)));        outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_OTZ  := REG_OTZ ; end if;
               if (var_IR0  /= REG_IR0                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("08 ")); write(line_out, to_hstring(std_logic_vector(resize(REG_IR0, 32))));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_IR0  := REG_IR0 ; end if;
               if (var_IR1  /= REG_IR1                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("09 ")); write(line_out, to_hstring(std_logic_vector(resize(REG_IR1, 32))));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_IR1  := REG_IR1 ; end if;
               if (var_IR2  /= REG_IR2                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("10 ")); write(line_out, to_hstring(std_logic_vector(resize(REG_IR2, 32))));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_IR2  := REG_IR2 ; end if;
               if (var_IR3  /= REG_IR3                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("11 ")); write(line_out, to_hstring(std_logic_vector(resize(REG_IR3, 32))));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_IR3  := REG_IR3 ; end if;
               if (var_SX0  /= REG_SX0 or var_SY0  /= REG_SY0  ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("12 ")); write(line_out, to_hstring(std_logic_vector(REG_SY0 & REG_SX0)));        outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_SX0  := REG_SX0 ; var_SY0  := REG_SY0 ; end if;
               if (var_SX1  /= REG_SX1 or var_SY1  /= REG_SY1  ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("13 ")); write(line_out, to_hstring(std_logic_vector(REG_SY1 & REG_SX1)));        outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_SX1  := REG_SX1 ; var_SY1  := REG_SY1 ; end if;
               if (var_SX2  /= REG_SX2 or var_SY2  /= REG_SY2  ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("14 ")); write(line_out, to_hstring(std_logic_vector(REG_SY2 & REG_SX2)));        outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_SX2  := REG_SX2 ; var_SY2  := REG_SY2 ; end if;
               if (var_SZ0  /= REG_SZ0                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("16 ")); write(line_out, to_hstring(std_logic_vector(x"0000" & REG_SZ0)));        outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_SZ0  := REG_SZ0 ; end if;
               if (var_SZ1  /= REG_SZ1                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("17 ")); write(line_out, to_hstring(std_logic_vector(x"0000" & REG_SZ1)));        outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_SZ1  := REG_SZ1 ; end if;
               if (var_SZ2  /= REG_SZ2                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("18 ")); write(line_out, to_hstring(std_logic_vector(x"0000" & REG_SZ2)));        outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_SZ2  := REG_SZ2 ; end if;
               if (var_SZ3  /= REG_SZ3                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("19 ")); write(line_out, to_hstring(std_logic_vector(x"0000" & REG_SZ3)));        outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_SZ3  := REG_SZ3 ; end if;
               if (var_RGB0 /= REG_RGB0                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("20 ")); write(line_out, to_hstring(std_logic_vector(REG_RGB0)));                 outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_RGB0 := REG_RGB0; end if;
               if (var_RGB1 /= REG_RGB1                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("21 ")); write(line_out, to_hstring(std_logic_vector(REG_RGB1)));                 outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_RGB1 := REG_RGB1; end if;
               if (var_RGB2 /= REG_RGB2                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("22 ")); write(line_out, to_hstring(std_logic_vector(REG_RGB2)));                 outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_RGB2 := REG_RGB2; end if;
               if (var_RES1 /= REG_RES1                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("23 ")); write(line_out, to_hstring(std_logic_vector(REG_RES1)));                 outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_RES1 := REG_RES1; end if;
               if (var_MAC0 /= REG_MAC0                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("24 ")); write(line_out, to_hstring(std_logic_vector(REG_MAC0)));                 outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_MAC0 := REG_MAC0; end if;
               if (var_MAC1 /= REG_MAC1                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("25 ")); write(line_out, to_hstring(std_logic_vector(REG_MAC1)));                 outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_MAC1 := REG_MAC1; end if;
               if (var_MAC2 /= REG_MAC2                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("26 ")); write(line_out, to_hstring(std_logic_vector(REG_MAC2)));                 outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_MAC2 := REG_MAC2; end if;
               if (var_MAC3 /= REG_MAC3                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("27 ")); write(line_out, to_hstring(std_logic_vector(REG_MAC3)));                 outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_MAC3 := REG_MAC3; end if;
               if (var_IRGB /= REG_IRGB                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("28 ")); write(line_out, to_hstring(std_logic_vector(x"0000" & '0' & REG_IRGB))); outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_IRGB := REG_IRGB; end if;
               if (var_ORGB /= REG_ORGB                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("29 ")); write(line_out, to_hstring(std_logic_vector(x"0000" & '0' & REG_ORGB))); outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_ORGB := REG_ORGB; end if;
               if (var_LZCS /= REG_LZCS                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("30 ")); write(line_out, to_hstring(std_logic_vector(REG_LZCS)));                 outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_LZCS := REG_LZCS; end if;
               if (var_LZCR /= REG_LZCR                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("31 ")); write(line_out, to_hstring(std_logic_vector(REG_LZCR)));                 outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_LZCR := REG_LZCR; end if;
               if (var_RT11 /= REG_RT11 or var_RT12 /= REG_RT12) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("32 ")); write(line_out, to_hstring(std_logic_vector(REG_RT12 & REG_RT11)));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_RT11 := REG_RT11; var_RT12 := REG_RT12; end if;
               if (var_RT13 /= REG_RT13 or var_RT21 /= REG_RT21) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("33 ")); write(line_out, to_hstring(std_logic_vector(REG_RT21 & REG_RT13)));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_RT13 := REG_RT13; var_RT21 := REG_RT21; end if;
               if (var_RT22 /= REG_RT22 or var_RT23 /= REG_RT23) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("34 ")); write(line_out, to_hstring(std_logic_vector(REG_RT23 & REG_RT22)));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_RT22 := REG_RT22; var_RT23 := REG_RT23; end if;
               if (var_RT31 /= REG_RT31 or var_RT32 /= REG_RT32) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("35 ")); write(line_out, to_hstring(std_logic_vector(REG_RT32 & REG_RT31)));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_RT31 := REG_RT31; var_RT32 := REG_RT32; end if;
               if (var_RT33 /= REG_RT33                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("36 ")); write(line_out, to_hstring(std_logic_vector(resize(REG_RT33, 32))));     outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_RT33 := REG_RT33; end if;
               if (var_TR0  /= REG_TR0                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("37 ")); write(line_out, to_hstring(std_logic_vector(REG_TR0)));                  outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_TR0  := REG_TR0 ; end if;
               if (var_TR1  /= REG_TR1                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("38 ")); write(line_out, to_hstring(std_logic_vector(REG_TR1)));                  outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_TR1  := REG_TR1 ; end if;
               if (var_TR2  /= REG_TR2                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("39 ")); write(line_out, to_hstring(std_logic_vector(REG_TR2)));                  outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_TR2  := REG_TR2 ; end if;
               if (var_LL11 /= REG_LL11 or var_LL12 /= REG_LL12) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("40 ")); write(line_out, to_hstring(std_logic_vector(REG_LL12 & REG_LL11)));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_LL11 := REG_LL11; var_LL12 := REG_LL12; end if;
               if (var_LL13 /= REG_LL13 or var_LL21 /= REG_LL21) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("41 ")); write(line_out, to_hstring(std_logic_vector(REG_LL21 & REG_LL13)));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_LL13 := REG_LL13; var_LL21 := REG_LL21; end if;
               if (var_LL22 /= REG_LL22 or var_LL23 /= REG_LL23) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("42 ")); write(line_out, to_hstring(std_logic_vector(REG_LL23 & REG_LL22)));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_LL22 := REG_LL22; var_LL23 := REG_LL23; end if;
               if (var_LL31 /= REG_LL31 or var_LL32 /= REG_LL32) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("43 ")); write(line_out, to_hstring(std_logic_vector(REG_LL32 & REG_LL31)));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_LL31 := REG_LL31; var_LL32 := REG_LL32; end if;
               if (var_LL33 /= REG_LL33                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("44 ")); write(line_out, to_hstring(std_logic_vector(resize(REG_LL33, 32))));     outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_LL33 := REG_LL33; end if;
               if (var_BK0  /= REG_BK0                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("45 ")); write(line_out, to_hstring(std_logic_vector(REG_BK0)));                  outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_BK0  := REG_BK0 ; end if;
               if (var_BK1  /= REG_BK1                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("46 ")); write(line_out, to_hstring(std_logic_vector(REG_BK1)));                  outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_BK1  := REG_BK1 ; end if;
               if (var_BK2  /= REG_BK2                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("47 ")); write(line_out, to_hstring(std_logic_vector(REG_BK2)));                  outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_BK2  := REG_BK2 ; end if;
               if (var_LC11 /= REG_LC11 or var_LC12 /= REG_LC12) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("48 ")); write(line_out, to_hstring(std_logic_vector(REG_LC12 & REG_LC11)));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_LC11 := REG_LC11; var_LC12 := REG_LC12; end if;
               if (var_LC13 /= REG_LC13 or var_LC21 /= REG_LC21) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("49 ")); write(line_out, to_hstring(std_logic_vector(REG_LC21 & REG_LC13)));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_LC13 := REG_LC13; var_LC21 := REG_LC21; end if;
               if (var_LC22 /= REG_LC22 or var_LC23 /= REG_LC23) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("50 ")); write(line_out, to_hstring(std_logic_vector(REG_LC23 & REG_LC22)));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_LC22 := REG_LC22; var_LC23 := REG_LC23; end if;
               if (var_LC31 /= REG_LC31 or var_LC32 /= REG_LC32) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("51 ")); write(line_out, to_hstring(std_logic_vector(REG_LC32 & REG_LC31)));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_LC31 := REG_LC31; var_LC32 := REG_LC32; end if;
               if (var_LC33 /= REG_LC33                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("52 ")); write(line_out, to_hstring(std_logic_vector(resize(REG_LC33, 32))));     outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_LC33 := REG_LC33; end if;
               if (var_FC0  /= REG_FC0                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("53 ")); write(line_out, to_hstring(std_logic_vector(REG_FC0)));                  outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_FC0  := REG_FC0 ; end if;
               if (var_FC1  /= REG_FC1                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("54 ")); write(line_out, to_hstring(std_logic_vector(REG_FC1)));                  outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_FC1  := REG_FC1 ; end if;
               if (var_FC2  /= REG_FC2                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("55 ")); write(line_out, to_hstring(std_logic_vector(REG_FC2)));                  outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_FC2  := REG_FC2 ; end if;
               if (var_OFX  /= REG_OFX                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("56 ")); write(line_out, to_hstring(std_logic_vector(REG_OFX)));                  outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_OFX  := REG_OFX ; end if;
               if (var_OFY  /= REG_OFY                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("57 ")); write(line_out, to_hstring(std_logic_vector(REG_OFY)));                  outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_OFY  := REG_OFY ; end if;
               if (var_H    /= REG_H                           ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("58 ")); write(line_out, to_hstring(std_logic_vector(resize(REG_H, 32))));        outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_H    := REG_H   ; end if;
               if (var_DQA  /= REG_DQA                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("59 ")); write(line_out, to_hstring(std_logic_vector(resize(REG_DQA, 32))));      outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_DQA  := REG_DQA ; end if;
               if (var_DQB  /= REG_DQB                         ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("60 ")); write(line_out, to_hstring(std_logic_vector(REG_DQB)));                  outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_DQB  := REG_DQB ; end if;
               if (var_ZSF3 /= REG_ZSF3                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("61 ")); write(line_out, to_hstring(std_logic_vector(resize(REG_ZSF3, 32))));     outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_ZSF3 := REG_ZSF3; end if;
               if (var_ZSF4 /= REG_ZSF4                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("62 ")); write(line_out, to_hstring(std_logic_vector(resize(REG_ZSF4, 32))));     outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_ZSF4 := REG_ZSF4; end if;
               if (var_FLAG /= REG_FLAG                        ) then if (regcheck = 2) then write(line_out, string'("WRITE REG: ")); end if; if (regcheck = 3) then write(line_out, string'("COMMAND REG: ")); end if; write(line_out, string'("63 ")); write(line_out, to_hstring(std_logic_vector(REG_FLAG)));                 outputCountNew := outputCountNew + 1; writeline(outfile, line_out); var_FLAG := REG_FLAG; end if;
            end if;
            
            if (gte_cmdEna_1 = '1') then
               write(line_out, string'("COMMAND: 00 ")); 
               write(line_out, to_hstring(gte_cmdData));
               writeline(outfile, line_out);
               outputCountNew := outputCountNew + 1;
            end if;
            
            if (gte_writeEna = '1' and clk2xIndex = '1') then
               write(line_out, string'("REG IN: "));
               if (gte_writeAddr < 10) then
                  write(line_out, string'("0"));
               end if;
               write(line_out, to_integer(gte_writeAddr));
               write(line_out, string'(" "));
               write(line_out, to_hstring(gte_writeData));
               writeline(outfile, line_out);
               outputCountNew := outputCountNew + 1;
            end if;
            
            if (gte_readEna_1 = '1') then
               write(line_out, string'("REG READ: "));
               if (gte_readAddr < 10) then
                  write(line_out, string'("0"));
               end if;
               write(line_out, to_integer(gte_readAddr));
               write(line_out, string'(" "));
               write(line_out, to_hstring(gte_readData));
               writeline(outfile, line_out);
               outputCountNew := outputCountNew + 1;
            end if;
            
            busy_1 := boot_tap_gte_busy;
            gte_writeEna_1 := gte_writeEna and clk2xIndex;
            gte_cmdEna_1   := gte_cmdEna and clk2xIndex;
            gte_readEna_1  := gte_readEna and clk2xIndex; 
            
            outputCount <= outputCountNew;
            
         end loop;
         
      end process;
   
   end generate goutput;
   
   -- synthesis translate_on

end architecture;





