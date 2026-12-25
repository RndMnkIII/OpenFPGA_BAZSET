library IEEE;
use IEEE.std_logic_1164.all;  
use IEEE.numeric_std.all; 
use STD.textio.all;

library mem;
library altera_mf;
use altera_mf.altera_mf_components.all;

entity spu is
   port 
   (
      boot_debug : out std_logic_vector(127 downto 0) := (others => '0');
      clk1x                : in  std_logic;
      clk2x                : in  std_logic;
      clk2xIndex           : in  std_logic;
      ce                   : in  std_logic;
      reset                : in  std_logic;
      
      SPUon                : in  std_logic;
      SPUIRQTrigger        : in  std_logic;
      useSDRAM             : in  std_logic;
      REPRODUCIBLESPUIRQ   : in  std_logic;
      REPRODUCIBLESPUDMA   : in  std_logic;
      REVERBOFF            : in  std_logic;
      
      cpuPaused            : in  std_logic;
      
      spu_tick             : out std_logic := '0';
      cd_left              : in  signed(15 downto 0);
      cd_right             : in  signed(15 downto 0);
      
      irqOut               : out std_logic := '0';
      
      sound_timeout        : out std_logic := '0';
      
      sound_out_left       : out std_logic_vector(15 downto 0) := (others => '0');
      sound_out_right      : out std_logic_vector(15 downto 0) := (others => '0');
      pocket_audio_tick : out std_logic := '0';
      
      bus_addr             : in  unsigned(9 downto 0); 
      bus_dataWrite        : in  std_logic_vector(15 downto 0);
      bus_read             : in  std_logic;
      bus_write            : in  std_logic;
      bus_dataRead         : out std_logic_vector(15 downto 0);
      
      spu_dmaRequest       : out std_logic;
      dma_read             : in  std_logic;
      dma_readdata         : out std_logic_vector(15 downto 0);     
      dma_write            : in  std_logic;
      dma_writedata        : in  std_logic_vector(15 downto 0);
      
      -- SDRAM interface        
      sdram_dataWrite      : out std_logic_vector(31 downto 0);
      sdram_Adr            : out std_logic_vector(18 downto 0);
      sdram_be             : out std_logic_vector(3 downto 0);
      sdram_rnw            : out std_logic;
      sdram_ena            : out std_logic;
      sdram_dataRead       : in  std_logic_vector(31 downto 0);
      sdram_done           : in  std_logic;
      
      -- DDR3 interface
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
      
      -- savestates
      SS_reset             : in  std_logic;
      loading_savestate    : in  std_logic;
      SS_DataWrite         : in  std_logic_vector(31 downto 0);
      SS_Adr               : in  unsigned(8 downto 0);
      SS_wren              : in  std_logic;
      SS_rden              : in  std_logic;
      SS_DataRead          : out std_logic_vector(31 downto 0);
      SS_idle              : out std_logic;
      
      SS_RAM_dataWrite     : in  std_logic_vector(15 downto 0);
      SS_RAM_Adr           : in  std_logic_vector(18 downto 0);
      SS_RAM_request       : in  std_logic;
      SS_RAM_rnw           : in  std_logic;
      SS_RAM_dataRead      : out std_logic_vector(15 downto 0);
      SS_RAM_done          : out std_logic
   );
end entity;

architecture arch of spu is

   type t_shared_spu_mul_operand is array (0 to 1) of signed(16 downto 0);
   type t_shared_spu_mul_b is array (0 to 1) of signed(15 downto 0);
   type t_shared_spu_mul_product is array (0 to 1) of signed(32 downto 0);
   signal shared_mul_a:t_shared_spu_mul_operand;
   signal shared_mul_b:t_shared_spu_mul_b;
   signal shared_mul_p:t_shared_spu_mul_product;
   -- Separate 16x16 pitch lane; VOICEREGS read no longer reaches ADPCM feedback.
   signal pitch_mul_p:unsigned(31 downto 0);
   attribute multstyle:string;
   attribute multstyle of pitch_mul_p:signal is "dsp";
   attribute keep:boolean;
   attribute keep of pitch_mul_p:signal is true;
   type t_env_pair_s16 is array(0 to 1) of signed(15 downto 0);
   type t_env_pair_s17 is array(0 to 1) of signed(16 downto 0);
   type t_env_pair_s33 is array(0 to 1) of std_logic_vector(32 downto 0);
   signal env_mac_step,env_mac_vol:t_env_pair_s16;
   signal env_mac_scale:t_env_pair_s17;
   signal env_mac_result:t_env_pair_s33;

   function clamp16(value_in: signed) return signed is
      variable result: signed(15 downto 0);
   begin
 
      if (value_in < -32768) then result := x"8000";
      elsif (value_in > 32767) then result := x"7FFF";
      else result := value_in(15 downto 0);
      end if;
      
      return result;  
   end;
   
   -- voiceregs
   signal RamVoice_addrA      : unsigned(7 downto 0) := (others => '0');
   signal RamVoice_dataA      : std_logic_vector(15 downto 0) := (others => '0');
   signal RamVoice_write      : std_logic := '0';     
   
   type tvoiceregs_addrB is array(0 to 1) of unsigned(7 downto 0);
   signal RamVoice_addrB      : tvoiceregs_addrB;
   
   type tvoiceregs_dataB is array(0 to 1) of std_logic_vector(15 downto 0);
   signal RamVoice_dataB     : tvoiceregs_dataB; 
  
   -- adpcm ram
   type tadpcm_addr is array(0 to 3) of unsigned(7 downto 0);
   type tadpcm_data is array(0 to 3) of std_logic_vector(15 downto 0);
   
   signal adpcm_ram_address_a : unsigned(7 downto 0) := (others => '0'); 
   signal adpcm_ram_data_a    : tadpcm_data;
   signal adpcm_write_word    : std_logic_vector(15 downto 0):=(others=>'0');
   signal adpcm_write_mask    : std_logic_vector(3 downto 0):=(others=>'0');
   signal adpcm_copy_pending  : std_logic:='0';  
   signal adpcm_ram_wren_a    : std_logic_vector(3 downto 0) := (others => '0'); 
   signal adpcm_ram_address_b : tadpcm_addr := (others => (others => '0')); 
   signal adpcm_ram_q_b       : tadpcm_data; 

   -- voice volume
   signal RamVoiceVolumes_addrA      : unsigned(5 downto 0) := (others => '0');
   signal RamVoiceVolumes_dataA      : std_logic_vector(15 downto 0) := (others => '0');
   signal RamVoiceVolumes_write      : std_logic := '0';
   signal voice_volume_port:std_logic_vector(15 downto 0);
   signal voice_volume_mode:unsigned(1 downto 0):="00";     
   
   type tvoiceVolumes_addrB is array(0 to 1) of unsigned(5 downto 0);
   signal RamVoiceVolumes_addrB      : tvoiceVolumes_addrB;
   
   type tvoiceVolumes_dataB is array(0 to 1) of std_logic_vector(15 downto 0);
   signal RamVoiceVolumes_dataB      : tvoiceVolumes_dataB; 
   
   -- envelope counter ram
   signal EnvCounterRam_addrA : unsigned(5 downto 0) := (others => '0');
   signal EnvCounterRam_addrB : unsigned(5 downto 0) := (others => '0');
   signal EnvCounterRam_dataA : std_logic_vector(24 downto 0) := (others => '0');
   signal EnvCounterRam_dataB : std_logic_vector(24 downto 0) := (others => '0');
   signal EnvCounterRam_write : std_logic := '0';
   signal env_counter_port:std_logic_vector(24 downto 0);
   signal env_counter_mode:unsigned(1 downto 0):="00";     
   
   -- Regs                          
	signal VOLUME_LEFT         : std_logic_vector(15 downto 0);  -- 0x1F801D80
	signal VOLUME_RIGHT        : std_logic_vector(15 downto 0);  -- 0x1F801D82
                              
	signal KEYON               : std_logic_vector(31 downto 0);  -- 0x1F801D88
	signal KEYOFF              : std_logic_vector(31 downto 0);  -- 0x1F801D8C
	signal PITCHMODENA         : std_logic_vector(31 downto 0);  -- 0x1F801D90
	signal NOISEMODE           : std_logic_vector(31 downto 0);  -- 0x1F801D94
	signal REVERBON            : std_logic_vector(31 downto 0);  -- 0x1F801D98
	signal ENDX                : std_logic_vector(31 downto 0);  -- 0x1F801D9C
                              
	signal IRQ_ADDR            : std_logic_vector(15 downto 0);  -- 0x1F801DA4
   
	signal TRANSFERADDR        : std_logic_vector(15 downto 0);  -- 0x1F801DA6
                              
	signal CNT                 : std_logic_vector(15 downto 0);  -- 0x1F801DAA
	signal TRANSFER_CNT        : std_logic_vector(15 downto 0);  -- 0x1F801DAC
	signal STAT                : std_logic_vector(15 downto 0);  -- 0x1F801DAE
                              
	signal CDAUDIO_VOL_L       : std_logic_vector(15 downto 0);  -- 0x1F801DB0	
	signal CDAUDIO_VOL_R       : std_logic_vector(15 downto 0);  -- 0x1F801DB2	
	signal EXT_VOL_L           : std_logic_vector(15 downto 0);  -- 0x1F801DB4	
	signal EXT_VOL_R           : std_logic_vector(15 downto 0);  -- 0x1F801DB6	
	signal CURVOL_L            : std_logic_vector(15 downto 0);  -- 0x1F801DB8	
	signal CURVOL_R            : std_logic_vector(15 downto 0);  -- 0x1F801DBA	
   
	signal REVERB_vLOUT        : std_logic_vector(15 downto 0);  -- 0x1F801D84
	signal REVERB_vROUT        : std_logic_vector(15 downto 0);  -- 0x1F801D86
	signal REVERB_mBASE        : std_logic_vector(15 downto 0);  -- 0x1F801DA2
	signal REVERB_dAPF1        : std_logic_vector(15 downto 0);  -- 0x1F801DC0
	signal REVERB_dAPF2        : std_logic_vector(15 downto 0);  -- 0x1F801DC2
	signal REVERB_vIIR         : std_logic_vector(15 downto 0);  -- 0x1F801DC4
	signal REVERB_vCOMB1       : std_logic_vector(15 downto 0);  -- 0x1F801DC6
	signal REVERB_vCOMB2       : std_logic_vector(15 downto 0);  -- 0x1F801DC8
	signal REVERB_vCOMB3       : std_logic_vector(15 downto 0);  -- 0x1F801DCA
	signal REVERB_vCOMB4       : std_logic_vector(15 downto 0);  -- 0x1F801DCC
	signal REVERB_vWALL        : std_logic_vector(15 downto 0);  -- 0x1F801DCE
	signal REVERB_vAPF1        : std_logic_vector(15 downto 0);  -- 0x1F801DD0
	signal REVERB_vAPF2        : std_logic_vector(15 downto 0);  -- 0x1F801DD2
	signal REVERB_mLSAME       : std_logic_vector(15 downto 0);  -- 0x1F801DD4
	signal REVERB_mRSAME       : std_logic_vector(15 downto 0);  -- 0x1F801DD6
	signal REVERB_mLCOMB1      : std_logic_vector(15 downto 0);  -- 0x1F801DD8
	signal REVERB_mRCOMB1      : std_logic_vector(15 downto 0);  -- 0x1F801DDA
	signal REVERB_mLCOMB2      : std_logic_vector(15 downto 0);  -- 0x1F801DDC
	signal REVERB_mRCOMB2      : std_logic_vector(15 downto 0);  -- 0x1F801DDE
	signal REVERB_dLSAME       : std_logic_vector(15 downto 0);  -- 0x1F801DE0
	signal REVERB_dRSAME       : std_logic_vector(15 downto 0);  -- 0x1F801DE2
	signal REVERB_mLDIFF       : std_logic_vector(15 downto 0);  -- 0x1F801DE4
	signal REVERB_mRDIFF       : std_logic_vector(15 downto 0);  -- 0x1F801DE6
	signal REVERB_mLCOMB3      : std_logic_vector(15 downto 0);  -- 0x1F801DE8
	signal REVERB_mRCOMB3      : std_logic_vector(15 downto 0);  -- 0x1F801DEA
	signal REVERB_mLCOMB4      : std_logic_vector(15 downto 0);  -- 0x1F801DEC
	signal REVERB_mRCOMB4      : std_logic_vector(15 downto 0);  -- 0x1F801DEE
	signal REVERB_dLDIFF       : std_logic_vector(15 downto 0);  -- 0x1F801DF0
	signal REVERB_dRDIFF       : std_logic_vector(15 downto 0);  -- 0x1F801DF2
	signal REVERB_mLAPF1       : std_logic_vector(15 downto 0);  -- 0x1F801DF4
	signal REVERB_mRAPF1       : std_logic_vector(15 downto 0);  -- 0x1F801DF6
	signal REVERB_mLAPF2       : std_logic_vector(15 downto 0);  -- 0x1F801DF8
	signal REVERB_mRAPF2       : std_logic_vector(15 downto 0);  -- 0x1F801DFA
	signal REVERB_vLIN         : std_logic_vector(15 downto 0);  -- 0x1F801DFC
   -- Reverb block 0x1C0-0x1FE in LUT RAM: guest and engine read copies.
   type trvTable is array(0 to 31) of std_logic_vector(15 downto 0);
   signal rvTable_engine : trvTable;
   attribute ramstyle : string;
   attribute ramstyle of rvTable_engine : signal is "M10K, no_rw_check";
   signal rv_engine_ram_q : std_logic_vector(15 downto 0);   -- spu-engine-m10k
   signal rvValid        : std_logic_vector(31 downto 0) := (others => '0');
   signal rv_guest_addr  : integer range 0 to 31;
   signal rv_engine_addr : integer range 0 to 31;
   signal rv_guest_q     : std_logic_vector(15 downto 0);
   type tguestRb is array(0 to 63) of std_logic_vector(15 downto 0);
   signal guestRb : tguestRb;
   attribute ramstyle of guestRb : signal is "M10K, no_rw_check";
   signal rv_guest_ram_q : std_logic_vector(15 downto 0);
   -- Static control register readback copy (spu-static-readback).
   constant STATIC_RB    : std_logic_vector(31 downto 0) := "00001111011011100011111100001111";
   signal staticValid    : std_logic_vector(31 downto 0) := (others => '0');
   signal static_q       : std_logic_vector(15 downto 0);
   signal rv_engine_q    : std_logic_vector(15 downto 0);
   -- spu-reverb-work-ram: the reverb step values (read values, IIR and MD terms)
   type trvWork is array(0 to 15) of std_logic_vector(15 downto 0);
   signal rvWork         : trvWork;
   attribute ramstyle of rvWork : signal is "M10K, no_rw_check";
   signal rv_work_raddr  : integer range 0 to 15;
   signal rv_work_q      : std_logic_vector(15 downto 0);
   signal rvLastValid    : std_logic_vector(1 downto 0) := "00";
   signal rv_last_q      : signed(15 downto 0);
	signal REVERB_vRIN         : std_logic_vector(15 downto 0);  -- 0x1F801DFE
   
   -- fifoIn
   signal FifoIn_reset        : std_logic := '0';
   signal FifoIn_Din          : std_logic_vector(15 downto 0) := (others => '0');
   signal FifoIn_Wr           : std_logic := '0'; 
   signal FifoIn_Full         : std_logic; 
   signal FifoIn_Dout         : std_logic_vector(15 downto 0);
   signal FifoIn_Rd           : std_logic := '0';
   signal FifoIn_Empty        : std_logic;
   
   -- fifoOut
   signal FifoOut_reset       : std_logic := '0';
   signal FifoOut_Din         : std_logic_vector(15 downto 0) := (others => '0');
   signal FifoOut_Wr          : std_logic := '0'; 
   signal FifoOut_NearFull    : std_logic; 
   signal FifoOut_Dout        : std_logic_vector(15 downto 0);
   signal FifoOut_Rd          : std_logic := '0';
   signal FifoOut_Empty       : std_logic;
   
   signal FifoOut_Cnt         : integer range 0 to 32;
   
   -- Data transfer
   signal ramTransferAddr     : unsigned(18 downto 0);
   
   -- interrupt
   signal IRQ9                : std_logic := '0';
   signal irqSaved            : std_logic := '0';
   signal irqVoicetrigger     : std_logic := '0';
   
   -- processing
   signal busy                : std_logic := '0';
   signal capturePosition     : unsigned(9 downto 0) := (others => '0');
   signal sampleticks         : unsigned(9 downto 0) := (others => '0');
   signal stashedSamples      : integer range 0 to 15 := 0;
   
   -- ram
   signal ram_dataWrite       : std_logic_vector(15 downto 0) := (others => '0');
   signal ram_Adr             : std_logic_vector(18 downto 0) := (others => '0');
   signal ram_request         : std_logic := '0';
   signal ram_check_irq       : std_logic := '0';
   signal ram_rnw             : std_logic := '0';
   signal ram_dataRead        : std_logic_vector(15 downto 0);
   signal ram_done            : std_logic;
   
   signal ram_isTransfer      : std_logic := '0';
   signal ram_isVoice         : std_logic := '0';
   signal ram_isReverb        : std_logic := '0';
   signal ram_ReverbIndex     : integer range 0 to 9;
   
   -- statemachine
   type tState is
   (
      IDLE,
      
      VOICE_START,
      VOICE_READHEADER,
      VOICE_EVALHEADER,
      VOICE_EVALSAMPLE,
      VOICE_DECODESAMPLE,
      VOICE_PICKSAMPLE,
      VOICE_APPLYADSR,
      VOICE_APPLYVOLUME,
      VOICE_CHECKEND,
      VOICE_CHECKKEY,
      VOICE_END,
      
      RAM_READ,
      RAM_WRITE,
      RAM_WAIT,
      
      REVERB_READ1,
      REVERB_PROCOUT,
      REVERB_WRITE1,
      REVERB_READ2,
      REVERB_PROCIN,
      REVERB_WRITE2,
      REVERB_END,
      
      CAPTURE0,
      CAPTURE1,
      CAPTURE2,
      CAPTURE3
   );
   signal state : tState := IDLE;
   
   signal index        : integer range 0 to 23;
   signal voiceCounter : integer range 0 to 31;
   
   constant ADSRPHASE_OFF     : unsigned(2 downto 0) := "000";
   constant ADSRPHASE_ATTACK  : unsigned(2 downto 0) := "001";
   constant ADSRPHASE_DECAY   : unsigned(2 downto 0) := "010";
   constant ADSRPHASE_SUSTAIN : unsigned(2 downto 0) := "011";
   constant ADSRPHASE_RELEASE : unsigned(2 downto 0) := "100";
   constant ADSR_OFF         : integer := 0;
   constant ADSR_ATTACK      : integer := 1;
   constant ADSR_DECAY       : integer := 2;
   constant ADSR_SUSTAIN     : integer := 3;
   constant ADSR_RELEASE     : integer := 4;
   type voiceRecord is record
      currentAddr      : unsigned(15 downto 0);
      adpcmLast0       : signed(15 downto 0);
      adpcmLast1       : signed(15 downto 0);
      adpcmSamplePos   : unsigned(19 downto 0);
      adpcmDecodePtr   : unsigned(5 downto 0);
      adsrphase        : unsigned(2 downto 0);
      adsrTicks        : unsigned(23 downto 0);
      firstBlock       : std_logic;
      ignoreLoopWB     : std_logic;
   end record;
   
   signal voice        : voiceRecord := ((others => '0'), (others => '0'), (others => '0'), (others => '0'), (others => '0'), (others => '0'), (others => '0'), '0', '0');
   
   signal voice_lastVolume  : signed(15 downto 0);
   
   signal voice_adsrWrite   : std_logic_vector(23 downto 0) := (others => '0');
   signal voice_repeatWrite : std_logic_vector(23 downto 0) := (others => '0');
   
   -- voicerecordram
   signal RamVoiceRecord_addrA : unsigned(4 downto 0) := (others => '0');
   signal RamVoiceRecord_dataA : std_logic_vector(102 downto 0) := (others => '0');
   signal RamVoiceRecord_write : std_logic := '0';
   signal voice_record_mode   : unsigned(1 downto 0):="00";
   signal voice_record_port   : std_logic_vector(102 downto 0);     
   
   type tvoicerecords_addrB is array(0 to 1) of unsigned(4 downto 0);
   signal RamVoiceRecord_addrB : tvoicerecords_addrB;
   
   type tvoicerecords_dataB is array(0 to 1) of std_logic_vector(102 downto 0);
   signal RamVoiceRecord_dataB : tvoicerecords_dataB; 
   
   --type tvoicearray is array(0 to 23) of voiceRecord;
   --signal voiceArray : tvoicearray := (others => ((others => '0'), (others => '0'), (others => '0'), (others => '0'), (others => '0'), (others => '0'), (others => '0'), (others => '0')));
   
   -- voice intermediate
   signal adpcmShift     : unsigned(3 downto 0);
   signal adpcmFilter    : unsigned(2 downto 0);
   signal loopEnd        : std_logic;
   signal loopRepeat     : std_logic;
   signal updateRepeat   : std_logic;
   signal sampleIndex    : unsigned(5 downto 0);
   signal adpcmData      : std_logic_vector(15 downto 0);
   signal decodeCnt      : integer range 0 to 3;
   signal filterPos      : integer range -128 to 127;
   signal filterNeg      : integer range -128 to 127;
   
   signal gauss1         : signed(15 downto 0);
   signal gauss2         : signed(15 downto 0);
   signal gauss3         : signed(15 downto 0);
   signal gauss4         : signed(15 downto 0);
   type t_gauss_coeff is array(0 to 3) of signed(15 downto 0);
   type t_gauss_pair is array(0 to 1) of std_logic_vector(30 downto 0);
   signal gauss_coeff:t_gauss_coeff;
   -- Gaussian values are tracked by their exact original pipelined ROM address.
   type t_gauss_addr is array(0 to 3) of unsigned(8 downto 0);
   type t_gauss_data is array(0 to 3) of std_logic_vector(15 downto 0);
   signal gauss_addr_hold,gauss_addr_bank:t_gauss_addr;
   signal gauss_addr_prev:unsigned(8 downto 0);
   signal gauss_addr_index:unsigned(1 downto 0):=(others=>'0');
   signal gauss_rom_data:t_gauss_data;

   signal gauss_pair:t_gauss_pair;
   
   type tfilterArray is array(0 to 4) of integer range -128 to 127;
   constant filtertablePos : tfilterArray := ( 0, 60, 115, 98, 122 );
	constant filtertableNeg : tfilterArray := ( 0, 0, -52, -55, -60 );
   
   type tadpcmSamples is array(0 to 3) of signed(15 downto 0);
   --type tadpcmSamples is array(0 to 23, 0 to 30) of signed(15 downto 0);
  -- signal adpcmSamples : tadpcmSamples := (others => (others => (others => '0')));
   signal adpcmSamples : tadpcmSamples := (others => (others => '0'));
   
   signal sample         : signed(15 downto 0);
   signal step           : unsigned(15 downto 0);
   signal volumeSetting  : unsigned(15 downto 0);
   signal volumeSettingR : unsigned(15 downto 0);   
   signal adsrSetting    : unsigned(31 downto 0);
   signal adsrVolume     : signed(15 downto 0);
   signal adsrVolumeNew  : signed(15 downto 0);
   
   signal volume         : signed(16 downto 0);  
   signal volLeft        : signed(15 downto 0);  
   signal volRight       : signed(15 downto 0);  
   signal chanLeft       : signed(17 downto 0);  
   signal chanRight      : signed(17 downto 0);  
   
   signal soundleft      : signed(23 downto 0) := (others => '0');  
   signal soundright     : signed(23 downto 0) := (others => '0');     
    
   -- envelope
   type tenvelopeState is
   (
      ENV_IDLE,
      ENV_START,
      ENV_CALC,
      ENV_WRITE
   );
   signal envelopeState      : tenvelopeState := ENV_IDLE;
   signal envelopeVoice      : std_logic := '0'; 
   signal envelopeRight      : std_logic := '0'; 
   signal envelope_startnext : std_logic := '0'; 
   signal envelopeIndex      : integer range 0 to 49;
   signal envVolume          : signed(15 downto 0);
   signal envTicks           : unsigned(23 downto 0);
   signal envTicksNew        : std_logic := '0'; 
   signal env_step           : signed(15 downto 0);
   signal envVolLeft         : signed(15 downto 0);  
   signal envVolRight        : signed(15 downto 0); 
   
   -- adsr
   type tadsr_rate   is array(0 to 4) of unsigned(6 downto 0);
   type tadsr_ticks  is array(0 to 4) of unsigned(23 downto 0);
   type tadsr_steps  is array(0 to 4) of signed(15 downto 0);
   type tadsr_target is array(0 to 4) of unsigned(14 downto 0);
   
   signal adsr_dec      : std_logic_vector(0 to 4);
   signal adsr_exp      : std_logic_vector(0 to 4);
   signal adsr_rate     : tadsr_rate;
   signal adsr_ticks    : tadsr_ticks;
   signal adsr_step     : tadsr_steps;
   signal adsr_target   : tadsr_target;
   
   signal reset_adsr    : std_logic := '0';
   -- spu-adsr-lean
   signal adsrSetting_q : unsigned(31 downto 0);
   signal adsr_dec_q    : std_logic_vector(0 to 4);
   signal adsr_rate_q   : tadsr_rate;
   
   -- reverb
   signal reverbRight            : std_logic := '0';
   signal reverbCurrentAddress   : unsigned(17 downto 0);
   
   signal reverbsumleft          : signed(23 downto 0) := (others => '0');  
   signal reverbsumright         : signed(23 downto 0) := (others => '0');  
   signal reverb_sample          : signed(23 downto 0);
   
   signal reverb_reqAddr         : unsigned(15 downto 0);
   signal reverb_subAddr         : unsigned(15 downto 0);
   signal reverb_reqAddr2        : unsigned(17 downto 0);
   signal reverbAddAddr          : unsigned(18 downto 0);
   signal reverb_base19_q        : unsigned(18 downto 0);
   signal reverb_basewrap_q      : unsigned(17 downto 0);
   signal reverb_sub_q           : unsigned(15 downto 0);
   signal reverb_dec_q           : std_logic;
   signal reverb_sum19           : unsigned(18 downto 0);
   signal reverb_sumwrap          : unsigned(17 downto 0);
   signal reverb_borrow          : std_logic;
   signal reverb_wrap_select     : std_logic;
   signal reverb_calcAddr        : unsigned(18 downto 0);
   -- synthesis translate_off
   signal reverb_legacy_calcAddr : unsigned(18 downto 0);
   -- synthesis translate_on
   
   signal reverb_count           : integer range 0 to 13;
   
   signal REVERB_mSAME           : unsigned(15 downto 0);
	signal REVERB_mCOMB1          : unsigned(15 downto 0);
	signal REVERB_mCOMB2          : unsigned(15 downto 0);
	signal REVERB_dSAME           : unsigned(15 downto 0);
	signal REVERB_mDIFF           : unsigned(15 downto 0);
	signal REVERB_mCOMB3          : unsigned(15 downto 0);
	signal REVERB_mCOMB4          : unsigned(15 downto 0);
	signal REVERB_dDIFF           : unsigned(15 downto 0);
	signal REVERB_mAPF1           : unsigned(15 downto 0);
	signal REVERB_mAPF2           : unsigned(15 downto 0);
	signal REVERB_vIN             : signed(15 downto 0);
   
   
   
   signal reverb_acc             : signed(19 downto 0);
   signal mixleft_term,mixright_term,rvmixleft_term,rvmixright_term:signed(23 downto 0);
   signal mixleft_sum,mixright_sum,rvmixleft_sum,rvmixright_sum:signed(23 downto 0);
   signal samplepos_delta:unsigned(19 downto 0);
   signal rv_sum0,rv_sum1,rv_sum_a,rv_sum_b,rv_post_a,rv_post_b,rv_clamp_in:signed(25 downto 0);
   signal rv_clamp_q:signed(15 downto 0);
   signal apf1neg                : signed(15 downto 0);
   signal apf2neg                : signed(15 downto 0);
   
   
   -- noise
   signal noiseLevel             : unsigned(15 downto 0);
   signal noiseCnt               : unsigned(31 downto 0);
   signal noiseCheck             : unsigned(31 downto 0);

   -- cd processing
   signal cdProcStep             : integer range 0 to 4 := 4;
   signal cd_next_left           : signed(16 downto 0);
   signal cd_next_right          : signed(16 downto 0);

   -- end processing
   signal endProcStep            : integer range 0 to 4 := 4;
   
   signal soundmulresult14       : signed(25 downto 0);
   signal soundmulresult14_1     : signed(25 downto 0);
   signal soundmulresult15       : signed(24 downto 0);
   signal soundmul1              : signed(23 downto 0);
   signal soundmul2              : signed(17 downto 0);   -- spu-reverb-operands: IIASM fits

   -- reproducible timing
   signal writeDMAReady          : std_logic;
   signal rep_done               : std_logic := '1';
   signal rep_counter            : integer range 0 to 4095;

   -- savestates
   type t_ssarray is array(0 to 63) of std_logic_vector(31 downto 0);
   signal ss_out : t_ssarray := (others => (others => '0'));
      
   signal ss_voice_loading    : std_logic := '0';
   
   signal ss_timeout          : unsigned(23 downto 0);
      
   -- debug_out
   type outtype is record
      datatype  : integer range 0 to 255;
      addr      : unsigned(15 downto 0);
      data      : unsigned(15 downto 0);
   end record;
   type tdebugout_buf is array(0 to 1023) of outtype;
  
   -- spu-adsr-ticks: the ADSR step of one phase (as the adsr_step(i) process), so
   -- the voice computes only the current phase's step instead of five
   function adsr_step_of(rate : unsigned(6 downto 0); dec : std_logic) return signed is
      variable shift : integer range 0 to 11;
   begin
      shift := 0;
      if (rate(6 downto 2) <= 11) then
         shift := (11 - to_integer(rate(6 downto 2)));
      end if;
      if (rate < 48) then
         if (dec = '1') then
            return shift_left(to_signed(-8, 16) + to_integer(rate(1 downto 0)), shift);
         else
            return shift_left(to_signed( 7, 16) - to_integer(rate(1 downto 0)), shift);
         end if;
      else
         if (dec = '1') then
            return (to_signed(-8, 16) + to_integer(rate(1 downto 0)));
         else
            return (to_signed( 7, 16) - to_integer(rate(1 downto 0)));
         end if;
      end if;
   end function;

   signal step_addr_voice,step_addr_env : unsigned(8 downto 0);
   signal step_data_voice,step_data_env : std_logic_vector(15 downto 0);
   signal step_rom_clock : std_logic;
   signal step_voice_q,step_env_q : signed(15 downto 0);
   -- Both tick decoders are exact one-hot exponent selection.
   function env_ticks_of(rate:unsigned(6 downto 0)) return unsigned is
      variable result:unsigned(23 downto 0):=(others=>'0');
      variable exponent:integer range -11 to 20;
   begin
      exponent:=to_integer(rate(6 downto 2))-11;
      if exponent>=0 then result(exponent):='1'; end if;
      return result;
   end function;
   function voice_ticks_of(rate:unsigned(6 downto 0);extra:integer) return unsigned is
      variable result:unsigned(23 downto 0):=(others=>'0');
      variable exponent:integer range -2 to 20;
   begin
      if rate<48 then exponent:=-extra;
      else exponent:=to_integer(rate(6 downto 2))-11-extra; end if;
      if exponent>=0 then result(exponent):='1'; end if;
      return result;
   end function;

   -- Wide data select is independent of last-writer strobes.
   function gate_signed(d:signed; en:std_logic) return signed is
   begin return d and signed'(d'range=>en); end function;
   function gate_unsigned(d:unsigned; en:std_logic) return unsigned is
   begin return d and unsigned'(d'range=>en); end function;
   function gate_std_logic_vector(d:std_logic_vector; en:std_logic) return std_logic_vector is
   begin return d and std_logic_vector'(d'range=>en); end function;

