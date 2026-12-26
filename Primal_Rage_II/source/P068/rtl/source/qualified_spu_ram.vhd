library IEEE;
use IEEE.std_logic_1164.all;  
use IEEE.numeric_std.all; 

library mem;

LIBRARY altera_mf;
USE altera_mf.altera_mf_components.all; 

entity spu_ram is
   port 
   (
      clk1x                : in  std_logic;
      clk2x                : in  std_logic;
      clk2xIndex           : in  std_logic;
      ce                   : in  std_logic;
      reset                : in  std_logic;
      
      SPUon                : in  std_logic;
      useSDRAM             : in  std_logic;
      
      -- internal IF
      ram_dataWrite        : in  std_logic_vector(15 downto 0);
      ram_Adr              : in  std_logic_vector(18 downto 0);
      ram_request          : in  std_logic;
      ram_rnw              : in  std_logic;
      ram_dataRead         : out std_logic_vector(15 downto 0);
      ram_done             : out std_logic;
      
      ram_isTransfer       : in  std_logic;
      
      ram_isVoice          : in  std_logic;
      ram_VoiceIndex       : in  integer range 0 to 23;
      
      ram_isReverb         : in  std_logic;
      ram_ReverbIndex      : in  integer range 0 to 9;
      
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
      mem_DOUT_READY       : in  std_logic
   );
end entity;

