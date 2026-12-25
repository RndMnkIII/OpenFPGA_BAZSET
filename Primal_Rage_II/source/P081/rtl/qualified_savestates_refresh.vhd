-- PR2 reset-only adaptation, based on local PSX Pocket prepare_reset_only.py.
library IEEE;
use IEEE.std_logic_1164.all;  
use IEEE.numeric_std.all;     

entity savestates is
   generic 
   (
      FASTSIM                : std_logic;
      SAVETYPESCOUNT         : integer := 17;
      Softmap_SaveState_ADDR : integer
   );
   port 
   (
      clk1x                   : in  std_logic;  
      clk2x                   : in  std_logic;  
      clk2xIndex              : in  std_logic;  
      ce                      : in  std_logic;  
      reset_in                : in  std_logic;
      reset_out               : out std_logic := '0';
      -- Same-cycle duplicate of reset_out for the SDRAM refresh request only.
      reset_refresh           : out std_logic := '0';
      internal_reset_prepare  : out std_logic := '0';
      internal_reset_safe     : in  std_logic := '1';
      ss_reset                : out std_logic := '0';
         
      hps_busy                : in  std_logic;
      loadExe                 : in  std_logic;
         
      load_done               : out std_logic := '0';
      validSStates            : out std_logic_vector(3 downto 0);
            
      savestate_number        : in integer range 0 to 3;
      increaseSSHeaderCount   : in  std_logic;  
      save                    : in  std_logic;  
      load                    : in  std_logic;
      savestate_address       : in  integer;
      savestate_busy          : out std_logic;

      SS_idle                 : in  std_logic;
      system_paused           : in  std_logic;
      savestate_pause         : out std_logic := '0';
      ddr3_savestate          : out std_logic := '0';
      
      useSPUSDRAM             : in  std_logic;
            
      SS_DataWrite            : out std_logic_vector(31 downto 0) := (others => '0');
      SS_Adr                  : out unsigned(18 downto 0) := (others => '0');
      SS_wren                 : out std_logic_vector(SAVETYPESCOUNT - 1 downto 0) := (others => '0');
      SS_rden                 : out std_logic_vector(SAVETYPESCOUNT - 1 downto 0) := (others => '0');
      SS_DataRead_CPU         : in  std_logic_vector(31 downto 0) := (others => '0');
      SS_DataRead_GPU         : in  std_logic_vector(31 downto 0) := (others => '0');
      SS_DataRead_GPUTiming   : in  std_logic_vector(31 downto 0) := (others => '0');
      SS_DataRead_DMA         : in  std_logic_vector(31 downto 0) := (others => '0');
      SS_DataRead_GTE         : in  std_logic_vector(31 downto 0) := (others => '0');
      SS_DataRead_JOYPAD      : in  std_logic_vector(31 downto 0) := (others => '0');
      SS_DataRead_MDEC        : in  std_logic_vector(31 downto 0) := (others => '0');
      SS_DataRead_MEMORY      : in  std_logic_vector(31 downto 0) := (others => '0');
      SS_DataRead_TIMER       : in  std_logic_vector(31 downto 0) := (others => '0');
      SS_DataRead_SOUND       : in  std_logic_vector(31 downto 0) := (others => '0');
      SS_DataRead_IRQ         : in  std_logic_vector(31 downto 0) := (others => '0');
      SS_DataRead_SIO         : in  std_logic_vector(31 downto 0) := (others => '0');
      SS_DataRead_SCP         : in  std_logic_vector(31 downto 0) := (others => '0');
      SS_DataRead_CD          : in  std_logic_vector(31 downto 0) := (others => '0');

      sdram_done              : in  std_logic;
      phase16_ready           : in  std_logic := '1';
            
      loading_savestate       : out std_logic := '0';
      saving_savestate        : out std_logic := '0';
      
      ddr3_BUSY               : in  std_logic;                    
      ddr3_DOUT               : in  std_logic_vector(63 downto 0);
      ddr3_DOUT_READY         : in  std_logic;
      ddr3_BURSTCNT           : out std_logic_vector(7 downto 0) := (others => '0'); 
      ddr3_ADDR               : out std_logic_vector(25 downto 0) := (others => '0');              
      ddr3_DIN                : out std_logic_vector(63 downto 0) := (others => '0');
      ddr3_BE                 : out std_logic_vector(7 downto 0) := (others => '0'); 
      ddr3_WE                 : out std_logic := '0';
      ddr3_RD                 : out std_logic := '0';
      
      ram_done                : in std_logic;
      ram_data                : in std_logic_vector(31 downto 0);
      
      SS_SPURAM_dataWrite     : out std_logic_vector(15 downto 0) := (others => '0');
      SS_SPURAM_Adr           : out std_logic_vector(18 downto 0) := (others => '0');
      SS_SPURAM_request       : out std_logic := '0';
      SS_SPURAM_rnw           : out std_logic := '0';
      SS_SPURAM_dataRead      : in  std_logic_vector(15 downto 0);
      SS_SPURAM_done          : in  std_logic;
      boot_debug             : out std_logic_vector(63 downto 0) := (others => '0')
   );
