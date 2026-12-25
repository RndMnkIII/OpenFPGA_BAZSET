library IEEE;
use IEEE.std_logic_1164.all;  
use IEEE.numeric_std.all; 

library mem;

entity dma is
   port 
   (
      boot_debug : out std_logic_vector(127 downto 0) := (others => '0');
      clk1x                : in  std_logic;
      clk3x                : in  std_logic;
      clk3xIndex           : in  std_logic;
      ce                   : in  std_logic;
      reset                : in  std_logic;
      
      errorCHOP            : out std_logic;
      errorDMACPU          : out std_logic;
      errorDMAFIFO         : out std_logic;
      
      TURBO                : in  std_logic;
      TURBO_CACHE          : in  std_logic;
      ram8mb               : in  std_logic;
      ignoreCDTiming       : in  std_logic;
      
      canDMA               : in  std_logic;
      cpuPaused            : in  std_logic;
      dmaRequest           : out std_logic;
      dmaStallCPU          : out std_logic;
      dmaOn                : out std_logic;
      irqOut               : out std_logic := '0';
      
      ram_Adr              : out std_logic_vector(22 downto 0) := (others => '0');
      ram_cnt              : buffer std_logic_vector(1 downto 0) := (others => '0');
      ram_ena              : out std_logic := '0';
      
      dma_wr               : in  std_logic;
      dma_reqprocessed     : in  std_logic;
      dma_data             : in  std_logic_vector(31 downto 0);
      
      ram_dmafifo_adr      : out std_logic_vector(22 downto 0);
      ram_dmafifo_data     : out std_logic_vector(31 downto 0);
      ram_dmafifo_empty    : out std_logic;
      ram_dmafifo_read     : in  std_logic;
      
      dma_cache_Adr        : out std_logic_vector(22 downto 0);  -- B24: was 20:0 (alias bug)
      dma_cache_data       : out std_logic_vector(31 downto 0);
      dma_cache_write      : out std_logic;
      
      gpu_dmaRequest       : in  std_logic;
      DMA_GPU_waiting      : out std_logic := '0';
      DMA_GPU_writeEna     : out std_logic := '0';
      DMA_GPU_readEna      : out std_logic := '0';
      DMA_GPU_write        : out std_logic_vector(31 downto 0);
      DMA_GPU_read         : in  std_logic_vector(31 downto 0);
      
      mdec_dmaWriteRequest : in  std_logic;
      mdec_dmaReadRequest  : in  std_logic;
      DMA_MDEC_writeEna    : out std_logic := '0';
      DMA_MDEC_readEna     : out std_logic := '0';
      DMA_MDEC_write       : out std_logic_vector(31 downto 0);
      DMA_MDEC_read        : in  std_logic_vector(31 downto 0);      
      
      cd_memctrl           : in  unsigned(13 downto 0);
      com0_delay           : in  unsigned(3 downto 0);
      DMA_CD_readEna       : out std_logic := '0';
      DMA_CD_read          : in  std_logic_vector(7 downto 0);
      
      spu_timing_on        : in  std_logic;
      spu_timing_value     : in  unsigned(3 downto 0);
      
      spu_dmaRequest       : in  std_logic;
      DMA_SPU_writeEna     : out std_logic := '0';
      DMA_SPU_readEna      : out std_logic := '0';
      DMA_SPU_write        : out std_logic_vector(15 downto 0);
      DMA_SPU_read         : in  std_logic_vector(15 downto 0);

      -- Atari PR2 ATA device on PSX DMA channel 5. Adapted from the
      -- System573_MiSTer channel-5 ATAPI path (commit 6b114d6b).
      ata_dmaRequest       : in  std_logic;
      DMA_ATA_readEna      : out std_logic := '0';
      DMA_ATA_read         : in  std_logic_vector(15 downto 0);
      
      bus_addr             : in  unsigned(6 downto 0); 
      bus_dataWrite        : in  std_logic_vector(31 downto 0);
      bus_read             : in  std_logic;
      bus_write            : in  std_logic;
      bus_dataRead         : out std_logic_vector(31 downto 0);
      
      loading_savestate    : in  std_logic;
      SS_reset             : in  std_logic;
      SS_DataWrite         : in  std_logic_vector(31 downto 0);
      SS_Adr               : in  unsigned(5 downto 0);
      SS_wren              : in  std_logic;
      SS_rden              : in  std_logic;
      SS_DataRead          : out std_logic_vector(31 downto 0);
      SS_idle              : out std_logic
   );
end entity;