architecture arch of spu_ram is
   
   signal ram_isCapture        : std_logic;
   signal captureram_we        : std_logic;
   signal captureram_readdata  : std_logic_vector(15 downto 0);
   
   signal ram_ReverbSpace      : std_logic;
   signal reverbram_we         : std_logic;
   signal reverbram_readdata   : std_logic_vector(15 downto 0);
      
   signal ram_processed        : std_logic := '0';
      
   signal ram_Adr64            : unsigned(15 downto 0);  
   signal ram_Adr64_m1         : unsigned(15 downto 0);
   signal ram_Adr64_prev_hi    : unsigned(12 downto 0);
   -- Original unsigned start+7 wraps at 65536. Such a start never hits.
   function window_hit(a:unsigned(15 downto 0); prev_hi:unsigned(12 downto 0); b:unsigned(15 downto 0)) return boolean is
      variable expected:unsigned(12 downto 0);
      variable valid:boolean;
   begin
      if a(2 downto 0)<b(2 downto 0) then
         expected:=prev_hi; valid:=a(15 downto 3)/=0;
      else
         expected:=a(15 downto 3); valid:=a(15 downto 3)/=8191 or b(2 downto 0)=0;
      end if;
      return expected=b(15 downto 3) and valid;
   end function;
 
   -- cache
   signal cache_addr_a         : unsigned(7 downto 0) := (others => '0');
   signal cache_wren_a         : std_logic;
   
   signal cache_addr_b         : unsigned(9 downto 0) := (others => '0');
   signal cache_data_b         : std_logic_vector(15 downto 0);
   
   signal cache_transfer_valid : std_logic := '0';
   signal cache_transfer_start : unsigned(15 downto 0) := (others => '0');
      
   signal cache_voice_valid    : std_logic_vector(23 downto 0) := (others => '0');
   signal cache_voice_hit      : std_logic_vector(23 downto 0);
   -- Priority position and low tag, balanced by six four-voice groups.
   -- The legacy last-match-wins order is unchanged.
   signal cache_win_index      : unsigned(4 downto 0);
   signal cache_win_low        : unsigned(2 downto 0);

   type t_cache_voice_starts is array(0 to 23) of unsigned(15 downto 0);
   signal cache_voice_starts   : t_cache_voice_starts := (others => (others => '0'));
   signal cache_voice_start    : unsigned(15 downto 0);
   signal cache_voice_start_fall:unsigned(15 downto 0);
   attribute ramstyle:string;
   attribute ramstyle of cache_voice_starts:signal is "M10K, no_rw_check";
   type t_cam_lows is array(0 to 23) of unsigned(2 downto 0);
   function pick_cache_hit(hit:std_logic_vector(23 downto 0); lows:t_cam_lows)
      return unsigned is
      type t_group_data is array(0 to 5) of unsigned(7 downto 0);
      variable group_data:t_group_data:=(others=>(others=>'0'));
      variable group_any, group_pick:std_logic_vector(5 downto 0):=(others=>'0');
      variable lane,select_lane:std_logic_vector(3 downto 0);
      variable lane_idx:unsigned(1 downto 0);
      variable local_low:unsigned(2 downto 0);
      variable answer:unsigned(7 downto 0):=(others=>'0');
   begin
      -- Local four-lane one-hot priority. All groups calculate in parallel.
      for g in 0 to 5 loop
         lane:=hit(g*4+3 downto g*4);
         group_any(g):=lane(3) or lane(2) or lane(1) or lane(0);
         select_lane(3):=lane(3);
         select_lane(2):=lane(2) and not lane(3);
         select_lane(1):=lane(1) and not (lane(2) or lane(3));
         select_lane(0):=lane(0) and not (lane(1) or lane(2) or lane(3));
         lane_idx(1):=select_lane(3) or select_lane(2);
         lane_idx(0):=select_lane(3) or select_lane(1);
         local_low:=(lows(g*4+0) and (2 downto 0=>select_lane(0))) or
                    (lows(g*4+1) and (2 downto 0=>select_lane(1))) or
                    (lows(g*4+2) and (2 downto 0=>select_lane(2))) or
                    (lows(g*4+3) and (2 downto 0=>select_lane(3)));
         group_data(g):=to_unsigned(g,3) & lane_idx & local_low;
      end loop;
      -- Six group enables; no serial 24-lane priority payload mux.
      group_pick(5):=group_any(5);
      group_pick(4):=group_any(4) and not group_any(5);
      group_pick(3):=group_any(3) and not (group_any(5) or group_any(4));
      group_pick(2):=group_any(2) and not (group_any(5) or group_any(4) or group_any(3));
      group_pick(1):=group_any(1) and not (group_any(5) or group_any(4) or group_any(3) or group_any(2));
      group_pick(0):=group_any(0) and not (group_any(5) or group_any(4) or group_any(3) or group_any(2) or group_any(1));
      answer:=(group_data(0) and (7 downto 0=>group_pick(0))) or
              (group_data(1) and (7 downto 0=>group_pick(1))) or
              (group_data(2) and (7 downto 0=>group_pick(2))) or
              (group_data(3) and (7 downto 0=>group_pick(3))) or
              (group_data(4) and (7 downto 0=>group_pick(4))) or
              (group_data(5) and (7 downto 0=>group_pick(5)));
      return answer;
   end function;
   signal cache_win_code:unsigned(7 downto 0);

   signal cache_voice_lows:t_cam_lows:=(others=>(others=>'0'));
   type t_cam_mask is array(0 to 1) of std_logic_vector(23 downto 0);
   signal cam_cur,cam_prev:t_cam_mask;
   signal cam_write:std_logic;
   signal cam_write_addr:unsigned(15 downto 0);
   signal cam_write_hold:std_logic:='0';
   signal cam_write_addr_hold:unsigned(15 downto 0);
   signal cam_write_index_hold:integer range 0 to 23;
   -- Retiming only the CAM write control: the lookup phase writes no lanes;
   -- capture on 2x falling edge before the next 2x-rising write phase.
   signal cam_write_index_2x:integer range 0 to 23:=0;
   signal cam_write_valid_2x:std_logic:='0';
   signal cam_cur_hold,cam_prev_hold:std_logic_vector(23 downto 0);
   signal cam_cur_raw_hold,cam_prev_raw_hold:t_cam_mask;
   -- synthesis translate_off
   signal cam_cur_legacy_hold,cam_prev_legacy_hold:std_logic_vector(23 downto 0);
   -- synthesis translate_on
   signal cam_lookup_phase:std_logic:='0';
   signal cache_invalidate     : std_logic;
      
   -- statemachine
   type tState is
   (
      IDLE,
      CHECK_CACHE,
      WAITWRITE,
      WAITTRANSFER
   );
   signal state : tState := IDLE;
   
   signal fetch_request             : std_logic := '0';
   signal fetch_addr                : std_logic_vector(15 downto 0) := (others => '0');
   signal fetch_count               : std_logic_vector(7 downto 0) := (others => '0');
   signal fetch_target              : unsigned(7 downto 0) := (others => '0');
      
   -- write fifo
   signal fifoOut_reset             : std_logic; 
   signal fifoOut_Din               : std_logic_vector(83 downto 0);
   signal fifoOut_Wr                : std_logic; 
   signal fifoOut_Wr_1              : std_logic; 
   signal fifoOut_Full              : std_logic;
   signal fifoOut_NearFull          : std_logic;
   signal fifoOut_Dout              : std_logic_vector(83 downto 0);
   signal fifoOut_Rd                : std_logic;
   signal fifoOut_Empty             : std_logic;
   signal fifoOut_Valid             : std_logic;
      
   signal sample64data              : std_logic_vector(63 downto 0) := (others => '0');
   signal sample64wordEna           : std_logic_vector(3 downto 0) := (others => '0');
   signal sample64addr              : std_logic_vector(15 downto 0) := (others => '0');
   signal sample64filled            : std_logic := '0';
   signal sample64timeout           : integer range 0 to 40;
      
   -- DDR3 access
   type tMemState is
   (
      MEMIDLE,
      MEMWRITE_WAITACK,
      MEMREAD_WAITACK,
      MEMREAD_READDATA
   );
   signal memstate      : tMemState := MEMIDLE;
   
   signal fetch_request_1  : std_logic := '0'; 
   signal triggerRead      : std_logic := '0'; 
   signal fetch_done       : std_logic := '0';
   signal readCount        : unsigned(7 downto 0) := (others => '0');
      