end entity;

architecture arch of savestates is
   signal reset_refresh_r : std_logic := '0';
   attribute preserve : boolean; attribute dont_merge : boolean;
   attribute preserve of reset_refresh_r : signal is true;
   attribute dont_merge of reset_refresh_r : signal is true;

   constant STATESIZE      : integer := 1048574;
   constant SAVESTATESIZE  : integer := 16#100000#; -- 1048576 Dwords = 4096 kbyte
   
   constant SETTLECOUNT    : integer := 4095;
   constant HEADERCOUNT    : integer := 2;
   constant INTERNALSCOUNT : integer := 63; -- not all used, room for some more
   
   signal savetype_counter : integer range 0 to SAVETYPESCOUNT;
   type tsavetype is record
      offset      : integer;
      size        : integer;
   end record;
   type t_savetypes is array(0 to SAVETYPESCOUNT - 1) of tsavetype;
   constant savetypes : t_savetypes := 
   (
      (  1024,   128),    -- CPU          0 
      (  2048,     8),    -- GPU          1 
      (  3072,     8),    -- GPUTiming    2 
      (  4096,    64),    -- DMA          3 
      (  5120,    64),    -- GTE          4 
      (  6144,     8),    -- Joypad       5 
      (  7168,   128),    -- MDEC         6 
      (  8192,    32),    -- Memory       7 
      (  9216,    16),    -- Timer        8 
      ( 10240,   512),    -- Sound        9 
      ( 11264,     2),    -- IRQ          10
      ( 12288,     8),    -- SIO          11
      ( 31744,   256),    -- Scratchpad   12   
      ( 32768, 16384),    -- CDROM        13
      (131072,131072),    -- SPURAM       14
      (262144,262144),    -- VRAM         15
      (524288,524288)     -- RAM          16
   );

   type tstate is
   (
      IDLE,
      WAITPAUSE,
      WAITIDLE,
      WAIT_RESET_DRAIN,
      SAVE_WAITSETTLE,
      SAVEMEMORY_NEXT,
      SAVEMEMORY_STARTREAD,
      SAVEMEMORY_WAITREAD,
      SAVEMEMORY_LOAD_VRAM,
      SAVEMEMORY_LOAD_RAM,
      SAVEMEMORY_LOAD_SPURAM,
      SAVEMEMORY_WAIT_SPURAM,
      SAVEMEMORY_READ,
      SAVEMEMORY_WRITE,
      SAVESIZEAMOUNT,
      SAVEWAITHPSDONE,
      LOAD_WAITSETTLE,
      LOAD_RESETSSCHECK,
      LOAD_HEADERAMOUNTCHECK,
      LOADMEMORY_NEXT,
      LOADMEMORY_READ,
      LOADMEMORY_WRITE,
      LOADMEMORY_WRITE_VRAM,
      LOADMEMORY_WRITE_SDRAM,
      LOADMEMORY_WRITE_SPURAM,
      LOADMEMORY_WAIT_SPURAM,
      LOADMEMORY_WRITE_NEXT
   );
   signal state : tstate := IDLE;
   
   signal count               : integer range 0 to 524288 := 0;
   -- synthesis translate_off
   signal maxcount            : integer range 0 to 524288;
   -- synthesis translate_on
   
   -- must check if savestate is valid at reset time and keep track of it, because we cannot check at runtime
   signal ssValid             : std_logic_vector(3 downto 0) := (others => '0');
   signal ssValidCnt          : integer range 0 to 3;
               
   signal settle              : integer range 0 to SETTLECOUNT := 0;
   
   signal reset_2x            : std_logic := '0';
   signal reset_prepare_2x    : std_logic := '0';
   signal drain_reason        : unsigned(1 downto 0) := "00";
   signal ss_reset_2x         : std_logic := '0';
   signal load_done_2x        : std_logic := '0';
   signal loading_ss_2x       : std_logic := '0';
   
   signal SS_DataWrite_2x     : std_logic_vector(31 downto 0) := (others => '0');
   signal SS_Adr_2x           : unsigned(18 downto 0) := (others => '0');
   signal SS_wren_2x          : std_logic_vector(SAVETYPESCOUNT - 1 downto 0) := (others => '0');
   signal SS_rden_2x          : std_logic_vector(SAVETYPESCOUNT - 1 downto 0) := (others => '0');
   
   signal unstallwait         : integer range 0 to 1023 := 0;
   
   -- No shadow DDR address needed: reset phase/count determines inactive DDR addr exactly.
   signal ddr3_DOUT_saved     : std_logic_vector(63 downto 0);
   signal dwordcounter        : integer range 0 to 1 := 0;
   signal SPUwordcounter      : integer range 0 to 3 := 0;
   signal SS_DataRead         : std_logic_vector(31 downto 0);
   signal SS_DataRead_2x      : std_logic_vector(31 downto 0);
   signal RAMAddrNext         : unsigned(18 downto 0) := (others => '0');
   signal slowcounter         : integer range 0 to 8 := 0;
   
   signal SPURAM_done1X       : std_logic := '0';
   signal SPURAM_dataRead1x   : std_logic_vector(15 downto 0);
   signal SPURAM_done2X       : std_logic := '0';
   signal SPURAM_done2X_1     : std_logic := '0';
   signal SPURAM_dataRead2x   : std_logic_vector(15 downto 0);
   signal spu_din             : std_logic_vector(63 downto 0);
   
   signal header_amount       : unsigned(31 downto 0) := to_unsigned(1, 32);
   
   constant resetMode : std_logic := '1';
   constant savemode : std_logic := '0';
   
   signal reset_in_1          : std_logic := '0';
   
   constant exeMode : std_logic := '0';