architecture arch of dma is

   type tdmaState is
   (
      OFF,
      STARTING,
      READHEADER,
      SLOWDOWN,
      WORKING,
      STOPPING,
      PAUSING
   );
   signal dmaState : tdmaState := OFF;

   type dmaRecord is record
      D_MADR            : unsigned(23 downto 0);
      D_BCR             : unsigned(31 downto 0);
      D_CHCR            : unsigned(31 downto 0);
      request           : std_logic;
      timeupPending     : std_logic;
      requestsPending   : std_logic;
      channelOn         : std_logic;
      chopwaiting       : std_logic;
      chopwaitcount     : unsigned(7 downto 0);
   end record;
  
   type tdmaArray is array (0 to 6) of dmaRecord;
   signal dmaArray    : tdmaArray;
   signal dmaSettings : dmaRecord;
   signal chop_clock : unsigned(7 downto 0) := (others => '0');

   -- MADR/BCR tables: one write port, asynchronous reads (MLAB).
   type tmadrMem is array(0 to 7) of unsigned(23 downto 0);
   type tbcrMem  is array(0 to 7) of unsigned(31 downto 0);
   signal madrMem_bus  : tmadrMem;
   signal madrMem_trig : tmadrMem;
   signal bcrMem_bus   : tbcrMem;
   signal bcrMem_trig  : tbcrMem;
   attribute ramstyle : string;
   attribute ramstyle of madrMem_bus  : signal is "M10K, no_rw_check";
   attribute ramstyle of madrMem_trig : signal is "M10K, no_rw_check";
   attribute ramstyle of bcrMem_bus   : signal is "M10K, no_rw_check";
   attribute ramstyle of bcrMem_trig  : signal is "M10K, no_rw_check";
   signal madrValid    : std_logic_vector(7 downto 0) := (others => '0');
   signal bcrValid     : std_logic_vector(7 downto 0) := (others => '0');
   signal bus_channel  : integer range 0 to 7;
   signal bus_MADR     : unsigned(23 downto 0);
   signal bus_BCR      : unsigned(31 downto 0);
   signal trig_MADR    : unsigned(23 downto 0);
   signal trig_BCR     : unsigned(31 downto 0);
   -- Static CHCR fields {30:29, 22:20, 18:16, 10:8, 1:0} (dma-chcr-ram).
   type tchcrMem is array(0 to 7) of unsigned(12 downto 0);
   signal chcrMem_bus  : tchcrMem;
   signal chcrMem_trig : tchcrMem;
   attribute ramstyle of chcrMem_bus  : signal is "M10K, no_rw_check";
   attribute ramstyle of chcrMem_trig : signal is "M10K, no_rw_check";
   signal chcrValid    : std_logic_vector(7 downto 0) := (others => '0');
   signal bus_CHCRs    : unsigned(12 downto 0);
   signal trig_CHCRs   : unsigned(12 downto 0);
   -- Falling-edge block RAM reads (dma-m10k).
   signal madrMem_bus_q : unsigned(23 downto 0);
   signal madrMem_trig_q : unsigned(23 downto 0);
   signal bcrMem_bus_q : unsigned(31 downto 0);
   signal bcrMem_trig_q : unsigned(31 downto 0);
   signal chcrMem_bus_q : unsigned(12 downto 0);
   signal chcrMem_trig_q : unsigned(12 downto 0);
   function chcrPack(v : unsigned(31 downto 0)) return unsigned is
   begin
      return v(30 downto 29) & v(22 downto 20) & v(18 downto 16) & v(10 downto 8) & v(1 downto 0);
   end function;
   function chcrExpand(s : unsigned(12 downto 0); b24 : std_logic; b28 : std_logic) return unsigned is
      variable v : unsigned(31 downto 0) := (others => '0');
   begin
      v(30 downto 29) := s(12 downto 11); v(28) := b28; v(24) := b24;
      v(22 downto 20) := s(10 downto 8); v(18 downto 16) := s(7 downto 5);
      v(10 downto 8) := s(4 downto 2); v(1 downto 0) := s(1 downto 0);
      return v;
   end function;
  
   function pocket_mask32(v : std_logic) return std_logic_vector is
      variable m : std_logic_vector(31 downto 0);
   begin m := (others => v); return m; end function;
   function pocket_mask16(v : std_logic) return std_logic_vector is
      variable m : std_logic_vector(15 downto 0);
   begin m := (others => v); return m; end function;
   signal pocket_dma_ch : std_logic_vector(6 downto 1);
   signal pocket_dma_otc, pocket_dma_out : std_logic_vector(31 downto 0);
   signal pocket_dma_half : std_logic_vector(31 downto 0);
   signal DPCR                : unsigned(31 downto 0);
   signal DICR                : unsigned(23 downto 0);
   signal DICR_readback       : unsigned(31 downto 0);
   signal DICR_IRQs           : unsigned(6 downto 0);
         
   signal triggerDMA          : std_logic_vector(6 downto 0);
   signal triggerchannel      : integer range 0 to 6;
      
   signal readStall           : std_logic;
      
   signal wordAccu            : integer range 0 to 3 := 0;
   signal device_read_accu     : std_logic_vector(23 downto 0);
   signal gpu_mdec_write_data : std_logic_vector(31 downto 0);
   signal slowcnt             : integer range 0 to 24;
      
   signal isOn                : std_logic;
   signal activeChannel       : integer range 0 to 6;
   signal paused              : std_logic;
   signal gpupaused           : std_logic;
   signal wordcount           : unsigned(16 downto 0);
   signal toDevice            : std_logic;
   signal directionNeg        : std_logic;
   signal nextAddr            : std_logic_vector(23 downto 0);
   signal blocksleft          : unsigned(15 downto 0);
         
   signal chopsize            : unsigned(7 downto 0);
   signal chopwaittime        : unsigned(7 downto 0);
        
   signal autoread            : std_logic := '0';
   signal useDataDirect       : std_logic := '0';
   
   signal requestResidual     : signed(17 downto 0) := (others => '0');
   -- synthesis translate_off
   signal residualResetSeen   : std_logic := '1';
   -- synthesis translate_on
      
   signal fifoIn_reset        : std_logic := '0';
   signal fifoIn_Din          : std_logic_vector(31 downto 0);
   signal fifoIn_Wr           : std_logic; 
   signal fifoIn_Full         : std_logic;
   signal fifoIn_Dout         : std_logic_vector(31 downto 0);
   signal fifoIn_Rd           : std_logic;
   signal fifoIn_Empty        : std_logic;
   signal fifoIn_Valid        : std_logic;   
   signal fifoIn_Valid_1      : std_logic;   
      
   signal fifoOut_reset       : std_logic := '0';
   signal fifoOut_Din         : std_logic_vector(52 downto 0);
   signal fifoOut_Wr          : std_logic; 
   signal fifoOut_Wr_3x       : std_logic; 
   signal fifoOut_Full        : std_logic;
   signal fifoOut_NearFull_3x : std_logic;
   signal fifoOut_NearFull    : std_logic;
   signal fifoOut_Dout        : std_logic_vector(52 downto 0);
   signal fifoOut_Empty       : std_logic;
   signal fifoOut_NearEmpty_3x: std_logic;
   signal fifoOut_NearEmpty   : std_logic;
      
   -- REPRODUCIBLEDMATIMING   
   signal REP_counter         : integer range 0 to 1048575;
   signal REP_target          : integer range 0 to 1048575;
   signal REP_refresh         : integer range 0 to 127;
   signal REP_required        : std_logic;
   
   -- savestates
   type t_ssarray is array(0 to 63) of std_logic_vector(31 downto 0);
   signal ss_out  : t_ssarray := (others => (others => '0'));  
  
   signal boot_tap_dmaOn : std_logic;
   signal boot_tap_dmaRequest : std_logic;