begin 

-- capture ram
   ram_isCapture <= '1' when (ram_Adr(18 downto 12) = "0000000") else '0';

   captureram_we <= '1' when (ram_request = '1' and ram_rnw = '0' and ram_isCapture = '1') else '0';

   iram_capture: entity mem.dpram
   generic map (addr_width => 11, data_width => 16)
   port map
   (
      clock_a     => clk1x,
      address_a   => ram_Adr(11 downto 1),
      data_a      => ram_dataWrite,
      wren_a      => captureram_we,
      q_a         => captureram_readdata,
      
      clock_b     => clk1x,
      address_b   => (10 downto 0 => '0'),
      data_b      => x"0000",
      wren_b      => '0',
      q_b         => open
   );   
   
-- reverb ram  64kbyte -> should cover most use cases, fallback is direct memory access
   ram_ReverbSpace <= '1' when (ram_Adr(18 downto 16) = "111") else '0';

   reverbram_we <= '1' when (ram_request = '1' and ram_rnw = '0' and ram_ReverbSpace = '1') else '0';

   iram_reverb: entity mem.dpram
   generic map (addr_width => 15, data_width => 16)
   port map
   (
      clock_a     => clk1x,
      address_a   => ram_Adr(15 downto 1),
      data_a      => ram_dataWrite,
      wren_a      => reverbram_we,
      q_a         => reverbram_readdata,
      
      clock_b     => clk1x,
      address_b   => (14 downto 0 => '0'),
      data_b      => x"0000",
      wren_b      => '0',
      q_b         => open
   );
   
   -- cache layout
   -- 8 QWords = 32 Words per Line
   -- 24 lines for voices -> 0..23
   -- 1 Line for Transfer -> 24
   -- 1 Line for Reverb -> 25
   -- 25 lines -> rounded up to 32
   -- 32 * 8 QWords = 256 QWords, 1024 Words
   
   icache: entity work.dpram_dif
   generic map 
   ( 
      addr_width_a  => 8,
      data_width_a  => 64,
      addr_width_b  => 10,
      data_width_b  => 16
   )
   port map
   (
      clock_a     => clk2x,
      address_a   => std_logic_vector(cache_addr_a),
      data_a      => mem_DOUT,
      wren_a      => cache_wren_a,
      
      clock_b     => clk2x,
      address_b   => std_logic_vector(cache_addr_b),
      data_b      => x"0000",
      wren_b      => '0',
      q_b         => cache_data_b
   );

   cache_wren_a <= '1' when (mem_DOUT_READY = '1' and memstate = MEMREAD_READDATA) else '0';

   -- output multiplexing
   sdram_dataWrite <= x"0000" & ram_dataWrite;
   sdram_Adr       <= ram_Adr;
   sdram_be        <= "0011";
   sdram_rnw       <= ram_rnw;
   sdram_ena       <= '0'         when (ram_isCapture = '1' or ram_ReverbSpace = '1') else
                      ram_request when (useSDRAM = '1') else 
                      '0'; 

   ram_dataRead    <= captureram_readdata         when (ram_isCapture = '1') else
                      reverbram_readdata          when (ram_ReverbSpace = '1') else
                      (others => '0')             when (SPUon = '0')    else
                      sdram_dataRead(15 downto 0) when (useSDRAM = '1') else 
                      cache_data_b; 
   
   ram_done        <= '1'            when (ram_processed = '1') else
                      '1'            when (SPUon = '0')         else
                      sdram_done     when (useSDRAM = '1')      else 
                      '0'; 
   
   
   ram_Adr64_prev_hi <= unsigned(ram_Adr(18 downto 6))-1;
   ram_Adr64    <= unsigned(ram_Adr(18 downto 3));
   ram_Adr64_m1 <= unsigned(ram_Adr(18 downto 3)) - 1;
   
   -- Read old tag at the opposite 1x edge. Voice index/address are generated
   -- by the guest SPU on rising clk1x and held through both 2x phases.
   process(clk1x)
   begin
      if falling_edge(clk1x) then
         cache_voice_start_fall<=cache_voice_starts(ram_VoiceIndex);
         cam_write_hold<=cam_write;
         cam_write_addr_hold<=cam_write_addr;
         cam_write_index_hold<=ram_VoiceIndex;
      end if;
   end process;
   cam_write <= '1' when reset='0' and useSDRAM='0' and state=CHECK_CACHE and unsigned(cache_voice_hit)=0 else '0';
   cam_write_addr<=ram_Adr64_m1;
   cache_win_code<=pick_cache_hit(cache_voice_hit,cache_voice_lows);
   cache_win_index<=cache_win_code(7 downto 3);
   cache_win_low<=cache_win_code(2 downto 0);

   -- Upper 13 tag bits, transposed into independent 7- and 6-bit bitmap
   -- tables. Each 16-bit RAM word has two byte-enable voice lanes. On one
   -- 2x half-phase clear old/set new membership through dual ports; on the
   -- other read both high address candidates in parallel. No extra guest cycle.
   gcam_chunk:for c in 0 to 1 generate
      constant AW:integer:=7-c;
      constant LO:integer:=3+7*c;
      signal old_chunk,new_chunk,cur_chunk,prev_chunk,addr_a,addr_b:unsigned(AW-1 downto 0);
   begin
      old_chunk<=cache_voice_start_fall(LO+AW-1 downto LO);
      new_chunk<=cam_write_addr_hold(LO+AW-1 downto LO);
      cur_chunk<=ram_Adr64(LO+AW-1 downto LO);
      prev_chunk<=ram_Adr64_prev_hi(LO-3+AW-1 downto LO-3);
      addr_a<=cur_chunk when cam_lookup_phase='1' else old_chunk;
      addr_b<=prev_chunk when cam_lookup_phase='1' else new_chunk;
      gcam_pair:for p in 0 to 11 generate
         signal wr_a,wr_b:std_logic;
         signal byte_en:std_logic_vector(1 downto 0);
         signal q_a,q_b:std_logic_vector(15 downto 0);
      begin
         byte_en<="01" when (cam_write_index_2x mod 2)=0 else "10";
         wr_b<='1' when cam_lookup_phase='0' and cam_write_valid_2x='1' and cam_write_index_2x/2=p else '0';
         wr_a<=wr_b when old_chunk/=new_chunk else '0';
         ip:altsyncram
          generic map(operation_mode=>"BIDIR_DUAL_PORT",intended_device_family=>"Cyclone V",
             width_a=>16,widthad_a=>AW,numwords_a=>2**AW,
             width_b=>16,widthad_b=>AW,numwords_b=>2**AW,
             width_byteena_a=>2,width_byteena_b=>2,byte_size=>8,
             address_reg_b=>"CLOCK1",rdcontrol_reg_b=>"CLOCK1",
             indata_reg_b=>"CLOCK1",wrcontrol_wraddress_reg_b=>"CLOCK1",
             outdata_reg_a=>"UNREGISTERED",outdata_reg_b=>"UNREGISTERED",
             ram_block_type=>"M10K",power_up_uninitialized=>"FALSE",
             read_during_write_mode_mixed_ports=>"DONT_CARE",lpm_type=>"altsyncram")
          port map(clock0=>clk2x,clock1=>clk2x,
             address_a=>std_logic_vector(addr_a),address_b=>std_logic_vector(addr_b),
             wren_a=>wr_a,wren_b=>wr_b,
             byteena_a=>byte_en,byteena_b=>byte_en,
             data_a=>x"0000",data_b=>x"FFFF",q_a=>q_a,q_b=>q_b);
         cam_cur(c)(p*2)<=q_a(0); cam_cur(c)(p*2+1)<=q_a(8);
         cam_prev(c)(p*2)<=q_b(0); cam_prev(c)(p*2+1)<=q_b(8);
      end generate;
   end generate;

   -- Capture the lookup's combined chunk masks on the intervening 2x
   -- falling edge, so the following write phase cannot disturb the hit.
   process(clk2x)
   begin
      if falling_edge(clk2x) then
         -- This sampling edge is a quarter guest-clock away from either
         -- clk1x transition; the subsequent 2x rising edge is always the
         -- lookup in the middle of the guest cycle, independent of skew.
         cam_lookup_phase<=clk1x;
         cam_write_index_2x<=cam_write_index_hold;
         cam_write_valid_2x<=cam_write_hold;
         if cam_lookup_phase='1' then
            cam_cur_raw_hold<=cam_cur;
            cam_prev_raw_hold<=cam_prev;
            -- synthesis translate_off
            cam_cur_legacy_hold<=cam_cur(0) and cam_cur(1);
            cam_prev_legacy_hold<=cam_prev(0) and cam_prev(1);
            -- synthesis translate_on
         end if;
      end if;
   end process;
   -- Keep the M10K output-to-2x-falling capture path logic-free.
   -- The identical two-chunk intersection moves into the consuming hit mask.
   cam_cur_hold<=cam_cur_raw_hold(0) and cam_cur_raw_hold(1);
   cam_prev_hold<=cam_prev_raw_hold(0) and cam_prev_raw_hold(1);
   process(clk1x)
      -- synthesis translate_off
      variable winner:integer range 0 to 23;
      variable winner_low:unsigned(2 downto 0);
      -- synthesis translate_on
   begin
      if (rising_edge(clk1x)) then
            
         fifoOut_reset     <= '0';
         fetch_request     <= '0';
         
         ram_processed     <= '0';
         cache_invalidate  <= '0';
         
         cache_voice_start <= cache_voice_start_fall;
            
         if (reset = '1') then
            
            state                <= IDLE;
            fifoOut_reset        <= '1';
            cache_transfer_valid <= '0';
            cache_voice_valid    <= (others => '0');
            
         else
         
            if (ram_request = '1' and (ram_isCapture = '1' or ram_ReverbSpace = '1')) then
               ram_processed <= '1';
            end if;
            
            if (useSDRAM = '0') then
               case (state) is
                  
                  when IDLE =>
                     if (ram_request = '1' and ram_isCapture = '0' and ram_ReverbSpace = '0') then
                  
                        if (ram_rnw = '0') then
                           cache_transfer_valid <= '0';
                           cache_invalidate     <= '1';
                           if (fifoOut_NearFull = '1') then
                              state <= WAITWRITE;
                           else
                              ram_processed <= '1';
                           end if;
                        end if;
               
                        if (ram_rnw = '1') then
                        
                           if (ram_isTransfer = '1') then
                              if (cache_transfer_valid = '1' and window_hit(ram_Adr64,ram_Adr64_prev_hi,cache_transfer_start)) then
                                 ram_processed        <= '1';
                                 cache_addr_b         <= to_unsigned(24, 5) & resize(ram_Adr64 - cache_transfer_start, 3) & unsigned(ram_Adr(2 downto 1));
                              else
                                 state                <= WAITTRANSFER;
                                 fetch_request        <= '1';
                                 fetch_addr           <= ram_Adr(18 downto 3);
                                 fetch_count          <= x"08";
                                 fetch_target         <= to_unsigned(24, 5) & "000";
                                 cache_addr_b         <= to_unsigned(24, 5) & "000" & unsigned(ram_Adr(2 downto 1));
                                 cache_transfer_start <= ram_Adr64;
                                 cache_transfer_valid <= '1';
                              end if;
                              
                           elsif (ram_isVoice = '1') then
                              if (cache_voice_valid(ram_VoiceIndex) = '1' and window_hit(ram_Adr64,ram_Adr64_prev_hi,cache_voice_start)) then
                                 ram_processed        <= '1';
                                 cache_addr_b         <= to_unsigned(ram_VoiceIndex, 5) & resize(ram_Adr64 - cache_voice_start, 3) & unsigned(ram_Adr(2 downto 1));
                              else
                                 state                <= CHECK_CACHE;
                              end if;
                              
                           elsif (ram_isReverb = '1') then
                              state                <= WAITTRANSFER;
                              fetch_request        <= '1';
                              fetch_addr           <= ram_Adr(18 downto 3);
                              fetch_count          <= x"01";
                              fetch_target         <= to_unsigned(25, 5) & "000";
                              cache_addr_b         <= to_unsigned(25, 5) & "000" & unsigned(ram_Adr(2 downto 1));
                              
                            else
                               -- A request without a selected SPU RAM class is an
                               -- open-bus read.  Complete it with a deterministic
                               -- zero/cache address rather than aborting simulation.
                               cache_addr_b <= (others => '0');
                               state        <= IDLE;
                               ram_processed <= '1';
                           end if;
                        end if;
                        
                     end if;
                     
                  when CHECK_CACHE =>
                     if (unsigned(cache_voice_hit) > 0) then
                        state         <= IDLE;
                        ram_processed <= '1';
                        -- synthesis translate_off
                        winner:=0;
                        winner_low:=cache_voice_lows(0);
                        for i in 0 to 23 loop
                           if cache_voice_hit(i)='1' then winner:=i;winner_low:=cache_voice_lows(i);end if;
                        end loop;
                        assert cache_win_index=to_unsigned(winner,5) and cache_win_low=winner_low
                           report "Balanced cache winner differs from serial oracle" severity failure;
                        -- synthesis translate_on
                        cache_addr_b <= cache_win_index & (ram_Adr64(2 downto 0)-cache_win_low) & unsigned(ram_Adr(2 downto 1));
                     else
                        state                <= WAITTRANSFER;
                        fetch_request        <= '1';
                        fetch_addr           <= std_logic_vector(ram_Adr64_m1);
                        fetch_count          <= x"08";
                        fetch_target         <= to_unsigned(ram_VoiceIndex, 5) & "000";
                        cache_addr_b         <= to_unsigned(ram_VoiceIndex, 5) & "001" & unsigned(ram_Adr(2 downto 1));
                        cache_voice_starts(ram_VoiceIndex) <= ram_Adr64_m1;
                        cache_voice_lows(ram_VoiceIndex) <= ram_Adr64_m1(2 downto 0);
                        cache_voice_valid(ram_VoiceIndex)  <= '1';
                     end if;
                     
                     
                  when WAITWRITE =>
                     if (fifoOut_NearFull = '0') then
                        state <= IDLE;
                        ram_processed <= '1';
                     end if;
               
                  when WAITTRANSFER =>
                     if (fetch_done = '1') then
                        state         <= IDLE;
                        ram_processed <= '1';
                     end if;
               
               end case;
            end if;
            
         end if;
         
         -- synthesis translate_off
         if reset='0' then
            assert cam_cur_hold=cam_cur_legacy_hold and cam_prev_hold=cam_prev_legacy_hold
               report "Raw CAM capture mismatch" severity failure;
         end if;
         -- synthesis translate_on
         cache_voice_hit <= (others => '0');
         for i in 0 to 23 loop
            if cache_voice_lows(i)>ram_Adr64(2 downto 0) then
               if ram_Adr64(15 downto 3)/=0 and cam_prev_hold(i)='1' then
                  cache_voice_hit(i)<=cache_voice_valid(i);
               end if;
            elsif (ram_Adr64(15 downto 3)/=8191 or cache_voice_lows(i)=0) and cam_cur_hold(i)='1' then
               cache_voice_hit(i)<=cache_voice_valid(i);
            end if;
         end loop;
         
         if (cache_invalidate = '1') then
            cache_voice_valid <= cache_voice_valid and (not cache_voice_hit);
         end if;
         
      end if;
   end process;
   
   
   process (clk2x)
      variable word_mask:std_logic_vector(3 downto 0);
      variable new_addr:boolean;
   begin
      if rising_edge(clk2x) then
         fifoOut_Wr  <= '0';
         fifoOut_Din <= sample64wordEna & sample64Addr & sample64data;
         if (reset = '1') then
            sample64filled <= '0';
            sample64timeout <= 0;
         elsif (clk2xIndex = '1') then
            if (useSDRAM = '0' and ram_request = '1' and ram_rnw = '0' and ram_isCapture = '0' and ram_ReverbSpace = '0') then
               sample64timeout <= 40;
               new_addr:=sample64filled='0' or unsigned(ram_Adr(18 downto 3))/=unsigned(sample64Addr);
               if new_addr then
                  fifoOut_Wr<=sample64filled;
                  sample64Addr<=std_logic_vector(ram_Adr(18 downto 3));
                  sample64filled<='1';
               end if;
               word_mask:="0000";
               case ram_Adr(2 downto 1) is
                  when "00" => sample64data(15 downto 0)<=ram_dataWrite; word_mask:="0001";
                  when "01" => sample64data(31 downto 16)<=ram_dataWrite; word_mask:="0010";
                  when "10" => sample64data(47 downto 32)<=ram_dataWrite; word_mask:="0100";
                  when "11" => sample64data(63 downto 48)<=ram_dataWrite; word_mask:="1000";
                  when others=>null;
               end case;
               if word_mask/="0000" then
                  if new_addr then sample64wordEna<=word_mask;
                  else sample64wordEna<=sample64wordEna or word_mask; end if;
               end if;
               
            elsif (sample64filled = '1' and fetch_request = '1') then
            
               sample64filled  <= '0';
               fifoOut_Wr      <= '1';
               sample64timeout <= 0;
            
            elsif (sample64filled='1' and sample64timeout>0) then
            
               sample64timeout <= sample64timeout - 1;
               if (sample64timeout = 1) then
                  sample64filled  <= '0';
                  fifoOut_Wr      <= '1';
               end if;
               
            end if;
            
         end if;

      end if;
   end process;
   
   -- sample writing fifo
   iSyncFifo_OUT: entity mem.SyncFifoFallThrough
   generic map
   (
      SIZE             => 32,
      DATAWIDTH        => 84,  -- 64bit data, 16 bit address + 4bit word enable
      NEARFULLDISTANCE => 20
   )
   port map
   ( 
      clk      => clk2x,
      reset    => fifoOut_reset,  
      Din      => fifoOut_Din,     
      Wr       => fifoOut_Wr,      
      Full     => open,    
      NearFull => fifoOut_NearFull,
      Dout     => fifoOut_Dout,    
      Rd       => fifoOut_Rd,      
      Empty    => fifoOut_Empty   
   );
   
   fifoOut_Rd <= '1' when (memstate = MEMIDLE and fifoOut_Empty = '0') else '0';
   
   process (clk2x)
   begin
      if rising_edge(clk2x) then
      
         fifoOut_Wr_1 <= fifoOut_Wr;
         
         fetch_request_1 <= fetch_request;
         if (fetch_request = '1' and fetch_request_1 = '0') then
            triggerRead <= '1';
         end if;  
         
         if (state = IDLE) then
            fetch_done <= '0';
         end if;
      
         if (reset = '1') then

            memstate    <= MEMIDLE;
            mem_request <= '0';
            triggerRead <= '0';

         else
            
            case (memstate) is
            
               when MEMIDLE =>
                  if (fifoOut_Empty = '0') then
                     memstate     <= MEMWRITE_WAITACK;
                     mem_request  <= '1';
                     mem_BURSTCNT <= x"01";
                     mem_ADDR     <= "0" & fifoOut_Dout(79 downto 64) & "000";
                     mem_DIN      <= fifoOut_Dout(63 downto 0);
                     mem_BE       <= fifoOut_Dout(83) & fifoOut_Dout(83) & fifoOut_Dout(82) & fifoOut_Dout(82) & fifoOut_Dout(81) & fifoOut_Dout(81) & fifoOut_Dout(80) & fifoOut_Dout(80);
                     mem_WE       <= '1';
                     mem_RD       <= '0'; 
                  elsif (fifoOut_Wr = '1' or fifoOut_Wr_1 = '1') then -- don't read yet, new data to be written first
                     null;
                  elsif (triggerRead = '1') then
                     memstate     <= MEMREAD_WAITACK;
                     readCount    <= unsigned(fetch_count);
                     cache_addr_a <= fetch_target;
                     triggerRead  <= '0';
                     mem_request  <= '1';
                     mem_BURSTCNT <= fetch_count;
                     mem_ADDR     <= "0" & fetch_addr & "000";
                     mem_BE       <= x"FF";
                     mem_WE       <= '0';
                     mem_RD       <= '1';
                  end if;
            
               -- write from SPU to DDR3
               when MEMWRITE_WAITACK =>
                  if (mem_ack = '1') then
                     mem_request <= '0';
                     memstate    <= MEMIDLE;
                     mem_WE      <= '0';
                     mem_RD      <= '0';
                  end if;
                  
               -- read from DDR3 to CACHES
               when MEMREAD_WAITACK =>
                  if (mem_ack = '1') then
                     memstate <= MEMREAD_READDATA;
                  end if;
                  
               when MEMREAD_READDATA =>
                  if (mem_DOUT_READY = '1') then
                  
                     cache_addr_a <= cache_addr_a + 1;
                     readCount    <= readCount - 1;
                  
                     if (readCount = 1) then
                        memstate    <= MEMIDLE;
                        fetch_done  <= '1';
                        mem_request <= '0';
                        mem_WE      <= '0';
                        mem_RD      <= '0';
                     end if;
                     
                  end if;
            
            end case;
         
         
         end if;
      
      end if;
   end process;

end architecture;