begin
   -- synthesis translate_off
   assert savestate_address = 0 report "PR2 reset phase address requires constant zero save slot" severity failure;
   assert save = '0' and load = '0' and loadExe = '0'
      report "Reset-only requires save/load/EXE tied off" severity failure;
   -- synthesis translate_on
   -- Read-only cold-boot diagnostics; no control-path feedback.
   boot_debug <= x"00" & reset_in & reset_2x & ss_reset_2x & resetMode &
                 SPURAM_done1X & SPURAM_done2X & clk2xIndex & ddr3_busy &
                 std_logic_vector(to_unsigned(settle, 12)) &
                 std_logic_vector(to_unsigned(count, 20)) &
                 std_logic_vector(to_unsigned(savetype_counter, 8)) &
                 std_logic_vector(to_unsigned(tstate'pos(state), 8));

   reset_refresh <= reset_refresh_r;
   savestate_busy <= '0' when state = IDLE else '1';

   ddr3_BURSTCNT <= x"01";
   
   validSStates <= ssValid;

   process (clk1x)
   begin
      if rising_edge(clk1x) then

         reset_out         <= reset_2x and (not ss_reset_2x);
         reset_refresh_r   <= reset_2x and (not ss_reset_2x);
         -- Held until reset_out acknowledgement; sample on the related native base clock.
         internal_reset_prepare <= reset_prepare_2x;
         ss_reset          <= ss_reset_2x;
         load_done         <= load_done_2x;
         
         if (loading_ss_2x = '1') then
            loading_savestate <= not resetMode;
         elsif (reset_2x = '0') then
            loading_savestate <= '0';
         end if;
         
         SS_wren <= (others => '0');
         if (unsigned(SS_wren_2x) > 0) then
            SS_DataWrite <= SS_DataWrite_2x;
            SS_Adr       <= SS_Adr_2x;      
            -- Cold reset clears scratchpad and main RAM via SS writes.
            -- synthesis translate_off
            assert SAVETYPESCOUNT = 17 report "Reset-only SS mask expects 17 save types" severity failure;
            for field in SS_wren_2x'range loop
               if field /= 12 and field /= 16 then
                  assert SS_wren_2x(field) = '0'
                     report "Reset-only attempted device-register restore" severity failure;
               end if;
            end loop;
            -- synthesis translate_on
            SS_wren(12) <= SS_wren_2x(12);
            SS_wren(16) <= SS_wren_2x(16);     
         end if;

         SS_rden <= (others => '0');
         if (unsigned(SS_rden_2x) > 0) then
            SS_Adr       <= SS_Adr_2x;      
            SS_rden      <= SS_rden_2x;     
         end if;

         SS_DataRead <= (others => '0'); -- no reachable save/readback state
         
         SPURAM_done1X <= '0';
         if (SS_SPURAM_done = '1') then
            SPURAM_done1X     <= '1';
            SPURAM_dataRead1x <= SS_SPURAM_dataRead;
         end if;
         
      end if;
   end process;

   process (clk2x)
      variable addr_clear : boolean;
      variable addr_add : unsigned(18 downto 0);
      variable phase_offset : integer range 0 to 524288;
      variable count_bits : unsigned(19 downto 0);
      variable phase_end : boolean;
   begin
      if rising_edge(clk2x) then
         addr_clear := false;
         addr_add := (others => '0');
   
         SS_DataRead_2x <= SS_DataRead;
   
         if (clk2xIndex = '0') then
            SS_wren_2x        <= (others => '0');
            SS_rden_2x        <= (others => '0');
            SS_SPURAM_request <= '0';
         end if;
         
         if (reset_out = '1') then
            reset_2x <= '0';
            reset_prepare_2x <= '0';
         end if;
         
         if (ss_reset = '1') then
            ss_reset_2x <= '0';
         end if;
         
         if (load_done = '1') then
            load_done_2x <= '0';
         end if;
         
         SPURAM_done2X <= '0';
         if (SPURAM_done1X = '1') then
            SPURAM_done2X     <= '1';
            SPURAM_dataRead2x <= SPURAM_dataRead1x;
         end if;
         
         if (ddr3_BUSY = '0') then
            ddr3_WE <= '0';
            ddr3_RD <= '0';
         end if;
         
         if (loadExe = '1') then

         elsif (save = '1' or load = '1') then

         end if;
         
         case state is
         
            when IDLE =>
               savestate_pause   <= '0';
               ddr3_savestate    <= '0';
               unstallwait       <= 1023;
               if (reset_in_1 = '1' and reset_in = '0') then
                  state                <= WAITPAUSE;
                  reset_2x             <= '1';
                  ss_reset_2x          <= '1';

                  savetype_counter     <= 12;
                  settle               <= 0;
               end if;
            
            when WAITPAUSE =>
               if (settle < 8) then
                  settle        <= settle + 1;
               else
                  savestate_pause  <= '1';
                  if (system_paused = '1') then
                     state                <= WAITIDLE;
                     settle               <= 0;
                  elsif (unstallwait > 0) then
                     unstallwait <= unstallwait - 1;
                  elsif (savemode = '0' and exeMode = '0') then
                     state            <= WAIT_RESET_DRAIN;
                     drain_reason     <= "00";
                     reset_prepare_2x <= '1';
                  end if;
               end if;
            
            when WAITIDLE =>
               if (settle < 8) then
                  settle <= settle + 1;
               else
                  if (SS_idle = '1') then
                     if (savemode = '1') then
                        state             <= SAVE_WAITSETTLE;
                     else
                        state             <= LOAD_WAITSETTLE;
                     end if;
                     settle            <= 0;
                  else
                     if (savemode = '0') then
                        state            <= WAIT_RESET_DRAIN;
                        drain_reason     <= "01";
                        reset_prepare_2x <= '1';
                     else
                        state           <= WAITPAUSE;
                        settle          <= 0;
                        savestate_pause <= '0';
                     end if;
                  end if;
               end if;
               
            -- A later internally generated reset owns a new memory epoch.
            -- Block new native memory commands, drain accepted responses, then
            -- generate the original reset pulse. Do not block the intervening
            -- SS memory-clear sequence or the externally drained first pulse.
            when WAIT_RESET_DRAIN =>
               if (internal_reset_safe = '1') then
                  reset_2x <= '1';
                  case drain_reason is
                     when "00" =>
                        ss_reset_2x <= '1';
                        state       <= WAITPAUSE;
                        unstallwait <= 1023;
                     when "01" =>
                        state           <= WAITPAUSE;
                        settle          <= 0;
                        savestate_pause <= '0';
                     when "10" =>
                        state         <= LOADMEMORY_NEXT;
                        loading_ss_2x <= '1';
                        ss_reset_2x   <= '1';
                     when others =>
                        state         <= IDLE;
                        loading_ss_2x <= '0';
                        load_done_2x  <= not resetMode;
                  end case;
               end if;

            -- #################
            -- SAVE
            -- #################
            
            when SAVE_WAITSETTLE | SAVEMEMORY_NEXT | SAVEMEMORY_STARTREAD | SAVEMEMORY_WAITREAD | SAVEMEMORY_LOAD_VRAM | SAVEMEMORY_LOAD_RAM | SAVEMEMORY_LOAD_SPURAM | SAVEMEMORY_WAIT_SPURAM | SAVEMEMORY_READ | SAVEMEMORY_WRITE | SAVESIZEAMOUNT | SAVEWAITHPSDONE =>
               -- synthesis translate_off
               assert false report "Reset-only sequencer entered unreachable SAVE" severity failure;
               -- synthesis translate_on
               null;

            when LOAD_WAITSETTLE =>
               if (settle < SETTLECOUNT) then
                  settle <= settle + 1;
               else
                  if (resetMode = '1') then
                     -- Reset-only never consumes save-header data. Avoid four unsupported
                     -- dormant save-slot DDR reads; retain ownership settle and reset drain.
                     state          <= LOAD_HEADERAMOUNTCHECK;
                     ddr3_ADDR      <= std_logic_vector(to_unsigned(savestate_address, 26));
                     ssValidCnt     <= 0;
                     ssValid        <= (others => '0');
                     ddr3_RD        <= '0';
                  else
                     ddr3_ADDR      <= std_logic_vector(to_unsigned(savestate_address, 26));
                     state          <= LOAD_HEADERAMOUNTCHECK;
                     ddr3_RD        <= '1';
                  end if;
               end if;
               
               if (settle > (SETTLECOUNT / 2)) then
                  ddr3_savestate    <= '1';
               end if;
               
            when LOAD_RESETSSCHECK =>
                if (ddr3_DOUT_READY = '1') then
                  if (ddr3_DOUT(63 downto 32) = std_logic_vector(to_unsigned(STATESIZE, 32))) then
                     ssValid(ssValidCnt) <= '1';
                  end if;
                  if (ssValidCnt = 3) then
                     ddr3_ADDR      <= std_logic_vector(to_unsigned(savestate_address, 26));
                     state          <= LOAD_HEADERAMOUNTCHECK;
                  else
                     ddr3_ADDR      <= std_logic_vector(unsigned(ddr3_ADDR) + to_unsigned(SAVESTATESIZE, 26));
                     ssValidCnt     <= ssValidCnt + 1;
                     ddr3_RD        <= '1';
                  end if;
               end if;
               
            when LOAD_HEADERAMOUNTCHECK =>
               if (ddr3_DOUT_READY = '1' or resetMode = '1') then
                  if (ddr3_DOUT(63 downto 32) = std_logic_vector(to_unsigned(STATESIZE, 32)) or resetMode = '1') then
                     if (resetMode = '1') then
                        header_amount     <= (others => '0');
                     else
                        header_amount     <= unsigned(ddr3_DOUT(31 downto 0));
                     end if;
                     state            <= WAIT_RESET_DRAIN;
                     drain_reason     <= "10";
                     reset_prepare_2x <= '1';
                  else
                     state                <= IDLE;
                  end if;
               end if;
            
            when LOADMEMORY_NEXT =>
               if ((FASTSIM = '0' and savetype_counter < SAVETYPESCOUNT) or
                   (FASTSIM = '1' and savetype_counter < 14)) then
                  -- Fixed cold-reset phases. Share a single phase-address adder.
                  case savetype_counter is
                     when 12 => phase_offset := 31744;
                     when 14 => phase_offset := 131072;
                     when 15 => phase_offset := 262144;
                     when 16 => phase_offset := 524288;
                     when others =>
                        phase_offset := 0;
                        -- synthesis translate_off
                        assert false report "Invalid cold-reset phase" severity failure;
                        -- synthesis translate_on
                  end case;
                  ddr3_ADDR      <= std_logic_vector(to_unsigned(phase_offset, 26));
                  ddr3_RD        <= not resetMode;
                  state          <= LOADMEMORY_READ;
                  count          <= 2;
                  -- synthesis translate_off
                  maxcount       <= savetypes(savetype_counter).size;
                  -- synthesis translate_on
                  addr_clear     := true;
                  dwordcounter   <= 0;
               else
                  state            <= WAIT_RESET_DRAIN;
                  drain_reason     <= "11";
                  reset_prepare_2x <= '1';
               end if;
            
            when LOADMEMORY_READ =>
               -- reset mode never issues this stored read address
               if (ddr3_DOUT_READY = '1' or resetMode = '1') then
                  state             <= LOADMEMORY_WRITE;
                  
                  if (resetMode = '1') then
                     ddr3_DOUT_saved   <= (others => '0');
                     ddr3_DIN          <= (others => '0');
                  else
                     ddr3_DOUT_saved   <= ddr3_DOUT;
                     ddr3_DIN          <= ddr3_DOUT;
                  end if;
                  
                  if (savetype_counter = 14) then -- spuram
                     if (useSPUSDRAM = '1' or count <= 1024 or count > 16#1C000#) then
                        dwordcounter   <= 1;
                        state          <= LOADMEMORY_WRITE_SPURAM; 
                        SPUwordcounter <= 0;
                     else
                        dwordcounter <= 1;
                        state        <= LOADMEMORY_WRITE_VRAM;
                        ddr3_WE      <= '1';
                        ddr3_BE      <= x"FF";    
                        
                        ddr3_ADDR    <= "000000110" & std_logic_vector(RAMAddrNext(17 downto 1));
                        addr_add := to_unsigned(4, 19);
                     end if;
                  end if;
                  if (savetype_counter = 15) then -- vram
                     dwordcounter <= 1;
                     state        <= LOADMEMORY_WRITE_VRAM;
                     ddr3_WE      <= '1';
                     ddr3_BE      <= x"FF";    
                     
                     ddr3_ADDR    <= "0000000" & std_logic_vector(RAMAddrNext);
                     addr_add := to_unsigned(2, 19);
                  end if;
               end if;
               
            when LOADMEMORY_WRITE =>
               -- Retain the one existing SS pulse until the previous epoch drains.
               if (clk2xIndex = '0' and (savetype_counter /= 16 or phase16_ready = '1')) then
                  addr_add := to_unsigned(1, 19);
                  SS_DataWrite_2x  <= ddr3_DOUT_saved(dwordcounter * 32 + 31 downto dwordcounter * 32);
                  SS_Adr_2x        <= RAMAddrNext;
                  if savetype_counter = 12 then
                     SS_wren_2x(12) <= '1';
                  elsif savetype_counter = 16 then
                     SS_wren_2x(16) <= '1';
                  else
                     -- synthesis translate_off
                     assert false report "Invalid SS reset write phase" severity failure;
                     -- synthesis translate_on
                     null;
                  end if;
                  state            <= LOADMEMORY_WRITE_NEXT;
                  if (savetype_counter = 16) then -- sdram
                     state <= LOADMEMORY_WRITE_SDRAM;
                  end if;
               end if;
         
            when LOADMEMORY_WRITE_VRAM =>
               if (ddr3_BUSY = '0') then
                  state <= LOADMEMORY_WRITE_NEXT;
               end if;
               
            when LOADMEMORY_WRITE_SDRAM =>
               if (sdram_done = '1') then
                  state <= LOADMEMORY_WRITE_NEXT;
               end if;
               
            when LOADMEMORY_WRITE_SPURAM =>
               -- Launch only on the same 2x phase that clears requests, so
               -- the 1x SPU consumer always sees a full-cycle request.
               if (clk2xIndex = '0') then
                  state               <= LOADMEMORY_WAIT_SPURAM;
                  SS_SPURAM_dataWrite <= ddr3_DOUT_saved(SPUwordcounter * 16 + 15 downto SPUwordcounter * 16);
                  SS_SPURAM_Adr       <= std_logic_vector(RAMAddrNext(17 downto 0) & '0');
                  SS_SPURAM_request   <= '1';
                  SS_SPURAM_rnw       <= '0';
                  addr_add := to_unsigned(1, 19);
               end if;

            when LOADMEMORY_WAIT_SPURAM => 
               if (SPURAM_done2X = '1') then
                  if (SPUwordcounter = 3) then
                     state <= LOADMEMORY_WRITE_NEXT;
                     if (FASTSIM = '1' and count = 1024) then
                        count          <= count + 16#1C000# - 1024;
                        addr_add := to_unsigned((16#38000# - 2048), 19);
                        -- count jump accounts for the same dormant address advance.
                     end if;
                  else
                     state <= LOADMEMORY_WRITE_SPURAM;
                     SPUwordcounter <=  SPUwordcounter + 1;
                  end if;
               end if;
               
            when LOADMEMORY_WRITE_NEXT =>
               state <= LOADMEMORY_WRITE;
               if (dwordcounter < 1) then
                  dwordcounter <= dwordcounter + 1;
               else
                  -- count records exactly the old shadow address's offset + 2.
                  -- All phases begin aligned and advance <= phase length.
                  -- Terminal power-of-two overlap carries into the next bit.
                  count_bits := to_unsigned(count, 20);
                  case savetype_counter is
                     when 12 =>
                        ddr3_ADDR <= std_logic_vector(to_unsigned(31744,26) or resize(count_bits,26));
                     when 14 =>
                        if count_bits(17)='1' then ddr3_ADDR <= std_logic_vector(to_unsigned(262144,26));
                        else ddr3_ADDR <= std_logic_vector(to_unsigned(131072,26) or resize(count_bits,26)); end if;
                     when 15 =>
                        if count_bits(18)='1' then ddr3_ADDR <= std_logic_vector(to_unsigned(524288,26));
                        else ddr3_ADDR <= std_logic_vector(to_unsigned(262144,26) or resize(count_bits,26)); end if;
                     when 16 =>
                        if count_bits(19)='1' then ddr3_ADDR <= std_logic_vector(to_unsigned(1048576,26));
                        else ddr3_ADDR <= std_logic_vector(to_unsigned(524288,26) or resize(count_bits,26)); end if;
                     when others =>
                        -- synthesis translate_off
                        assert false report "Invalid dormant reset address phase" severity failure;
                        -- synthesis translate_on
                        ddr3_ADDR <= (others=>'0');
                  end case;
                  -- The count starts at two and advances by two until each
                  -- power-of-two phase ends. No reachable phase overshoots.
                  count_bits := to_unsigned(count, 20);
                  phase_end := (savetype_counter = 12 and count_bits(8) = '1') or
                               (savetype_counter = 14 and count_bits(17) = '1') or
                               (savetype_counter = 15 and count_bits(18) = '1') or
                               (savetype_counter = 16 and count_bits(19) = '1');
                  -- synthesis translate_off
                  assert (not phase_end) = (count < maxcount)
                     report "Reset phase terminal mismatch" severity failure;
                  -- synthesis translate_on
                  if not phase_end then
                     state          <= LOADMEMORY_READ;
                     count          <= count + 2;
                     dwordcounter   <= 0;
                     ddr3_RD        <= not resetMode;
                  else 
                     if (savetype_counter = 12 and resetMode = '1') then
                        savetype_counter <= 14;
                     else
                        savetype_counter <= savetype_counter + 1;
                     end if;
                     state            <= LOADMEMORY_NEXT;
                  end if;
               end if;
            
         
         end case;

         -- Mutually exclusive address operations share one 19-bit adder.
         if addr_clear then
            RAMAddrNext <= (others => '0');
         elsif addr_add /= 0 then
            RAMAddrNext <= RAMAddrNext + addr_add;
         end if;

         reset_in_1 <= reset_in;
         if (reset_in = '1' and reset_in_1 = '0') then
            state    <= IDLE;
            reset_prepare_2x <= '0';
         end if;
         
      end if;
   end process;
   

end architecture;