begin 
   process(activeChannel)
   begin
      pocket_dma_ch <= (others => '0');
      if activeChannel > 0 then pocket_dma_ch(activeChannel) <= '1'; end if;
   end process;
   pocket_dma_otc <= x"00FFFFFF" when wordcount = 1 else
                     x"00" & std_logic_vector(dmaSettings.D_MADR(23 downto 2)-1) & "00";
   pocket_dma_half <= ((DMA_SPU_read and pocket_mask16(pocket_dma_ch(4))) or
                       (DMA_ATA_read and pocket_mask16(pocket_dma_ch(5)))) &
                       (device_read_accu(15 downto 0) and pocket_mask16(pocket_dma_ch(4) or pocket_dma_ch(5)));
   pocket_dma_out <= (DMA_MDEC_read and pocket_mask32(pocket_dma_ch(1))) or
                     (DMA_GPU_read and pocket_mask32(pocket_dma_ch(2))) or
                     ((DMA_CD_read & device_read_accu) and pocket_mask32(pocket_dma_ch(3))) or
                     pocket_dma_half or (pocket_dma_otc and pocket_mask32(pocket_dma_ch(6)));
   DMA_GPU_write  <= gpu_mdec_write_data;
   DMA_MDEC_write <= gpu_mdec_write_data;
   dmaOn <= boot_tap_dmaOn;
   dmaRequest <= boot_tap_dmaRequest;
   boot_debug(7 downto 0) <= std_logic_vector(to_unsigned(tdmaState'pos(dmaState),8));
   boot_debug(10 downto 8) <= std_logic_vector(to_unsigned(activeChannel,3));
   boot_debug(11) <= ce;
   boot_debug(12) <= reset;
   boot_debug(13) <= boot_tap_dmaOn;
   boot_debug(14) <= boot_tap_dmaRequest;
   boot_debug(15) <= paused;
   boot_debug(16) <= gpupaused;
   boot_debug(17) <= readStall;
   boot_debug(18) <= isOn;
   boot_debug(19) <= toDevice;
   boot_debug(20) <= directionNeg;
   boot_debug(21) <= SS_reset;
   boot_debug(31 downto 22) <= (others => '0');
   boot_debug(63 downto 32) <= std_logic_vector(DPCR);
   boot_debug(95 downto 64) <= std_logic_vector(DICR_readback);
   boot_debug(127 downto 96) <= std_logic_vector(resize(wordcount,32));


   toDevice <= dmaSettings.D_CHCR(0);

   ram_cnt <= "00" when directionNeg = '1' and toDevice = '1' else
              std_logic_vector(unsigned(ram_adr(3 downto 2)) - 1)
                    when directionNeg = '1' and ram_adr(9 downto 4) = "000000" else
              not ram_adr(3 downto 2)
                    when directionNeg = '0' and ram_adr(9 downto 4) = "111111" else
              "11";

   boot_tap_dmaOn <= '0' when ((dmaState = STOPPING or dmaState = PAUSING) and fifoOut_NearEmpty = '1' and (TURBO = '1' or REP_counter >= REP_target)) else
            '1' when (dmaState /= OFF) else 
            '0';
            
   DICR_readback( 5 downto  0) <= DICR( 5 downto 0);
   DICR_readback(14 downto  6) <= "000000000";
   DICR_readback(23 downto 15) <= DICR(23 downto 15);
   DICR_readback(30 downto 24) <= DICR_IRQs;
   DICR_readback(31)           <= '1' when (DICR(15) = '1') else
                                  '1' when (DICR(23) = '1' and (DICR(22 downto 16) and DICR_IRQs) /= "0000000") else 
                                  '0';
   
   DMA_MDEC_readEna  <= '1' when (dmaState = WORKING and fifoOut_NearFull = '0' and activeChannel = 1 and toDevice = '0') else '0';
   
   DMA_GPU_waiting   <= '1' when (boot_tap_dmaOn = '1' and activeChannel = 2) else
                        '1' when (DPCR((2 * 4) + 3) = '1' and dmaArray(2).D_CHCR(24) = '1') else 
                        '0';
                        
   DMA_GPU_readEna   <= '1' when (dmaState = WORKING and fifoOut_NearFull = '0' and activeChannel = 2 and toDevice = '0') else '0';

   DMA_CD_readEna    <= '1' when (dmaState = WORKING and fifoOut_NearFull = '0' and activeChannel = 3 and toDevice = '0') else '0';
   
   DMA_SPU_readEna   <= '1' when (dmaState = WORKING and fifoOut_NearFull = '0' and activeChannel = 4 and toDevice = '0') else '0';

   -- The ATA word source and accumulator advance only on the PSX clock enable.
   DMA_ATA_readEna   <= '1' when (ce = '1' and ata_dmaRequest = '1' and dmaState = WORKING and fifoOut_NearFull = '0' and activeChannel = 5 and toDevice = '0') else '0';

   readStall <= '1' when ((activeChannel = 2 and toDevice = '0' and gpu_dmaRequest = '0') or (activeChannel = 5 and toDevice = '0' and ata_dmaRequest = '0')) else '0';

   chopsize     <= to_unsigned(1, 8) sll to_integer(dmaSettings.D_CHCR(18 downto 16));
   chopwaittime <= to_unsigned(1, 8) sll to_integer(dmaSettings.D_CHCR(22 downto 20));

   gSSout: for i in 0 to 6 generate
   begin
      ss_out(19 + i)(8)           <= dmaArray(i).request;        
      ss_out(19 + i)(9)           <= dmaArray(i).requestsPending;
      ss_out(19 + i)(10)          <= dmaArray(i).timeupPending;  
      ss_out(19 + i)(11)          <= dmaArray(i).channelOn;  
   end generate;

   ss_out(26)               <= std_logic_vector(DPCR);     
   ss_out(27)(23 downto 0)  <= std_logic_vector(DICR);    
   ss_out(27)(30 downto 24) <= std_logic_vector(DICR_IRQs);
   ss_out(27)(31)           <= DICR_readback(31);

   ss_out(4)(7 downto 0)    <= x"07" when (DMA_GPU_waiting = '1') else x"00";
   ss_out(4)(8)             <= isOn;         
   ss_out(2)(18 downto 16)  <= std_logic_vector(to_unsigned(activeChannel, 3));       
   ss_out(4)(9)             <= paused;       
   ss_out(4)(10)            <= gpupaused;    

   bus_channel <= to_integer(unsigned(bus_addr(6 downto 4)));
   process (clk1x)
   begin
      if falling_edge(clk1x) then
         madrMem_bus_q <= madrMem_bus(bus_channel);
         madrMem_trig_q <= madrMem_trig(triggerchannel);
         bcrMem_bus_q <= bcrMem_bus(bus_channel);
         bcrMem_trig_q <= bcrMem_trig(triggerchannel);
         chcrMem_bus_q <= chcrMem_bus(bus_channel);
         chcrMem_trig_q <= chcrMem_trig(triggerchannel);
      end if;
   end process;
   bus_MADR  <= madrMem_bus_q     when madrValid(bus_channel) = '1'    else (others => '0');
   bus_BCR   <= bcrMem_bus_q      when bcrValid(bus_channel) = '1'     else (others => '0');
   trig_MADR <= madrMem_trig_q when madrValid(triggerchannel) = '1' else (others => '0');
   trig_BCR  <= bcrMem_trig_q  when bcrValid(triggerchannel) = '1'  else (others => '0');
   bus_CHCRs  <= chcrMem_bus_q     when chcrValid(bus_channel) = '1'    else (others => '0');
   trig_CHCRs <= chcrMem_trig_q when chcrValid(triggerchannel) = '1' else (others => '0');

   -- synthesis translate_off
   process (clk1x)
   begin
      if rising_edge(clk1x) then
         assert SS_wren = '0' and SS_rden = '0' and loading_savestate = '0'
            report "DMA channel RAM requires savestate transfers off" severity failure;
      end if;
   end process;
   -- synthesis translate_on

   process (clk1x)
      variable madr_we         : std_logic;
      variable madr_wa         : integer range 0 to 7;
      variable madr_wd         : unsigned(23 downto 0);
      variable bcr_we          : std_logic;
      variable bcr_wa          : integer range 0 to 7;
      variable bcr_wd          : unsigned(31 downto 0);
      variable chcr_we         : std_logic;
      variable chcr_wa         : integer range 0 to 7;
      variable chcr_wd         : unsigned(12 downto 0);
      variable bus_madr_we     : std_logic;
      variable bus_bcr_we      : std_logic;
      variable channel         : integer range 0 to 7;
      variable bsel            : std_logic_vector(5 downto 0);
      variable bchcr           : std_logic_vector(31 downto 0);
      variable triggerNew      : std_logic;
      variable ready_mask      : std_logic_vector(6 downto 0);
      variable zero_mask       : std_logic_vector(6 downto 0);
      variable checkIRQ        : std_logic;
      variable addtime         : integer range 0 to 511;
      variable rep_add         : integer range 0 to 63;
      variable rep_upd         : std_logic;
      variable ram_step        : unsigned(22 downto 0);
      variable madr_step       : unsigned(21 downto 0);
      variable chop_next       : unsigned(7 downto 0);
      variable chop_set        : std_logic;
      variable chop_duration   : unsigned(7 downto 0);
      variable req_rebase : std_logic;
      variable req_amount : signed(17 downto 0);
      variable req_next : signed(17 downto 0);
      variable req_step : signed(17 downto 0);
   begin
      if rising_edge(clk1x) then

         madr_we := '0'; madr_wa := 0; madr_wd := (others => '0');
         bcr_we  := '0'; bcr_wa  := 0; bcr_wd  := (others => '0');
         bus_madr_we := '0'; bus_bcr_we := '0';
         chcr_we := '0'; chcr_wa := 0; chcr_wd := (others => '0');

         fifoIn_reset  <= '0';
         fifoOut_reset <= '0';
         
         fifoOut_Wr    <= '0';
         
         fifoIn_Valid   <= fifoIn_Rd;
         fifoIn_Valid_1 <= fifoIn_Valid;
      
         if (cpuPaused = '1') then
            if REP_counter < 1048575 then REP_counter <= REP_counter + 1; end if;
         else
            REP_counter <= 0;
         end if;
         
         errorCHOP      <= '0';
         rep_upd := '0'; rep_add := 0;
         req_rebase := '0'; req_amount := (others => '0');
         errorDMACPU    <= '0';
         errorDMAFIFO   <= '0';
      
         fifoOut_NearFull  <= fifoOut_NearFull_3x;
         fifoOut_NearEmpty <= fifoOut_NearEmpty_3x;
      
         chop_set := '0'; chop_duration := (others => '0');
         chop_next := chop_clock;
         if cpuPaused = '0' then chop_next := chop_clock + 1; end if;
         if (reset = '1') then
            -- synthesis translate_off
            residualResetSeen <= '1';
            -- synthesis translate_on
            chop_clock <= (others => '0');
            if (loading_savestate = '0') then

               for i in 0 to 6 loop
                  dmaArray(i).D_CHCR            <= (others => '0');
                  dmaArray(i).request           <= '0';
                  dmaArray(i).requestsPending   <= '0';
                  dmaArray(i).timeupPending     <= '0';
                  dmaArray(i).channelOn         <= '0';
               end loop;
               
               madrValid      <= (others => '0');
               chcrValid      <= (others => '0');
               bcrValid       <= (others => '0');
               DPCR           <= x"07654321";
               DICR           <= (others => '0');
               DICR_IRQs      <= (others => '0');
                  
               isOn           <= '0';
               activeChannel  <= 0;
               paused         <= '0';
               gpupaused      <= '0';
            
            end if;
            
            dmaState       <= OFF;
            boot_tap_dmaRequest <= '0';
            ram_ena             <= '0';
            dmaStallCPU         <= '0';
            DMA_MDEC_writeEna   <= '0';
            DMA_GPU_writeEna    <= '0';
            DMA_SPU_writeEna    <= '0';
            fifoIn_Valid        <= '0';
            fifoIn_Valid_1      <= '0';
            autoread       <= '0';
            fifoIn_reset   <= '1';
            fifoOut_reset  <= '1';
            irqOut         <= '0';
            triggerDMA     <= (others => '0');
            
            for i in 0 to 6 loop
               dmaArray(i).chopwaiting       <= '0';
               dmaArray(i).chopwaitcount     <= (others => '0');
            end loop;
            
         elsif (SS_wren = '1') then
         
               for i in 0 to 6 loop
                  if (to_integer(SS_Adr) = (19 + i)) then dmaArray(i).request           <= SS_DataWrite(8);                     end if;
                  if (to_integer(SS_Adr) = (19 + i)) then dmaArray(i).requestsPending   <= SS_DataWrite(9);                     end if;
                  if (to_integer(SS_Adr) = (19 + i)) then dmaArray(i).timeupPending     <= SS_DataWrite(10);                    end if;
                  if (to_integer(SS_Adr) = (19 + i)) then dmaArray(i).channelOn         <= SS_DataWrite(11);                    end if;
               end loop;
               
               if (to_integer(SS_Adr) = 26) then DPCR           <= unsigned(SS_DataWrite);                           end if;
               if (to_integer(SS_Adr) = 27) then DICR           <= unsigned(SS_DataWrite(23 downto 0));              end if;
               if (to_integer(SS_Adr) = 27) then DICR_IRQs      <= unsigned(SS_DataWrite(30 downto 24));             end if;
                                                                                                                    
               if (to_integer(SS_Adr) =  4) then isOn           <= SS_DataWrite(8);                                  end if;
               if (to_integer(SS_Adr) =  2) then activeChannel  <= to_integer(unsigned(SS_DataWrite(18 downto 16))); end if;
               if (to_integer(SS_Adr) =  4) then paused         <= SS_DataWrite(9);                                  end if;
               if (to_integer(SS_Adr) =  4) then gpupaused      <= SS_DataWrite(10);                                 end if;

         elsif (ce = '1') then
            chop_clock <= chop_next;
            irqOut               <= '0';
            ram_ena              <= '0';
            
            DMA_MDEC_writeEna    <= '0';
            DMA_GPU_writeEna     <= '0';
            DMA_SPU_writeEna     <= '0';           
            if (fifoIn_Valid_1 = '1' and DMA_SPU_writeEna = '1') then
               DMA_SPU_writeEna <= '1';
               DMA_SPU_write    <= fifoIn_Dout(31 downto 16);
            end if;
         
            bus_dataRead         <= (others => '0');

            channel := to_integer(unsigned(bus_addr(6 downto 4)));
            
            dmaArray(0).request <= mdec_dmaWriteRequest;
            dmaArray(1).request <= mdec_dmaReadRequest;
            dmaArray(2).request <= gpu_dmaRequest;
            dmaArray(3).request <= '1';
            dmaArray(4).request <= spu_dmaRequest;
            dmaArray(5).request <= ata_dmaRequest;
            dmaArray(6).request <= '1';
            
            -- triggers from modules
            triggerDMA <= (others => '0');
            if (dmaArray(0).D_CHCR(28) = '1' or mdec_dmaWriteRequest = '1')  then triggerDMA(0) <= '1'; end if;
            if (dmaArray(1).D_CHCR(28) = '1' or mdec_dmaReadRequest = '1')   then triggerDMA(1) <= '1'; end if;
            if (dmaArray(2).D_CHCR(28) = '1' or gpu_dmaRequest = '1')        then triggerDMA(2) <= '1'; end if;
            if (dmaArray(3).D_CHCR(28) = '1')                                then triggerDMA(3) <= '1'; end if;
            if (dmaArray(4).D_CHCR(28) = '1' or spu_dmaRequest = '1')        then triggerDMA(4) <= '1'; end if;
            if (dmaArray(5).D_CHCR(28) = '1' or ata_dmaRequest = '1')        then triggerDMA(5) <= '1'; end if;
            if (dmaArray(6).D_CHCR(28) = '1')                                then triggerDMA(6) <= '1'; end if;
            
            -- bus read: decode selectors once for all 32 data bits.
            if bus_read = '1' then
               bsel := (others => '0');
               bchcr := (others => '0');
               if channel < 7 then
                  case bus_addr(3 downto 2) is
                     when "00" => bsel(0) := '1';
                     when "01" => bsel(1) := '1';
                     when "10" =>
                        bsel(2) := '1';
                        bchcr := std_logic_vector(chcrExpand(bus_CHCRs,dmaArray(channel).D_CHCR(24),dmaArray(channel).D_CHCR(28)));
                     when others => bsel(5) := '1';
                  end case;
               else
                  case bus_addr(3 downto 2) is
                     when "00" => bsel(3) := '1';
                     when "01" => bsel(4) := '1';
                     when others => bsel(5) := '1';
                  end case;
               end if;
               bus_dataRead <= ((x"00" & std_logic_vector(bus_MADR)) and pocket_mask32(bsel(0))) or
                               (std_logic_vector(bus_BCR) and pocket_mask32(bsel(1))) or
                               (bchcr and pocket_mask32(bsel(2))) or
                               (std_logic_vector(DPCR) and pocket_mask32(bsel(3))) or
                               (std_logic_vector(DICR_readback) and pocket_mask32(bsel(4))) or
                               pocket_mask32(bsel(5));
            end if;

            -- bus write
            if (bus_write = '1') then
               if (channel < 7) then
                  case (bus_addr(3 downto 2)) is
                     when "00" => madr_we := '1'; madr_wa := channel; madr_wd := unsigned(bus_dataWrite(23 downto 0)); bus_madr_we := '1';
                     when "01" => bcr_we := '1'; bcr_wa := channel; bcr_wd := unsigned(bus_dataWrite); bus_bcr_we := '1';
                     when "10" =>  -- todo: channel 6 has only 3 r/w bits
                        chcr_we := '1'; chcr_wa := channel; chcr_wd := chcrPack(unsigned(bus_dataWrite));
                        dmaArray(channel).D_CHCR(          24) <= bus_dataWrite(24);
                        dmaArray(channel).D_CHCR(          28) <= bus_dataWrite(28);
                        if (bus_dataWrite(24) = '0') then
                           dmaArray(channel).channelOn <= '0';
                        end if;
                        triggerDMA(channel) <= '0';
                        
                        if (channel = 2 and bus_dataWrite(10 downto 9) = "10") then
                           dmaArray(2).chopwaiting   <= '1';
                           if dmaArray(2).chopwaiting = '0' or cpuPaused = '1' then
                              dmaArray(2).chopwaitcount <= chop_next + 10;
                           end if;
                        end if;
                        
                     when others => null;
                  end case;
               else
                  case (bus_addr(3 downto 2)) is
                     when "00" => 
                        DPCR       <= unsigned(bus_dataWrite);
                     when "01" => 
                        DICR( 5 downto  0) <= unsigned(bus_dataWrite(5 downto 0));
                        DICR(14 downto  6) <= (14 downto 6 => '0');
                        DICR(          15) <= bus_dataWrite(15);
                        DICR(23 downto 16) <= unsigned(bus_dataWrite(23 downto 16));
                        DICR_IRQs          <= DICR_IRQs and (not unsigned(bus_dataWrite(30 downto 24)));
                        if (bus_dataWrite(15) = '1') then  -- force bit not used in duckstation, why?
                           irqOut <= '1';
                        end if;
                     when others => null;
                  end case;
               end if;
            end if;
             
            -- trigger
            triggerNew := '0';
            if (dmaState = OFF and bus_write = '0' and bus_read = '0') then
               for i in 0 to 6 loop
                  ready_mask(i) := triggerDMA(i) and not dmaArray(i).chopwaiting and
                      ((DPCR(i*4+3) and dmaArray(i).D_CHCR(24)) or dmaArray(i).channelOn);
               end loop;
               for bitnum in 2 downto 0 loop
                  for i in 0 to 6 loop
                     zero_mask(i) := ready_mask(i) and not DPCR(i*4+bitnum);
                  end loop;
                  if zero_mask /= "0000000" then ready_mask := zero_mask; end if;
               end loop;
               for i in 0 to 6 loop
                  if ready_mask(i) = '1' then
                     triggerNew := '1'; triggerchannel <= i;
                  end if;
               end loop;
            end if;
            boot_tap_dmaRequest <= triggerNew;
            
            -- accu
            if (DMA_CD_readEna = '1') then
               case (wordAccu) is
                  when 0 => wordAccu <= 3; 
                  when 1 => wordAccu <= 0; device_read_accu(23 downto 16) <= DMA_CD_read;
                  when 2 => wordAccu <= 1; device_read_accu(15 downto  8) <= DMA_CD_read;
                  when 3 => wordAccu <= 2; device_read_accu( 7 downto  0) <= DMA_CD_read;
                  when others => null;
               end case;
            end if;
            
            if (DMA_SPU_readEna = '1' or DMA_ATA_readEna = '1') then
               case (wordAccu) is
                  when 0 => wordAccu <= 1;
                  when 1 => wordAccu <= 0;
                     if DMA_ATA_readEna = '1' then device_read_accu(15 downto 0) <= DMA_ATA_read;
                     else device_read_accu(15 downto 0) <= DMA_SPU_read; end if;
                  when others => null;
               end case;
            end if;

            -- chopping wait
            for i in 0 to 6 loop
               if (dmaArray(i).chopwaiting = '1' and cpuPaused = '0') then
                  if (dmaArray(i).chopwaitcount = chop_next) then
                     dmaArray(i).chopwaiting <= '0';
                  end if;
               end if;
            end loop;
            
            if (dmaState /= OFF and (bus_write = '1' or bus_read = '1')) then
               errorDMACPU <= '1';
            end if;
            
            if (fifoIn_Full = '1' or fifoOut_Full = '1') then
               errorDMAFIFO <= '1';
            end if;
            
            
            if (dmaState = WORKING and TURBO_CACHE = '1' and toDevice = '0') then
               dmaStallCPU <= '1';
            elsif (fifoOut_Empty = '1') then
               dmaStallCPU <= '0';
            end if;
            
            case (dmaState) is
            
               when OFF => 
                  fifoIn_reset    <= '1';
                  requestResidual <= (others => '0');
                  
                  if (boot_tap_dmaRequest = '1' and canDMA = '1') then
                     dmaArray(triggerchannel).requestsPending <= '0';
                     dmaArray(triggerchannel).timeupPending   <= '0';
                     dmaArray(triggerchannel).D_CHCR(28)      <= '0';
                     dmaArray(triggerchannel).channelOn       <= '1';
                     
                     dmaState      <= STARTING;
                     isOn          <= '1';
                     activeChannel <= triggerchannel;
                     
                     REP_refresh   <= 0;
                     
                     dmaSettings.D_CHCR <= chcrExpand(trig_CHCRs, dmaArray(triggerchannel).D_CHCR(24), dmaArray(triggerchannel).D_CHCR(28));
                     dmaSettings.D_MADR <= trig_MADR;
                     dmaSettings.D_BCR  <= trig_BCR;
                     
                     -- PR2 channel 5 is device-to-RAM only. Some software arm
                     -- forms set bit 0; do not let that initiate a RAM read.
                     if (triggerchannel = 5) then
                        dmaSettings.D_CHCR(0) <= '0';
                     end if;

                     if (trig_CHCRs(0) = '1' and triggerchannel /= 5) then
                        ram_ena  <= '1';
                        ram_Adr  <= std_logic_vector(trig_MADR(22 downto 2)) & "00";
                     end if;
                     
                     directionNeg <= '0';
                     if (trig_CHCRs(4) = '0' and trig_CHCRs(1) = '1') then
                        directionNeg <= '1';
                     end if;    

                  end if;
               
               when STARTING =>

                  wordAccu     <= 0;
                  if (activeChannel = 3) then
                     wordAccu <= 3;
                  end if;
                   if (activeChannel = 4) then
                      wordAccu <= 1;
                   end if;
                   if (activeChannel = 5) then
                      wordAccu <= 1;
                   end if;
                  
                  useDataDirect <= '0';
                  if (activeChannel = 0 or activeChannel = 2) then
                     useDataDirect <= '1';
                  end if;
                  
                  REP_required <= '1';
                  if (toDevice = '0') then
                     REP_target    <= 3;
                     if (activeChannel = 3) then
                        REP_target <= 2;
                     end if;
                     if (activeChannel = 4) then
                        REP_target <= 2;
                     end if;
                  else
                     REP_target    <= 3;
                     if (activeChannel = 4) then
                        REP_target <= 5;
                     end if;
                  end if;
                  
                  if (dmaSettings.D_CHCR(8) = '1' and activeChannel /= 3 and activeChannel /= 5 and activeChannel /= 6) then
                     errorCHOP <= '1';
                  end if;
                  
                  case (dmaSettings.D_CHCR(10 downto 9)) is
                     when "00" => -- manual
                        if (dmaSettings.D_CHCR(8) = '1') then -- chopping
                           wordcount      <= resize(chopsize, 17);
                           req_rebase := '1'; req_amount := to_signed(to_integer(chopsize),18);
                           if (dmaSettings.D_BCR(15 downto 0) = 0) then
                              dmaSettings.D_BCR(16 downto 0) <= to_unsigned(16#10000#, 17) - chopsize;
                           elsif (dmaSettings.D_BCR(15 downto 0) > chopsize) then
                              dmaSettings.D_BCR(15 downto 0) <= dmaSettings.D_BCR(15 downto 0) - chopsize;
                           else
                              wordcount                                  <= '0' & dmaSettings.D_BCR(15 downto 0);
                              req_rebase := '1'; req_amount := to_signed(to_integer(dmaSettings.D_BCR(15 downto 0)),18);
                              dmaSettings.D_BCR(15 downto 0)             <= (others => '0');
                           end if;
                        else
                           if (dmaSettings.D_BCR(15 downto 0) = 0) then
                              wordcount <= '1' & x"0000";
                              req_rebase := '1'; req_amount := to_signed(16#10000#,18);
                           else
                              wordcount      <= '0' & dmaSettings.D_BCR(15 downto 0);
                              req_rebase := '1'; req_amount := to_signed(to_integer(dmaSettings.D_BCR(15 downto 0)),18);
                           end if;
                        end if;
                     
                     when "01" => -- request
                        blocksleft     <= dmaSettings.D_BCR(31 downto 16) - 1;
                        wordcount      <= '0' & dmaSettings.D_BCR(15 downto 0);
                        req_rebase := '1'; req_amount := to_signed(to_integer(dmaSettings.D_BCR(15 downto 0)),18);
                     
                     when others => null;
                  end case;
                  
                  if (toDevice = '0') then -- from device -> can start immidiatly
                     case (dmaSettings.D_CHCR(10 downto 9)) is
                        when "00" => -- manual
                           dmaState    <= WORKING;
                        
                        when "01" => -- request
                           dmaState    <= WORKING;
                           
                        when "10" => -- linked list -> forbidden
                           dmaState <= OFF;
                           isOn     <= '0';
                        
                        when others => 
                           dmaState <= OFF;
                           isOn     <= '0';
                     end case;
                  else
                     case (dmaSettings.D_CHCR(10 downto 9)) is
                        when "00" => -- manual
                           dmaState    <= WORKING;
                           autoread    <= '1';
                        
                        when "01" => -- request
                           dmaState    <= WORKING;
                           autoread    <= '1';
                        
                        when "10" => -- linked list
                           dmaState    <= READHEADER;
                        
                        when others => 
                           dmaState <= OFF;
                           isOn     <= '0';
                     end case;
                  end if;
               
               when READHEADER =>
                  if (dma_wr = '1') then
                     nextAddr  <= dma_data(23 downto 0);
                     if (unsigned(dma_data(31 downto 24)) > 0) then
                        dmaSettings.D_MADR <= dmaSettings.D_MADR + 4;
                        dmaState           <= WORKING; 
                        REP_target         <= 8;
                        wordcount          <= "0" & x"00" & unsigned(dma_data(31 downto 24)); 
                        req_rebase := '1'; req_amount := to_signed(to_integer(unsigned(dma_data(31 downto 24))) + 1,18);
                        if (requestResidual + req_amount > 0) then
                           autoread        <= '1';
                           ram_ena         <= '1';
                        end if;
                     elsif (dma_data(23) = '1' or toDevice = '0') then
                        dmaState <= STOPPING;
                        if (DICR(16 + activeChannel) = '1') then
                           DICR_IRQs(activeChannel) <= '1';
                           if (DICR(23) = '1') then
                              irqOut <= '1';
                           end if;
                        end if;
                     else
                        dmaSettings.D_MADR <= unsigned(dma_data(23 downto 0));
                        dmaState    <= PAUSING;
                        paused      <= '1';
                        dmaArray(activeChannel).chopwaiting   <= '1';
                        chop_set := '1'; chop_duration := x"03";
                     end if;
                  end if;
               
               when SLOWDOWN =>
                  if (slowcnt > 0) then
                     slowcnt <= slowcnt - 1;
                  else
                     dmaState <= WORKING;
                  end if;
               
               when WORKING =>
                  if (fifoIn_Valid = '1' or (useDataDirect = '1' and dma_wr = '1') or (toDevice = '0' and fifoOut_NearFull = '0' and wordAccu = 0 and readStall = '0')) then
                     rep_upd := '1'; rep_add := 1;
                     if toDevice = '0' and activeChannel /= 0 then
                        fifoOut_Wr <= not dmaSettings.D_MADR(23);
                        fifoOut_Din(52 downto 32) <= std_logic_vector(dmaSettings.D_MADR(22 downto 2));
                        fifoOut_Din(31 downto 0) <= pocket_dma_out;
                     end if;
                     case (activeChannel) is
                     
                        when 0 =>
                           if (toDevice = '1') then
                              DMA_MDEC_writeEna <= '1'; 
                              gpu_mdec_write_data <= dma_data;  
                            else
                               -- MDEC channel 0 is device-write only.  Treat an
                               -- invalid reverse request as a bounded DMA error and
                               -- stop the channel after the current beat.
                               errorDMAFIFO <= '1';
                               dmaState     <= STOPPING;
                           end if;
                        
                        when 1 =>
                           if (toDevice = '0') then

                              null;
                            else
                               -- MDEC channel 1 is device-read only.  Do not let a
                               -- malformed direction terminate a full-core run.
                               errorDMAFIFO <= '1';
                               dmaState     <= STOPPING;
                           end if;
                     
                        when 2 =>
                           if (toDevice = '1') then
                              DMA_GPU_writeEna  <= '1'; 
                              gpu_mdec_write_data <= dma_data;
                           else

                              null;
                           end if;
                           
                        when 3 =>
                           if (toDevice = '0') then

                              null;
                           end if;
                           
                        when 4 =>
                           REP_required <= '1';
                           rep_add := 4;
                           if (toDevice = '1') then
                              DMA_SPU_writeEna  <= '1';
                              DMA_SPU_write     <= fifoIn_Dout(15 downto 0);
                           else

                              null;
                           end if;

                        when 5 =>
                           if (toDevice = '0') then

                              null;
                           end if;

                        when 6 =>
                           if (toDevice = '0') then

                              if (wordcount = 1) then
                                 null;
                              else
                                 null;
                              end if;
                           end if;
                     
                         when others =>
                            -- Channel 7 and malformed requests are reserved.  A
                            -- production core must not abort simulation; return a
                            -- bounded zero-data beat and latch the existing FIFO
                            -- diagnostic so the runner can report the misuse.
                            errorDMAFIFO <= '1';
                            fifoOut_Wr    <= '0';
                            fifoOut_Din   <= (others => '0');
                     end case;
                     
                     if (ram8mb = '0') then
                        fifoOut_Din(52 downto 51) <= "00";
                     end if;
                     
                     madr_step := (others => directionNeg);
                     madr_step(0) := '1';
                     dmaSettings.D_MADR(23 downto 2) <= dmaSettings.D_MADR(23 downto 2) + madr_step;
                     
                     -- timing when hitting new bank
                     if (wordcount > 1) then
                        if (directionNeg = '1')  then 
                           if (dmaSettings.D_MADR(9 downto 2) = x"00") then
                              if (toDevice = '1') then
                                 rep_add := 5;
                              else
                                 rep_add := 6;
                              end if;
                              REP_required <= '1';
                           end if;
                        else
                           if (dmaSettings.D_MADR(9 downto 2) = x"FF") then
                              if (toDevice = '1') then
                                 rep_add := 5;
                              else
                                 rep_add := 6;
                              end if;
                              REP_required <= '1';
                           end if;
                        end if;
                     end if;
                     
                     -- timing for sdram refresh
                     if REP_refresh < 100 then REP_refresh <= REP_refresh + 1; end if;
                     if (REP_refresh >= 100) then
                        REP_refresh  <= 0;
                        rep_add := 6;
                        REP_required <= '1';
                     end if;
                  
                     -- special timings
                     if (activeChannel = 4 and spu_timing_on = '1' and spu_timing_value > 0) then
                        rep_add := 4 + (to_integer(spu_timing_value) * 2);
                        REP_required <= '1';
                     end if;
                     
                     if (ignoreCDTiming = '0' and activeChannel = 3) then
                        REP_required <= '1';
                        addtime := 24;
                        if (cd_memctrl(8) = '1') then
                           if (wordcount > 1 and com0_delay > 0) then
                              addtime := addtime + to_integer(com0_delay) - 1;
                           end if;
                        end if;
                        if (REP_refresh >= 100) then
                           addtime := addtime + 6;
                        end if;
                        rep_add := addtime;
                     end if; 
                  
                     checkIRQ := '0';
                     wordcount <= wordcount - 1;
                     if (wordcount <= 1) then
                        case (dmaSettings.D_CHCR(10 downto 9)) is
                           when "00" => -- manual
                              if (dmaSettings.D_CHCR(8) = '1' and dmaSettings.D_BCR(15 downto 0) > 0) then
                                 dmaState <= PAUSING;
                                 dmaArray(activeChannel).chopwaiting   <= '1';
                                 chop_set := '1'; chop_duration := chopwaittime;
                                 dmaArray(activeChannel).D_CHCR(28)    <= '1';
                              else
                                 checkIRQ := '1';
                                 dmaState <= STOPPING;
                              end if;
                                 
                           when "01" => -- request
                              dmaSettings.D_BCR(31 downto 16) <= blocksleft;
                              blocksleft <= blocksleft - 1;
                              if (blocksleft = 0) then
                                 dmaState <= STOPPING;
                                 checkIRQ := '1';
                              else
                                 dmaState <= PAUSING;
                                 dmaArray(activeChannel).chopwaiting   <= '1';
                                 chop_set := '1'; chop_duration := x"02";
                              end if;
                           
                           when "10" => -- linked list
                              dmaSettings.D_MADR <= unsigned(nextAddr);
                              if (nextAddr(23) = '1') then
                                 checkIRQ := '1';
                                 dmaState <= STOPPING;
                              else
                                 dmaState <= PAUSING;
                                 paused   <= '1';
                                 dmaArray(activeChannel).chopwaiting   <= '1';
                                 chop_set := '1'; chop_duration := x"02";
                              end if;
                           
                           when others => null;
                        end case;
                     else
                        -- todo: slowdown for SPU read
                        if (activeChannel = 4 and toDevice = '1') then -- SPU access is 4 cycles per 32bit
                           slowcnt  <= 1;
                           dmaState <= SLOWDOWN;
                        end if;
                        if (activeChannel = 3 and toDevice = '0') then -- CD access
                           slowcnt  <= 24;
                           dmaState <= SLOWDOWN;
                        end if;
                     end if;
                     
                     if (checkIRQ = '1') then
                        if (DICR(16 + activeChannel) = '1') then
                           DICR_IRQs(activeChannel) <= '1';
                           if (DICR(23) = '1') then
                              irqOut <= '1';
                           end if;
                        end if;
                     end if;
                     
                  else
                     if REP_refresh < 100 then REP_refresh <= REP_refresh + 1; end if;
                  
                     if (REP_counter >= REP_target) then
                        REP_required <= '0';
                     end if;
                     
                     if (ignoreCDTiming = '0' and activeChannel = 3 and cd_memctrl(8) = '1' and com0_delay > 0) then
                        rep_upd := '1'; rep_add := to_integer(com0_delay) - 1;
                     end if;
                     
                  end if;
               
               when STOPPING =>
                  autoread <= '0';
                  if (fifoOut_NearEmpty = '1') then
                     if (TURBO = '1' or REP_required = '0' or REP_counter >= REP_target) then
                        dmaState   <= OFF;
                        isOn       <= '0';
                        -- synthesis translate_off
                        assert bus_madr_we = '0' and bus_bcr_we = '0'
                           report "DMA writeback coincides with a guest register write" severity failure;
                        -- synthesis translate_on
                        madr_we := '1'; madr_wa := activeChannel; madr_wd := dmaSettings.D_MADR;
                        bcr_we  := '1'; bcr_wa  := activeChannel; bcr_wd  := dmaSettings.D_BCR;
                        dmaArray(activeChannel).D_CHCR(24) <= '0';
                        dmaArray(activeChannel).channelOn  <= '0';
                     end if;
                  end if;
               
               when PAUSING =>
                  autoread <= '0';
                  if (fifoOut_NearEmpty = '1') then
                     if (TURBO = '1' or REP_required = '0' or REP_counter >= REP_target) then
                        dmaState   <= OFF;
                        isOn       <= '0';
                        -- synthesis translate_off
                        assert bus_madr_we = '0' and bus_bcr_we = '0'
                           report "DMA writeback coincides with a guest register write" severity failure;
                        -- synthesis translate_on
                        madr_we := '1'; madr_wa := activeChannel; madr_wd := dmaSettings.D_MADR;
                        bcr_we  := '1'; bcr_wa  := activeChannel; bcr_wd  := dmaSettings.D_BCR;
                     end if;
                  end if;
            
            end case;

            if chop_set = '1' then
               dmaArray(activeChannel).chopwaitcount <= chop_next + chop_duration;
            end if;
            if (rep_upd = '1') then
               REP_target <= REP_target + rep_add;
            end if;

--##############################################################
--############################### ram read handling
--##############################################################
            
            if (dma_reqprocessed = '1') then
               if (autoread = '1') then
                  ram_ena         <= '1';
               end if;
               -- one adder: step = +/-(cnt+1)*4; -(cnt+1) = not cnt in two's complement
               if (directionNeg = '1') then
                  ram_step := "1111111111111111111" & not unsigned(ram_cnt) & "00";
               else
                  ram_step := "000000000000000000" & (('0' & unsigned(ram_cnt)) + 1) & "00";
               end if;
               ram_Adr <= std_logic_vector(unsigned(ram_Adr) + ram_step);
            end if;
            
            if ((dmaState = WORKING or dmaState = SLOWDOWN) and requestResidual <= 0) then
               autoread <= '0';
               ram_ena  <= '0';
            end if;
            
            if dmaState = OFF then
               -- No accepted earlier request survives into the OFF ownership
               -- epoch (drained at STOPPING/PAUSING).
               -- synthesis translate_off
               -- On the first CE after reset original ram_ena can be stale. The
               -- next OFF edge clears requested before any guest re-arm.
               assert ram_ena /= '1' or residualResetSeen = '1'
                   report "DMA residual requires drained OFF state" severity failure;
               -- synthesis translate_on
            elsif req_rebase = '1' or ram_ena = '1' then
               req_next := requestResidual + req_amount;
               if ram_ena = '1' then
                  req_step := signed(resize(unsigned(ram_cnt),18)) + 1;
                  req_next := req_next - req_step;
               end if;
               requestResidual <= req_next;
            end if;
            -- synthesis translate_off
            residualResetSeen <= '0';
            -- synthesis translate_on
         end if; -- ce
         

         if (chcr_we = '1') then
            chcrMem_bus(chcr_wa)  <= chcr_wd;
            chcrMem_trig(chcr_wa) <= chcr_wd;
            chcrValid(chcr_wa)    <= '1';
         end if;
         if (madr_we = '1') then
            madrMem_bus(madr_wa)  <= madr_wd;
            madrMem_trig(madr_wa) <= madr_wd;
            madrValid(madr_wa)    <= '1';
         end if;
         if (bcr_we = '1') then
            bcrMem_bus(bcr_wa)  <= bcr_wd;
            bcrMem_trig(bcr_wa) <= bcr_wd;
            bcrValid(bcr_wa)    <= '1';
         end if;

      end if;
   end process;
   
   fifoIn_Wr  <= ce when (toDevice = '1' and dma_wr = '1' and useDataDirect = '0') else '0'; 
   fifoIn_Din <= dma_data(31 downto 0);
   
   
   fifoIn_Rd <= '1' when (fifoIn_Empty = '0' and toDevice = '1' and dmaState = working and (activeChannel /= 4 or fifoIn_Valid = '0')) else '0';

   iDMAfifoIn: entity mem.Syncfifo
   generic map
   (
      SIZE             => 64,
      DATAWIDTH        => 32,
      NEARFULLDISTANCE => 32
   )
   port map
   ( 
      clk      => clk1x,
      reset    => fifoIn_reset,  
      Din      => fifoIn_Din,     
      Wr       => fifoIn_Wr,      
      Full     => fifoIn_Full,    
      NearFull => open, -- todo: is there any situation where data is coming faster? SPU? -> full error should trigger
      Dout     => fifoIn_Dout,    
      Rd       => fifoIn_Rd,      
      Empty    => fifoIn_Empty   
   );
   
   DMAfifoOut: entity mem.SyncFifoFallThrough
   generic map
   (
      SIZE              => 64,
      DATAWIDTH         => 53,
      NEARFULLDISTANCE  => 56,
      NEAREMPTYDISTANCE => 2
   )
   port map
   ( 
      clk       => clk3x,
      reset     => fifoOut_reset,  
      Din       => fifoOut_Din,     
      Wr        => fifoOut_Wr_3x,      
      Full      => fifoOut_Full,    
      NearFull  => fifoOut_NearFull_3x,
      Dout      => fifoOut_Dout,    
      Rd        => ram_dmafifo_read,      
      Empty     => fifoOut_Empty,   
      NearEmpty => fifoOut_NearEmpty_3x   
   );
   
   fifoOut_Wr_3x <= clk3xIndex and fifoOut_Wr;
   
   ram_dmafifo_adr   <= fifoOut_Dout(52 downto 32) & "00";
   ram_dmafifo_data  <= fifoOut_Dout(31 downto 0);
   ram_dmafifo_empty <= fifoOut_Empty;
   
   -- B24: was fifoOut_Din(50 downto 32) â€” dropped top 2 bits of D_MADR[22:21],
   -- which meant DMA writes to addresses > 2MB got their cache update at the
   -- WRONG aliased lower-2MB cache line. Now uses the full 21-bit address.
   dma_cache_Adr   <= fifoOut_Din(52 downto 32) & "00";
   dma_cache_data  <= fifoOut_Din(31 downto 0);
   dma_cache_write <= fifoOut_Wr;
   
--##############################################################
--############################### savestates
--##############################################################

   process (clk1x)
   begin
      if (rising_edge(clk1x)) then
         
         if (SS_rden = '1') then
            SS_DataRead <= ss_out(to_integer(SS_Adr));
         end if;
      
         SS_idle <= '0';
         -- DMA ownership releases near empty for CPU overlap; pause/save idle
         -- must wait until the last FIFO word has actually left the interface.
         -- No change to boot_tap_dmaOn, scheduling, or memory request timing.
         if (reset = '0' and dmaState = OFF and boot_tap_dmaRequest = '0' and
             fifoOut_Empty = '1' and fifoOut_Wr = '0' and
             fifoIn_Empty = '1' and fifoIn_Valid = '0' and fifoIn_Valid_1 = '0' and
             ram_ena = '0' and DMA_MDEC_writeEna = '0' and
             DMA_GPU_writeEna = '0' and DMA_SPU_writeEna = '0') then
            SS_idle <= '1';
         end if;
      
      end if;
   end process;

end architecture;