begin
   -- Native Cyclone V M10K: both addresses registered at the falling edge,
   -- data unregistered after that internal address register (one read edge).
   -- Every old table entry and zero-default path is identical.
   step_rom_clock <= not clk1x;
   step_addr_env <= '0' & volumeSetting(13) & volumeSetting(6 downto 0);
   process(all)
      variable phase:integer range 0 to 7;
      variable nibble:unsigned(3 downto 0);
   begin
      phase:=to_integer(voice.adsrphase);
      if state=VOICE_DECODESAMPLE then
         case decodeCnt is
            when 0=>nibble:=unsigned(adpcmData(3 downto 0));
            when 1=>nibble:=unsigned(adpcmData(7 downto 4));
            when 2=>nibble:=unsigned(adpcmData(11 downto 8));
            when others=>nibble:=unsigned(adpcmData(15 downto 12));
         end case;
         step_addr_voice <= '1' & adpcmShift & nibble;
      elsif phase<=4 then
         step_addr_voice <= '0' & adsr_dec_q(phase) & adsr_rate_q(phase);
      else
         step_addr_voice <= to_unsigned(256,9); -- exactly zero
      end if;
   end process;
   steptable : altsyncram
      generic map (
         operation_mode=>"BIDIR_DUAL_PORT", intended_device_family=>"Cyclone V",
         width_a=>16,widthad_a=>9,numwords_a=>512,
         width_b=>16,widthad_b=>9,numwords_b=>512,
         width_byteena_a=>1,width_byteena_b=>1,
         address_reg_b=>"CLOCK1",indata_reg_b=>"CLOCK1",wrcontrol_wraddress_reg_b=>"CLOCK1",
         outdata_reg_a=>"UNREGISTERED",outdata_reg_b=>"UNREGISTERED",
         ram_block_type=>"M10K",power_up_uninitialized=>"FALSE",
         init_file=>"spu_step_adpcm.mif",init_file_layout=>"PORT_A",
         read_during_write_mode_mixed_ports=>"DONT_CARE",lpm_type=>"altsyncram"
      )
      port map (
         clock0=>step_rom_clock,clock1=>step_rom_clock,
         address_a=>std_logic_vector(step_addr_voice),address_b=>std_logic_vector(step_addr_env),
         wren_a=>'0',wren_b=>'0',data_a=>(others=>'0'),data_b=>(others=>'0'),
         q_a=>step_data_voice,q_b=>step_data_env
      );
   step_voice_q<=signed(step_data_voice);
   step_env_q<=signed(step_data_env);

   -- Native two-multiply sum mode, preserving the original low31 modular
   -- product sum. All 512 actual Gaussian coefficients fit signed31 products.
   -- Same one-address-per-edge schedule as legacy spu_gauss, followed by
   -- a falling-edge read of that exact held address. Rotate narrow addresses
   -- instead of the 64-bit sample matrix; DSP sum remains modulo 2^31.
   process(clk1x)
   begin
      if rising_edge(clk1x) then
         gauss_addr_index<=gauss_addr_index+1;
         case gauss_addr_index is
            when "00"=>gauss_addr_prev<='0' & (not voice.adpcmSamplePos(11 downto 4));gauss_addr_hold(3)<=gauss_addr_prev;
            when "01"=>gauss_addr_prev<='1' & (not voice.adpcmSamplePos(11 downto 4));gauss_addr_hold(0)<=gauss_addr_prev;
            when "10"=>gauss_addr_prev<='1' & voice.adpcmSamplePos(11 downto 4);gauss_addr_hold(1)<=gauss_addr_prev;
            when others=>gauss_addr_prev<='0' & voice.adpcmSamplePos(11 downto 4);gauss_addr_hold(2)<=gauss_addr_prev;
         end case;
      end if;
   end process;
   ggauss_bank:for i in 0 to 3 generate
      gauss_addr_bank(i)<=gauss_addr_hold(to_integer(to_unsigned(i,2)-sampleIndex(1 downto 0)));
      gauss_coeff(i)<=signed(gauss_rom_data(i));
   end generate;
   ggauss_rom:for i in 0 to 1 generate
      rom:altsyncram
      generic map(operation_mode=>"BIDIR_DUAL_PORT",intended_device_family=>"Cyclone V",
         width_a=>16,widthad_a=>9,numwords_a=>512,width_b=>16,widthad_b=>9,numwords_b=>512,
         width_byteena_a=>1,width_byteena_b=>1,address_reg_b=>"CLOCK1",rdcontrol_reg_b=>"CLOCK1",
         indata_reg_b=>"CLOCK1",wrcontrol_wraddress_reg_b=>"CLOCK1",
         outdata_reg_a=>"UNREGISTERED",outdata_reg_b=>"UNREGISTERED",
         ram_block_type=>"M10K",power_up_uninitialized=>"FALSE",
         init_file=>"spu_gauss_phys.mif",init_file_layout=>"PORT_A",
         read_during_write_mode_mixed_ports=>"DONT_CARE",lpm_type=>"altsyncram")
      port map(clock0=>step_rom_clock,clock1=>step_rom_clock,
         address_a=>std_logic_vector(gauss_addr_bank(i*2)),address_b=>std_logic_vector(gauss_addr_bank(i*2+1)),
         wren_a=>'0',wren_b=>'0',data_a=>(others=>'0'),data_b=>(others=>'0'),
         q_a=>gauss_rom_data(i*2),q_b=>gauss_rom_data(i*2+1));
   end generate;
   ggauss_mac: for i in 0 to 1 generate
      mac : altmult_add
         generic map (
            width_a=>16,width_b=>16,width_result=>31,number_of_multipliers=>2,
            representation_a=>"SIGNED",representation_b=>"SIGNED",
            port_signa=>"PORT_UNUSED",port_signb=>"PORT_UNUSED",
            input_register_a0=>"UNREGISTERED",input_register_a1=>"UNREGISTERED",
            input_register_b0=>"UNREGISTERED",input_register_b1=>"UNREGISTERED",
            multiplier_register0=>"UNREGISTERED",multiplier_register1=>"UNREGISTERED",
            addnsub_multiplier_register1=>"UNREGISTERED",
            addnsub_multiplier_pipeline_register1=>"UNREGISTERED",signed_pipeline_register_a=>"UNREGISTERED",signed_pipeline_register_b=>"UNREGISTERED",addnsub_multiplier_pipeline_register3=>"UNREGISTERED",accum_sload_pipeline_register=>"UNREGISTERED",
            output_register=>"UNREGISTERED",multiplier1_direction=>"ADD",
            port_addnsub1=>"PORT_UNUSED",port_addnsub3=>"PORT_UNUSED",
            dedicated_multiplier_circuitry=>"YES",intended_device_family=>"Cyclone V",lpm_type=>"altmult_add"
         )
         port map (
            dataa=>std_logic_vector(gauss_coeff(i*2+1)) & std_logic_vector(gauss_coeff(i*2)),
            datab=>std_logic_vector(adpcmSamples(i*2+1)) & std_logic_vector(adpcmSamples(i*2)),
            result=>gauss_pair(i)
         );
   end generate;
   -- Dedicated unsigned pitch product is exactly the old zero-extended signed product.
   pitch_mul_p <= unsigned(RamVoice_dataB(1)) * unsigned(voice_lastVolume+x"8000");
   -- ADPCM and ADSR/volume states still share the two active arithmetic lanes.
   process(all)
   begin
      shared_mul_a(0)<=resize(voice.adpcmLast0,17);
      shared_mul_b(0)<=to_signed(filterPos,16);
      shared_mul_a(1)<=resize(voice.adpcmLast1,17);
      shared_mul_b(1)<=to_signed(filterNeg,16);
      case state is
         when VOICE_APPLYADSR =>
            shared_mul_a(0)<=resize(sample,17);
            shared_mul_b(0)<=adsrVolume;
            -- Pitch calculation is a physically separate lane (no shared RAM operand).
            -- The shared lane retains its default ADPCM operands here.
         when VOICE_APPLYVOLUME =>
            shared_mul_a(0)<=volume;
            shared_mul_b(0)<=volLeft;
            shared_mul_a(1)<=volume;
            shared_mul_b(1)<=volRight;
         when others=>null;
      end case;
   end process;
   g_shared_mul:for n in 0 to 1 generate
      shared_mul_p(n)<=shared_mul_a(n)*shared_mul_b(n);
   end generate;

   -- Preserve floor(step*scale/32768)+volume via one exact
   -- 33-bit multiply-pair sum; the integer volume shift has no fractional part.
   env_mac_step <= (env_step, step_voice_q);
   env_mac_vol <= (envVolume,adsrVolume);
   process(all)
      variable phase:integer range 0 to 7;
   begin
      env_mac_scale(0)<=to_signed(32768,17);
      if volumeSetting(14)='1' then
         if volumeSetting(13)='1' then
            env_mac_scale(0)<=resize(envVolume,17);
         elsif envVolume>=16#6000# then
            if volumeSetting(6 downto 0)<40 then env_mac_scale(0)<=to_signed(8192,17);
            elsif volumeSetting(6 downto 0)<44 then env_mac_scale(0)<=to_signed(16384,17);end if;
         end if;
      end if;
      phase:=to_integer(voice.adsrphase);
      env_mac_scale(1)<=to_signed(32768,17);
      if phase<=4 then
         if adsr_exp(phase)='1' then
            if adsr_dec(phase)='1' then
               env_mac_scale(1)<=resize(adsrVolume,17);
            elsif adsrVolume>=16#6000# then
               if adsr_rate(phase)<40 then env_mac_scale(1)<=to_signed(8192,17);
               elsif adsr_rate(phase)<44 then env_mac_scale(1)<=to_signed(16384,17);end if;
            end if;
         end if;
      end if;
   end process;
   genv_mac: for i in 0 to 1 generate
      mac : altmult_add
         generic map (
            width_a=>16,width_b=>17,width_result=>33,number_of_multipliers=>2,
            representation_a=>"SIGNED",representation_b=>"SIGNED",
            port_signa=>"PORT_UNUSED",port_signb=>"PORT_UNUSED",
            input_register_a0=>"UNREGISTERED",input_register_a1=>"UNREGISTERED",
            input_register_b0=>"UNREGISTERED",input_register_b1=>"UNREGISTERED",
            multiplier_register0=>"UNREGISTERED",multiplier_register1=>"UNREGISTERED",
            addnsub_multiplier_register1=>"UNREGISTERED",
            addnsub_multiplier_pipeline_register1=>"UNREGISTERED",signed_pipeline_register_a=>"UNREGISTERED",signed_pipeline_register_b=>"UNREGISTERED",addnsub_multiplier_pipeline_register3=>"UNREGISTERED",accum_sload_pipeline_register=>"UNREGISTERED",
            output_register=>"UNREGISTERED",multiplier1_direction=>"ADD",
            port_addnsub1=>"PORT_UNUSED",port_addnsub3=>"PORT_UNUSED",
            dedicated_multiplier_circuitry=>"YES",intended_device_family=>"Cyclone V",lpm_type=>"altmult_add"
         )
         port map (
            dataa=>std_logic_vector(env_mac_vol(i)) & std_logic_vector(env_mac_step(i)),
            datab=>std_logic_vector(to_signed(32768,17)) & std_logic_vector(env_mac_scale(i)),
            result=>env_mac_result(i)
         );
   end generate;

   -- Reuse the accumulator and two-product summing paths. Intermediate
   -- operand widths and modulo wrap are unchanged.
   rv_sum_a <= resize(reverb_acc,26) when state=REVERB_PROCIN and reverb_count>=3 and reverb_count<=6 else soundmulresult14_1;
   rv_sum_b <= resize(resize(soundmulresult14,20),26) when state=REVERB_PROCIN and reverb_count>=3 and reverb_count<=5 else soundmulresult14;
   rv_sum0 <= rv_sum_a + rv_sum_b;
   rv_post_a <= resize(signed(rv_work_q),26) when state=REVERB_PROCIN and (reverb_count=9 or reverb_count=12) else (others=>'0');
   rv_post_b <= resize(soundmulresult15,26) when state=REVERB_PROCIN and reverb_count=12 else shift_right(rv_sum0,1);
   rv_sum1 <= rv_post_a + rv_post_b;
   rv_clamp_in <= resize(rv_sum1(24 downto 0),26) when state=REVERB_PROCIN and reverb_count=12 else rv_sum1;
   rv_clamp_q <= clamp16(rv_clamp_in);

   -- One accumulator adder for each stereo destination, with sources
   -- selected by mutually exclusive voice, CD, and reverb states.
   rvmixleft_term <= resize(cd_next_left,24) when state=RAM_WAIT else resize(chanLeft,24);
   rvmixright_term <= resize(cd_next_right,24) when state=RAM_WAIT else resize(chanRight,24);
   mixleft_term <= resize(soundmulresult15,24) when state=REVERB_END else rvmixleft_term;
   mixright_term <= resize(soundmulresult15,24) when state=REVERB_END else rvmixright_term;
   mixleft_sum <= soundleft + mixleft_term;
   mixright_sum <= soundright + mixright_term;
   rvmixleft_sum <= reverbsumleft + rvmixleft_term;
   rvmixright_sum <= reverbsumright + rvmixright_term;
   samplepos_delta <= unsigned(to_signed(-114688,20)) when state=VOICE_CHECKEND else
                      resize(step,20) when step<16#3FFF# else to_unsigned(16#3FFF#,20);

   -- Read-only diagnostic taps.
   boot_debug(7 downto 0) <= std_logic_vector(to_unsigned(tState'pos(state),8));
   boot_debug(17 downto 8) <= std_logic_vector(sampleticks);
   boot_debug(21 downto 18) <= std_logic_vector(to_unsigned(stashedSamples,4));
   boot_debug(22) <= FifoIn_Empty;
   boot_debug(23) <= FifoOut_Empty;
   boot_debug(24) <= ram_request;
   boot_debug(25) <= ram_done;
   boot_debug(26) <= ce;
   boot_debug(27) <= reset;
   boot_debug(28) <= SS_reset;
   boot_debug(29) <= FifoIn_Full;
   boot_debug(30) <= FifoOut_NearFull;
   boot_debug(31) <= ss_timeout(23);
   boot_debug(63 downto 32) <= x"00" & std_logic_vector(ss_timeout);
   boot_debug(95 downto 64) <= "0000000000000" & ram_Adr;
   boot_debug(127 downto 96) <= x"0000" & ram_dataRead;


   ififoIn: entity mem.SyncFifoFallThrough
   generic map
   (
      SIZE             => 128,
      DATAWIDTH        => 16,
      NEARFULLDISTANCE => 32
   )
   port map
   ( 
      clk      => clk1x,     
      reset    => FifoIn_reset,   
                
      Din      => FifoIn_Din,     
      Wr       => FifoIn_Wr,      
      Full     => FifoIn_Full,    
      NearFull => open,

      Dout     => FifoIn_Dout,    
      Rd       => FifoIn_Rd,      
      Empty    => FifoIn_Empty   
   );
   
   ififoOut: entity mem.SyncFifoFallThrough
   generic map
   (
      SIZE             => 64,
      DATAWIDTH        => 16,
      NEARFULLDISTANCE => 32
   )
   port map
   ( 
      clk      => clk1x,     
      reset    => FifoOut_reset,   
                
      Din      => FifoOut_Din,     
      Wr       => FifoOut_Wr,      
      Full     => open,    
      NearFull => FifoOut_NearFull,

      Dout     => FifoOut_Dout,    
      Rd       => FifoOut_Rd,      
      Empty    => FifoOut_Empty   
   );
   
   FifoOut_Rd   <= dma_read     when (FifoOut_Empty = '0') else '0';
   dma_readdata <= FifoOut_Dout when (FifoOut_Empty = '0') else (others => '0');
   
   writeDMAReady <= rep_done when (REPRODUCIBLESPUDMA = '1') else FifoIn_Empty;
   
   STAT(15) <= '0'; -- unused
   STAT(14) <= '0'; -- unused
   STAT(13) <= '0'; -- unused
   STAT(12) <= '0'; -- unused
   STAT(11) <= capturePosition(9); -- Writing to First/Second half of Capture Buffers (0=First, 1=Second)
   STAT(10) <= busy; -- Data Transfer Busy Flag
   STAT( 9) <= '1' when (CNT(5 downto 4) = "10" and writeDMAReady    = '1') else '0'; -- Data Transfer DMA Write Request   -- todo no$ has 9 as read, duckstation 9 as write?
   STAT( 8) <= '1' when (CNT(5 downto 4) = "11" and FifoOut_NearFull = '1') else '0'; -- Data Transfer DMA Read Request    -- todo no$ has 8 as write, duckstation 8 as read?
   STAT( 7) <= STAT(8) or STAT(9); -- Data Transfer DMA Read/Write Request ;seems to be same as SPUCNT.Bit5
   STAT( 6) <= IRQ9;
   STAT(5 downto 0) <= CNT(5 downto 0);

   spu_dmaRequest <= STAT(7);
   
   

   
-- VOICEREGS  
 
   gVOICEREGS : for i in 0 to 1 generate
   begin
      ram : entity mem.dpram
      generic map (addr_width => 8, data_width => 16)
      port map (
        clock_a => clk1x, address_a => std_logic_vector(RamVoice_addrA),
        data_a => RamVoice_dataA, wren_a => RamVoice_write, q_a => open,
        clock_b => not clk1x, address_b => std_logic_vector(RamVoice_addrB(i)),
        data_b => (others => '0'), wren_b => '0', q_b => RamVoice_dataB(i)
      );
   end generate;
   
   RamVoice_addrB(0) <= bus_addr(8 downto 1);
   
   process(all)
      variable word_index : unsigned(2 downto 0);
      variable active_voice : boolean;
   begin
      word_index:="000";active_voice:=true;
      case state is
         when VOICE_START=>word_index:="100";
         when VOICE_READHEADER=>word_index:="101";
         when VOICE_EVALHEADER=>word_index:="000";
         when VOICE_EVALSAMPLE=>word_index:="001";
         when VOICE_PICKSAMPLE=>word_index:="110";
         when VOICE_APPLYADSR=>word_index:="010";
         when VOICE_CHECKKEY=>word_index:="011";
         when VOICE_CHECKEND=>word_index:="111";
         when others=>active_voice:=false;
      end case;
      if SS_rden='1' then RamVoice_addrB(1)<=SS_Adr(7 downto 0)-64;
      elsif active_voice then RamVoice_addrB(1)<=to_unsigned(index,5)&word_index;
      else RamVoice_addrB(1)<=(others=>'0');end if;
   end process;
                        
-- VOICEVOLUMES
 
   voice_volume_port <= std_logic_vector(envVolume) when voice_volume_mode="10" else
                        RamVoiceVolumes_dataA when voice_volume_mode="01" else (others=>'0');
   env_counter_port <= envTicksNew & std_logic_vector(envTicks) when env_counter_mode="10" else
                       EnvCounterRam_dataA when env_counter_mode="01" else (others=>'0');
   gVOICEVOLUMES : for i in 0 to 1 generate
   begin
      ram : entity mem.dpram
      generic map (addr_width => 6, data_width => 16)
      port map (
        clock_a => clk1x, address_a => std_logic_vector(RamVoiceVolumes_addrA),
        data_a => voice_volume_port, wren_a => RamVoiceVolumes_write, q_a => open,
        clock_b => not clk1x, address_b => std_logic_vector(RamVoiceVolumes_addrB(i)),
        data_b => (others => '0'), wren_b => '0', q_b => RamVoiceVolumes_dataB(i)
      );
   end generate;
   
   RamVoiceVolumes_addrB(0) <= bus_addr(6 downto 1);
   
   RamVoiceVolumes_addrB(1) <= SS_Adr(5 downto 0)                when (SS_rden = '1')            else 
                               to_unsigned(((index * 2) + 0), 6) when (state = VOICE_START)      else -- left value
                               to_unsigned(((index * 2) + 1), 6);                                     -- right value
     
-- VOICERECORDS
 
   -- At normal commit the entire working voice remains stable through the
   -- edge which writes RAM. Keep a separate full generic save staging path;
   -- the reset-only Pocket build has SS_wren=0, eliminating that storage.
   voice_record_port <= voice.ignoreLoopWB & voice.firstBlock & std_logic_vector(voice.adsrTicks) &
                        std_logic_vector(voice.adsrphase) & std_logic_vector(voice.adpcmDecodePtr) &
                        std_logic_vector(voice.adpcmSamplePos) & std_logic_vector(voice.adpcmLast1) &
                        std_logic_vector(voice.adpcmLast0) & std_logic_vector(voice.currentAddr)
                        when voice_record_mode="10" else RamVoiceRecord_dataA when voice_record_mode="01" else (others=>'0');
   gVOICERECORDS : for i in 0 to 1 generate
   begin
      if_save : if i=1 generate
      itagramVOICECORDS : entity mem.RamMLAB
      GENERIC MAP 
      (
         width         => 103,
         widthad       => 5,
         width_byteena => 1
      )
      PORT MAP (
         inclock    => clk1x,
         wren       => RamVoiceRecord_write,
         data       => voice_record_port,
         wraddress  => std_logic_vector(RamVoiceRecord_addrA),
         rdaddress  => std_logic_vector(RamVoiceRecord_addrB(i)),
         q          => RamVoiceRecord_dataB(i)
      );
      end generate;
      if_live : if i=0 generate
      ram : entity mem.dpram
      generic map (addr_width => 5, data_width => 103)
      port map (
        clock_a => clk1x, address_a => std_logic_vector(RamVoiceRecord_addrA),
        data_a => voice_record_port, wren_a => RamVoiceRecord_write, q_a => open,
        clock_b => not clk1x, address_b => std_logic_vector(RamVoiceRecord_addrB(i)),
        data_b => (others => '0'), wren_b => '0', q_b => RamVoiceRecord_dataB(i)
      );
      end generate;
   end generate;
   
   RamVoiceRecord_addrB(0)  <= to_unsigned(index, 5);
   
   RamVoiceRecord_addrB(1)  <= SS_Adr(6 downto 2);
     
-- adpcmSamples
   gram_adpcmSamples: for i in 0 to 3 generate
   begin
      -- Copy-back uses the three interpolation sample registers after their
      -- final read; they will be replaced before the next VOICE_PICKSAMPLE.
      gcopy:if i<3 generate
         adpcm_ram_data_a(i)<=std_logic_vector(adpcmSamples(i)) when adpcm_copy_pending='1' else
                              adpcm_write_word when adpcm_write_mask(i)='1' else (others=>'0');
      end generate;
      gnocopy:if i=3 generate
         adpcm_ram_data_a(i)<=adpcm_write_word when adpcm_write_mask(i)='1' else (others=>'0');
      end generate;
      iram_adpcmSamples: entity mem.dpram
      generic map (addr_width => 8, data_width => 16)
      port map
      (
         clock_a     => clk1x,
         address_a   => std_logic_vector(adpcm_ram_address_a),
         data_a      => adpcm_ram_data_a(i),
         wren_a      => adpcm_ram_wren_a(i),
         
         clock_b     => clk1x,
         address_b   => std_logic_vector(adpcm_ram_address_b(i)),
         data_b      => x"0000",
         wren_b      => '0',
         q_b         => adpcm_ram_q_b(i)
      );
   end generate; 
   
-- envelopecounters  
 
   iEnvCounterRam : entity mem.dpram
   generic map (addr_width => 6, data_width => 25)
   port map (
      clock_a => clk1x, address_a => std_logic_vector(EnvCounterRam_addrA),
      data_a => env_counter_port, wren_a => EnvCounterRam_write, q_a => open,
      clock_b => not clk1x, address_b => std_logic_vector(EnvCounterRam_addrB),
      data_b => (others => '0'), wren_b => '0', q_b => EnvCounterRam_dataB
   );
   
   EnvCounterRam_addrB <= (SS_Adr(5 downto 0)) when (SS_rden = '1') else to_unsigned(envelopeIndex, 6);
     
-- savestates
     
   ss_out(1)( 9 downto 0)   <= std_logic_vector(sampleticks);    
   ss_out(2)( 9 downto 0)   <= std_logic_vector(capturePosition);
   ss_out(3)(18 downto 0)   <= std_logic_vector(ramTransferAddr);   
   ss_out(4)(17 downto 0)   <= std_logic_vector(reverbCurrentAddress);
   ss_out(4)(31)            <= reverbRight;
   ss_out(5)(15 downto 0)   <= std_logic_vector(noiseLevel);
   ss_out(6)(31 downto 0)   <= std_logic_vector(noiseCnt);

   ss_out(32)               <= KEYON;          
   ss_out(33)               <= KEYOFF;         
   ss_out(34)               <= PITCHMODENA;    
   ss_out(35)               <= NOISEMODE;      
   ss_out(36)               <= REVERBON;       
   ss_out(37)               <= ENDX;           
      
   ss_out(38)(15 downto 0)  <= VOLUME_LEFT;    
   ss_out(38)(31 downto 16) <= VOLUME_RIGHT;   
   ss_out(39)(15 downto 0)  <= TRANSFERADDR;   
   ss_out(39)(31 downto 16) <= CNT;		      
   ss_out(40)(15 downto 0)  <= TRANSFER_CNT;   
   ss_out(40)(31 downto 16) <= STAT;   
   ss_out(41)(15 downto 0)  <= CDAUDIO_VOL_L;  
   ss_out(41)(31 downto 16) <= CDAUDIO_VOL_R;  
   ss_out(42)(15 downto 0)  <= EXT_VOL_L;	   
   ss_out(42)(31 downto 16) <= EXT_VOL_R;	   
   ss_out(43)(15 downto 0)  <= CURVOL_L;	      
   ss_out(43)(31 downto 16) <= CURVOL_R;	      
   ss_out(44)(15 downto 0)  <= IRQ_ADDR;	      
   ss_out(44)(31 downto 16) <= REVERB_vLOUT  ;	      
   ss_out(45)(15 downto 0)  <= REVERB_vROUT  ;	      
   ss_out(45)(31 downto 16) <= REVERB_mBASE  ;	      
   ss_out(46)(15 downto 0)  <= REVERB_dAPF1  ;	      
   ss_out(46)(31 downto 16) <= REVERB_dAPF2  ;	      
   ss_out(47)(15 downto 0)  <= REVERB_vIIR   ;	      
   ss_out(47)(31 downto 16) <= REVERB_vCOMB1 ;	      
   ss_out(48)(15 downto 0)  <= REVERB_vCOMB2 ;	      
   ss_out(48)(31 downto 16) <= REVERB_vCOMB3 ;	      
   ss_out(49)(15 downto 0)  <= REVERB_vCOMB4 ;	      
   ss_out(49)(31 downto 16) <= REVERB_vWALL  ;	      
   ss_out(50)(15 downto 0)  <= REVERB_vAPF1  ;	      
   ss_out(50)(31 downto 16) <= REVERB_vAPF2  ;	      
   ss_out(51)(15 downto 0)  <= REVERB_mLSAME ;	      
   ss_out(51)(31 downto 16) <= REVERB_mRSAME ;	      
   ss_out(52)(15 downto 0)  <= REVERB_mLCOMB1;	      
   ss_out(52)(31 downto 16) <= REVERB_mRCOMB1;	      
   ss_out(53)(15 downto 0)  <= REVERB_mLCOMB2;	      
   ss_out(53)(31 downto 16) <= REVERB_mRCOMB2;	      
   ss_out(54)(15 downto 0)  <= REVERB_dLSAME ;	      
   ss_out(54)(31 downto 16) <= REVERB_dRSAME ;	      
   ss_out(55)(15 downto 0)  <= REVERB_mLDIFF ;	      
   ss_out(55)(31 downto 16) <= REVERB_mRDIFF ;	      
   ss_out(56)(15 downto 0)  <= REVERB_mLCOMB3;	      
   ss_out(56)(31 downto 16) <= REVERB_mRCOMB3;	      
   ss_out(57)(15 downto 0)  <= REVERB_mLCOMB4;	      
   ss_out(57)(31 downto 16) <= REVERB_mRCOMB4;	      
   ss_out(58)(15 downto 0)  <= REVERB_dLDIFF ;	      
   ss_out(58)(31 downto 16) <= REVERB_dRDIFF ;	      
   ss_out(59)(15 downto 0)  <= REVERB_mLAPF1 ;	      
   ss_out(59)(31 downto 16) <= REVERB_mRAPF1 ;	      
   ss_out(60)(15 downto 0)  <= REVERB_mLAPF2 ;	      
   ss_out(60)(31 downto 16) <= REVERB_mRAPF2 ;	      
   ss_out(61)(15 downto 0)  <= REVERB_vLIN   ;	      
   ss_out(61)(31 downto 16) <= REVERB_vRIN   ;	          

-- cpu interface + processing
   process(clk1x)
      variable env_calcticks       : unsigned(23 downto 0);
      variable env_rate            : unsigned(6 downto 0);
      variable env_calcstep        : signed(16 downto 0);
      variable env_rateshift       : integer range 0 to 11;
      variable envVolumeSum        : signed(17 downto 0);
      variable adsr_rateshift      : integer range 0 to 11;
      variable adsr_index          : integer range 0 to 4;
      variable tk_mode             : integer range 0 to 2;   -- spu-adsr-ticks: 1 decode, 2 value
      variable tk_phase            : integer range 0 to 7;
      variable tk_extra            : integer range 0 to 2;
      variable tk_val              : unsigned(23 downto 0);
      variable adsr_stepcalc       : signed(16 downto 0);
      variable adsr_volumeCalc     : signed(16 downto 0);
      variable adsrVolumeSum       : signed(17 downto 0);
      variable adpcm_nibble        : signed(3 downto 0);
      variable adpcm_decode_0      : signed(15 downto 0);
      variable adpcm_decode_1      : signed(16 downto 0);
      variable adpcm_decode_2      : signed(15 downto 0);
      variable adpcm_decode_sum    : signed(17 downto 0);
      variable adpcm_a18,adpcm_b18,adpcm_c18:signed(17 downto 0);
      variable adpcm_decode_result : signed(15 downto 0);
      variable interpol1           : signed(30 downto 0);
      variable interpol2           : signed(30 downto 0);
      variable interpol3           : signed(30 downto 0);
      variable interpol4           : signed(30 downto 0);
      variable soundmulresult      : signed(41 downto 0);
      variable noise_inc           : unsigned(16 downto 0);
      variable noise_add           : boolean;
      variable rvw_we              : std_logic;
      variable rvw_addr            : integer range 0 to 15;
      variable rvw_data            : std_logic_vector(15 downto 0);
      variable sel_soundmul1:std_logic_vector(7 downto 0);
      variable sel_soundmul2:std_logic_vector(12 downto 0);
      variable sel_ram_adr:std_logic_vector(8 downto 0);
      variable sel_ram_datawrite:std_logic_vector(4 downto 0);
      variable sel_bus_dataread:std_logic_vector(13 downto 0);
      variable sel_ramvoice_dataa:std_logic_vector(5 downto 0);
      variable sel_ramvoice_addra:std_logic_vector(5 downto 0);
      variable sel_voice_currentaddr:std_logic_vector(2 downto 0);
      variable sel_voice_adpcmsamplepos:std_logic_vector(2 downto 0);
      variable sel_voice_adpcmlast0:std_logic_vector(2 downto 0);
      variable sel_voice_adpcmlast1:std_logic_vector(2 downto 0);
      variable sel_envvolume:std_logic_vector(7 downto 0);
      variable sel_envticks:std_logic_vector(4 downto 0);
      variable sel_adsrvolumenew:std_logic_vector(3 downto 0);
      variable sel_adpcm_ram_address_a:std_logic_vector(3 downto 0);
      variable sel_fifoin_din:std_logic_vector(1 downto 0);
      variable sel_adpcm_write_word:std_logic_vector(1 downto 0);
      variable sel_rvw_data:std_logic_vector(3 downto 0);
   begin
      if (rising_edge(clk1x)) then
         sel_soundmul1:=(others=>'0');
         sel_soundmul2:=(others=>'0');
         sel_ram_adr:=(others=>'0');
         sel_ram_datawrite:=(others=>'0');
         sel_bus_dataread:=(others=>'0');
         sel_ramvoice_dataa:=(others=>'0');
         sel_ramvoice_addra:=(others=>'0');
         sel_voice_currentaddr:=(others=>'0');
         sel_voice_adpcmsamplepos:=(others=>'0');
         sel_voice_adpcmlast0:=(others=>'0');
         sel_voice_adpcmlast1:=(others=>'0');
         sel_envvolume:=(others=>'0');
         sel_envticks:=(others=>'0');
         sel_adsrvolumenew:=(others=>'0');
         sel_adpcm_ram_address_a:=(others=>'0');
         sel_fifoin_din:=(others=>'0');
         sel_adpcm_write_word:=(others=>'0');
         sel_rvw_data:=(others=>'0');

         noise_add := false; noise_inc := (others=>'0');
         rvw_we := '0'; rvw_addr := 0; sel_rvw_data := (0=>'1',others=>'0');
         tk_mode := 0; tk_phase := 0; tk_extra := 0; tk_val := (others => '0');   -- no state kept
         pocket_audio_tick <= '0';
            
         FifoIn_Wr               <= '0';
         FifoIn_Rd               <= '0';
         FifoIn_reset            <= '0';
         
         FifoOut_Wr              <= '0';
         FifoOut_reset           <= '0';
               
         RamVoice_write          <= '0';
         RamVoiceVolumes_write   <= '0'; voice_volume_mode <= "00";
         RamVoiceRecord_write    <= '0'; voice_record_mode <= "00";
            
         adpcm_ram_wren_a        <= (others => '0');
         adpcm_write_mask        <= (others => '0');
         adpcm_copy_pending      <= '0';
               
         EnvCounterRam_write     <= '0'; env_counter_mode <= "00";
               
         ram_request             <= '0';
         ram_check_irq           <= '0';
         ram_isTransfer          <= '0';
         ram_isVoice             <= '0';
         ram_isReverb            <= '0';
            
         sound_timeout           <= '0';
         
         if (SS_reset = '1') then
            ss_voice_loading <= '1';
            RamVoice_write <= '1';
            sel_ramvoice_dataa := (0=>'1',others=>'0');
            sel_ramvoice_addra := (0=>'1',others=>'0');
         end if;
         
         if (ss_voice_loading = '1') then
            RamVoice_write <= '1';
            sel_ramvoice_addra := (1=>'1',others=>'0');
            if (RamVoice_addrA = 191) then
               ss_voice_loading <= '0';
            end if;
            if (RamVoice_addrA < 48) then
               RamVoiceVolumes_write <= '1';
               RamVoiceVolumes_dataA <= (others => '0');
               RamVoiceVolumes_addrA <= RamVoice_addrA(5 downto 0);
            end if;
            if (RamVoice_addrA < 50) then
               EnvCounterRam_write <= '1';
               EnvCounterRam_addrA <= RamVoice_addrA(5 downto 0);
               EnvCounterRam_dataA <= (others => '0'); 
            end if;
            if (RamVoice_addrA < 24) then
               RamVoiceRecord_write <= '1';
               RamVoiceRecord_dataA <= (others => '0');
               RamVoiceRecord_addrA <= RamVoice_addrA(4 downto 0);
            end if;
            sel_adpcm_ram_address_a := (0=>'1',others=>'0');
            sel_adpcm_write_word := (0=>'1',others=>'0');
            adpcm_ram_wren_a       <= "1111";
         end if;
      
         if (reset = '1') then
            
            state                <= IDLE;
            irqOut               <= '0';
            irqSaved             <= '0';
            stashedSamples       <= 0;
            
            FifoOut_Cnt          <= 0;
            FifoOut_reset        <= '1';
            FifoIn_reset         <= '1';
               
            sound_out_left       <= (others => '0');
            sound_out_right      <= (others => '0');
            
            rvLastValid          <= "00";
            
            cd_next_left         <= (others => '0');
            cd_next_right        <= (others => '0');
               
            sampleticks          <= to_unsigned(512, 10); --unsigned(ss_in(1)(9 downto 0));
            
            if (loading_savestate = '0') then
               capturePosition      <= (others => '0');
               ramTransferAddr      <= (others => '0');
               reverbCurrentAddress <= (others => '0');
               reverbRight          <= '0';
               noiseLevel           <= x"0001";
               noiseCnt             <= (others => '0');
               
               IRQ9                 <= '0';
                  
               KEYON                <= (others => '0');
               KEYOFF               <= (others => '0');
               PITCHMODENA          <= (others => '0');
               NOISEMODE            <= (others => '0');
               REVERBON             <= (others => '0');
               ENDX                 <= (others => '0');
                     
               VOLUME_LEFT          <= (others => '0');
               VOLUME_RIGHT         <= (others => '0');
               TRANSFERADDR         <= (others => '0');
               CNT		            <= (others => '0');
               TRANSFER_CNT         <= (others => '0');
               CDAUDIO_VOL_L        <= (others => '0');
               CDAUDIO_VOL_R        <= (others => '0');
               EXT_VOL_L	         <= (others => '0');
               EXT_VOL_R	         <= (others => '0');
               CURVOL_L	            <= (others => '0');
               CURVOL_R	            <= (others => '0');
               IRQ_ADDR             <= (others => '0');
               REVERB_vLOUT         <= (others => '0');
               rvValid              <= (others => '0');
               staticValid          <= (others => '0');
               REVERB_vROUT         <= (others => '0');
               REVERB_mBASE         <= (others => '0');
               REVERB_dAPF1         <= (others => '0');
               REVERB_dAPF2         <= (others => '0');
               REVERB_vIIR          <= (others => '0');
               REVERB_vCOMB1        <= (others => '0');
               REVERB_vCOMB2        <= (others => '0');
               REVERB_vCOMB3        <= (others => '0');
               REVERB_vCOMB4        <= (others => '0');
               REVERB_vWALL         <= (others => '0');
               REVERB_vAPF1         <= (others => '0');
               REVERB_vAPF2         <= (others => '0');
               REVERB_mLSAME        <= (others => '0');
               REVERB_mRSAME        <= (others => '0');
               REVERB_mLCOMB1       <= (others => '0');
               REVERB_mRCOMB1       <= (others => '0');
               REVERB_mLCOMB2       <= (others => '0');
               REVERB_mRCOMB2       <= (others => '0');
               REVERB_dLSAME        <= (others => '0');
               REVERB_dRSAME        <= (others => '0');
               REVERB_mLDIFF        <= (others => '0');
               REVERB_mRDIFF        <= (others => '0');
               REVERB_mLCOMB3       <= (others => '0');
               REVERB_mRCOMB3       <= (others => '0');
               REVERB_mLCOMB4       <= (others => '0');
               REVERB_mRCOMB4       <= (others => '0');
               REVERB_dLDIFF        <= (others => '0');
               REVERB_dRDIFF        <= (others => '0');
               REVERB_mLAPF1        <= (others => '0');
               REVERB_mRAPF1        <= (others => '0');
               REVERB_mLAPF2        <= (others => '0');
               REVERB_mRAPF2        <= (others => '0');
               REVERB_vLIN          <= (others => '0');
               REVERB_vRIN          <= (others => '0');
            end if;
            
         elsif (SS_wren = '1') then
            
            if (to_integer(SS_Adr) =  2) then capturePosition      <= unsigned(SS_DataWrite(9 downto 0));  end if;
            if (to_integer(SS_Adr) =  3) then ramTransferAddr      <= unsigned(SS_DataWrite(18 downto 0)); end if;
            if (to_integer(SS_Adr) =  4) then reverbCurrentAddress <= unsigned(SS_DataWrite(17 downto 0)); end if;
            if (to_integer(SS_Adr) =  4) then reverbRight          <= SS_DataWrite(31);                    end if;
            if (to_integer(SS_Adr) =  5) then noiseLevel           <= unsigned(SS_DataWrite(15 downto 0)); end if;
            if (to_integer(SS_Adr) =  6) then noiseCnt             <= unsigned(SS_DataWrite(31 downto 0)); end if;
                                                                                               
            if (to_integer(SS_Adr) = 40) then IRQ9                 <= SS_DataWrite(22);                    end if;
                                                                                                       
            if (to_integer(SS_Adr) = 32) then KEYON                <= SS_DataWrite;                        end if;
            if (to_integer(SS_Adr) = 33) then KEYOFF               <= SS_DataWrite;                        end if;
            if (to_integer(SS_Adr) = 34) then PITCHMODENA          <= SS_DataWrite;                        end if;
            if (to_integer(SS_Adr) = 35) then NOISEMODE            <= SS_DataWrite;                        end if;
            if (to_integer(SS_Adr) = 36) then REVERBON             <= SS_DataWrite;                        end if;
            if (to_integer(SS_Adr) = 37) then ENDX                 <= SS_DataWrite;                        end if;
                                                                                                 
            if (to_integer(SS_Adr) = 38) then VOLUME_LEFT          <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 38) then VOLUME_RIGHT         <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 39) then TRANSFERADDR         <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 39) then CNT                  <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 40) then TRANSFER_CNT         <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 41) then CDAUDIO_VOL_L        <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 41) then CDAUDIO_VOL_R        <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 42) then EXT_VOL_L            <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 42) then EXT_VOL_R            <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 43) then CURVOL_L             <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 43) then CURVOL_R             <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 44) then IRQ_ADDR             <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 44) then REVERB_vLOUT         <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 45) then REVERB_vROUT         <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 45) then REVERB_mBASE         <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 46) then REVERB_dAPF1         <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 46) then REVERB_dAPF2         <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 47) then REVERB_vIIR          <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 47) then REVERB_vCOMB1        <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 48) then REVERB_vCOMB2        <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 48) then REVERB_vCOMB3        <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 49) then REVERB_vCOMB4        <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 49) then REVERB_vWALL         <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 50) then REVERB_vAPF1         <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 50) then REVERB_vAPF2         <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 51) then REVERB_mLSAME        <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 51) then REVERB_mRSAME        <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 52) then REVERB_mLCOMB1       <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 52) then REVERB_mRCOMB1       <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 53) then REVERB_mLCOMB2       <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 53) then REVERB_mRCOMB2       <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 54) then REVERB_dLSAME        <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 54) then REVERB_dRSAME        <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 55) then REVERB_mLDIFF        <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 55) then REVERB_mRDIFF        <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 56) then REVERB_mLCOMB3       <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 56) then REVERB_mRCOMB3       <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 57) then REVERB_mLCOMB4       <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 57) then REVERB_mRCOMB4       <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 58) then REVERB_dLDIFF        <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 58) then REVERB_dRDIFF        <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 59) then REVERB_mLAPF1        <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 59) then REVERB_mRAPF1        <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 60) then REVERB_mLAPF2        <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 60) then REVERB_mRAPF2        <= SS_DataWrite(31 downto 16);          end if;
            if (to_integer(SS_Adr) = 61) then REVERB_vLIN          <= SS_DataWrite(15 downto 0);           end if;
            if (to_integer(SS_Adr) = 61) then REVERB_vRIN          <= SS_DataWrite(31 downto 16);          end if;
            
            if (SS_Adr >= 64 and SS_Adr < 256) then
               RamVoice_write <= '1';
               sel_ramvoice_dataa := (1=>'1',others=>'0');
               sel_ramvoice_addra := (2=>'1',others=>'0');
            end if;
            
            if (SS_Adr >= 256 and SS_Adr < 304) then
               voice_volume_mode <= "01";
               RamVoiceVolumes_write <= '1';
               RamVoiceVolumes_dataA <= SS_DataWrite(15 downto 0);
               RamVoiceVolumes_addrA <= SS_Adr(5 downto 0);
            end if;
            
            if (SS_Adr >= 320 and SS_Adr < 370) then
               env_counter_mode <= "01";
               EnvCounterRam_write <= '1';
               EnvCounterRam_addrA <= SS_Adr(5 downto 0);
               EnvCounterRam_dataA <= SS_DataWrite(24 downto 0);
            end if;
            
            if (SS_Adr >= 384 and SS_Adr < 480) then
               voice_record_mode <= "01";
               RamVoiceRecord_addrA <= SS_Adr(6 downto 2);
               case (SS_Adr(1 downto 0)) is
                  when "00" =>
                     RamVoiceRecord_dataA(15 downto  0) <= SS_DataWrite(15 downto  0); --voice.currentAddr
                  
                  when "01" =>
                     RamVoiceRecord_dataA(31 downto 16) <= SS_DataWrite(15 downto  0); -- voice.adpcmLast0
                     RamVoiceRecord_dataA(47 downto 32) <= SS_DataWrite(31 downto 16); -- voice.adpcmLast1
                  
                  when "10" =>
                     RamVoiceRecord_dataA(67 downto 48) <= SS_DataWrite(19 downto  0); -- voice.adpcmSamplePos
                     RamVoiceRecord_dataA(73 downto 68) <= SS_DataWrite(25 downto 20); -- voice.adpcmDecodePtr
                     RamVoiceRecord_dataA(76 downto 74) <= SS_DataWrite(28 downto 26); -- voice.adsrphase
                     
                  when "11" =>
                     RamVoiceRecord_dataA(100 downto 77) <= SS_DataWrite(23 downto 0); -- voice.adsrTicks
                     RamVoiceRecord_dataA(101)           <= SS_DataWrite(24);          -- voice.firstBlock
                     RamVoiceRecord_dataA(102)           <= SS_DataWrite(25);          -- voice.ignoreLoopWB
                     RamVoiceRecord_write <= '1';
                  
                  when others =>
               end case;
            end if;
            
         elsif (ce = '1') then
         
            irqOut <= '0';
            
            envelope_startnext <= '0';
            
            if ((ram_request = '1' or ram_check_irq = '1') and cnt(15) = '1' and cnt(6) = '1' and (IRQ_ADDR = ram_Adr(18 downto 3)) and irq9 = '0') then
               if (irqVoicetrigger = '1' or (state /= VOICE_EVALHEADER and state /= VOICE_EVALSAMPLE)) then
                  if (REPRODUCIBLESPUIRQ = '1') then
                     irqSaved <= '1';
                  else
                     IRQ9 <= '1';
                     irqOut <= '1';
                  end if;
               end if;
            end if;
            
            if (SPUIRQTrigger = '1') then
               if (REPRODUCIBLESPUIRQ = '1') then
                  irqSaved <= '1';
               else
                  IRQ9 <= '1';
                  irqOut <= '1';
               end if;
            end if;
         
            if (bus_write = '1') then
               
               if (bus_addr < 16#180#) then
                  RamVoice_write <= '1';
                  sel_ramvoice_dataa := (2=>'1',others=>'0');
                  sel_ramvoice_addra := (3=>'1',others=>'0');

                  case (bus_addr(3 downto 0)) is
                     when x"8" | x"A" => voice_adsrWrite(to_integer(bus_addr(8 downto 4)))   <= '1';
                     when x"E"        => voice_repeatWrite(to_integer(bus_addr(8 downto 4))) <= '1';
                     when others => null;
                  end case;
                  
               else
                  if bus_addr(9 downto 7) = "011" and bus_addr(0) = '0' and
                     (bus_addr(6) = '1' or STATIC_RB(rv_guest_addr) = '1') then
                     guestRb(to_integer(bus_addr(6 downto 1)))<=bus_dataWrite;
                  end if;
                  if (bus_addr(9 downto 6) = "0110" and bus_addr(0) = '0' and STATIC_RB(rv_guest_addr) = '1') then
                     staticValid(rv_guest_addr)    <= '1';
                  end if;
                  if (bus_addr(9 downto 6) = "0111" and bus_addr(0) = '0') then
                     rvTable_engine(rv_guest_addr) <= bus_dataWrite;
                     rvValid(rv_guest_addr)        <= '1';
                  end if;
                  case (to_integer(bus_addr)) is
                     when 16#180# => VOLUME_LEFT               <= bus_dataWrite;
                     when 16#182# => VOLUME_RIGHT              <= bus_dataWrite;
                  
                     when 16#188# => KEYON(15 downto 0)        <= bus_dataWrite;
                     when 16#18A# => KEYON(31 downto 16)       <= bus_dataWrite;
                     when 16#18C# => KEYOFF(15 downto 0)       <= bus_dataWrite;
                     when 16#18E# => KEYOFF(31 downto 16)      <= bus_dataWrite;
                     when 16#190# => PITCHMODENA(15 downto 0)  <= bus_dataWrite;
                     when 16#192# => PITCHMODENA(31 downto 16) <= bus_dataWrite;
                     when 16#194# => NOISEMODE(15 downto 0)    <= bus_dataWrite;
                     when 16#196# => NOISEMODE(31 downto 16)   <= bus_dataWrite;
                     when 16#198# => REVERBON(15 downto 0)     <= bus_dataWrite;
                     when 16#19A# => REVERBON(31 downto 16)    <= bus_dataWrite;
                     
                     when 16#1A4# => IRQ_ADDR                  <= bus_dataWrite;
                                     
                     when 16#1A6# => 
                        TRANSFERADDR     <= bus_dataWrite;
                        ramTransferAddr  <= unsigned(bus_dataWrite) & "000";
                     
                     when 16#1A8# =>
                        if (FifoIn_Full = '0') then
                           FifoIn_Wr  <= '1';
                           sel_fifoin_din := (0=>'1',others=>'0');
                        end if;
                                                             
                     when 16#1AA# => 
                        if ((CNT(5 downto 4) /= bus_dataWrite(5 downto 4)) and bus_dataWrite(5 downto 4) = "00") then
                           if (CNT(5 downto 4) = "11") then -- read
                              FifoOut_reset <= '1';
                           else -- write
                              FifoIn_reset <= '1';
                           end if;
                        end if;

                        -- todo if enable turned off changed -> mute
                        CNT <= bus_dataWrite;
                        
                        if (bus_dataWrite(6) = '0') then
                           IRQ9 <= '0';
                        end if;
                        
                     when 16#1AC# => TRANSFER_CNT              <= bus_dataWrite;
                                     
                     when 16#1B0# => CDAUDIO_VOL_L             <= bus_dataWrite;
                     when 16#1B2# => CDAUDIO_VOL_R             <= bus_dataWrite;
                     when 16#1B4# => EXT_VOL_L                 <= bus_dataWrite;
                     when 16#1B6# => EXT_VOL_R                 <= bus_dataWrite;
                     
                     when 16#184# => REVERB_vLOUT              <= bus_dataWrite;
                     when 16#186# => REVERB_vROUT              <= bus_dataWrite;
                     when 16#1A2# => REVERB_mBASE              <= bus_dataWrite; reverbCurrentAddress <= unsigned(bus_dataWrite) & "00";
                     when 16#1C0# => REVERB_dAPF1              <= bus_dataWrite;
                     when 16#1C2# => REVERB_dAPF2              <= bus_dataWrite;
                     when 16#1C4# => REVERB_vIIR               <= bus_dataWrite;
                     when 16#1C6# => REVERB_vCOMB1             <= bus_dataWrite;
                     when 16#1C8# => REVERB_vCOMB2             <= bus_dataWrite;
                     when 16#1CA# => REVERB_vCOMB3             <= bus_dataWrite;
                     when 16#1CC# => REVERB_vCOMB4             <= bus_dataWrite;
                     when 16#1CE# => REVERB_vWALL              <= bus_dataWrite;
                     when 16#1D0# => REVERB_vAPF1              <= bus_dataWrite;
                     when 16#1D2# => REVERB_vAPF2              <= bus_dataWrite;
                     when 16#1D4# => REVERB_mLSAME             <= bus_dataWrite;
                     when 16#1D6# => REVERB_mRSAME             <= bus_dataWrite;
                     when 16#1D8# => REVERB_mLCOMB1            <= bus_dataWrite;
                     when 16#1DA# => REVERB_mRCOMB1            <= bus_dataWrite;
                     when 16#1DC# => REVERB_mLCOMB2            <= bus_dataWrite;
                     when 16#1DE# => REVERB_mRCOMB2            <= bus_dataWrite;
                     when 16#1E0# => REVERB_dLSAME             <= bus_dataWrite;
                     when 16#1E2# => REVERB_dRSAME             <= bus_dataWrite;
                     when 16#1E4# => REVERB_mLDIFF             <= bus_dataWrite;
                     when 16#1E6# => REVERB_mRDIFF             <= bus_dataWrite;
                     when 16#1E8# => REVERB_mLCOMB3            <= bus_dataWrite;
                     when 16#1EA# => REVERB_mRCOMB3            <= bus_dataWrite;
                     when 16#1EC# => REVERB_mLCOMB4            <= bus_dataWrite;
                     when 16#1EE# => REVERB_mRCOMB4            <= bus_dataWrite;
                     when 16#1F0# => REVERB_dLDIFF             <= bus_dataWrite;
                     when 16#1F2# => REVERB_dRDIFF             <= bus_dataWrite;
                     when 16#1F4# => REVERB_mLAPF1             <= bus_dataWrite;
                     when 16#1F6# => REVERB_mRAPF1             <= bus_dataWrite;
                     when 16#1F8# => REVERB_mLAPF2             <= bus_dataWrite;
                     when 16#1FA# => REVERB_mRAPF2             <= bus_dataWrite;
                     when 16#1FC# => REVERB_vLIN               <= bus_dataWrite;
                     when 16#1FE# => REVERB_vRIN               <= bus_dataWrite;
                     
                     when others => null;
                  end case;
               end if;
            
            end if; -- end bus write
         
            if (bus_read = '1') then
               sel_bus_dataread := (0=>'1',others=>'0');
               if (bus_addr < 16#180#) then
                  sel_bus_dataread := (1=>'1',others=>'0');   
               elsif (bus_addr >= 16#200# and bus_addr < 16#260#) then
                  sel_bus_dataread := (2=>'1',others=>'0');
               elsif (bus_addr(9 downto 6) = "0111" and bus_addr(0) = '0') then
                  sel_bus_dataread := (3=>'1',others=>'0');
               elsif (bus_addr(9 downto 6) = "0110" and bus_addr(0) = '0' and STATIC_RB(rv_guest_addr) = '1') then
                  sel_bus_dataread := (4=>'1',others=>'0');
               else
                  case (to_integer(bus_addr)) is
                  
                     when 16#188# => sel_bus_dataread := (5=>'1',others=>'0');
                     when 16#18A# => sel_bus_dataread := (6=>'1',others=>'0');
                     when 16#18C# => sel_bus_dataread := (7=>'1',others=>'0');
                     when 16#18E# => sel_bus_dataread := (8=>'1',others=>'0');
                     when 16#19C# => sel_bus_dataread := (9=>'1',others=>'0');
                     when 16#19E# => sel_bus_dataread := (10=>'1',others=>'0');
                  
                     
                
                     when 16#1AE# => sel_bus_dataread := (11=>'1',others=>'0');
                   
                     when 16#1B8# => sel_bus_dataread := (12=>'1',others=>'0');
                     when 16#1BA# => sel_bus_dataread := (13=>'1',others=>'0');
                     
                        
                     when others => null;
                  end case;
               end if;
            end if;
            
            -- envelope
            env_calcticks := env_ticks_of(env_rate);
            env_rate      := unsigned(volumeSetting(6 downto 0));
            
            case (envelopeState) is
            
               when ENV_IDLE =>
                  null;
               
               when ENV_START =>
                  if (volumeSetting(15) = '0') then
                     envelopeState <= ENV_WRITE;
                     sel_envvolume := (0=>'1',others=>'0');
                     envTicksNew   <= '1';
                  else
                     if (envelopeVoice = '1') then
                        if (envelopeRight = '1') then
                           sel_envvolume := (1=>'1',others=>'0');
                        else
                           sel_envvolume := (2=>'1',others=>'0');
                        end if;
                     else
                        if (envelopeRight = '1') then
                           sel_envvolume := (3=>'1',others=>'0');
                        else
                           sel_envvolume := (4=>'1',others=>'0');
                        end if;
                     end if;
                     
                     sel_envticks := (0=>'1',others=>'0'); 
                     envTicksNew     <= EnvCounterRam_dataB(24);
                  
                     envelopeState <= ENV_CALC;
                     
                     if (EnvCounterRam_dataB(24) = '1') then
                        sel_envticks := (1=>'1',others=>'0');
                        envTicksNew <= '0';
                     end if;
                     
                     env_step <= step_env_q;
                  end if;
                  
               when ENV_CALC =>
                  envelopeState <= ENV_WRITE;
                  if (envTicks < 2) then
                     sel_envticks := (1=>'1',others=>'0');
                     if volumeSetting(14)='1' and volumeSetting(13)='0' and envVolume>=16#6000# then
                        if env_rate>=44 then sel_envticks := (2=>'1',others=>'0');
                        elsif env_rate>=40 then sel_envticks := (3=>'1',others=>'0');end if;
                     end if;
                     envVolumeSum := signed(env_mac_result(0)(32 downto 15));                     
                     if (envVolumeSum < 0) then
                        sel_envvolume := (5=>'1',others=>'0');
                     elsif (envVolumeSum > 16#7FFF#) then 
                        sel_envvolume := (6=>'1',others=>'0');
                     else 
                        sel_envvolume := (7=>'1',others=>'0');
                     end if;
                  else
                     sel_envticks := (4=>'1',others=>'0');
                  end if;
                  
               when ENV_WRITE =>
                  if (envelopeVoice = '1') then
                     RamVoiceVolumes_write <= '1';
                     RamVoiceVolumes_dataA <= std_logic_vector(envVolume); voice_volume_mode <= "10";
                     RamVoiceVolumes_addrA <= to_unsigned(envelopeIndex, 6);
                  else
                     if (envelopeRight = '1') then
                        CURVOL_R <= std_logic_vector(envVolume);
                     else
                        CURVOL_L <= std_logic_vector(envVolume);
                     end if;
                  end if;
                  
                  EnvCounterRam_write <= '1';
                  EnvCounterRam_addrA <= to_unsigned(envelopeIndex, 6);
                  EnvCounterRam_dataA <= envTicksNew & std_logic_vector(envTicks); env_counter_mode <= "10";
                     
                  if (envelopeIndex < 49) then
                     envelopeIndex  <= envelopeIndex + 1;
                  end if;
                  if (envelopeRight = '1') then
                     envelopeState   <= ENV_IDLE;
                  else
                     volumeSetting   <= volumeSettingR;
                     envelopeState   <= ENV_START;
                     envelopeRight   <= '1';
                  end if;
                  
            end case;
            
            adsrSetting_q <= adsrSetting;   -- spu-adsr-lean: tables follow combinationally
            
            -- processing
            spu_tick <= '0';
            if (sampleticks < 767) then
               sampleticks <= sampleticks + 1;
            else
               sampleticks <= (others => '0');
               spu_tick    <= '1';
               if (irqSaved = '1') then
                  irqSaved <= '0';
                  IRQ9     <= '1';
                  irqOut   <= '1';
               end if;
            end if;
            
            noiseCheck <= shift_right(to_unsigned(16#8000#, 16), to_integer(unsigned(cnt(13 downto 10)))) & x"0000";
            
            if (sampleticks = 0 and state /= IDLE) then
               if (stashedSamples < 15) then
                  stashedSamples    <= stashedSamples + 1;
               else
                  sound_timeout <= '1';
               end if;
            end if;
            
            if (voiceCounter < 31) then
               voiceCounter <= voiceCounter + 1;
            end if;

            case (state) is
            
               when IDLE =>
                  if (sampleticks = 0 or stashedSamples > 0) then
                     state          <= VOICE_START;
                     index          <= 0;
                     envelopeIndex  <= 0;
                     envelopeVoice  <= '1';
                     
                     soundleft      <= (others => '0');
                     soundright     <= (others => '0');
                     reverbsumleft  <= (others => '0');
                     reverbsumright <= (others => '0');
                     
                     if (stashedSamples > 0 and sampleticks /= 0) then
                        stashedSamples <= stashedSamples - 1;
                     end if;
                  end if;
               
               -- VOICE
               when VOICE_START =>
                  if (bus_write = '0') then
                     state         <= VOICE_READHEADER;
                     voiceCounter  <= 0;
                     
                     -- Mix with the processed (x2 / sweep) level, as stock PSX_MiSTer does,
                     -- not with the raw register: A040 is a fade, not a volume.
                     volLeft       <= signed(RamVoiceVolumes_dataB(1));
                     envVolLeft    <= signed(RamVoiceVolumes_dataB(1));
                     chanLeft      <= (others => '0');
                     chanRight     <= (others => '0');
                     adsrSetting(15 downto 0) <= unsigned(RamVoice_dataB(1));
                     
                     --voice         <= voiceArray(index);
                     sel_voice_currentaddr := (0=>'1',others=>'0');
                     sel_voice_adpcmlast0 := (0=>'1',others=>'0');
                     sel_voice_adpcmlast1 := (0=>'1',others=>'0');
                     sel_voice_adpcmsamplepos := (0=>'1',others=>'0');
                     voice.adpcmDecodePtr <= unsigned(RamVoiceRecord_dataB(0)( 73 downto  68));
                     voice.adsrphase      <= unsigned(RamVoiceRecord_dataB(0)( 76 downto  74));
                     tk_mode := 2; tk_val := unsigned(RamVoiceRecord_dataB(0)(100 downto  77));
                     voice.firstBlock     <= RamVoiceRecord_dataB(0)(101);
                     voice.ignoreLoopWB   <= RamVoiceRecord_dataB(0)(102);
                        
                     reset_adsr <= '0';
                     if (voice_adsrWrite(index) = '1') then
                        voice_adsrWrite(index) <= '0'; 
                        reset_adsr             <= '1';
                     end if;
                     
                     if (voice_repeatWrite(index) = '1') then
                        voice_repeatWrite(index) <= '0'; 
                        if (RamVoiceRecord_dataB(0)(101) = '0') then
                           voice.ignoreLoopWB <= '1';
                        end if;
                     end if;
                     
                     
                  end if;
                     
               when VOICE_READHEADER =>
                  state           <= VOICE_EVALHEADER;
                  ram_request     <= '1';
                  ram_isVoice     <= '1';
                  ram_rnw         <= '1';
                  sel_ram_adr := (0=>'1',others=>'0');
                  
                  irqVoicetrigger <= '0';
                  if (voice.adpcmDecodePtr <= voice.adpcmSamplePos(17 downto 12)) then
                     irqVoicetrigger <= '1';
                  end if;
                  
                  sampleIndex     <= voice.adpcmSamplePos(17 downto 12);
                  volRight        <= signed(RamVoiceVolumes_dataB(1));
                  envVolRight     <= signed(RamVoiceVolumes_dataB(1));
   
                  adsrSetting(31 downto 16) <= unsigned(RamVoice_dataB(1));
                  
                  if (voice.adpcmSamplePos(13 downto 12) > 0) then adpcm_ram_address_b(0) <= to_unsigned(index, 5) & (voice.adpcmSamplePos(16 downto 14) + 1); 
                  else                                             adpcm_ram_address_b(0) <= to_unsigned(index, 5) & voice.adpcmSamplePos(16 downto 14); end if;
                  
                  if (voice.adpcmSamplePos(13 downto 12) > 1) then adpcm_ram_address_b(1) <= to_unsigned(index, 5) & (voice.adpcmSamplePos(16 downto 14) + 1); 
                  else                                             adpcm_ram_address_b(1) <= to_unsigned(index, 5) & voice.adpcmSamplePos(16 downto 14); end if;
                  
                  if (voice.adpcmSamplePos(13 downto 12) > 2) then adpcm_ram_address_b(2) <= to_unsigned(index, 5) & (voice.adpcmSamplePos(16 downto 14) + 1); 
                  else                                             adpcm_ram_address_b(2) <= to_unsigned(index, 5) & voice.adpcmSamplePos(16 downto 14); end if;
                  
                  adpcm_ram_address_b(3) <= to_unsigned(index, 5) & voice.adpcmSamplePos(16 downto 14);
                  
               when VOICE_EVALHEADER =>
                  if (ram_done = '1') then
                     if (unsigned(ram_dataRead(3 downto 0)) > 12) then
                        adpcmShift <= to_unsigned(9, 4);
                     else
                        adpcmShift <= unsigned(ram_dataRead(3 downto 0));
                     end if;
                     if (unsigned(ram_dataRead(6 downto 4)) > 4) then
                        adpcmFilter <= to_unsigned(4, 3);
                     else
                        adpcmFilter <= unsigned(ram_dataRead(6 downto 4));
                     end if;
                     loopEnd      <= ram_dataRead(8);
                     loopRepeat   <= ram_dataRead(9);
                     updateRepeat <= '0';
                     if (ram_dataRead(10) = '1' and voice.adpcmDecodePtr = 0 and voice.ignoreLoopWB = '0') then -- write ADPCM Repeat Address
                        updateRepeat <= '1';
                     end if;
                     volumeSetting      <= unsigned(RamVoice_dataB(1));
                     envelope_startnext <= '1';
                     envelopeRight      <= '0';
                     envelopeState      <= ENV_START; 
                     
                     state           <= VOICE_EVALSAMPLE;
                     ram_request     <= '1';
                     ram_isVoice     <= '1';
                     ram_rnw         <= '1';
                     sel_ram_adr := (1=>'1',others=>'0');
                     
                     -- Physical bank order: no four-way 16-bit crossbars.
                     for i in 0 to 3 loop adpcmSamples(i)<=signed(adpcm_ram_q_b(i));end loop;
                  
                  end if;
                  
               when VOICE_EVALSAMPLE =>
                  if (ram_done = '1') then
                     if (voice.adpcmDecodePtr <= sampleIndex) then
                        state  <= VOICE_DECODESAMPLE;
                     else
                        state  <= VOICE_PICKSAMPLE;
                     end if;
                     adpcmData <= ram_dataRead;
                     decodeCnt <= 0;
                     filterPos <= filtertablePos(to_integer(adpcmFilter));
                     filterNeg <= filtertableNeg(to_integer(adpcmFilter));
                  end if;
                  
                  if (envelope_startnext = '1') then
                     volumeSettingR     <= unsigned(RamVoice_dataB(1));
                  end if;
                  
                  if (reset_adsr = '1') then
                     case (voice.adsrphase) is
                        when ADSRPHASE_OFF     => tk_mode := 1; tk_phase := ADSR_OFF; tk_extra := 0;
                        when ADSRPHASE_ATTACK  => tk_mode := 1; tk_phase := ADSR_ATTACK; tk_extra := 0;
                        when ADSRPHASE_DECAY   => tk_mode := 1; tk_phase := ADSR_DECAY; tk_extra := 0;
                        when ADSRPHASE_SUSTAIN => tk_mode := 1; tk_phase := ADSR_SUSTAIN; tk_extra := 0;
                        when ADSRPHASE_RELEASE => tk_mode := 1; tk_phase := ADSR_RELEASE; tk_extra := 0;
                        when others => null;
                     end case;
                  end if;
               
               when VOICE_DECODESAMPLE =>
                  if (decodeCnt < 3) then
                     decodeCnt <= decodeCnt + 1;
                  else
                     state <= VOICE_PICKSAMPLE;
                  end if;
                  
                  adpcm_decode_0 := step_voice_q;
                  adpcm_decode_1 := resize(shift_right(shared_mul_p(0), 6), 17);
                  adpcm_decode_2 := resize(shift_right(shared_mul_p(1), 6), 16);
                  
                  -- Filter pairs are (0,0), (60,0), (115,-52), (98,-55), (122,-60).
                  -- With signed 16-bit history, floor(products/64) fits 17 and 16 bits.
                  -- Three-term sum lies within +/-125952, inside signed 18-bit range.
                  adpcm_a18:=resize(adpcm_decode_0,18);
                  adpcm_b18:=resize(adpcm_decode_1,18);
                  adpcm_c18:=resize(adpcm_decode_2,18);
                  adpcm_decode_sum:=(adpcm_a18 xor adpcm_b18 xor adpcm_c18)+
                       shift_left((adpcm_a18 and adpcm_b18) or (adpcm_a18 and adpcm_c18) or (adpcm_b18 and adpcm_c18),1);
                  -- synthesis translate_off
                  assert resize(adpcm_decode_sum,20)=resize(adpcm_decode_0,20)+
                         resize(shift_right(shared_mul_p(0),6),20)+resize(shift_right(shared_mul_p(1),6),20)
                     report "ADPCM narrowed carry-save arithmetic mismatch" severity failure;
                   -- synthesis translate_on
                  if (adpcm_decode_sum < -32768) then adpcm_decode_result := x"8000";
                  elsif (adpcm_decode_sum > 32767) then adpcm_decode_result := x"7FFF";
                  else adpcm_decode_result := adpcm_decode_sum(15 downto 0);
                  end if;
                  
                  sel_voice_adpcmlast1 := (1=>'1',others=>'0');
                  sel_voice_adpcmlast0 := (1=>'1',others=>'0');
                  
                  --adpcmSamples(index, to_integer(voice.adpcmDecodePtr) + 3) <= adpcm_decode_result;
                  if (decodeCnt = 0) then
                     sel_adpcm_ram_address_a := (1=>'1',others=>'0');
                  else
                     sel_adpcm_ram_address_a := (2=>'1',others=>'0');
                  end if;
                  sel_adpcm_write_word := (1=>'1',others=>'0');
                  adpcm_write_mask((decodeCnt + 3) mod 4)<='1';
                  adpcm_ram_wren_a((decodeCnt + 3) mod 4) <= '1';
                  
                  if (decodeCnt <= to_integer(sampleIndex(1 downto 0))) then
                     -- (logical target + sampleIndex) mod 4 = (decodeCnt+3) mod 4.
                     adpcmSamples((decodeCnt+3) mod 4) <= adpcm_decode_result;
                  end if;
                  
                  voice.adpcmDecodePtr <= voice.adpcmDecodePtr + 1;
               
               when VOICE_PICKSAMPLE =>
                  state      <= VOICE_APPLYADSR;
                  adsrVolume <= signed(RamVoice_dataB(1));
                  
                  --interpol1  := resize(gauss(255 - to_integer(interpolIndex)) * adpcmSamples(index, to_integer(sampleIndex) + 0), 31); 
                  --interpol2  := resize(gauss(511 - to_integer(interpolIndex)) * adpcmSamples(index, to_integer(sampleIndex) + 1), 31); 
                  --interpol3  := resize(gauss(256 + to_integer(interpolIndex)) * adpcmSamples(index, to_integer(sampleIndex) + 2), 31); 
                  --interpol4  := resize(gauss(  0 + to_integer(interpolIndex)) * adpcmSamples(index, to_integer(sampleIndex) + 3), 31); 
                  sample <= resize(shift_right(signed(gauss_pair(0))+signed(gauss_pair(1)),15),16);
                  --sample     <= adpcmSamples(index, to_integer(sampleIndex) + 3);
                  
                  if (NOISEMODE(index) = '1') then
                     sample <= signed(noiseLevel);
                  end if;
               
               when VOICE_APPLYADSR =>
                  state                <= VOICE_APPLYVOLUME;
                  adsr_volumeCalc      := resize(shift_right(shared_mul_p(0), 15), 17);
                  volume               <= adsr_volumeCalc;
                  if (adsr_volumeCalc < -32768) then voice_lastVolume <= x"8000";
                  elsif (adsr_volumeCalc > 32767) then voice_lastVolume <= x"7FFF";
                  else voice_lastVolume <= adsr_volumeCalc(15 downto 0);
                  end if;
                  
                  step       <= unsigned(RamVoice_dataB(1));
                  if (index > 0 and PITCHMODENA(index) = '1') then
                     step <= pitch_mul_p(30 downto 15);
                  end if;
                  
                  for i in 0 to 3 loop
                     adpcm_ram_address_b(i) <= to_unsigned(index, 5) & "111" ; -- prepare read of last samples for copy back
                  end loop;
                  
                  -- adsr new volume
                  sel_adsrvolumenew := (0=>'1',others=>'0');
                  if (voice.adsrphase /= ADSRPHASE_OFF) then
                     if (voice.adsrTicks < 2) then
                        
                        tk_mode := 1; tk_phase := to_integer(voice.adsrphase); tk_extra := 0;
                        
                        adsr_index    := to_integer(voice.adsrphase);
                        if adsr_exp(adsr_index)='1' and adsr_dec(adsr_index)='0' and adsrVolume>=16#6000# then
                           if adsr_rate(adsr_index)>=44 then tk_extra:=2;
                           elsif adsr_rate(adsr_index)>=40 then tk_extra:=1;end if;
                        end if;
                        adsrVolumeSum := signed(env_mac_result(1)(32 downto 15));                        
                        if (adsrVolumeSum < 0) then
                           sel_adsrvolumenew := (1=>'1',others=>'0');
                        elsif (adsrVolumeSum > 16#7FFF#) then 
                           sel_adsrvolumenew := (2=>'1',others=>'0');
                        else 
                           sel_adsrvolumenew := (3=>'1',others=>'0');
                        end if;
                        
                     else
                        tk_mode := 2; tk_val := voice.adsrTicks - 1;
                     end if;
                  end if;
                  
               when VOICE_APPLYVOLUME =>
                  if (bus_write = '0') then
                     state      <= VOICE_CHECKEND;
                     
                     chanLeft  <= resize(shift_right(shared_mul_p(0), 15), 18);
                     chanRight <= resize(shift_right(shared_mul_p(1), 15), 18);
                     
                     sel_voice_adpcmsamplepos := (1=>'1',others=>'0');
                     
                     -- adsr phase switch
                     if (voice.adsrphase /= ADSRPHASE_OFF and voice.adsrphase /= ADSRPHASE_SUSTAIN) then
                        adsr_index    := to_integer(voice.adsrphase);
                        if ((adsr_dec(adsr_index) = '1' and to_integer(adsrVolumeNew) <= to_integer(adsr_target(adsr_index))) or (adsr_dec(adsr_index) = '0' and to_integer(adsrVolumeNew) >= to_integer(adsr_target(adsr_index)))) then
                           case (voice.adsrphase) is
                              when ADSRPHASE_ATTACK  => voice.adsrphase <= ADSRPHASE_DECAY;   tk_mode := 1; tk_phase := ADSR_DECAY; tk_extra := 0;
                              when ADSRPHASE_DECAY   => voice.adsrphase <= ADSRPHASE_SUSTAIN; tk_mode := 1; tk_phase := ADSR_SUSTAIN; tk_extra := 0;
                              when ADSRPHASE_RELEASE => voice.adsrphase <= ADSRPHASE_OFF;     tk_mode := 1; tk_phase := ADSR_OFF; tk_extra := 0;
                              when others => null;
                           end case;
                        end if;
                     end if;
                     
                     -- writeback repeat address
                     if (updateRepeat = '1') then
                        RamVoice_write <= '1';
                        sel_ramvoice_dataa := (3=>'1',others=>'0');
                        sel_ramvoice_addra := (4=>'1',others=>'0'); 
                     end if;
                     
                  end if;
                  
               when VOICE_CHECKEND =>
                  if (bus_write = '0') then
                     state            <= VOICE_CHECKKEY;
                     
                     -- writeback current ADSR volume
                     RamVoice_write <= '1';
                     sel_ramvoice_dataa := (4=>'1',others=>'0');
                     sel_ramvoice_addra := (5=>'1',others=>'0'); 
                     
                     if (voice.adpcmSamplePos(19 downto 12) >= 28) then
                        voice.firstBlock      <= '0';
                        sel_voice_adpcmsamplepos := (1=>'1',others=>'0'); -- (28 << 12)
                        voice.AdpcmDecodePtr  <= (others => '0');
                        --adpcmSamples(index,0) <= adpcmSamples(index,28);
                        --adpcmSamples(index,1) <= adpcmSamples(index,29);
                        --adpcmSamples(index,2) <= adpcmSamples(index,30);
                        sel_adpcm_ram_address_a := (3=>'1',others=>'0');
                        adpcm_copy_pending <= '1';
                        for i in 0 to 2 loop adpcmSamples(i)<=signed(adpcm_ram_q_b(i)); end loop;
                        adpcm_ram_wren_a       <= "0111";
                        if (loopEnd = '1') then
                           ENDX(index)           <= '1';
                           sel_voice_currentaddr := (1=>'1',others=>'0');
                           if (loopRepeat = '0' and NOISEMODE(index) = '0') then
                              voice.adsrphase <= ADSRPHASE_OFF;
                              sel_ramvoice_dataa := (5=>'1',others=>'0');
                           end if;
                        else
                           sel_voice_currentaddr := (2=>'1',others=>'0');
                        end if;
                     end if;
                     
                     -- spu off
                     --if (cnt(15) = '0') then
                     --   RamVoice_dataA  <= (others => '0');
                     --end if;
                     
                  end if;
                  
               when VOICE_CHECKKEY =>
                  state <= VOICE_END;
               
                  if (KEYOFF(index) = '1') then
                     KEYOFF(index) <= '0';
                     if (voice.adsrphase /= ADSRPHASE_OFF and voice.adsrphase /= ADSR_RELEASE) then
                        voice.adsrphase <= ADSRPHASE_RELEASE;
                        tk_mode := 1; tk_phase := ADSR_RELEASE; tk_extra := 0;
                     end if;
                  end if;  
               
                  if (KEYON(index) = '1') then
                     KEYON(index)            <= '0';
                     ENDX(index)             <= '0';
                     voice_adsrWrite(index)  <= '0'; 
                     voice.firstBlock        <= '1'; 
                     voice.ignoreLoopWB      <= '0'; 
                     voice.adpcmDecodePtr    <= (others => '0');
                     sel_voice_currentaddr := (1=>'1',others=>'0');
                     voice.adsrphase         <= ADSRPHASE_ATTACK;
                     sel_voice_adpcmsamplepos := (2=>'1',others=>'0');
                     sel_voice_adpcmlast0 := (2=>'1',others=>'0');
                     sel_voice_adpcmlast1 := (2=>'1',others=>'0');
                     tk_mode := 1; tk_phase := ADSR_ATTACK; tk_extra := 0;
                     --adpcmSamples(index,0)  <= (others => '0');
                     --adpcmSamples(index,1)  <= (others => '0');
                     --adpcmSamples(index,2)  <= (others => '0');
                     sel_adpcm_ram_address_a := (3=>'1',others=>'0');
                     sel_adpcm_write_word := (0=>'1',others=>'0');
                     adpcm_ram_wren_a        <= "0111";
                  end if;   
                  
                  -- spu off
                  --if (cnt(15) = '0') then
                  --   voice.adsrphase <= ADSRPHASE_OFF;
                  --end if;
                  
               when VOICE_END =>
                  if (cnt(14) = '1') then -- mute voices
                     soundleft  <= mixleft_sum;
                     soundright <= mixright_sum;
                  end if;
                  if (REVERBON(index) = '1') then
                     reverbsumleft  <= rvmixleft_sum;
                     reverbsumright <= rvmixright_sum;
                  end if;
                  
                  if (index = 1) then rvw_we := '1'; rvw_addr := 13; sel_rvw_data := (1=>'1',others=>'0'); end if;
                  if (index = 3) then rvw_we := '1'; rvw_addr := 14; sel_rvw_data := (1=>'1',others=>'0'); end if;
                  
                  sel_ram_adr := (2=>'1',others=>'0');
                  
                  if (CNT(5 downto 4) = "11" and FifoOut_NearFull = '0') then
                     state           <= RAM_READ;
                     ram_request     <= '1';
                     ram_isTransfer  <= '1';
                     ram_rnw         <= '1';
                     ramTransferAddr <= ramTransferAddr + 2;
                  elsif (FifoIn_Empty = '0') then
                     state           <= RAM_WRITE;
                     ram_request     <= '1';
                     ram_isTransfer  <= '1';
                     ram_rnw         <= '0';
                     sel_ram_datawrite := (0=>'1',others=>'0');
                     FifoIn_Rd       <= '1';
                     ramTransferAddr <= ramTransferAddr + 2;
                  else
                     state         <= RAM_WAIT;
                     ram_check_irq <= '1'; -- seperate signal, so there is no useless SPU request to ddr3
                  end if;
                  
                  --voiceArray(index) <= voice;
                  voice_record_mode <= "10";
                  RamVoiceRecord_write <= '1';
                  RamVoiceRecord_addrA <= to_unsigned(index, 5);
                  RamVoiceRecord_dataA( 15 downto   0) <= std_logic_vector(voice.currentAddr);
                  RamVoiceRecord_dataA( 31 downto  16) <= std_logic_vector(voice.adpcmLast0);
                  RamVoiceRecord_dataA( 47 downto  32) <= std_logic_vector(voice.adpcmLast1);
                  RamVoiceRecord_dataA( 67 downto  48) <= std_logic_vector(voice.adpcmSamplePos);
                  RamVoiceRecord_dataA( 73 downto  68) <= std_logic_vector(voice.adpcmDecodePtr);
                  RamVoiceRecord_dataA( 76 downto  74) <= std_logic_vector(voice.adsrphase);
                  RamVoiceRecord_dataA(100 downto  77) <= std_logic_vector(voice.adsrTicks);
                  RamVoiceRecord_dataA(101)            <= voice.firstBlock;
                  RamVoiceRecord_dataA(102)            <= voice.ignoreLoopWB;

               -- DATA TRANSFER   
               when RAM_READ =>
                  if (ram_done = '1') then
                     state       <= RAM_WAIT;
                     FifoOut_Din <= ram_dataRead;
                     FifoOut_Wr  <= '1';
                     FifoOut_Cnt <= FifoOut_Cnt + 1;
                  end if;
               
               when RAM_WRITE =>
                  if (ram_done = '1') then
                     state <= RAM_WAIT;
                  end if;
                  
               when RAM_WAIT =>
                  if (voiceCounter >= 23 or useSDRAM = '0') then
                     if (index = 23) then
                        if (cnt(7) = '1' and REVERBOFF = '0') then
                           ram_ReverbIndex <= 0;
                           state           <= REVERB_READ1;
                        else
                           ram_ReverbIndex <= 6;
                           state           <= REVERB_READ2;
                        end if;
                        reverb_count <= 0;
                        
                        -- CD audio add
                        cdProcStep     <= 0;
                        if (cnt(0) = '1') then
                           soundleft      <= mixleft_sum;
                           soundright     <= mixright_sum;
                           if (cnt(2) = '1') then
                              reverbsumleft  <= rvmixleft_sum;
                              reverbsumright <= rvmixright_sum;
                           end if;
                        end if;
                        
                     else
                        state <= VOICE_START;
                        index <= index + 1;
                     end if;
                  end if;

               -- REVERB
               when REVERB_READ1 =>
                  if (reverb_count = 0 or ram_done = '1') then
                     reverb_count <= reverb_count + 1;
                     if (reverb_count < 4) then
                        ram_request    <= '1';
                        ram_isReverb   <= '1';
                        ram_rnw        <= '1';
                        sel_ram_adr := (3=>'1',others=>'0');
                     end if;
                     case (reverb_count) is
                        when 1 => rvw_we := '1'; rvw_addr := 0; sel_rvw_data := (2=>'1',others=>'0'); 
                        when 2 => rvw_we := '1'; rvw_addr := 1; sel_rvw_data := (2=>'1',others=>'0');
                        when 3 => rvw_we := '1'; rvw_addr := 2; sel_rvw_data := (2=>'1',others=>'0');
                        when 4 => rvw_we := '1'; rvw_addr := 3; sel_rvw_data := (2=>'1',others=>'0'); state <= REVERB_PROCOUT; reverb_count <= 0;
                        when others => null;                     
                     end case;
                  end if;
                  if (ram_done = '1') then
                     ram_ReverbIndex <= ram_ReverbIndex + 1;
                  end if;
               
               when REVERB_PROCOUT =>
                  reverb_count <= reverb_count + 1;
                  case (reverb_count) is
                     when 0 => 
                        -- wallmult = (value1 * PSXRegs.SPU_REVERB_vWALL) >> 14;
                        sel_soundmul1 := (0=>'1',others=>'0'); 
                        sel_soundmul2 := (0=>'1',others=>'0');  
                        
                     when 1 =>
                        -- volmult = (sample * REVERB_vIN) >> 14;
                        sel_soundmul1 := (1=>'1',others=>'0');              
                        sel_soundmul2 := (1=>'1',others=>'0');  
                        
                     when 2 => 
                        -- wallmult = (value2 * PSXRegs.SPU_REVERB_vWALL) >> 14;     
                        sel_soundmul1 := (0=>'1',others=>'0'); 
                        sel_soundmul2 := (0=>'1',others=>'0');                     
                        
                     when 3 =>
                        --IIR_INPUT_A = clamp16((wallmult + volmult) >> 1);
                        -- IIRmultNew = (IIR_INPUT_A * PSXRegs.SPU_REVERB_vIIR) >> 14;                     
                        sel_soundmul1 := (2=>'1',others=>'0');
                        sel_soundmul2 := (0=>'1',others=>'0');
                     
                     when 4 =>
                        --IIR_INPUT_B = clamp16((wallmult + volmult) >> 1);
                        rvw_we := '1'; rvw_addr := 6; sel_rvw_data := (3=>'1',others=>'0');
                        --IIRMultOld = IIASM(PSXRegs.SPU_REVERB_vIIR, value3) >> 14;
                        sel_soundmul1 := (0=>'1',others=>'0');   -- spu-reverb-operands: factors swapped
                        if (signed(rv_engine_q) = -32768) then
                           if (signed(rv_work_q) = -32768) then
                              sel_soundmul2 := (2=>'1',others=>'0');
                           else
                              sel_soundmul2 := (3=>'1',others=>'0');
                           end if;
                        else
                           sel_soundmul2 := (4=>'1',others=>'0');
                        end if;
                        
                     when 5 =>
                        -- IIRmultNew = (IIR_INPUT_B * PSXRegs.SPU_REVERB_vIIR) >> 14;#
                        sel_soundmul1 := (0=>'1',others=>'0');
                        sel_soundmul2 := (0=>'1',others=>'0');
                        
                     when 6 =>
                        -- IIR_A = clamp16((IIRmultNew + IIRMultOld) >> 1);
                        rvw_we := '1'; rvw_addr := 7; sel_rvw_data := (3=>'1',others=>'0');
                        -- IIRMultOld = IIASM(PSXRegs.SPU_REVERB_vIIR, value4) >> 14;
                        sel_soundmul1 := (0=>'1',others=>'0');   -- spu-reverb-operands: factors swapped
                        if (signed(rv_engine_q) = -32768) then
                           if (signed(rv_work_q) = -32768) then
                              sel_soundmul2 := (2=>'1',others=>'0');
                           else
                              sel_soundmul2 := (3=>'1',others=>'0');
                           end if;
                        else
                           sel_soundmul2 := (4=>'1',others=>'0');
                        end if;
                        
                     when 7 => null;
                     
                     when 8 => 
                        -- IIR_B = clamp16((IIRmultNew + IIRMultOld) >> 1);
                        rvw_we := '1'; rvw_addr := 8; sel_rvw_data := (3=>'1',others=>'0');
                     
                        state <= REVERB_WRITE1; 
                        reverb_count <= 0;
                     when others => null;                     
                  end case;
               
               when REVERB_WRITE1 =>
                  if (reverb_count = 0 or ram_done = '1') then
                     reverb_count <= reverb_count + 1;
                     if (reverb_count < 2) then
                        ram_request    <= '1';
                        ram_isReverb   <= '1';
                        ram_rnw        <= '0';
                        sel_ram_adr := (3=>'1',others=>'0');
                     end if;
                     case (reverb_count) is
                        when 0 => sel_ram_datawrite := (1=>'1',others=>'0'); 
                        when 1 => sel_ram_datawrite := (1=>'1',others=>'0'); 
                        when 2 => state <= REVERB_READ2; reverb_count <= 0; ram_ReverbIndex <= 4;
                        when others => null;                     
                     end case;
                  end if;
               
               when REVERB_READ2 =>
                  if (reverb_count = 0 or ram_done = '1') then
                     reverb_count <= reverb_count + 1;
                     if (reverb_count < 6) then
                        ram_request    <= '1';
                        ram_isReverb   <= '1';
                        ram_rnw        <= '1';
                        sel_ram_adr := (3=>'1',others=>'0');
                     end if;
                     case (reverb_count) is
                        when 1 => rvw_we := '1'; rvw_addr := 0; sel_rvw_data := (2=>'1',others=>'0'); 
                        when 2 => rvw_we := '1'; rvw_addr := 1; sel_rvw_data := (2=>'1',others=>'0');
                        when 3 => rvw_we := '1'; rvw_addr := 2; sel_rvw_data := (2=>'1',others=>'0');
                        when 4 => rvw_we := '1'; rvw_addr := 3; sel_rvw_data := (2=>'1',others=>'0');
                        when 5 => rvw_we := '1'; rvw_addr := 4; sel_rvw_data := (2=>'1',others=>'0');
                        when 6 => rvw_we := '1'; rvw_addr := 5; sel_rvw_data := (2=>'1',others=>'0'); state <= REVERB_PROCIN; reverb_count <= 0;
                        when others => null;                     
                     end case;
                  end if;
                  
                  if (ram_done = '1' and ram_ReverbIndex < 9) then
                     ram_ReverbIndex <= ram_ReverbIndex + 1;
                  end if;
                               
                  -- start envelope calculation
                  if (reverb_count = 0) then 
                     envelopeVoice  <= '0';
                     volumeSetting  <= unsigned(VOLUME_LEFT);
                     volumeSettingR <= unsigned(VOLUME_RIGHT);
                     envelopeRight  <= '0';
                     envelopeState  <= ENV_START; 
                  end if;
               
               when REVERB_PROCIN =>
                  reverb_count <= reverb_count + 1;
                  case (reverb_count) is
                     when 0 => 
                        -- acc_mul1 = (valueOut1 * PSXRegs.SPU_REVERB_vCOMB1) >> 14;
                        sel_soundmul1 := (0=>'1',others=>'0'); 
                        sel_soundmul2 := (0=>'1',others=>'0');  
                        
                     when 1 => 
                        -- acc_mul2 = (valueOut1 * PSXRegs.SPU_REVERB_vCOMB1) >> 14;
                        sel_soundmul1 := (0=>'1',others=>'0'); 
                        sel_soundmul2 := (0=>'1',others=>'0');  
                        
                     when 2 => 
                        reverb_acc <= resize(soundmulresult14, 20);
                        -- acc_mul3 = (valueOut1 * PSXRegs.SPU_REVERB_vCOMB1) >> 14;
                        sel_soundmul1 := (0=>'1',others=>'0'); 
                        sel_soundmul2 := (0=>'1',others=>'0');  
                        
                     when 3 => 
                        reverb_acc <= rv_sum0(19 downto 0);
                        -- acc_mul4 = (valueOut1 * PSXRegs.SPU_REVERB_vCOMB1) >> 14;
                        sel_soundmul1 := (0=>'1',others=>'0'); 
                        sel_soundmul2 := (0=>'1',others=>'0');  

                     when 4 =>
                        reverb_acc <= rv_sum0(19 downto 0);
                        -- apf1negMul = (valueOut5 * apf1neg) >> 14;
                        sel_soundmul1 := (0=>'1',others=>'0'); 
                        sel_soundmul2 := (5=>'1',others=>'0');  
                     
                     when 5 => 
                        reverb_acc <= rv_sum0(19 downto 0);
                     
                     when 6 =>
                        -- MDA = clamp16((ACC + apf1negMul) >> 1);
                        rvw_we := '1'; rvw_addr := 9; sel_rvw_data := (3=>'1',others=>'0');
                        -- apf2negMul = (valueOut6 * apf2neg) >> 14;
                        sel_soundmul1 := (0=>'1',others=>'0'); 
                        sel_soundmul2 := (6=>'1',others=>'0');  
                        
                     when 7 =>
                        -- apf1posMul = (MDA * PSXRegs.SPU_REVERB_vAPF1) >> 14;
                        sel_soundmul1 := (0=>'1',others=>'0'); 
                        sel_soundmul2 := (0=>'1',others=>'0');  
                        
                     when 8 => null;
                     
                     when 9 =>
                        -- MDB = clamp16(valueOut5 + ((apf1posMul + apf2negMul) >> 1));
                        rvw_we := '1'; rvw_addr := 10; sel_rvw_data := (3=>'1',others=>'0');

                     when 10 =>
                        -- apf2posMul = (MDB * PSXRegs.SPU_REVERB_vAPF2) >> 15;
                        sel_soundmul1 := (0=>'1',others=>'0'); 
                        sel_soundmul2 := (0=>'1',others=>'0'); 

                     when 11 => null;

                     when 12 =>
                        -- IVB = clamp16(valueOut6 + apf2posMul);
                        if (reverbRight = '1') then
                           rvw_we := '1'; rvw_addr := 12; sel_rvw_data := (3=>'1',others=>'0'); rvLastValid(1) <= '1';
                        else
                           rvw_we := '1'; rvw_addr := 11; sel_rvw_data := (3=>'1',others=>'0'); rvLastValid(0) <= '1';
                        end if;
                        
                        reverb_count <= 0;
                        if (cnt(7) = '1' and REVERBOFF = '0') then
                           state <= REVERB_WRITE2;
                        else
                           state <= REVERB_END;
                        end if;
                        
                     when others => null;                     
                  end case;
               
               when REVERB_WRITE2 =>
                  if (reverb_count = 0 or ram_done = '1') then
                     reverb_count <= reverb_count + 1;
                     if (reverb_count < 2) then
                        ram_request    <= '1';
                        ram_isReverb   <= '1';
                        ram_rnw        <= '0';
                        sel_ram_adr := (3=>'1',others=>'0');
                     end if;
                     case (reverb_count) is
                        when 0 => sel_ram_datawrite := (1=>'1',others=>'0'); 
                        when 1 => sel_ram_datawrite := (1=>'1',others=>'0'); 
                        when 2 => state <= REVERB_END; reverb_count <= 0;
                        when others => null;                     
                     end case;
                  end if;
                  
               when REVERB_END =>
                  reverb_count <= reverb_count + 1;
                  case (reverb_count) is
                     when 0 => 
                        -- left = (reverbLastLeft * PSXRegs.SPU_REVERB_vLOUT) >> 15;
                        sel_soundmul1 := (3=>'1',others=>'0'); 
                        sel_soundmul2 := (7=>'1',others=>'0'); 
                        
                     when 1 =>
                        -- right = (reverbLastRight * PSXRegs.SPU_REVERB_vROUT) >> 15;
                        sel_soundmul1 := (3=>'1',others=>'0'); 
                        sel_soundmul2 := (8=>'1',others=>'0'); 
                        
                     when 2 =>
                        if (REVERBOFF = '0') then
                           soundleft <= mixleft_sum;
                        end if;
                     
                     when 3 =>
                        if (REVERBOFF = '0') then
                           soundright  <= mixright_sum;
                        end if;
                        state       <= CAPTURE0;
                        endProcStep <= 0;
                        reverbRight <= not reverbRight;
                        if (reverbRight = '1') then
                           if (reverbCurrentAddress = 16#3FFFF#) then
                              reverbCurrentAddress <= unsigned(REVERB_mBASE) & "00";
                           else
                              reverbCurrentAddress <= reverbCurrentAddress + 1;
                           end if;
                        end if;
                     
                     when others => null; 
                     
                  end case;

               -- CAPTURE
               when CAPTURE0 =>
                  state <= CAPTURE1;
                  ram_request   <= '1';
                  ram_rnw       <= '0';
                  sel_ram_adr := (4=>'1',others=>'0');
                  sel_ram_datawrite := (2=>'1',others=>'0');  
                  
               when CAPTURE1 =>
                  state <= CAPTURE2;
                  ram_request   <= '1';
                  ram_rnw       <= '0';
                  sel_ram_adr := (5=>'1',others=>'0');
                  sel_ram_datawrite := (3=>'1',others=>'0'); 
                  
                  -- noise
                  case (CNT(9 downto 8)) is
                     when "01" => noise_add := true; noise_inc := to_unsigned(84,17);
                     when "10" => noise_add := true; noise_inc := to_unsigned(140,17);
                     when "11" => noise_add := true; noise_inc := to_unsigned(180,17);
                     when others => null;
                  end case;
               
               when CAPTURE2 =>
                  state <= CAPTURE3;
                  ram_request   <= '1';
                  ram_rnw       <= '0';
                  sel_ram_adr := (6=>'1',others=>'0');
                  sel_ram_datawrite := (1=>'1',others=>'0');  

                  -- noise
                  if (noiseCnt(15 downto 0) >= 210) then
                     noise_add := true; noise_inc := to_unsigned(130862,17);
                  else
                     noise_add := true; noise_inc := to_unsigned(65536,17);
                  end if;                  
               
               when CAPTURE3 =>
                  capturePosition <= capturePosition + 2;
                  state           <= IDLE;
               
                  ram_request   <= '1';
                  ram_rnw       <= '0';
                  sel_ram_adr := (7=>'1',others=>'0');
                  sel_ram_datawrite := (1=>'1',others=>'0'); 
                  
                  -- updateNoise
                  --CNT(13 downto 8) <= std_logic_vector(unsigned(CNT(13 downto 8)) + 1); -- autotest, never synthesize!
                  
                  if (noiseCnt >= noiseCheck) then
                     noiseCnt   <= noiseCnt and (noiseCheck - 1);
                     noiseLevel <= noiseLevel(14 downto 0) & (noiseLevel(15) xor noiseLevel(12) xor noiseLevel(11) xor noiseLevel(10) xor '1');
                  end if;
                  
            end case;

            busy <= '0';
            if (CNT(5 downto 4) = "10" and FifoIn_Empty = '0') then
               busy <= '1';
            end if;
            if (CNT(5 downto 4) = "11" and FifoOut_NearFull = '0') then
               busy <= '1';
            end if;
            
            -- cd sound processing
            case (cdProcStep) is
               when 0 =>
                  sel_soundmul1 := (4=>'1',others=>'0');
                  sel_soundmul2 := (9=>'1',others=>'0');
                  
               when 1 =>
                  sel_soundmul1 := (5=>'1',others=>'0');
                  sel_soundmul2 := (10=>'1',others=>'0'); 
                  
               when 2 =>
                  cd_next_left <= resize(soundmulresult15, 17);
               
               when 3 =>
                  cd_next_right <= resize(soundmulresult15, 17);
               
               when others => null;
            end case;
            if (cdProcStep < 4) then
               cdProcStep <= cdProcStep + 1;
            end if; 
            
            -- sound end processing
            case (endProcStep) is
               when 0 =>
                  sel_soundmul1 := (6=>'1',others=>'0');
                  sel_soundmul2 := (11=>'1',others=>'0');
                  
               when 1 =>
                  sel_soundmul1 := (7=>'1',others=>'0');
                  sel_soundmul2 := (12=>'1',others=>'0'); 
                  
               when 2 =>
                  if (soundmulresult15 < -32768) then sound_out_left <= x"8000";
                  elsif (soundmulresult15 > 32767) then sound_out_left <= x"7FFF";
                  else sound_out_left <= std_logic_vector(soundmulresult15(15 downto 0));
                  end if;
               
               when 3 =>
                  pocket_audio_tick <= '1';
                  if (soundmulresult15 < -32768) then sound_out_right <= x"8000";
                  elsif (soundmulresult15 > 32767) then sound_out_right <= x"7FFF";
                  else sound_out_right <= std_logic_vector(soundmulresult15(15 downto 0));
                  end if;
               
               when others => null;
            end case;
            if (endProcStep < 4) then
               endProcStep <= endProcStep + 1;
            end if; 
            
            soundmulresult := soundmul1 * soundmul2;
            soundmulresult14 <= resize(shift_right(soundmulresult, 14), 26);  
            soundmulresult15 <= resize(shift_right(soundmulresult, 15), 25);  
            
            soundmulresult14_1 <= soundmulresult14;

         end if; -- ce
         
         if (rep_counter > 0 and cpuPaused = '0') then
            rep_counter <= rep_counter - 1;
            if (rep_counter = 1) then
               rep_done <= '1';
            end if;
         end if;
         
         if (dma_write = '1' and ce = '1') then
            if (FifoIn_Full = '0') then
               FifoIn_Wr  <= '1';
               sel_fifoin_din := (1=>'1',others=>'0');
            end if;
            if (REPRODUCIBLESPUDMA = '1') then
               rep_counter <= rep_counter + 36;
               rep_done    <= '0';
            end if;
         end if;
         
         if (dma_read = '1' and FifoOut_Cnt > 0) then
            FifoOut_Cnt <= FifoOut_Cnt - 1;
            if (state = RAM_READ and ram_done = '1') then
               FifoOut_Cnt <= FifoOut_Cnt;
            end if;
         end if;
         
         if (FifoOut_reset = '1') then
            FifoOut_Cnt <= 0;
         end if;
         
         if (SPUon = '0') then
            sound_out_left  <= (others => '0');
            sound_out_right <= (others => '0');
         end if;
         
         if (SS_RAM_request = '1') then
            sel_ram_datawrite := (4=>'1',others=>'0');    
            sel_ram_adr := (8=>'1',others=>'0');       
            ram_request    <= SS_RAM_request; 
            ram_isTransfer <= '1';            
            ram_rnw        <= SS_RAM_rnw;        
         end if;
         
         if noise_add then noiseCnt <= noiseCnt + resize(noise_inc,32); end if;
         -- spu-adsr-ticks: the last voice.adsrTicks load of this clock, one decoder
         if (tk_mode = 1) then
            voice.adsrTicks <= voice_ticks_of(adsr_rate_q(tk_phase),tk_extra);
         elsif (tk_mode = 2) then
            voice.adsrTicks <= tk_val;
         end if;

         if sel_soundmul1/=std_logic_vector'(7 downto 0=>'0') then
            soundmul1 <= gate_signed(resize(signed(rv_work_q), 24),sel_soundmul1(0)) or
               gate_signed(reverb_sample,sel_soundmul1(1)) or
               gate_signed(resize(rv_clamp_q, 24),sel_soundmul1(2)) or
               gate_signed(resize(rv_last_q, 24),sel_soundmul1(3)) or
               gate_signed(resize(cd_left, 24),sel_soundmul1(4)) or
               gate_signed(resize(cd_right, 24),sel_soundmul1(5)) or
               gate_signed(soundleft,sel_soundmul1(6)) or
               gate_signed(soundright,sel_soundmul1(7));
         end if;
         if sel_soundmul2/=std_logic_vector'(12 downto 0=>'0') then
            soundmul2 <= gate_signed(resize(signed(rv_engine_q), 18),sel_soundmul2(0)) or
               gate_signed(resize(signed(REVERB_vIN), 18),sel_soundmul2(1)) or
               gate_signed(to_signed(-65536, 18),sel_soundmul2(3)) or
               gate_signed(to_signed(32768, 18) - resize(signed(rv_engine_q), 18),sel_soundmul2(4)) or
               gate_signed(resize(signed(apf1neg), 18),sel_soundmul2(5)) or
               gate_signed(resize(signed(apf2neg), 18),sel_soundmul2(6)) or
               gate_signed(resize(signed(REVERB_vLOUT), 18),sel_soundmul2(7)) or
               gate_signed(resize(signed(REVERB_vROUT), 18),sel_soundmul2(8)) or
               gate_signed(resize(signed(CDAUDIO_VOL_L), 18),sel_soundmul2(9)) or
               gate_signed(resize(signed(CDAUDIO_VOL_R), 18),sel_soundmul2(10)) or
               gate_signed(resize(signed(CURVOL_L), 18),sel_soundmul2(11)) or
               gate_signed(resize(signed(CURVOL_R), 18),sel_soundmul2(12));
         end if;
         if sel_ram_adr/=std_logic_vector'(8 downto 0=>'0') then
            -- synthesis translate_off
            if sel_ram_adr(3)='1' then
               assert reverb_calcAddr=reverb_legacy_calcAddr report "Reverb address phase/arithmetic mismatch" severity failure;
            end if;
            -- synthesis translate_on
            ram_Adr <= gate_std_logic_vector(std_logic_vector(voice.currentAddr) & "000",sel_ram_adr(0)) or
               gate_std_logic_vector(std_logic_vector((voice.currentAddr & "000" ) + (voice.adpcmDecodePtr(5 downto 2) & '0') + 2),sel_ram_adr(1)) or
               gate_std_logic_vector(std_logic_vector(ramTransferAddr),sel_ram_adr(2)) or
               gate_std_logic_vector(std_logic_vector(reverb_calcAddr),sel_ram_adr(3)) or
               gate_std_logic_vector("0000000" & "00" & std_logic_vector(capturePosition),sel_ram_adr(4)) or
               gate_std_logic_vector("0000000" & "01" & std_logic_vector(capturePosition),sel_ram_adr(5)) or
               gate_std_logic_vector("0000000" & "10" & std_logic_vector(capturePosition),sel_ram_adr(6)) or
               gate_std_logic_vector("0000000" & "11" & std_logic_vector(capturePosition),sel_ram_adr(7)) or
               gate_std_logic_vector(SS_RAM_Adr,sel_ram_adr(8));
         end if;
         if sel_ram_datawrite/=std_logic_vector'(4 downto 0=>'0') then
            ram_dataWrite <= gate_std_logic_vector(FifoIn_Dout,sel_ram_datawrite(0)) or
               gate_std_logic_vector(rv_work_q,sel_ram_datawrite(1)) or
               gate_std_logic_vector(std_logic_vector(cd_left),sel_ram_datawrite(2)) or
               gate_std_logic_vector(std_logic_vector(cd_right),sel_ram_datawrite(3)) or
               gate_std_logic_vector(SS_RAM_dataWrite,sel_ram_datawrite(4));
         end if;
         if sel_bus_dataread/=std_logic_vector'(13 downto 0=>'0') then
            bus_dataRead <= gate_std_logic_vector(std_logic_vector'(15 downto 0=>'1'),sel_bus_dataread(0)) or
               gate_std_logic_vector(RamVoice_dataB(0),sel_bus_dataread(1)) or
               gate_std_logic_vector(RamVoiceVolumes_dataB(0),sel_bus_dataread(2)) or
               gate_std_logic_vector(rv_guest_q,sel_bus_dataread(3)) or
               gate_std_logic_vector(static_q,sel_bus_dataread(4)) or
               gate_std_logic_vector(KEYON(15 downto 0),sel_bus_dataread(5)) or
               gate_std_logic_vector(KEYON(31 downto 16),sel_bus_dataread(6)) or
               gate_std_logic_vector(KEYOFF(15 downto 0),sel_bus_dataread(7)) or
               gate_std_logic_vector(KEYOFF(31 downto 16),sel_bus_dataread(8)) or
               gate_std_logic_vector(ENDX(15 downto 0),sel_bus_dataread(9)) or
               gate_std_logic_vector(ENDX(31 downto 16),sel_bus_dataread(10)) or
               gate_std_logic_vector(STAT,sel_bus_dataread(11)) or
               gate_std_logic_vector(CURVOL_L,sel_bus_dataread(12)) or
               gate_std_logic_vector(CURVOL_R,sel_bus_dataread(13));
         end if;
         if sel_ramvoice_dataa/=std_logic_vector'(5 downto 0=>'0') then
            RamVoice_dataA <= gate_std_logic_vector(SS_DataWrite(15 downto 0),sel_ramvoice_dataa(1)) or
               gate_std_logic_vector(bus_dataWrite,sel_ramvoice_dataa(2)) or
               gate_std_logic_vector(std_logic_vector(voice.currentAddr),sel_ramvoice_dataa(3)) or
               gate_std_logic_vector(std_logic_vector(adsrVolumeNew),sel_ramvoice_dataa(4));
         end if;
         if sel_ramvoice_addra/=std_logic_vector'(5 downto 0=>'0') then
            RamVoice_addrA <= gate_unsigned(RamVoice_addrA + 1,sel_ramvoice_addra(1)) or
               gate_unsigned(SS_Adr(7 downto 0) - 64,sel_ramvoice_addra(2)) or
               gate_unsigned(bus_addr(8 downto 1),sel_ramvoice_addra(3)) or
               gate_unsigned(to_unsigned((index * 8) + 7, 8),sel_ramvoice_addra(4)) or
               gate_unsigned(to_unsigned((index * 8) + 6, 8),sel_ramvoice_addra(5));
         end if;
         if sel_voice_currentaddr/=std_logic_vector'(2 downto 0=>'0') then
            voice.currentAddr <= gate_unsigned(unsigned(RamVoiceRecord_dataB(0)( 15 downto   0)),sel_voice_currentaddr(0)) or
               gate_unsigned(unsigned(RamVoice_dataB(1)(15 downto 1)) & '0',sel_voice_currentaddr(1)) or
               gate_unsigned(voice.currentAddr + 2,sel_voice_currentaddr(2));
         end if;
         if sel_voice_adpcmsamplepos/=std_logic_vector'(2 downto 0=>'0') then
            voice.adpcmSamplePos <= gate_unsigned(unsigned(RamVoiceRecord_dataB(0)( 67 downto  48)),sel_voice_adpcmsamplepos(0)) or
               gate_unsigned(voice.adpcmSamplePos + samplepos_delta,sel_voice_adpcmsamplepos(1));
         end if;
         if sel_voice_adpcmlast0/=std_logic_vector'(2 downto 0=>'0') then
            voice.adpcmLast0 <= gate_signed(signed(RamVoiceRecord_dataB(0)( 31 downto  16)),sel_voice_adpcmlast0(0)) or
               gate_signed(adpcm_decode_result,sel_voice_adpcmlast0(1));
         end if;
         if sel_voice_adpcmlast1/=std_logic_vector'(2 downto 0=>'0') then
            voice.adpcmLast1 <= gate_signed(signed(RamVoiceRecord_dataB(0)( 47 downto  32)),sel_voice_adpcmlast1(0)) or
               gate_signed(voice.adpcmLast0,sel_voice_adpcmlast1(1));
         end if;
         if sel_envvolume/=std_logic_vector'(7 downto 0=>'0') then
            envVolume <= gate_signed(signed(volumeSetting(14 downto 0) & '0'),sel_envvolume(0)) or
               gate_signed(envVolRight,sel_envvolume(1)) or
               gate_signed(envVolLeft,sel_envvolume(2)) or
               gate_signed(signed(CURVOL_R),sel_envvolume(3)) or
               gate_signed(signed(CURVOL_L),sel_envvolume(4)) or
               gate_signed(x"7FFF",sel_envvolume(6)) or
               gate_signed(resize(envVolumeSum, 16),sel_envvolume(7));
         end if;
         if sel_envticks/=std_logic_vector'(4 downto 0=>'0') then
            envTicks <= gate_unsigned(unsigned(EnvCounterRam_dataB(23 downto 0)),sel_envticks(0)) or
               gate_unsigned(env_calcticks,sel_envticks(1)) or
               gate_unsigned("00" & env_calcticks(23 downto 2),sel_envticks(2)) or
               gate_unsigned("0" & env_calcticks(23 downto 1),sel_envticks(3)) or
               gate_unsigned(envTicks - 1,sel_envticks(4));
         end if;
         if sel_adsrvolumenew/=std_logic_vector'(3 downto 0=>'0') then
            adsrVolumeNew <= gate_signed(adsrVolume,sel_adsrvolumenew(0)) or
               gate_signed(x"7FFF",sel_adsrvolumenew(2)) or
               gate_signed(resize(adsrVolumeSum, 16),sel_adsrvolumenew(3));
         end if;
         if sel_adpcm_ram_address_a/=std_logic_vector'(3 downto 0=>'0') then
            adpcm_ram_address_a <= gate_unsigned(RamVoice_addrA,sel_adpcm_ram_address_a(0)) or
               gate_unsigned(to_unsigned(index, 5) & (voice.adpcmDecodePtr(4 downto 2)),sel_adpcm_ram_address_a(1)) or
               gate_unsigned(to_unsigned(index, 5) & ((voice.adpcmDecodePtr(4 downto 2)) + 1),sel_adpcm_ram_address_a(2)) or
               gate_unsigned(to_unsigned(index, 5) & "000",sel_adpcm_ram_address_a(3));
         end if;
         if sel_fifoin_din/=std_logic_vector'(1 downto 0=>'0') then
            FifoIn_Din <= gate_std_logic_vector(bus_dataWrite,sel_fifoin_din(0)) or
               gate_std_logic_vector(dma_writedata,sel_fifoin_din(1));
         end if;
         if sel_adpcm_write_word/=std_logic_vector'(1 downto 0=>'0') then
            adpcm_write_word <= gate_std_logic_vector(std_logic_vector(adpcm_decode_result),sel_adpcm_write_word(1));
         end if;
         rvw_data := gate_std_logic_vector(std_logic_vector(voice_lastVolume),sel_rvw_data(1)) or
               gate_std_logic_vector(std_logic_vector(signed(ram_dataRead)),sel_rvw_data(2)) or
               gate_std_logic_vector(std_logic_vector(rv_clamp_q),sel_rvw_data(3));
         if (rvw_we = '1') then
            rvWork(rvw_addr) <= rvw_data;
         end if;
      end if;
   end process;
   
--##############################################################
--############################### ADSR
--##############################################################

   adsr_dec(ADSR_OFF    )   <= '1';
   adsr_dec(ADSR_ATTACK )   <= '0';
   adsr_dec(ADSR_DECAY  )   <= '1';
   adsr_dec(ADSR_SUSTAIN)   <= adsrSetting(30);
   adsr_dec(ADSR_RELEASE)   <= '1';
                                
   adsr_exp(ADSR_OFF    )   <= '0';
   adsr_exp(ADSR_ATTACK )   <= adsrSetting(15);
   adsr_exp(ADSR_DECAY  )   <= '1';
   adsr_exp(ADSR_SUSTAIN)   <= adsrSetting(31);
   adsr_exp(ADSR_RELEASE)   <= adsrSetting(21);
                                
   adsr_rate(ADSR_OFF    )  <= (others => '0');
   adsr_rate(ADSR_ATTACK )  <= adsrSetting(14 downto 8);
   adsr_rate(ADSR_DECAY  )  <= '0' & adsrSetting(7 downto 4) & "00";
   adsr_rate(ADSR_SUSTAIN)  <= adsrSetting(28 downto 22);
   adsr_rate(ADSR_RELEASE)  <= adsrSetting(20 downto 16) & "00";

   -- spu-adsr-lean: ADSR tables from the registered setting
   adsr_dec_q(ADSR_OFF    )   <= '1';
   adsr_dec_q(ADSR_ATTACK )   <= '0';
   adsr_dec_q(ADSR_DECAY  )   <= '1';
   adsr_dec_q(ADSR_SUSTAIN)   <= adsrSetting_q(30);
   adsr_dec_q(ADSR_RELEASE)   <= '1';
   adsr_rate_q(ADSR_OFF    )  <= (others => '0');
   adsr_rate_q(ADSR_ATTACK )  <= adsrSetting_q(14 downto 8);
   adsr_rate_q(ADSR_DECAY  )  <= '0' & adsrSetting_q(7 downto 4) & "00";
   adsr_rate_q(ADSR_SUSTAIN)  <= adsrSetting_q(28 downto 22);
   adsr_rate_q(ADSR_RELEASE)  <= adsrSetting_q(20 downto 16) & "00";

   process (adsr_rate_q, adsr_dec_q, adsrSetting_q)
      variable adsr_rateshift : integer range 0 to 11;
   begin
      for i in 0 to 4 loop
         if (adsr_rate_q(i) >= 48) then
            adsr_ticks(i) <= (to_unsigned(1, 24) sll to_integer(adsr_rate_q(i)(6 downto 2)) - 11);
         else 
            adsr_ticks(i) <= to_unsigned(1, 24);
         end if;
         
         adsr_rateshift := 0;
         if (adsr_rate_q(i)(6 downto 2) <= 11) then
            adsr_rateshift := (11 - to_integer(adsr_rate_q(i)(6 downto 2)));
         end if;
         
         if (adsr_rate_q(i) < 48) then
            if (adsr_dec_q(i) = '1') then 
               adsr_step(i) <= shift_left(to_signed(-8, 16) + to_integer(adsr_rate_q(i)(1 downto 0)), adsr_rateshift);
            else 
               adsr_step(i) <= shift_left(to_signed( 7, 16) - to_integer(adsr_rate_q(i)(1 downto 0)), adsr_rateshift);
            end if;
         else
            if (adsr_dec_q(i) = '1') then 
               adsr_step(i) <= (to_signed(-8, 16) + to_integer(adsr_rate_q(i)(1 downto 0)));
            else 
               adsr_step(i) <= (to_signed( 7, 16) - to_integer(adsr_rate_q(i)(1 downto 0)));
            end if;
         end if;
      end loop;
      
      adsr_target(ADSR_OFF    ) <= (others => '0');
      adsr_target(ADSR_ATTACK ) <= (others => '1');
      if (adsrSetting_q(3 downto 0) = "1111") then
         adsr_target(ADSR_DECAY) <= (others => '1');
      else
         adsr_target(ADSR_DECAY) <= (adsrSetting_q(3 downto 0) + 1) & "00000000000";
      end if;
      adsr_target(ADSR_SUSTAIN) <= (others => '0');
      adsr_target(ADSR_RELEASE) <= (others => '0');
   end process;
     
--##############################################################
--############################### REVERB
--##############################################################  
  
   REVERB_mSAME <= unsigned(rv_engine_q);
   REVERB_mCOMB1 <= unsigned(rv_engine_q);
   REVERB_mCOMB2 <= unsigned(rv_engine_q);
   REVERB_dSAME <= unsigned(rv_engine_q);
   REVERB_mDIFF <= unsigned(rv_engine_q);
   REVERB_mCOMB3 <= unsigned(rv_engine_q);
   REVERB_mCOMB4 <= unsigned(rv_engine_q);
   REVERB_dDIFF <= unsigned(rv_engine_q);
   REVERB_mAPF1 <= unsigned(rv_engine_q);
   REVERB_mAPF2 <= unsigned(rv_engine_q);
   REVERB_vIN <= signed(rv_engine_q);
   reverb_sample <= reverbsumleft            when (reverbRight = '0') else reverbsumright;
   
   apf1neg <= x"7FFF" when (rv_engine_q = x"8000") else (to_signed(0, 16) - signed(rv_engine_q));
   apf2neg <= x"7FFF" when (rv_engine_q = x"8000") else (to_signed(0, 16) - signed(rv_engine_q));
   
   rv_guest_addr  <= to_integer(bus_addr(5 downto 1));
   process (clk1x)
   begin
      if falling_edge(clk1x) then
         rv_guest_ram_q <= guestRb(to_integer(bus_addr(6 downto 1)));
         rv_engine_ram_q <= rvTable_engine(rv_engine_addr);   -- spu-engine-m10k
      end if;
   end process;
   rv_guest_q     <= rv_guest_ram_q when rvValid(rv_guest_addr) = '1'  else (others => '0');
   static_q       <= rv_guest_ram_q when staticValid(rv_guest_addr) = '1' else (others => '0');
   rv_engine_q    <= rv_engine_ram_q when rvValid(rv_engine_addr) = '1' else (others => '0');

   process (state, reverb_count, reverbRight)
      variable side : integer range 0 to 1;
   begin
      if (reverbRight = '1') then side := 1; else side := 0; end if;
      rv_engine_addr <= 0;
      case (state) is
         when REVERB_READ1 =>
            case (reverb_count) is
               when 0 => rv_engine_addr <= 16 + side;
               when 1 => rv_engine_addr <= 25 - side;
               when 2 => rv_engine_addr <= 10 + side;
               when 3 => rv_engine_addr <= 18 + side;
               when others => null;
            end case;
         when REVERB_WRITE1 =>
            case (reverb_count) is
               when 0 => rv_engine_addr <= 10 + side;
               when 1 => rv_engine_addr <= 18 + side;
               when others => null;
            end case;
         when REVERB_READ2 =>
            case (reverb_count) is
               when 0 => rv_engine_addr <= 12 + side;
               when 1 => rv_engine_addr <= 14 + side;
               when 2 => rv_engine_addr <= 20 + side;
               when 3 => rv_engine_addr <= 22 + side;
               when 4 => rv_engine_addr <= 26 + side;
               when 5 => rv_engine_addr <= 28 + side;
               when others => null;
            end case;
         when REVERB_WRITE2 =>
            case (reverb_count) is
               when 0 => rv_engine_addr <= 26 + side;
               when others => rv_engine_addr <= 28 + side;
            end case;
         when REVERB_PROCOUT =>
            case (reverb_count) is
               when 0 => rv_engine_addr <= 7;
               when 1 => rv_engine_addr <= 30 + side;
               when 2 => rv_engine_addr <= 7;
               when 3 => rv_engine_addr <= 2;
               when 4 => rv_engine_addr <= 2;
               when 5 => rv_engine_addr <= 2;
               when 6 => rv_engine_addr <= 2;
               when others => null;
            end case;
         when REVERB_PROCIN =>
            case (reverb_count) is
               when 0 => rv_engine_addr <= 3;
               when 1 => rv_engine_addr <= 4;
               when 2 => rv_engine_addr <= 5;
               when 3 => rv_engine_addr <= 6;
               when 4 => rv_engine_addr <= 8;
               when 6 => rv_engine_addr <= 9;
               when 7 => rv_engine_addr <= 8;
               when 10 => rv_engine_addr <= 9;
               when others => null;
            end case;
         when others => null;
      end case;
   end process;

   -- synthesis translate_off
   process (clk1x)
   begin
      if rising_edge(clk1x) then
         assert SS_wren = '0' and SS_rden = '0' and loading_savestate = '0'
            report "SPU reverb table requires savestate transfers off" severity failure;
      end if;
   end process;
   -- synthesis translate_on

   process(clk1x) begin
      if falling_edge(clk1x) then
         rv_work_q <= rvWork(rv_work_raddr);
      end if;
   end process;
   rv_last_q <= signed(rv_work_q) when ((rv_work_raddr = 11 and rvLastValid(0) = '1') or
                                        (rv_work_raddr = 12 and rvLastValid(1) = '1')) else (others => '0');

   process (state, reverb_count)
   begin
      rv_work_raddr <= 0;
      case (state) is
         when REVERB_PROCOUT =>
            case (reverb_count) is
               when 0 => rv_work_raddr <= 0;
               when 2 => rv_work_raddr <= 1;
               when 4 => rv_work_raddr <= 2;
               when 5 => rv_work_raddr <= 6;
               when 6 => rv_work_raddr <= 3;
               when others => null;
            end case;
         when REVERB_WRITE1 =>
            case (reverb_count) is
               when 0 => rv_work_raddr <= 7;
               when 1 => rv_work_raddr <= 8;
               when others => null;
            end case;
         when REVERB_PROCIN =>
            case (reverb_count) is
               when 0 => rv_work_raddr <= 0;
               when 1 => rv_work_raddr <= 1;
               when 2 => rv_work_raddr <= 2;
               when 3 => rv_work_raddr <= 3;
               when 4 => rv_work_raddr <= 4;
               when 6 => rv_work_raddr <= 5;
               when 7 => rv_work_raddr <= 9;
               when 9 => rv_work_raddr <= 4;
               when 10 => rv_work_raddr <= 10;
               when 12 => rv_work_raddr <= 5;
               when others => null;
            end case;
         when REVERB_WRITE2 =>
            case (reverb_count) is
               when 0 => rv_work_raddr <= 9;
               when 1 => rv_work_raddr <= 10;
               when others => null;
            end case;
         when REVERB_END =>
            case (reverb_count) is
               when 0 => rv_work_raddr <= 11;
               when 1 => rv_work_raddr <= 12;
               when others => null;
            end case;
         when CAPTURE2 =>
            rv_work_raddr <= 13;
         when CAPTURE3 =>
            rv_work_raddr <= 14;
         when others => null;
      end case;
   end process;

   reverb_subAddr <= unsigned(REVERB_dAPF1) when state=REVERB_READ2 and reverb_count=4 else
                     unsigned(REVERB_dAPF2) when state=REVERB_READ2 and reverb_count=5 else
                     (others=>'0');
   -- At the falling edge the RAM address is sampled, while non-RAM
   -- operands (state, current address, APF delay, base) are already available.
   -- Post-RAM half cycle has two parallel additions and one comparison.
   process(clk1x)
      variable base19:unsigned(18 downto 0);
   begin
      if falling_edge(clk1x) then
         reverb_sub_q<=reverb_subAddr;
         reverb_dec_q<='0';
         if state=REVERB_READ1 and (reverb_count=2 or reverb_count=3) then
            base19:=resize(reverbCurrentAddress,19)-1;
            reverb_dec_q<='1';
         else
            base19:=resize(reverbCurrentAddress,19)-('0' & reverb_subAddr & "00");
         end if;
         reverb_base19_q<=base19;
         reverb_basewrap_q<=base19(17 downto 0)+(unsigned(REVERB_mBASE)&"00");
      end if;
   end process;
   reverb_sum19<=reverb_base19_q+('0' & unsigned(rv_engine_q) & "00");
   reverb_sumwrap<=reverb_basewrap_q+(unsigned(rv_engine_q)&"00");
   -- Original 18-bit offset underflow corrects bit 18 of the sum only.
   reverb_borrow<='1' when unsigned(rv_engine_q)<reverb_sub_q or
      (unsigned(rv_engine_q)=reverb_sub_q and reverb_dec_q='1') else '0';
   reverb_wrap_select<=reverb_sum19(18) xor reverb_borrow;
   reverb_calcAddr<=reverb_sumwrap & '0' when reverb_wrap_select='1' else
                    reverb_sum19(17 downto 0) & '0';
   -- synthesis translate_off
   reverb_reqAddr <= unsigned(rv_engine_q) - reverb_subAddr;

   reverb_reqAddr2 <= ((reverb_reqAddr & "00") - 1) when (state = REVERB_READ1 and (reverb_count = 2 or reverb_count = 3)) else
                      (reverb_reqAddr & "00");                    
                 
   reverbAddAddr   <= ('0' & reverb_reqAddr2) + ('0' & reverbCurrentAddress);
   
   reverb_legacy_calcAddr <= resize(reverbAddAddr + (unsigned(REVERB_mBASE) & "00"), 18) & '0' when (reverbAddAddr(18) = '1') else resize(reverbAddAddr, 18) & '0';
   -- synthesis translate_on
   
--##############################################################
--############################### RAM IF
--##############################################################
   
   SS_RAM_dataRead   <= ram_dataRead;
   SS_RAM_done       <= ram_done;
   
   ispu_ram : entity work.spu_ram
   port map
   (
      clk1x                => clk1x, 
      clk2x                => clk2x,    
      clk2xIndex           => clk2xIndex,      
      ce                   => ce,                 
      reset                => reset,              
                           
      SPUon                => SPUon,           
      useSDRAM             => useSDRAM,           
                            
      -- internal IF       
      ram_dataWrite        => ram_dataWrite,      
      ram_Adr              => ram_Adr,            
      ram_request          => ram_request,          
      ram_rnw              => ram_rnw,           
      ram_dataRead         => ram_dataRead,       
      ram_done             => ram_done,     

      ram_isTransfer       => ram_isTransfer,
      
      ram_isVoice          => ram_isVoice,  
      ram_VoiceIndex       => index,      
      
      ram_isReverb         => ram_isReverb, 
      ram_ReverbIndex      => ram_ReverbIndex,    
                           
      -- SDRAM interface   
      sdram_dataWrite      => sdram_dataWrite,    
      sdram_Adr            => sdram_Adr,          
      sdram_be             => sdram_be,           
      sdram_rnw            => sdram_rnw,          
      sdram_ena            => sdram_ena,          
      sdram_dataRead       => sdram_dataRead,     
      sdram_done           => sdram_done,

      -- DDR3 interface
      mem_request          => mem_request,   
      mem_BURSTCNT         => mem_BURSTCNT,  
      mem_ADDR             => mem_ADDR,      
      mem_DIN              => mem_DIN,       
      mem_BE               => mem_BE,        
      mem_WE               => mem_WE,        
      mem_RD               => mem_RD,        
      mem_ack              => mem_ack,       
      mem_DOUT             => mem_DOUT,      
      mem_DOUT_READY       => mem_DOUT_READY
   );
   
   
--##############################################################
--############################### savestates
--##############################################################

   process (clk1x)
   begin
      if (rising_edge(clk1x)) then
         
         SS_idle <= '0';
         if ((FifoIn_Empty = '1' or ss_timeout(23) = '1') and (FifoOut_Empty = '1' or ss_timeout(23) = '1') and state = IDLE and sampleticks < 760 and sampleticks > 0 and stashedSamples = 0) then
            SS_idle    <= '1';
            if (FifoIn_Empty = '1' and FifoOut_Empty = '1') then
               ss_timeout <= (others => '0');
            end if;
         end if;
         
         if (ss_timeout(23) = '0') then
            ss_timeout <= ss_timeout + 1;
         end if;
         
         if (SS_rden = '1') then
            if (SS_Adr < 64) then
               SS_DataRead <= ss_out(to_integer(SS_Adr));
            elsif (SS_Adr >= 64 and SS_Adr < 256) then
               SS_DataRead <= x"0000" & RamVoice_dataB(1);
            elsif (SS_Adr >= 256 and SS_Adr < 304) then
               SS_DataRead <= x"0000" & RamVoiceVolumes_dataB(1);    
            elsif (SS_Adr >= 320 and SS_Adr < 370) then
               SS_DataRead <= "0000000" & EnvCounterRam_dataB;
            elsif (SS_Adr >= 384 and SS_Adr < 480) then
                case (SS_Adr(1 downto 0)) is
                   when "00" => SS_DataRead <= x"0000" & RamVoiceRecord_dataB(1)(15 downto 0);     -- voice.currentAddr
                   when "01" => SS_DataRead <= RamVoiceRecord_dataB(1)(47 downto 16);              -- voice.adpcmLast0 + voice.adpcmLast1
                   when "10" => SS_DataRead <= "000" & RamVoiceRecord_dataB(1)(76 downto 48);      -- voice.adpcmSamplePos + voice.adpcmDecodePtr + voice.adsrphase 
                   when "11" => SS_DataRead <= "000000" & RamVoiceRecord_dataB(1)(102 downto 77);  -- voice.adsrTicks + voice.firstBlock + voice.ignoreLoopWB
                   when others =>
                end case;
            else
               SS_DataRead <= (others => '0');
            end if;
         end if;
      
      end if;
   end process;

   -- synthesis translate_off

   goutput : if 1 = 1 generate
   signal outputCnt        : unsigned(31 downto 0) := (others => '0'); 
   signal clkCounter       : unsigned(31 downto 0) := (others => '0'); 
   signal clkCounter_start : unsigned(31 downto 0) := (others => '0'); 
   
   begin
      process
         constant WRITETIME            : std_logic := '1';
         
         file outfile                  : text;
         variable f_status             : FILE_OPEN_STATUS;
         variable line_out             : line;    
         
         variable bus_read_1           : std_logic;
         variable bus_addr_1           : unsigned(9 downto 0);
         
         variable newoutputCnt         : unsigned(31 downto 0); 
         
         variable debugout_buf         : tdebugout_buf;
         variable debugout_ptr         : integer;
         variable outputNext           : integer;
         
         variable irq_1                : std_logic := '0';
         variable adsrphase_1          : unsigned(2 downto 0);
         
         variable envdebug_left        : signed(15 downto 0);
         variable envdebug_right       : signed(15 downto 0);
         
         variable noiseLevel_1         : unsigned(15 downto 0);
         
         variable capture3_1           : std_logic := '0';

      begin
   
         file_open(f_status, outfile, "R:\\debug_sound_sim.txt", write_mode);
         file_close(outfile);
         file_open(f_status, outfile, "R:\\debug_sound_sim.txt", append_mode);
         
         debugout_ptr := -1;
         outputNext := 0;
                     
         wait until reset = '1';
         wait until reset = '0';
         clkCounter <= (others => '0');
         
         while (true) loop
            
            wait until rising_edge(clk1x);
            
            newoutputCnt := outputCnt;
                        
            --if (dma_write = '1') then
            --   write(line_out, string'("DMAWRITE: ")); 
            --   if (WRITETIME = '1') then
            --      write(line_out, to_hstring(clkCounter + 1));
            --   end if;
            --   write(line_out, string'(" 0000 ")); 
            --   write(line_out, to_hstring(dma_writedata));
            --   writeline(outfile, line_out);
            --   newoutputCnt := newoutputCnt + 1;
            --end if;
            
            if (dma_read = '1') then
               write(line_out, string'("DMAREAD: "));
               if (WRITETIME = '1') then
                  write(line_out, to_hstring(clkCounter));
               end if;
               write(line_out, string'(" 0000 ")); 
               write(line_out, to_hstring(dma_readdata));
               writeline(outfile, line_out);
               newoutputCnt := newoutputCnt + 1;
            end if; 
            
            if (outputNext = 2) then
               outputNext := 0;
               for i in 0 to debugout_ptr loop
                  case (debugout_buf(i).datatype) is
                     when  6  => write(line_out, string'("ADPCM: "));
                     when  7  => write(line_out, string'("CHAN: "));
                     when  8  => write(line_out, string'("ADSRTICKS: "));
                     when  9  => write(line_out, string'("REVERBWRITE: "));
                     when  10 => write(line_out, string'("REVERBREAD: "));
                     when  11 => write(line_out, string'("REVERBSAMPLE: "));
                     when  12 => write(line_out, string'("CAPTURE: "));
                     when  13 => write(line_out, string'("ENVCHAN: "));
                     when  14 => write(line_out, string'("NOISE: "));
                     when  15 => write(line_out, string'("DMARAM: "));
                     when  16 => write(line_out, string'("ADSRVOLUME: "));
                     when  17 => write(line_out, string'("IRQ: "));
                     when others => write(line_out, string'("UNKNOWN: ")); 
                  end case;
                  
                  if (WRITETIME = '1') then
                     write(line_out, to_hstring(clkCounter - 1));
                  end if;
                  write(line_out, string'(" "));
                  write(line_out, to_hstring(debugout_buf(i).addr));
                  write(line_out, string'(" "));
                  write(line_out, to_hstring(debugout_buf(i).data));
                  writeline(outfile, line_out);
                  newoutputCnt := newoutputCnt + 1;
               end loop;
            
               write(line_out, string'("SAMPLEOUT: "));
               if (WRITETIME = '1') then
                  write(line_out, to_hstring(clkCounter - 1));
               end if;
               write(line_out, string'(" 0000 ")); 
               write(line_out, to_hstring(sound_out_left));
               writeline(outfile, line_out);
               newoutputCnt := newoutputCnt + 1;
               write(line_out, string'("SAMPLEOUT: "));
               if (WRITETIME = '1') then
                  write(line_out, to_hstring(clkCounter - 1));
               end if;
               write(line_out, string'(" 0001 ")); 
               write(line_out, to_hstring(sound_out_right));
               writeline(outfile, line_out);
               newoutputCnt := newoutputCnt + 1;
               
               clkCounter_start <= clkCounter;
               
               debugout_ptr := -1;
            end if;
            
            if (capture3_1 = '1') then
               outputNext := 1;
            end if;
            
            if (sampleticks = 767 and outputNext = 1) then
               outputNext := 2;
            end if;
            
            if (bus_read_1 = '1') then
               write(line_out, string'("READREG: "));
               if (WRITETIME = '1') then
                  write(line_out, to_hstring(clkCounter));
               end if;
               write(line_out, string'(" ")); 
               write(line_out, to_hstring("000000" & bus_addr_1));
               write(line_out, string'(" ")); 
               write(line_out, to_hstring(bus_dataRead));
               writeline(outfile, line_out);
               newoutputCnt := newoutputCnt + 1;
            end if; 
            bus_read_1 := bus_read;
            bus_addr_1 := bus_addr;
            
            if (bus_write = '1') then
               write(line_out, string'("WRITEREG: ")); 
               if (WRITETIME = '1') then
                  write(line_out, to_hstring(clkCounter + 1));
               end if;
               write(line_out, string'(" ")); 
               write(line_out, to_hstring("000000" & bus_addr));
               write(line_out, string'(" ")); 
               write(line_out, to_hstring(bus_dataWrite));
               writeline(outfile, line_out);
               newoutputCnt := newoutputCnt + 1;
            end if; 
            
            if ((state = REVERB_READ1 or state = REVERB_READ2) and ram_done = '1') then
               debugout_ptr := debugout_ptr + 1;
               debugout_buf(debugout_ptr).datatype := 10;
               debugout_buf(debugout_ptr).addr := unsigned(ram_Adr(15 downto 0));
               debugout_buf(debugout_ptr).data := unsigned(ram_dataRead);
            end if;
            
            if ((state = REVERB_WRITE1 or state = REVERB_WRITE2) and ram_request = '1') then
               debugout_ptr := debugout_ptr + 1;
               debugout_buf(debugout_ptr).datatype := 9;
               debugout_buf(debugout_ptr).addr := unsigned(ram_Adr(15 downto 0));
               debugout_buf(debugout_ptr).data := unsigned(ram_dataWrite);
            end if;            
            
            
            if ((state = CAPTURE1 or state = CAPTURE2 or state = CAPTURE3 or capture3_1 = '1') and ram_dataWrite /= x"0000")  then
               debugout_ptr := debugout_ptr + 1;
               debugout_buf(debugout_ptr).datatype := 12;
               debugout_buf(debugout_ptr).addr := unsigned(ram_Adr(15 downto 0));
               debugout_buf(debugout_ptr).data := unsigned(ram_dataWrite);
            end if;
                        
            if (capture3_1 = '1' and noiseLevel_1 /= noiseLevel) then
               debugout_ptr := debugout_ptr + 1;
               debugout_buf(debugout_ptr).datatype := 14;
               debugout_buf(debugout_ptr).addr := x"0000";
               debugout_buf(debugout_ptr).data := unsigned(noiseLevel);
            end if;
            noiseLevel_1 := noiseLevel;
            
            capture3_1 := '0';
            if (state = CAPTURE3) then
               capture3_1 := '1';
            end if;
            
            if (irq_1 = '0' and irqOut = '1') then
               if (REPRODUCIBLESPUIRQ = '1') then
                  write(line_out, string'("IRQ: ")); 
                  if (WRITETIME = '1') then
                     write(line_out, to_hstring(clkCounter - 1));
                  end if;
                  write(line_out, string'(" 0000 0000")); 
                  writeline(outfile, line_out);
                  newoutputCnt := newoutputCnt + 1;
               else
                  debugout_ptr := debugout_ptr + 1;
                  debugout_buf(debugout_ptr).datatype := 17;
                  debugout_buf(debugout_ptr).addr := x"0000";
                  debugout_buf(debugout_ptr).data := x"0000";
               end if;
            end if;  
            irq_1 := irqOut;
                    
            if (state = VOICE_APPLYVOLUME) then
               adsrphase_1 := voice.adsrphase;
            end if;
            
            if (envelopeState = ENV_WRITE) then
               if (envelopeRight = '1') then
                  envdebug_right := envVolume;
               else
                  envdebug_left := envVolume;
               end if;
            end if;
            
            if (state = VOICE_CHECKEND) then
                 
               if (adsrphase_1 /= ADSRPHASE_OFF) then
                  debugout_ptr := debugout_ptr + 1;
                  debugout_buf(debugout_ptr).datatype := 6;
                  debugout_buf(debugout_ptr).addr := to_unsigned(index, 8) & resize(sampleIndex, 8);
                  debugout_buf(debugout_ptr).data := unsigned(sample);
               end if;

               if (voice.adsrphase /= ADSRPHASE_OFF) then               
                  debugout_ptr := debugout_ptr + 1;
                  debugout_buf(debugout_ptr).datatype := 8;
                  debugout_buf(debugout_ptr).addr := to_unsigned(index, 8) & resize(voice.adsrphase, 8);
                  debugout_buf(debugout_ptr).data := voice.adsrTicks(15 downto 0);
                  
                  debugout_ptr := debugout_ptr + 1;
                  debugout_buf(debugout_ptr).datatype := 16;
                  debugout_buf(debugout_ptr).addr := to_unsigned(index, 8) & x"00";
                  debugout_buf(debugout_ptr).data := unsigned(adsrVolumeNew);
               end if;
            
               if (envdebug_left /= 0) then
                  debugout_ptr := debugout_ptr + 1;
                  debugout_buf(debugout_ptr).datatype := 13;
                  debugout_buf(debugout_ptr).addr := x"00" & to_unsigned(index, 8);
                  debugout_buf(debugout_ptr).data := unsigned(envdebug_left);
               end if;
               if (envdebug_right /= 0) then
                  debugout_ptr := debugout_ptr + 1;
                  debugout_buf(debugout_ptr).datatype := 13;
                  debugout_buf(debugout_ptr).addr := x"01" & to_unsigned(index, 8);
                  debugout_buf(debugout_ptr).data := unsigned(envdebug_right);
               end if;
               
               if (chanLeft /= 0) then
                  debugout_ptr := debugout_ptr + 1;
                  debugout_buf(debugout_ptr).datatype := 7;
                  debugout_buf(debugout_ptr).addr := x"00" & to_unsigned(index, 8);
                  debugout_buf(debugout_ptr).data := unsigned(chanLeft(15 downto 0));
               end if;
               if (chanRight /= 0) then
                  debugout_ptr := debugout_ptr + 1;
                  debugout_buf(debugout_ptr).datatype := 7;
                  debugout_buf(debugout_ptr).addr := x"01" & to_unsigned(index, 8);
                  debugout_buf(debugout_ptr).data := unsigned(chanRight(15 downto 0));
               end if;
               
            end if;
            
            --if (state = RAM_WRITE and FifoIn_Empty = '0' and ramcount < 24) then
            --   debugout_ptr := debugout_ptr + 1;
            --   debugout_buf(debugout_ptr).datatype := 15;
            --   debugout_buf(debugout_ptr).addr := ramTransferAddr(15 downto 0);
            --   debugout_buf(debugout_ptr).data := unsigned(FifoIn_Dout);
            --end if;
            
            outputCnt <= newoutputCnt;
            clkCounter <= clkCounter + 1;
            
            if (reset = '1') then
               clkCounter <= (others => '0');
               file_close(outfile);
               file_open(f_status, outfile, "R:\\debug_sound_sim.txt", write_mode);
               file_close(outfile);
               file_open(f_status, outfile, "R:\\debug_sound_sim.txt", append_mode);
               debugout_ptr := -1;
            end if;
           
         end loop;
         
      end process;
   
   end generate goutput;
   
   -- synthesis translate_on

end architecture;





