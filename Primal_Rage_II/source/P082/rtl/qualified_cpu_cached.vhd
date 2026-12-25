library IEEE;
use IEEE.std_logic_1164.all;  
use IEEE.numeric_std.all;    

library mem;

use work.pexport.all;

entity cpu is
   port 
   (
      boot_debug : out std_logic_vector(255 downto 0) := (others => '0');
      clk1x                 : in  std_logic;
      clk2x                 : in  std_logic;
      clk3x                 : in  std_logic;
      ce                    : in  std_logic;
      reset                 : in  std_logic;
      
      TURBO                 : in  std_logic;
      TURBO_CACHE           : in  std_logic;
      TURBO_CACHE50         : in  std_logic;
      FAST_MATH             : in  std_logic := '0';  -- 1 = bypass DIV/MULT cycle pacing
      cpu_hilo_stall        : out std_logic := '0';   -- 1 when CPU stalled waiting for HI/LO read
      cpu_pipeline_stall    : out std_logic := '0';   -- 1 when CPU pipeline held by stall1/stall2/stall4 (load-use, decode, writeback)
      cpu_mem_inflight      : out std_logic := '0';   -- mirror of internal memoryMuxBusy â€” actual SDRAM-transaction wait window
      
      irqRequest            : in  std_logic;
      dmaStallCPU           : in  std_logic;
      cpuPaused             : in  std_logic;
      
      error                 : out std_logic := '0';
      error2                : out std_logic := '0';
      
      mem_request           : out std_logic;
      mem_rnw               : out std_logic; 
      mem_isData            : out std_logic; 
      mem_isCache           : out std_logic; 
      mem_oldtagvalids      : out std_logic_vector(3 downto 0);
      mem_addressInstr      : out unsigned(31 downto 0); 
      mem_addressData       : out unsigned(31 downto 0); 
      mem_reqsize           : out unsigned(1 downto 0); 
      mem_writeMask         : out std_logic_vector(3 downto 0); 
      mem_dataWrite         : out std_logic_vector(31 downto 0); 
      mem_dataRead          : in  std_logic_vector(31 downto 0); 
      mem_done              : in  std_logic;
      mem_fifofull          : in  std_logic;
      mem_tagvalids         : in  std_logic_vector(3 downto 0);
      
      cache_wr              : in  std_logic_vector(3 downto 0);
      cache_data            : in  std_logic_vector(31 downto 0);
      cache_addr            : in  std_logic_vector(10 downto 0);  -- P082: 32 KB instruction cache
      
      stallNext             : out std_logic;
      
      dma_cache_Adr         : in  std_logic_vector(22 downto 0);  -- B24: was 20:0 â†’ can't tag > 2MB â†’ silent aliasing corruption
      dma_cache_data        : in  std_logic_vector(31 downto 0);
      dma_cache_write       : in  std_logic;
      
      ram_done              : in  std_logic;
      ram_rnw               : in  std_logic;
      ram_dataRead          : in  std_logic_vector(31 downto 0); 
      
      gte_busy              : in  std_logic;
      gte_readEna           : out std_logic := '0';
      gte_readAddr          : out unsigned(5 downto 0);
      gte_readData          : in  unsigned(31 downto 0);
      gte_writeAddr         : out unsigned(5 downto 0);
      gte_writeData         : out unsigned(31 downto 0);
      gte_writeEna          : out std_logic := '0'; 
      gte_cmdData           : out unsigned(31 downto 0);
      gte_cmdEna            : out std_logic := '0'; 
      
      SS_reset              : in  std_logic;
      SS_DataWrite          : in  std_logic_vector(31 downto 0);
      SS_Adr                : in  unsigned(7 downto 0);
      SS_wren_CPU           : in  std_logic;
      SS_wren_SCP           : in  std_logic;
      SS_rden_CPU           : in  std_logic;
      SS_rden_SCP           : in  std_logic;
      SS_DataRead_CPU       : out std_logic_vector(31 downto 0);
      SS_DataRead_SCP       : out std_logic_vector(31 downto 0);
      SS_idle               : out std_logic;
   
-- synthesis translate_off
      cpu_done              : out std_logic := '0'; 
      cpu_export            : out cpu_export_type := ((others => (others => '0')), (others => '0'), (others => '0'), (others => '0'));
-- synthesis translate_on

      dbg_cpu_pc            : out std_logic_vector(31 downto 0) := (others => '0');  -- B30: live PC for hang diagnosis
      dbg_dcache_raddr      : out std_logic_vector(20 downto 0) := (others => '0');  -- B32: last cache-hit read word-addr
      dbg_shadow            : out std_logic_vector(127 downto 0) := (others => '0'); -- B-sc: D-cache shadow-compare results
      debug_firstGTE        : in  std_logic
   );
end entity;

architecture arch of cpu is

   -- Combinational execute sharing; consumer edge and pipeline are unchanged.
   function pocket_addsub(a,b : unsigned(31 downto 0); subtract : std_logic)
      return unsigned is
      variable bb : unsigned(31 downto 0);
      variable mask : unsigned(31 downto 0);
      variable pp,gg : std_logic_vector(3 downto 0);
      variable cc : std_logic_vector(4 downto 0);
      variable g0 : unsigned(8 downto 0);
      variable sum : unsigned(9 downto 0);
      variable res : unsigned(32 downto 0);
   begin
      mask := (others => subtract); bb := b xor mask;
      for k in 0 to 3 loop
         g0 := ('0' & a(8*k+7 downto 8*k)) + ('0' & bb(8*k+7 downto 8*k));
         gg(k) := g0(8);
         if (a(8*k+7 downto 8*k) xor bb(8*k+7 downto 8*k)) = x"FF"
         then pp(k) := '1'; else pp(k) := '0'; end if;
      end loop;
      cc(0) := subtract;
      cc(1) := gg(0) or (pp(0) and cc(0));
      cc(2) := gg(1) or (pp(1) and gg(0)) or (pp(1) and pp(0) and cc(0));
      cc(3) := gg(2) or (pp(2) and gg(1)) or (pp(2) and pp(1) and gg(0)) or
               (pp(2) and pp(1) and pp(0) and cc(0));
      cc(4) := gg(3) or (pp(3) and gg(2)) or (pp(3) and pp(2) and gg(1)) or
               (pp(3) and pp(2) and pp(1) and gg(0)) or (pp(3) and pp(2) and pp(1) and pp(0) and cc(0));
      for k in 0 to 3 loop
         sum := ('0' & a(8*k+7 downto 8*k) & cc(k)) +
                ('0' & bb(8*k+7 downto 8*k) & '1');
         res(8*k+7 downto 8*k) := sum(8 downto 1);
      end loop;
      res(32) := cc(4);
      -- synthesis translate_off
      if not is_x(std_logic_vector(a)) and not is_x(std_logic_vector(b)) and (subtract = '0' or subtract = '1') then
      assert res = (('0' & a)+('0' & bb)+unsigned'(x"00000000" & subtract))
         report "Pocket block carry-lookahead arithmetic mismatch a=" & to_hstring(a) & " b=" & to_hstring(b) & " sub=" & std_logic'image(subtract) & " res=" & to_hstring(res) & " expected=" & to_hstring(('0' & a)+('0' & bb)+unsigned'(x"00000000" & subtract)) severity failure;
      end if;
      -- synthesis translate_on
      return res;
   end function;

   -- Two-level shift: low four amount bits via signed 33x17 DSP product,
   -- fifth bit via 16-bit word choice. Source sign extension applies only
   -- to arithmetic right shifts. No bit-reversal crossbar.
   signal pocket_shift_amount : unsigned(4 downto 0);
   signal pocket_shift_right : std_logic;
   signal pocket_shift_store : std_logic;
   signal pocket_store_lane : unsigned(1 downto 0);
   signal pocket_store_shift_amount : unsigned(4 downto 0);
   signal pocket_shift_index : unsigned(3 downto 0);
   signal pocket_shift_operand : signed(32 downto 0);
   signal pocket_shift_factor : signed(16 downto 0);
   signal pocket_shift_product : signed(49 downto 0);
   signal pocket_shift_pre : unsigned(31 downto 0);
   signal pocket_shift_sign : std_logic;
   signal pocket_shift_result : unsigned(31 downto 0);
   attribute multstyle : string;
   attribute multstyle of pocket_shift_product : signal is "dsp";


     
   -- register file
   signal regs_address_a               : std_logic_vector(4 downto 0);
   signal regs_data_a                  : std_logic_vector(31 downto 0);
   signal regs_wren_a                  : std_logic;
   signal regs1_address_b              : std_logic_vector(4 downto 0);
   signal regs1_q_b                    : std_logic_vector(31 downto 0);
   signal regs2_address_b              : std_logic_vector(4 downto 0);
   signal regs2_q_b                    : std_logic_vector(31 downto 0);   
   signal regsSS_address_b             : std_logic_vector(4 downto 0) := (others => '0');
   signal regsSS_q_b                   : std_logic_vector(31 downto 0);
   signal regsSS_rden                  : std_logic := '0';
   
   signal ss_regs_loading              : std_logic := '0';
   signal ss_regs_load                 : std_logic := '0';
   signal ss_regs_addr                 : unsigned(4 downto 0);
   signal ss_regs_data                 : std_logic_vector(31 downto 0);
   
   -- other register
   signal PC                           : unsigned(31 downto 0) := (others => '0');
   signal hi                           : unsigned(31 downto 0) := (others => '0');
   signal lo                           : unsigned(31 downto 0) := (others => '0');
               
   signal cop0_BPC                     : unsigned(31 downto 0) := (others => '0');
    signal pocket_cop0_cfg_valid        : std_logic_vector(7 downto 0) := (others => '0');
    signal pocket_cop0_cfg_we           : std_logic;
    signal pocket_cop0_cfg_data         : std_logic_vector(31 downto 0);
    signal pocket_cop0_cfg_q            : std_logic_vector(31 downto 0);
    signal pocket_cop0_cfg_value        : unsigned(31 downto 0);
   signal cop0_JUMPDEST                : unsigned(31 downto 0) := (others => '0');
   signal cop0_DCIC                    : unsigned(31 downto 0) := (others => '0');
   signal cop0_BADVADDR                : unsigned(31 downto 0) := (others => '0');

   signal cop0_BPCM                    : unsigned(31 downto 0) := (others => '0');
   signal cop0_SR                      : unsigned(31 downto 0) := (others => '0');
   signal cop0_CAUSE                   : unsigned(31 downto 0) := (others => '0');
   signal cop0_EPC                     : unsigned(31 downto 0) := (others => '0');
   signal cop0_PRID                    : unsigned(31 downto 0) := (others => '0');
     
   signal CACHECONTROL                 : unsigned(31 downto 0) := (others => '0');
               
   -- common   
   signal ce_1                         : std_logic := '0';
   
   signal stallNew1                    : std_logic := '0';
   signal stallNew2                    : std_logic := '0';
   signal stallNew3                    : std_logic := '0';
   signal stallNew4                    : std_logic := '0';
   signal stallNew5                    : std_logic := '0';
               
   signal stall1                       : std_logic := '0';
   signal stall2                       : std_logic := '0';
   signal stall3                       : std_logic := '0';
   signal stall4                       : std_logic := '0';
   signal stall                        : unsigned(4 downto 0) := (others => '0');
                     
   signal exception                    : unsigned(4 downto 0) := (others => '0');
   signal exceptionBreakpoint          : std_logic := '0';
               
   signal exceptionNew1                : std_logic := '0';
   signal exceptionNew3                : std_logic := '0';
   signal exceptionNew5                : std_logic := '0';
   signal exceptionNew                 : unsigned(4 downto 0) := (others => '0');
   
   signal exception_SR                 : unsigned(31 downto 0) := (others => '0');
   signal exception_CAUSE              : unsigned(31 downto 0) := (others => '0');
   signal exception_EPC                : unsigned(31 downto 0) := (others => '0');
   signal exception_JMP                : unsigned(31 downto 0) := (others => '0');
   
   signal exceptionCode                : unsigned(3 downto 0);
   signal exceptionCode_3              : unsigned(3 downto 0);   
   signal exceptionInstr               : unsigned(1 downto 0);
   signal exception_PC                 : unsigned(31 downto 0);
   signal exception_branch             : std_logic;
   signal exception_brslot             : std_logic;
   signal exception_JMPnext            : unsigned(31 downto 0);
               
   signal memoryMuxStage4              : std_logic := '0';
   signal memoryMuxBusy                : std_logic := '0';
   signal mem1_request_latched         : std_logic := '0';
               
   signal opcode0                      : unsigned(31 downto 0) := (others => '0');
   signal opcode1                      : unsigned(31 downto 0) := (others => '0');
   signal opcode2                      : unsigned(31 downto 0) := (others => '0');
-- synthesis translate_off
   signal opcode3                      : unsigned(31 downto 0) := (others => '0');
   signal opcode4                      : unsigned(31 downto 0) := (others => '0');
-- synthesis translate_on  
  
   signal PCold0                       : unsigned(31 downto 0) := (others => '0');
   signal PCold1                       : unsigned(31 downto 0) := (others => '0');
   
-- synthesis translate_off
   signal PCold2                       : unsigned(31 downto 0) := (others => '0');
   signal PCold3                       : unsigned(31 downto 0) := (others => '0');
   signal PCold4                       : unsigned(31 downto 0) := (others => '0');
-- synthesis translate_on
   
   signal value1                       : unsigned(31 downto 0) := (others => '0');
   signal value2                       : unsigned(31 downto 0) := (others => '0');
               
   -- stage 1          
   -- cache
   signal tag_address_a                : std_logic_vector(7 downto 0);
   signal tag_data_a                   : std_logic_vector(23 downto 0);
   signal tag_wren_a                   : std_logic;
   signal tag_address_b                : std_logic_vector(9 downto 0);
   signal tag_q_c                      : std_logic_vector(23 downto 0);
   signal tag_way_a                    : std_logic_vector(7 downto 0);
   -- P082 data cache: 4096 one-word lines, write-through, see dcache section
   signal dc_clr                       : unsigned(12 downto 0) := (others => '0');
   signal dc_tag_q                     : std_logic_vector(9 downto 0);
   signal dc_tag_d                     : std_logic_vector(9 downto 0);
   signal dc_q                         : std_logic_vector(31 downto 0);
   signal dc_waddr                     : std_logic_vector(20 downto 0);
   signal dc_wdata                     : std_logic_vector(31 downto 0);
   signal dc_be                        : std_logic_vector(3 downto 0);
   signal dc_we                        : std_logic;
   signal dc_store                     : std_logic;
   signal dc_fill                      : std_logic;
   signal dc_match                     : std_logic;
   signal dc_special                   : std_logic;
   signal dc_cancel                    : std_logic := '0';
   signal dc_sim_load                  : std_logic;
   -- synthesis translate_off
   component dc_check
      port (clk, load, hit, store, dma, fill, pend, clr : in std_logic; raddr : in std_logic_vector(31 downto 0);
            q, wdata, dmadata, filldata : in std_logic_vector(31 downto 0); be : in std_logic_vector(3 downto 0);
            dmaaddr : in std_logic_vector(22 downto 0));
   end component;
   -- synthesis translate_on
   signal tag_q_b                      : std_logic_vector(23 downto 0);
   
   signal cache_address_b              : std_logic_vector(12 downto 0);
    signal cache_address_a              : std_logic_vector(12 downto 0);
    signal cache_word_wr                : std_logic;
   signal cache_q_b                    : std_logic_vector(31 downto 0);
   
   signal pocket_br_enable, pocket_br_reg, pocket_br_abs, pocket_br_rel : std_logic;
   signal pocket_br_reg_taken, pocket_br_abs_taken, pocket_br_rel_taken : std_logic;
   signal pocket_br_normal, pocket_br_pcselect : std_logic; signal pocket_br_break, pocket_br_exc_boot, pocket_br_exc_ram : std_logic;
   signal pocket_br_relative, pocket_br_absolute : unsigned(31 downto 0);
   signal branch_reference : std_logic;
   signal PCbranch_reference, FetchAddr_reference : unsigned(31 downto 0);
   signal FetchAddr                    : unsigned(31 downto 0) := (others => '0'); 
   signal FetchLastAddr                : unsigned(31 downto 0) := (others => '0'); 
   signal FetchLastCache               : std_logic := '0';
   signal FetchLastTagvalids           : std_logic_vector(3 downto 0);
   
   signal cacheValueLast               : unsigned(31 downto 0) := (others => '0'); 
   signal cacheHitLast                 : std_logic := '0';
   signal cacheWordSelected            : unsigned(31 downto 0);
   signal cacheWordValid               : std_logic;
   
   -- regs           
   signal blockIRQ                     : std_logic := '0';
   signal blockIRQCnt                  : integer range 0 to 10;
   signal fetchReady                   : std_logic := '0';
   signal cacheHit                     : std_logic := '0';
               
   -- wires          
   signal mem1_request                 : std_logic := '0';
   signal mem1_cacherequest            : std_logic := '0';
   signal mem1_tagvalids               : std_logic_vector(3 downto 0);
   signal mem1_address                 : unsigned(31 downto 0) := (others => '0'); 
               
   signal PCnext                       : unsigned(31 downto 0) := (others => '0');
   signal opcodeNext                   : unsigned(31 downto 0) := (others => '0');
   signal fetchReadyNext               : std_logic := '0';
   signal fetchReadyNow                : std_logic := '0';
   signal cacheHitTest                 : std_logic;
   signal cacheHitNext                 : std_logic := '0';
   signal blockIRQNext                 : std_logic := '0';
   signal blockIRQCntNext              : integer range 0 to 10;
            
   -- stage 2           
   --regs            
   signal decodeException              : std_logic := '0';
   signal decodeImmData                : unsigned(15 downto 0) := (others => '0');
   signal decodeSource1                : unsigned(4 downto 0) := (others => '0');
   signal decodeSource2                : unsigned(4 downto 0) := (others => '0');
   type pocket_urom_type is array(0 to 127) of std_logic_vector(39 downto 0);
   signal pocket_urom : pocket_urom_type := (
         0 => x"0400040603",
         1 => x"1400035601",
         2 => x"2C00040603",
         3 => x"3C00040603",
         4 => x"0400040603",
         5 => x"1400035601",
         6 => x"2C00040603",
         7 => x"3C00040603",
         8 => x"04C1020600",
         9 => x"14C2080602",
         10 => x"2C00035601",
         11 => x"3C00035601",
         12 => x"0400031601",
         13 => x"1400033601",
         14 => x"2C00035601",
         15 => x"3C00035601",
         16 => x"0403020602",
         17 => x"1400020605",
         18 => x"2C04020602",
         19 => x"3C00020609",
         20 => x"0400035601",
         21 => x"1400035601",
         22 => x"2C00035601",
         23 => x"3C00035601",
         24 => x"0400020611",
         25 => x"1400020621",
         26 => x"2C00020641",
         27 => x"3C00020681",
         28 => x"0400035601",
         29 => x"1400035601",
         30 => x"2C00035601",
         31 => x"3C00035601",
         32 => x"0405100600",
         33 => x"1400100603",
         34 => x"2C06100600",
         35 => x"3C00100603",
         36 => x"0400200603",
         37 => x"1400200603",
         38 => x"2C00200603",
         39 => x"3C00200603",
         40 => x"0400035601",
         41 => x"1400035601",
         42 => x"2C07020602",
         43 => x"3C08020602",
         44 => x"0400035601",
         45 => x"1400035601",
         46 => x"2C00035601",
         47 => x"3C00035601",
         48 => x"0400035601",
         49 => x"1400035601",
         50 => x"2C00035601",
         51 => x"3C00035601",
         52 => x"0400035601",
         53 => x"1400035601",
         54 => x"2C00035601",
         55 => x"3C00035601",
         56 => x"0400035601",
         57 => x"1400035601",
         58 => x"2C00035601",
         59 => x"3C00035601",
         60 => x"0400035601",
         61 => x"1400035601",
         62 => x"2C00035601",
         63 => x"3C00035601",
         64 => x"0000035601",
         65 => x"1049020600",
         66 => x"20EA020600",
         67 => x"32EB080602",
         68 => x"004C020600",
         69 => x"104D020600",
         70 => x"204E020600",
         71 => x"304F020600",
         72 => x"0010100600",
         73 => x"1000100603",
         74 => x"2811020602",
         75 => x"3812020602",
         76 => x"0000200603",
         77 => x"1000200603",
         78 => x"2000200603",
         79 => x"3000400603",
         80 => x"0013020600",
         81 => x"1000020601",
         82 => x"2014020600",
         83 => x"3000020601",
         84 => x"0000035601",
         85 => x"1000035601",
         86 => x"2000035601",
         87 => x"3000035601",
         88 => x"0000035601",
         89 => x"1000035601",
         90 => x"2000035601",
         91 => x"3000035601",
         92 => x"0000035601",
         93 => x"1000035601",
         94 => x"2000035601",
         95 => x"3000035601",
         96 => x"0000020101",
         97 => x"1015020200",
         98 => x"2000800501",
         99 => x"3016020600",
         100 => x"0000020901",
         101 => x"1017020A00",
         102 => x"2000800D01",
         103 => x"3000035601",
         104 => x"C118040600",
         105 => x"9019040600",
         106 => x"611A040600",
         107 => x"301B800600",
         108 => x"0000035601",
         109 => x"1000035601",
         110 => x"E11C040600",
         111 => x"3000035601",
         112 => x"0000020601",
         113 => x"1000020601",
         114 => x"201D020600",
         115 => x"3000020601",
         116 => x"0000035601",
         117 => x"1000035601",
         118 => x"2000035601",
         119 => x"3000035601",
         120 => x"0000020601",
         121 => x"1000020601",
         122 => x"201E020600",
         123 => x"3000020601",
         124 => x"0000035601",
         125 => x"1000035601",
         126 => x"2000035601",
         127 => x"3000035601");
   attribute romstyle : string;
   attribute romstyle of pocket_urom : signal is "M10K";
   signal pocket_urom_q : std_logic_vector(39 downto 0);
   signal pocket_urom_ctl : std_logic_vector(39 downto 0);
   signal pocket_decode_ram_read : std_logic;
   signal pocket_decode_ram_valid : std_logic := '0';
   signal decodeValue1                 : unsigned(31 downto 0) := (others => '0');
   signal decodeValue2                 : unsigned(31 downto 0) := (others => '0');
   signal decodeOP                     : unsigned(5 downto 0) := (others => '0');
   signal decodeFunct                  : unsigned(5 downto 0) := (others => '0');
   signal decodeShamt                  : unsigned(4 downto 0) := (others => '0');
   signal decodeRD                     : unsigned(4 downto 0) := (others => '0');
   signal decodeTarget                 : unsigned(4 downto 0) := (others => '0');
   signal decodeJumpTarget             : unsigned(25 downto 0) := (others => '0');
   signal decode_gte_readAddr          : unsigned(5 downto 0) := (others => '0');
   
   signal decodeReqSource1             : std_logic := '0';
   signal decodeReqSource2             : std_logic := '0';
   signal decodeLateStall              : std_logic := '0';
   
   -- wires
   signal opcodeCacheMuxed             : unsigned(31 downto 0) := (others => '0');
   
   signal decImmData                   : unsigned(15 downto 0);
   signal decSource1                   : unsigned(4 downto 0);
   signal decSource2                   : unsigned(4 downto 0);
   signal decOP                        : unsigned(5 downto 0);
   signal decFunct                     : unsigned(5 downto 0);
   signal decShamt                     : unsigned(4 downto 0);
   signal decRD                        : unsigned(4 downto 0);
   signal decTarget                    : unsigned(4 downto 0);
   signal decJumpTarget                : unsigned(25 downto 0);
   
   signal decReqSource1                : std_logic;
   signal decReqSource2                : std_logic;
            
   -- stage 3    
   type CPU_LOADTYPE is
   (
      LOADTYPE_SBYTE,
      LOADTYPE_SWORD,
      LOADTYPE_LEFT,
      LOADTYPE_DWORD,
      LOADTYPE_BYTE,
      LOADTYPE_WORD,
      LOADTYPE_RIGHT
   );
   
   type CPU_EXESTALLTYPE is
   (
      EXESTALLTYPE_NONE,
      EXESTALLTYPE_READLO,
      EXESTALLTYPE_READHI,
      EXESTALLTYPE_GTE,
      EXESTALLTYPE_GTECMD
   );
   
   --regs         

   function pocket_mask32(v : std_logic) return unsigned is
      variable a : unsigned(31 downto 0);
   begin a := (others => v); return a; end function;

   function pocket_load_lane(data, old_data : unsigned(31 downto 0);
                             address : unsigned(1 downto 0);
                             kind : CPU_LOADTYPE;
                             local_word : boolean) return unsigned is
      variable rot : unsigned(1 downto 0) := (others => '0');
      variable bytes, result : unsigned(31 downto 0);
      variable signfill : std_logic := '0';
      variable lane_addr : integer range 0 to 3;
   begin
      lane_addr := to_integer(address);
      case kind is
         when LOADTYPE_LEFT => rot := address + 1;
         when LOADTYPE_RIGHT => rot := address;
         when LOADTYPE_SBYTE | LOADTYPE_BYTE =>
            if local_word then rot := address; end if;
         when LOADTYPE_SWORD | LOADTYPE_WORD =>
            if local_word then rot := address(1) & '0'; end if;
         when others => null;
      end case;
      -- Only two mux stages, since the shift is in whole bytes.
      bytes := data;
      if rot(0) = '1' then bytes := data(7 downto 0) & data(31 downto 8); end if;
      if rot(1) = '1' then bytes := bytes(15 downto 0) & bytes(31 downto 16); end if;
      if kind = LOADTYPE_SBYTE then signfill := bytes(7);
      elsif kind = LOADTYPE_SWORD then signfill := bytes(15);
      end if;
      for lane in 0 to 3 loop
         if (kind = LOADTYPE_LEFT and lane < 3-lane_addr) or
            (kind = LOADTYPE_RIGHT and lane > 3-lane_addr) then
            result(lane*8+7 downto lane*8) := old_data(lane*8+7 downto lane*8);
         elsif ((kind = LOADTYPE_SBYTE or kind = LOADTYPE_BYTE) and lane > 0) or
               ((kind = LOADTYPE_SWORD or kind = LOADTYPE_WORD) and lane > 1) then
            result(lane*8+7 downto lane*8) := (others => signfill);
         else
            result(lane*8+7 downto lane*8) := bytes(lane*8+7 downto lane*8);
         end if;
      end loop;
      return result;
   end function;

   signal blockLoadforward             : std_logic := '0';
   signal executeException             : std_logic := '0';
   signal resultWriteEnable            : std_logic := '0';
   signal executeGTEReadEnable         : std_logic := '0';
   signal executeBranchdelaySlot       : std_logic := '0';
   signal executeBranchTaken           : std_logic := '0';
   signal resultTarget                 : unsigned(4 downto 0) := (others => '0');
   signal resultData                   : unsigned(31 downto 0) := (others => '0');
   signal executeMemWriteEnable        : std_logic;
   signal executeMemWriteData          : unsigned(31 downto 0) := (others => '0');
   signal executeMemWriteMask          : std_logic_vector(3 downto 0) := (others => '0');
   signal executeMemWriteAddr          : unsigned(31 downto 0) := (others => '0');
   signal executeCOP0WriteEnable       : std_logic := '0';
   signal executeCOP0WriteDestination  : unsigned(4 downto 0) := (others => '0');
   signal executeCOP0WriteValue        : unsigned(31 downto 0) := (others => '0');
   signal executeLoadType              : CPU_LOADTYPE;
   signal executeReadAddress           : unsigned(31 downto 0) := (others => '0');
   signal executeReadEnable            : std_logic := '0';
   signal executeGTETarget             : unsigned(4 downto 0) := (others => '0');
   signal hiloWait                     : integer range 0 to 38;
   signal executeStalltype             : CPU_EXESTALLTYPE;
   signal execute_gte_writeAddr        : unsigned(5 downto 0) := (others => '0');
   signal execute_gte_writeData        : unsigned(31 downto 0) := (others => '0');
   signal execute_gte_writeEna         : std_logic := '0'; 
   signal execute_gte_cmdData          : unsigned(31 downto 0);
   signal execute_gte_cmdEna           : std_logic := '0'; 
   signal execute_gte_readAddr         : unsigned(5 downto 0) := (others => '0');
   signal execute_lastreadCOP          : std_logic := '0'; 

   --wires
   signal branch                       : std_logic := '0';
   signal PCbranch                     : unsigned(31 downto 0) := (others => '0');
   signal EXEresultWriteEnable         : std_logic;
   signal EXEresultData                : unsigned(31 downto 0) := (others => '0');
   signal EXEresultTarget              : unsigned(4 downto 0) := (others => '0');
   signal EXEBranchdelaySlot           : std_logic := '0';
   signal EXEBranchTaken               : std_logic := '0';
   signal EXEMemWriteEnable            : std_logic := '0';
   signal EXEMemWriteMask              : std_logic_vector(3 downto 0) := (others => '0');
   signal EXEMemAddr                   : unsigned(31 downto 0) := (others => '0');
   signal EXEMemWriteException         : std_logic := '0';
   signal EXECOP0WriteEnable           : std_logic := '0';
   signal EXECOP0WriteDestination      : unsigned(4 downto 0) := (others => '0');
   signal EXECOP0WriteValue            : unsigned(31 downto 0) := (others => '0');
   signal EXELoadType                  : CPU_LOADTYPE;
   signal EXEReadEnable                : std_logic := '0';
   signal EXEReadException             : std_logic := '0';
   signal EXEGTeReadEnable             : std_logic := '0';
   signal EXEcalcMULT                  : std_logic := '0';
   signal EXEcalcMULTU                 : std_logic := '0';
   signal EXEcalcDIV                   : std_logic := '0';
   signal EXEcalcDIVU                  : std_logic := '0';
   signal EXEhiUpdate                  : std_logic := '0';
   signal EXEloUpdate                  : std_logic := '0';
   signal EXEstalltype                 : CPU_EXESTALLTYPE;
   signal EXEgte_writeAddr             : unsigned(5 downto 0);
   signal EXEgte_writeEna              : std_logic := '0';    
   signal EXEgte_cmdData               : unsigned(31 downto 0);
   signal EXEgte_cmdEna                : std_logic := '0'; 
   signal EXElastreadCOP               : std_logic := '0'; 
   signal EXEBreakpoint                : std_logic := '0';
   
   --MULT/DIV
   type CPU_HILOCALC is
   (
      HILOCALC_MULT, 
      HILOCALC_MULTU,
      HILOCALC_DIV,  
      HILOCALC_DIVU,
      HILOCALC_DIV0
   );
   signal hilocalc                     : CPU_HILOCALC;
   
   signal mul1                         : unsigned(31 downto 0);
   signal mul2                         : unsigned(31 downto 0);
   signal mulResult                    : signed(65 downto 0);
   signal mulSigned                    : std_logic;
   
   signal DIVstart                     : std_logic;
   signal DIVdividend                  : signed(32 downto 0);
   signal DIVdivisor                   : signed(32 downto 0);
   signal DIVquotient                  : signed(32 downto 0);
   signal DIVremainder                 : signed(32 downto 0);    
   signal DIV0quotient                 : unsigned(31 downto 0);
   signal DIV0remainder                : unsigned(31 downto 0);    
         
   -- stage 4 
   -- scratchpad
   signal scratchpad_address_a         : std_logic_vector(7 downto 0);
   signal scratchpad_data_a            : std_logic_vector(31 downto 0);
   signal scratchpad_wren_a            : std_logic_vector(3 downto 0);
   signal scratchpad_q_a               : std_logic_vector(31 downto 0);
   signal scratchpad_address_b         : std_logic_vector(7 downto 0);
   signal scratchpad_q_b               : std_logic_vector(31 downto 0);
   signal scratchpad_dataread          : unsigned(31 downto 0);
   
   -- data cache  
   signal dcache_read_enable           : std_logic := '0';
   signal dcache_read_addr             : std_logic_vector(20 downto 0) := (others => '0');  -- B24: was 18:0 (alias bug)
   signal dcache_read_hit              : std_logic;
   signal dcache_read_data             : std_logic_vector(31 downto 0);

   -- B-sc: D-cache SHADOW-COMPARE instrument. Cache stays OFF (CPU uses SDRAM, no hang), but
   -- the cache still fills + computes would-be hits. On each cacheable read we latch the cache's
   -- would-be {hit,data} at issue, then at SDRAM completion compare data vs the SDRAM truth.
   -- A mismatch = a stale hit the cache WOULD have served (the coherence/race bug), caught with
   -- ground truth. Non-destructive: read-only monitor, does not feed the CPU.
   signal sc_pend_valid    : std_logic := '0';
   signal sc_pend_hit      : std_logic := '0';
   signal sc_pend_data     : std_logic_vector(31 downto 0) := (others => '0');
   signal sc_pend_addr     : std_logic_vector(20 downto 0) := (others => '0');
   signal sc_mismatch_seen : std_logic := '0';
   signal sc_mm_addr       : std_logic_vector(20 downto 0) := (others => '0');
   signal sc_mm_cache      : std_logic_vector(31 downto 0) := (others => '0');
   signal sc_mm_sdram      : std_logic_vector(31 downto 0) := (others => '0');
   signal sc_wouldhit_cnt  : unsigned(19 downto 0) := (others => '0');
   signal sc_mm_cnt        : unsigned(19 downto 0) := (others => '0');
   -- B-sc3: last cacheable read's {addr, hit, data} â€” for cache-ON spin diagnosis.
   signal sc_last_addr     : std_logic_vector(31 downto 0) := (others => '0');
   signal sc_last_hit      : std_logic := '0';
   signal sc_last_data     : std_logic_vector(31 downto 0) := (others => '0');
   signal dbg_raddr_latch              : std_logic_vector(20 downto 0) := (others => '0');  -- B32 (unused after B34)
   -- B34 cache-verify
   signal v_armed                      : std_logic := '0';
   signal v_caddr                      : std_logic_vector(20 downto 0) := (others => '0');
   signal v_cdata                      : std_logic_vector(31 downto 0) := (others => '0');
   signal v_chit                       : std_logic := '0';
   signal vm_seen                      : std_logic := '0';
   signal vm_addr                      : std_logic_vector(20 downto 0) := (others => '0');
   signal vm_cval                      : std_logic_vector(15 downto 0) := (others => '0');
   signal vm_sval                      : std_logic_vector(15 downto 0) := (others => '0');
         
   signal dcache_hit_next              : std_logic := '0';
         
   signal dcache_write_enable          : std_logic := '0';
   signal dcache_write_clear           : std_logic := '0';
   signal dcache_write_addr            : std_logic_vector(20 downto 0) := (others => '0');  -- B24: was 18:0 (alias bug)
   signal dcache_write_data            : std_logic_vector(31 downto 0) := (others => '0');
   
   signal spad_cache_dataread          : unsigned(31 downto 0);
   
   -- reg      
   signal writebackException           : std_logic := '0';
   signal writebackTarget              : unsigned(4 downto 0) := (others => '0');
   signal writebackData                : unsigned(31 downto 0) := (others => '0');
   signal writebackWriteEnable         : std_logic := '0';
   signal writebackGTEReadEnable       : std_logic := '0';
   signal writebackLoadType            : CPU_LOADTYPE;
   signal writebackReadAddress         : unsigned(31 downto 0) := (others => '0');
   signal writebackInvalidateCacheEna  : std_logic := '0';
   signal writebackInvalidateCacheLine : unsigned(7 downto 0) := (others => '0');
   signal WBgte_writeAddr              : unsigned(5 downto 0);
   
   signal lateReadTarget               : unsigned(4 downto 0) := (others => '0');
   signal lateReadOldData              : unsigned(31 downto 0) := (others => '0');
   signal lateReadData                 : unsigned(31 downto 0) := (others => '0');
   signal lateReadWrite                : std_logic := '0';
   signal lateReadBypass               : std_logic := '0';
   signal lateReadReqDone              : std_logic := '0';
   signal lateReadWriteAfterWrite      : std_logic := '0';
   signal lateReadStall                : std_logic := '0';
   signal lateReadRam                  : std_logic := '0';
         
   -- wire     
   signal mem4_request                 : std_logic := '0';
   signal mem4_address                 : unsigned(31 downto 0) := (others => '0');
   signal mem4_reqsize                 : unsigned(1 downto 0) := (others => '0');
   signal mem4_rnw                     : std_logic := '0';
   signal mem4_pending                 : std_logic := '0';
   signal mem4_dataWrite               : std_logic_vector(31 downto 0) := (others => '0');
   signal WBCACHECONTROL               : unsigned(31 downto 0) := (others => '0');
   signal WBinvalidateCacheEna         : std_logic := '0';
   signal WBinvalidateCacheLine        : unsigned(7 downto 0) := (others => '0');
         
         
   -- stage 5     
   -- reg      
   signal writeDoneTarget              : unsigned(4 downto 0) := (others => '0');
   signal writeDoneData                : unsigned(31 downto 0) := (others => '0');
   signal writeDoneWriteEnable         : std_logic := '0';
   
   -- savestates
   type t_ssarray is array(0 to 95) of std_logic_vector(31 downto 0);
   signal ss_in  : t_ssarray := (others => (others => '0'));  
   signal ss_out : t_ssarray := (others => (others => '0')); 

   signal ss_scp_rden_1                : std_logic;              
   
   -- debug
-- synthesis translate_off
   signal debugCnt                     : unsigned(31 downto 0);
   signal debugSum                     : unsigned(31 downto 0);
   signal debugTmr                     : unsigned(31 downto 0);
   
   signal stallcountNo                 : integer;
   signal stallcount1                  : integer;
   signal stallcount3                  : integer;
   signal stallcount4                  : integer;
   signal stallcountDMA                : integer;
-- synthesis translate_on
   
   signal debugStallcounter            : unsigned(9 downto 0);
   signal debug300exception            : std_logic := '0';
   
   -- export
-- synthesis translate_off
   type tRegs is array(0 to 31) of unsigned(31 downto 0);
   signal regs                         : tRegs := (others => (others => '0'));
-- synthesis translate_on
   
begin
   -- synthesis translate_off
   assert FAST_MATH = '0' report "PR2 compact multiplier requires production FAST_MATH=0" severity failure;
   -- synthesis translate_on

   -- Read-only diagnostic taps.
   boot_debug(31 downto 0) <= std_logic_vector(PC);
   boot_debug(63 downto 32) <= std_logic_vector(opcode0);
   boot_debug(95 downto 64) <= std_logic_vector(FetchAddr);
   boot_debug(127 downto 96) <= std_logic_vector(cop0_SR);
   boot_debug(159 downto 128) <= std_logic_vector(cop0_CAUSE);
   boot_debug(191 downto 160) <= std_logic_vector(cop0_EPC);
   boot_debug(192) <= ce;
   boot_debug(193) <= reset;
   boot_debug(194) <= memoryMuxBusy;
   boot_debug(195) <= mem1_request;
   boot_debug(196) <= mem1_request_latched;
   boot_debug(197) <= fetchReady;
   boot_debug(198) <= fetchReadyNext;
   boot_debug(199) <= cacheHit;
   boot_debug(200) <= stall1;
   boot_debug(201) <= stall2;
   boot_debug(202) <= stall3;
   boot_debug(203) <= stall4;
   boot_debug(204) <= stallNew1;
   boot_debug(205) <= stallNew2;
   boot_debug(206) <= stallNew3;
   boot_debug(207) <= stallNew4;
   boot_debug(208) <= stallNew5;
   boot_debug(209) <= mem_done;
   boot_debug(210) <= ram_done;
   boot_debug(211) <= mem_fifofull;
   boot_debug(212) <= cpuPaused;
   boot_debug(213) <= dmaStallCPU;
   boot_debug(214) <= irqRequest;
   boot_debug(215) <= lateReadWrite;
   boot_debug(216) <= lateReadBypass;
   boot_debug(217) <= blockIRQ;
   boot_debug(218) <= SS_reset;
   boot_debug(219) <= gte_busy;
   boot_debug(220) <= cop0_SR(0);
   boot_debug(223 downto 221) <= (others => '0');
   boot_debug(255 downto 224) <= std_logic_vector(to_unsigned(hiloWait,32));


   dbg_cpu_pc <= std_logic_vector(PC);  -- B30: live program counter for hang diagnosis
   dbg_dcache_raddr <= (others => '0'); -- production diagnostic disabled

   -- IO
   mem_request       <= mem1_request or mem1_request_latched or mem4_request when (memoryMuxBusy = '0' or mem_done = '1') else '0';
   mem_isCache       <= FetchLastCache     when (mem1_request_latched = '1') else mem1_cacherequest;
   mem_oldtagvalids  <= FetchLastTagvalids when (mem1_request_latched = '1') else mem1_tagvalids;
   mem_addressInstr  <= FetchLastAddr      when (mem1_request_latched = '1') else mem1_address;
   mem_isData        <= mem4_request;
   mem_rnw           <= mem4_rnw     when mem4_request = '1' else '1';
   mem_addressData   <= mem4_address;
   mem_reqsize       <= mem4_reqsize when mem4_request = '1' else "10";
   mem_dataWrite     <= mem4_dataWrite;
   mem_writeMask     <= executeMemWriteMask;

   mem1_cacherequest <= '1' when (to_integer(FetchAddr(31 downto 29)) = 0 or to_integer(FetchAddr(31 downto 29)) = 4) else '0';

   stallNext         <= mem_request or stallNew3;

   -- B20: expose HI/LO stall to outer scope for stall-source instrumentation.
   -- Asserted while the CPU's execute stage is parked on a HI or LO read
   -- waiting for a DIV/MULT result via hiloWait.
   cpu_hilo_stall <= '1' when (executeStalltype = EXESTALLTYPE_READHI or executeStalltype = EXESTALLTYPE_READLO) else '0';

   -- B21: OR of stall1/stall2/stall4 â€” catches load-use hazards (stall2),
   -- decode stalls (stall1), writeback stalls (stall4). stall3 already
   -- accounted for by cpu_hilo_stall (HILO) + gte_busy (GTE).
   cpu_pipeline_stall <= (stall1 or stall2 or stall4);
   cpu_mem_inflight   <= memoryMuxBusy;

   -- common
   stall        <= dmaStallCPU & stall4 & stall3 & stall2 & stall1;

   exceptionNew <= exceptionNew5 & '0' & exceptionNew3 & '0' & exceptionNew1;
   
   mem4_pending <= memoryMuxBusy and memoryMuxStage4;
   
   process (clk1x)
   begin
      if (rising_edge(clk1x)) then
         if (reset = '1') then
         
            -- no ss when stalled -> not relevant for savestate
            memoryMuxStage4       <= '0'; 
            memoryMuxBusy         <= '0';
            mem1_request_latched  <= '0';
         
         elsif (ce = '1') then
            
            if (mem1_request = '1') then
               FetchLastAddr      <= mem1_address;
               FetchLastCache     <= mem1_cacherequest;
               FetchLastTagvalids <= mem1_tagvalids;
               if (mem4_request = '1' or memoryMuxBusy = '1') then
                  mem1_request_latched <= '1';
               end if;
            end if;
            
            if (mem_done = '1') then
               memoryMuxBusy <= '0';
            end if;
            
            if (mem_request = '1' and (memoryMuxBusy = '0' or mem_done = '1')) then
               memoryMuxStage4  <= mem_isData;
               memoryMuxBusy    <= mem_rnw;
               if (mem_isData = '0') then
                  mem1_request_latched <= '0';
               end if;
            end if;

         end if;
      end if;
   end process;
   
--##############################################################
--############################### register file
--##############################################################
   -- PR2 Pocket candidate: same rising write, falling read.
   iregisterfile1 : entity work.cpu_pocket_gpr_sdp
      port map (
         clk => clk1x, wr_addr => regs_address_a,
         wr_data => regs_data_a, wr_en => regs_wren_a,
         rd_en => pocket_decode_ram_read, rd_addr => regs1_address_b,
         q => regs1_q_b
      );
   
   regs_wren_a    <= '1' when (ss_regs_load = '1') else
                     '1' when (lateReadWrite = '1') else
                     '1' when (ce = '1' and stall = 0 and writebackWriteEnable = '1' and writebackException = '0' and writebackTarget > 0) else 
                     '0';
   
   regs_data_a    <= ss_regs_data when (ss_regs_load = '1') else 
                     std_logic_vector(lateReadData) when (lateReadWrite = '1') else 
                     std_logic_vector(writebackData);
                     
   regs_address_a <= std_logic_vector(ss_regs_addr) when (ss_regs_load = '1') else 
                     std_logic_vector(lateReadTarget) when (lateReadWrite = '1') else 
                     std_logic_vector(writebackTarget);
   
   
   regs1_address_b <= std_logic_vector(decSource1);
   regs2_address_b <= std_logic_vector(decSource2);
   
   -- PR2 Pocket candidate: same rising write, falling read.
   iregisterfile2 : entity work.cpu_pocket_gpr_sdp
      port map (
         clk => clk1x, wr_addr => regs_address_a,
         wr_data => regs_data_a, wr_en => regs_wren_a,
         rd_en => pocket_decode_ram_read, rd_addr => regs2_address_b,
         q => regs2_q_b
      );
   
   iregisterfileSS : entity mem.RamMLAB
	GENERIC MAP 
   (
      width                               => 32,
      widthad                             => 5
	)
	PORT MAP (
      inclock    => clk1x,
      wren       => regs_wren_a,
      data       => regs_data_a,
      wraddress  => regs_address_a,
      rdaddress  => regsSS_address_b,
      q          => regsSS_q_b
	);

--##############################################################
--############################### stage 1
--##############################################################

   -- PR2 Pocket candidate: same rising write, falling read.
   -- P082: 2048 lines.  The write side sees the eight 4 KB images side by side,
   -- so one isolated-cache write still invalidates every line a real 4 KB cache
   -- would have dropped.
   -- Two RAMs per byte (the block RAM allows 1:4, not 1:8).  Address bit 14 is part
   -- of the stored tag, and each half also checks it, so power-up contents cannot match.
   gitag : for i in 0 to 2 generate
      itagram0 : entity work.cpu_itag_ram
      port map (
         clock_a => clk1x, address_a => tag_address_a,
         data_a => tag_data_a(8*i+7 downto 8*i), way_a => tag_way_a(3 downto 0), wren_a => tag_wren_a,
         clock_b => not clk1x, address_b => tag_address_b,
         q_b => tag_q_b(8*i+7 downto 8*i)
      );
      itagram1 : entity work.cpu_itag_ram
      port map (
         clock_a => clk1x, address_a => tag_address_a,
         data_a => tag_data_a(8*i+7 downto 8*i), way_a => tag_way_a(7 downto 4), wren_a => tag_wren_a,
         clock_b => not clk1x, address_b => tag_address_b,
         q_b => tag_q_c(8*i+7 downto 8*i)
      );
   end generate;
   gway : for i in 0 to 7 generate
      tag_way_a(i) <= '1' when (writebackInvalidateCacheEna = '1' or FetchLastAddr(14 downto 12) = i) else '0';
   end generate;
   tag_address_a <= std_logic_vector(writebackInvalidateCacheLine) when (writebackInvalidateCacheEna = '1') else std_logic_vector(FetchLastAddr(11 downto 4));
   
   tag_data_a    <= "0000"        & std_logic_vector(FetchLastAddr(31 downto 12)) when (writebackInvalidateCacheEna = '1') else
                    mem_tagvalids & std_logic_vector(FetchLastAddr(31 downto 12));
   
   tag_address_b <= std_logic_vector(FetchAddr(11 downto 4)) & std_logic_vector(FetchAddr(13 downto 12)); -- the narrow port counts the four images in its low bits

   -- Physical onehot word enables form the low two RAM address bits.
   cache_word_wr <= '1' when cache_wr /= "0000" else '0';
   cache_address_a <= cache_addr & "00" when cache_wr(0) = '1' else
                      cache_addr & "01" when cache_wr(1) = '1' else
                      cache_addr & "10" when cache_wr(2) = '1' else
                      cache_addr & "11";
   -- synthesis translate_off
   process(clk3x)
   begin
      if rising_edge(clk3x) and reset = '0' then
         assert cache_wr = "0000" or cache_wr = "0001" or cache_wr = "0010" or
                cache_wr = "0100" or cache_wr = "1000"
            report "Pocket instruction cache requires onehot/zero write enable" severity failure;
      end if;
   end process;
   -- synthesis translate_on
   icache: entity work.dpram
      generic map (addr_width => 13, data_width => 32)
      port map (
         clock_a => clk3x, address_a => cache_address_a,
         data_a => cache_data, wren_a => cache_word_wr, q_a => open,
         clock_b => clk1x, address_b => cache_address_b,
         data_b => x"00000000", wren_b => '0', q_b => cache_q_b
      ); 
   
   -- Independent short branch path into the opposite-edge tag read.
   pocket_br_enable <= '1' when EXEBreakpoint /= '1' and
       exception(4 downto 2) = 0 and stall = 0 and pocket_decode_ram_valid = '1'
       else '0';
   pocket_br_reg <= '1' when pocket_br_enable = '1' and decodeOP = 0 and
       (decodeFunct = 8 or decodeFunct = 9) else '0';
   pocket_br_abs <= '1' when pocket_br_enable = '1' and
       (decodeOP = 2 or decodeOP = 3) else '0';
   pocket_br_rel <= '1' when pocket_br_enable = '1' and
       (decodeOP = 1 or decodeOP = 4 or decodeOP = 5 or decodeOP = 6 or decodeOP = 7)
       else '0';
   pocket_br_relative <= pcOld0 + unsigned(resize(signed(decodeImmData),30) & "00");
   pocket_br_absolute <= pcOld0(31 downto 28) & decodeJumpTarget & "00";
   pocket_br_reg_taken <= '1' when pocket_br_reg = '1' and value1(1 downto 0) = 0 else '0';
   pocket_br_abs_taken <= pocket_br_abs;
   pocket_br_rel_taken <= '1' when pocket_br_rel = '1' and
       ((decodeOP = 1 and decodeSource2(0) /= value1(31)) or
        (decodeOP = 4 and value1 = value2) or
        (decodeOP = 5 and value1 /= value2) or
        (decodeOP = 6 and (value1(31) = '1' or value1 = 0)) or
        (decodeOP = 7 and value1(31) = '0' and value1 /= 0)) else '0';
   branch <= pocket_br_reg_taken or pocket_br_abs_taken or pocket_br_rel_taken;
   PCbranch <= (value1 and pocket_mask32(pocket_br_reg)) or
               (pocket_br_absolute and pocket_mask32(pocket_br_abs)) or
               (pocket_br_relative and pocket_mask32(pocket_br_rel)) or
               (pcOld0 and pocket_mask32(not (pocket_br_reg or pocket_br_abs or pocket_br_rel)));
   pocket_br_break <= '1' when exceptionBreakpoint = '1' else '0';
   pocket_br_exc_boot <= '1' when exceptionBreakpoint /= '1' and exception > 0 and cop0_SR(22) = '1' else '0';
   pocket_br_exc_ram <= '1' when exceptionBreakpoint /= '1' and exception > 0 and cop0_SR(22) = '0' else '0';
   pocket_br_normal <= not (pocket_br_break or pocket_br_exc_boot or pocket_br_exc_ram);
   pocket_br_pcselect <= pocket_br_normal and not (pocket_br_reg_taken or pocket_br_abs_taken or pocket_br_rel_taken);
   -- Flatten branch target and exception choices into one data mux; for the
   -- instruction cache the three target selectors no longer traverse PCbranch.
   FetchAddr <= (PC and pocket_mask32(pocket_br_pcselect)) or
       (value1 and pocket_mask32(pocket_br_normal and pocket_br_reg_taken)) or
       (pocket_br_absolute and pocket_mask32(pocket_br_normal and pocket_br_abs_taken)) or
       (pocket_br_relative and pocket_mask32(pocket_br_normal and pocket_br_rel_taken)) or
       (unsigned'(x"80000040") and pocket_mask32(pocket_br_break)) or
       (unsigned'(x"BFC00180") and pocket_mask32(pocket_br_exc_boot)) or
       (unsigned'(x"80000080") and pocket_mask32(pocket_br_exc_ram));
   -- synthesis translate_off
   FetchAddr_reference <= x"80000040" when (exceptionBreakpoint = '1') else
                      x"BFC00180" when (exception > 0 and cop0_SR(22) = '1') else
                      x"80000080" when (exception > 0 and cop0_SR(22) = '0') else
                      PCbranch_reference when branch_reference = '1' else
                      PC;
                      
   process(clk1x)
   begin
      if rising_edge(clk1x) and reset = '0' and ce = '1' then
         assert branch = branch_reference and PCbranch = PCbranch_reference and
                FetchAddr = FetchAddr_reference
            report "Pocket direct branch path differs from original ROM/action branch" severity failure;
      end if;
   end process;
   -- synthesis translate_on
   cache_address_b <= std_logic_vector(FetchAddr(14 downto 2));
   
   cacheHitTest    <= '1' when ((unsigned(tag_q_b(19 downto 0)) = FetchAddr(31 downto 12) and FetchAddr(14) = '0' and tag_q_b(20 + to_integer(unsigned(FetchAddr(3 downto 2)))) = '1') or
                               (unsigned(tag_q_c(19 downto 0)) = FetchAddr(31 downto 12) and FetchAddr(14) = '1' and tag_q_c(20 + to_integer(unsigned(FetchAddr(3 downto 2)))) = '1')) else '0';
            

   mem1_address    <= FetchAddr;

   process (blockirq, cop0_SR, cop0_CAUSE, exception, stall, mem_done, mem_dataRead, memoryMuxStage4, fetchReady, stall1, opcode0, reset, FetchAddr, 
            tag_q_b, tag_q_c, blockirqCnt, FetchLastAddr, writebackInvalidateCacheEna, cacheHitTest)
   begin
      PCnext          <= FetchAddr;
      fetchReadyNext  <= fetchReady;
      fetchReadyNow   <= '0';
      stallNew1       <= stall1;
      opcodeNext      <= opcode0;
      blockirqNext    <= blockirq;
      blockirqCntNext <= blockirqCnt;
      
      exceptionNew1   <= '0';
      exceptionNew5   <= '0';

      tag_wren_a      <= '0';
      
      mem1_request    <= '0';
      cacheHitNext    <= '0';
      mem1_tagvalids  <= "0000";
      
      if (mem_done = '1' and memoryMuxStage4 = '0') then 
         case (to_integer(unsigned(FetchLastAddr(31 downto 29)))) is
            when 0 | 4 => -- cached
               tag_wren_a   <= '1';
            when others => null;
         end case;
      end if;
      
      if (writebackInvalidateCacheEna = '1') then
         tag_wren_a   <= '1';
      end if;

      if (exception = 0 and blockirq = '0' and cop0_SR(0) = '1' and (cop0_SR(10 downto 8) and cop0_CAUSE(10 downto 8)) /= "000") then
      
         if (stall = 0) then
            blockirqNext    <= '1';
            blockirqCntNext <= 10;     
            exceptionNew5   <= '1';
         elsif (stall1 = '1') then
            if (mem_done = '1' and memoryMuxStage4 = '0') then
               stallNew1 <= '0';
            end if;
         end if;
         
      elsif (stall = 0) then
      
         if (reset = '0') then
         
            case (to_integer(FetchAddr(31 downto 29))) is
               
               when 0 | 4 => -- cache
                  if (cacheHitTest = '1') then
                     cacheHitNext      <= '1';
                     PCnext            <= FetchAddr + 4;
                  else
                     mem1_request      <= '1';
                     stallNew1         <= '1';
                     if (unsigned(tag_q_b(19 downto 0)) = FetchAddr(31 downto 12) and FetchAddr(14) = '0') then
                        mem1_tagvalids <= tag_q_b(23 downto 20);
                     end if;
                     if (unsigned(tag_q_c(19 downto 0)) = FetchAddr(31 downto 12) and FetchAddr(14) = '1') then
                        mem1_tagvalids <= tag_q_c(23 downto 20);
                     end if;
                  end if;
                  
               when 5 =>
                  mem1_request  <= '1';
                  stallNew1     <= '1';
               
               when others =>
                  -- todo
               
            end case;
         
         end if;
      
         if (exception > 0) then
      
            blockirqNext    <= '1';
            blockirqCntNext <= 10;    
            
         else 
         
            fetchReadyNext <= '0';

            if (blockirqCnt > 0) then
               blockirqCntNext <= blockirqCnt - 1;
               if (blockirqCnt = 1) then
                  blockirqNext <= '0';
               end if;
            end if;
      
         end if;
      
      elsif (stall1 = '1') then
      
         if (mem_done = '1' and memoryMuxStage4 = '0') then
            
            stallNew1      <= '0';
            PCnext         <= FetchAddr + 4;
            fetchReadyNext <= '1';
            fetchReadyNow  <= '1';
            opcodeNext     <= unsigned(mem_dataRead);
            
         end if;
      
      end if;
      
   end process;
   
   cacheWordValid <= '1' when PCold0(3 downto 2) = "00" or PCold0(3 downto 2) = "01" or
                              PCold0(3 downto 2) = "10" or PCold0(3 downto 2) = "11" else '0';
   cacheWordSelected <= unsigned(cache_q_b) when cacheWordValid = '1' else (others => '0');
   -- synthesis translate_off
   process(clk1x)
      variable old_fetch : unsigned(9 downto 0);
   begin
      if rising_edge(clk1x) then
         if reset = '0' and cacheHit = '1' and cacheHitLast = '0' and cacheWordValid = '1' then
            assert old_fetch = PCold0(11 downto 2)
               report "Pocket instruction cache fetch word alignment violated" severity failure;
         end if;
         old_fetch := FetchAddr(11 downto 2);
      end if;
   end process;
   -- synthesis translate_on
   ss_out( 0) <= std_logic_vector(PC);
   ss_out(25)(0) <= fetchReady;
   
   process (clk1x)
   begin
      if (rising_edge(clk1x)) then
         
         ce_1 <= ce;
      
         if (reset = '1') then
                     
            stall1         <= '0';
            PC             <= unsigned(ss_in(0)); -- x"BFC00000";
                           
            blockIRQ       <= '0'; -- todo: busy for savestate?
            blockirqCnt    <= 0;
            fetchReady     <= ss_in(25)(0);
            opcode0        <= unsigned(ss_in(14));
            PCold0         <= unsigned(ss_in(19));
            
            cacheHit       <= '0';
            cacheHitLast   <= '0';
         
         elsif (ce = '1') then
            
            fetchReady     <= fetchReadyNext;
            PC             <= PCnext;
            stall1         <= stallNew1;
            
            blockirq       <= blockirqNext;   
            blockirqCnt    <= blockirqCntNext;
            
            cacheHit       <= cacheHitNext;
            if (cacheHit = '1' and stall > 0) then
               cacheHitLast   <= '1';
               if cacheWordValid = '1' then cacheValueLast <= cacheWordSelected; end if;
            elsif (stall = 0) then
               cacheHitLast <= '0';
            end if;
            
            if (fetchReadyNow = '1') then
               opcode0        <= opcodeNext; 
               PCold0         <= PC;
            end if;
            
            if (cacheHitNext = '1') then
               PCold0 <= FetchAddr;
            end if;
            
         elsif (ce_1 = '1') then
            
            if (cacheHit = '1') then
               cacheHitLast   <= '1';
               if cacheWordValid = '1' then cacheValueLast <= cacheWordSelected; end if;
            end if;
               
         end if;
      end if;
     
   end process;
   
   
--##############################################################
--############################### stage 2
--##############################################################
   
   opcodeCacheMuxed <= cacheValueLast when cacheHitLast = '1' else
                       cacheWordSelected when cacheHit = '1' and cacheWordValid = '1' else
                       opcode0;
                       
                       
                       
   decImmData    <= opcodeCacheMuxed(15 downto 0);
   decJumpTarget <= opcodeCacheMuxed(25 downto 0);
   decSource1    <= opcodeCacheMuxed(25 downto 21);
   decSource2    <= opcodeCacheMuxed(20 downto 16);
   decOP         <= opcodeCacheMuxed(31 downto 26);
   decFunct      <= opcodeCacheMuxed(5 downto 0);
   decShamt      <= opcodeCacheMuxed(10 downto 6);
   decRD         <= opcodeCacheMuxed(15 downto 11);
   decTarget     <= opcodeCacheMuxed(20 downto 16) when (opcodeCacheMuxed(31 downto 26) > 0) else opcodeCacheMuxed(15 downto 11);                 
               
   -- find which value is required by which opcode for blocking
   process (decSource1, decSource2, decOP, decFunct, decShamt, decRD)
   begin
   
      decReqSource1 <= '0';
      decReqSource2 <= '0';

      case (to_integer(decOP)) is
      
         when 16#00# =>
            case (to_integer(decFunct)) is
      
               when 16#08# | -- JR 
                    16#09# | -- JALR
                    16#11# | -- MTHI
                    16#13#   -- MTLO
               => decReqSource1 <= '1'; 
               
               when 16#00# | -- SLL
                    16#02# | -- SRL
                    16#03#   -- SRA
               => decReqSource2 <= '1'; 
                        
               when 16#04# | -- SLLV
                    16#06# | -- SRLV
                    16#07# | -- SRAV
                    16#18# | -- MULT
                    16#19# | -- MULTU
                    16#1A# | -- DIV
                    16#1B# | -- DIVU
                    16#20# | -- ADD
                    16#21# | -- ADDU
                    16#22# | -- SUB
                    16#23# | -- SUBU
                    16#24# | -- AND
                    16#25# | -- OR
                    16#26# | -- XOR
                    16#27# | -- NOR
                    16#2A# | -- SLT
                    16#2B#   -- SLTI
               => decReqSource1 <= '1';
                  decReqSource2 <= '1';                   
                  
               when others => null;
                  
            end case;
            
         when 16#01# | -- B: BLTZ, BGEZ, BLTZAL, BGEZAL
              16#06# | -- BLEZ
              16#07# | -- BGTZ
              16#08# | -- ADDI
              16#09# | -- ADDIU
              16#0A# | -- SLTI
              16#0B# | -- SLTIU
              16#0C# | -- ANDI
              16#0D# | -- ORI
              16#0E# | -- XORI
              16#20# | -- LB
              16#21# | -- LH
              16#23# | -- LW
              16#24# | -- LBU
              16#25# | -- LHU
              16#32# | -- LWC2
              16#3A#   -- SWC2
            => decReqSource1 <= '1';

         when 16#04# | -- BEQ
              16#05# | -- BNE
              16#28# | -- SB
              16#29# | -- SH
              16#2A# | -- SWL
              16#2B# | -- SW
              16#2E# | -- SWR
              16#22# | -- LWL
              16#26#   -- LWR
            => decReqSource1 <= '1';
               decReqSource2 <= '1';  
         
         
         when 16#10# => -- COP0
            if (to_integer(decSource1) = 4) then
               decReqSource2 <= '1';   
            end if;
            
         when 16#12# => -- COP2
            if (to_integer(decSource1) = 4 or to_integer(decSource1) = 6) then
               decReqSource2 <= '1';   
            end if;   

         when others => 
            null;
      
      end case;
      
   end process;
                
   ss_out(14) <= std_logic_vector(opcodeCacheMuxed);
   ss_out(19) <= std_logic_vector(PCold0);

   ss_out(15) <= std_logic_vector(opcode1);
   ss_out(20) <= std_logic_vector(pcOld1);

   ss_out(32)(25) <= decodeException;
   
   ss_out(26)(15 downto 0)   <= std_logic_vector(decodeImmData);
   ss_out(31)( 4 downto 0)   <= std_logic_vector(decodeSource1);
   ss_out(31)(12 downto 8)   <= std_logic_vector(decodeSource2);
   -- Read static execution microcontrols at the existing stage-two
   -- acceptance edge. Dynamic opcode paths remain cycle-for-cycle logic.
   process(clk1x)
      variable idx : unsigned(6 downto 0);
   begin
      if rising_edge(clk1x) then
         if pocket_decode_ram_read = '1' then
            if decOP = 0 then idx := '0' & decFunct;
            else idx := '1' & decOP; end if;
            pocket_urom_q <= pocket_urom(to_integer(idx));
         end if;
      end if;
   end process;
   pocket_urom_ctl <= pocket_urom_q when pocket_decode_ram_valid = '1' else x"0400040603";
   pocket_decode_ram_read <= '1' when reset = '0' and ce = '1' and stall = 0 and
                   exception(4 downto 1) = 0 else '0';
   decodeValue1 <= unsigned(regs1_q_b) when pocket_decode_ram_valid = '1' else (others => '0');
   decodeValue2 <= unsigned(regs2_q_b) when pocket_decode_ram_valid = '1' else (others => '0');
   -- synthesis translate_off
   process(clk1x)
   begin
      if rising_edge(clk1x) and reset = '1' then
         assert ss_in(27) = x"00000000" and ss_in(28) = x"00000000"
            report "Pocket GPR read pipeline requires reset-only operands" severity failure;
      end if;
   end process;
   -- synthesis translate_on
   ss_out(27)                <= std_logic_vector(decodeValue1);
   ss_out(28)                <= std_logic_vector(decodeValue2);
   ss_out(31)(29 downto 24)  <= std_logic_vector(decodeOP);
   ss_out(32)(13 downto  8)  <= std_logic_vector(decodeFunct);
   ss_out(32)(20 downto 16)  <= std_logic_vector(decodeShamt);
   ss_out(32)( 4 downto  0)  <= std_logic_vector(decodeRD);
   ss_out(31)(20 downto 16)  <= std_logic_vector(decodeTarget);
   ss_out(29)(25 downto  0)  <= std_logic_vector(decodeJumpTarget);

   process (clk1x)
   begin
      if (rising_edge(clk1x)) then
         if (reset = '1') then
         
            stall2     <= '0';
            
            pcOld1  <= unsigned(ss_in(20));
            opcode1 <= unsigned(ss_in(15));
            
            decodeException  <= ss_in(32)(25);
            decodeImmData    <= unsigned(ss_in(26)(15 downto 0));
            decodeSource1    <= unsigned(ss_in(31)(4 downto 0));
            decodeSource2    <= unsigned(ss_in(31)(12 downto 8));
            pocket_decode_ram_valid <= '0';
            
            decodeOP         <= unsigned(ss_in(31)(29 downto 24));
            decodeFunct      <= unsigned(ss_in(32)(13 downto 8));
            decodeShamt      <= unsigned(ss_in(32)(20 downto 16));
            decodeRD         <= unsigned(ss_in(32)(4 downto 0));
            decodeTarget     <= unsigned(ss_in(31)(20 downto 16));
            decodeJumpTarget <= unsigned(ss_in(29)(25 downto 0));
            
            if (unsigned(ss_in(31)(29 downto 24)) = 16#12#) then
               decode_gte_readAddr <= ss_in(31)(1) & unsigned(ss_in(32)(4 downto 0)); -- decodeSource1(1) & decodeRD 
            else
               decode_gte_readAddr <= '0' & unsigned(ss_in(31)(12 downto 8)); -- decodeSource2
            end if;
            
            decodeReqSource1 <= '0'; -- no savestate required, cannot save while load is pending
            decodeReqSource2 <= '0';
         
         elsif (ce = '1') then
            
            if (stall = 0) then
            
               if (exception(4 downto 1) > 0) then
               
                  if (exception(4) = '1') then decodeException <= '1'; end if;
                  
                  decodeImmData    <= (others => '0');
                  decodeSource1    <= (others => '0');
                  decodeSource2    <= (others => '0');
                  pocket_decode_ram_valid <= '0';
                  
                  decodeOP         <= (others => '0');
                  decodeFunct      <= (others => '0');
                  decodeShamt      <= (others => '0');
                  decodeRD         <= (others => '0');
                  decodeTarget     <= (others => '0');
                  decodeJumpTarget <= (others => '0');
               
               else
               
                  decodeException <= '0';
                  if (exception(0) = '1') then decodeException <= '1'; end if;
   
                  pcOld1  <= pcOld0;
                  opcode1 <= opcodeCacheMuxed;
                  
                  pocket_decode_ram_valid <= '1';
                  
   
                  decodeImmData    <= decImmData;   
                  decodeJumpTarget <= decJumpTarget;
                  decodeSource1    <= decSource1;
                  decodeSource2    <= decSource2;
                  decodeOP         <= decOP;
                  decodeFunct      <= decFunct;     
                  decodeShamt      <= decShamt;     
                  decodeRD         <= decRD;        
                  decodeTarget     <= decTarget;    
                                     
                  if (opcodeCacheMuxed(31 downto 26) = 16#12#) then
                     decode_gte_readAddr <= opcodeCacheMuxed(22) & opcodeCacheMuxed(15 downto 11); -- decodeSource1(1) & decodeRD 
                  else
                     decode_gte_readAddr <= '0' & opcodeCacheMuxed(20 downto 16); -- decodeSource2
                  end if;
                  
                  decodeReqSource1 <= decReqSource1;
                  decodeReqSource2 <= decReqSource2;
                  
               end if;
      
            end if;
            
            if (mem4_pending = '1') then
               if ((decReqSource1    = '1' and decSource1    = lateReadTarget) or (decodeReqSource1 = '1' and decodeSource1 = lateReadTarget) or
                   (decReqSource2    = '1' and decSource2    = lateReadTarget) or (decodeReqSource2 = '1' and decodeSource2 = lateReadTarget)) then
                  stall2          <= '1'; 
                  -- for some reason the original cpu stalls 1 cycle longer than needed if the value is required by next op...need to compensate
                  if (stall2 = '0') then
                     decodeLateStall <= not stall4;
                  end if;
               end if;
            elsif (TURBO = '1' or stall4 = '0' or decodeLateStall = '0') then
               stall2 <= '0';
            end if;
            
         end if;
      end if;
   end process;
   
   
--##############################################################
--############################### stage 3
--##############################################################

   process (decodeValue1, decodeValue2, decodeSource1, decodeSource2, resultTarget, writebackTarget, writeDoneTarget, resultWriteEnable, writebackWriteEnable, writeDoneWriteEnable, 
            resultData, writebackData, writeDoneData, blockLoadforward, execute_lastreadCOP, lateReadBypass, lateReadTarget, lateReadData)
      variable f1,f2 : unsigned(4 downto 0);
   begin
   
      f1 := "10000";
      if    (decodeSource1 > 0 and resultTarget    = decodeSource1 and resultWriteEnable    = '1' and execute_lastreadCOP = '0') then f1 := "00001";
      elsif (decodeSource1 = lateReadTarget and lateReadBypass = '1' and blockLoadforward = '0' )                                then f1 := "00010";
      elsif (decodeSource1 > 0 and writebackTarget = decodeSource1 and writebackWriteEnable = '1' and blockLoadforward = '0')    then f1 := "00100";
      elsif (decodeSource1 > 0 and writeDoneTarget = decodeSource1 and writeDoneWriteEnable = '1')                               then f1 := "01000";
      end if;
      value1 <= (resultData and pocket_mask32(f1(0))) or
                (lateReadData and pocket_mask32(f1(1))) or
                (writebackData and pocket_mask32(f1(2))) or
                (writeDoneData and pocket_mask32(f1(3))) or
                (decodeValue1 and pocket_mask32(f1(4)));
      
      f2 := "10000";
      if    (decodeSource2 > 0 and resultTarget    = decodeSource2 and resultWriteEnable    = '1' and execute_lastreadCOP = '0') then f2 := "00001";
      elsif (decodeSource2 = lateReadTarget and lateReadBypass = '1' and blockLoadforward = '0' )                                then f2 := "00010";
      elsif (decodeSource2 > 0 and writebackTarget = decodeSource2 and writebackWriteEnable = '1' and blockLoadforward = '0'   ) then f2 := "00100";
      elsif (decodeSource2 > 0 and writeDoneTarget = decodeSource2 and writeDoneWriteEnable = '1')                               then f2 := "01000";
      end if;
      value2 <= (resultData and pocket_mask32(f2(0))) or
                (lateReadData and pocket_mask32(f2(1))) or
                (writebackData and pocket_mask32(f2(2))) or
                (writeDoneData and pocket_mask32(f2(3))) or
                (decodeValue2 and pocket_mask32(f2(4)));
      
   end process;
   
   pocket_shift_store <= '1' when pocket_urom_ctl(39 downto 38) /= "00" else '0';
   pocket_store_lane <= value1(1 downto 0) + decodeImmData(1 downto 0);
   pocket_store_shift_amount <= (not pocket_store_lane) & "000" when pocket_urom_ctl(39 downto 38) = "01" else
                               pocket_store_lane(1) & "0000" when pocket_urom_ctl(39 downto 38) = "10" else
                               pocket_store_lane & "000";
   pocket_shift_amount <= pocket_store_shift_amount when pocket_shift_store = '1' else
                          value1(4 downto 0) when decodeFunct(2) = '1' else decodeShamt;
   pocket_shift_right <= '1' when pocket_urom_ctl(39 downto 38) = "01" else
                         '0' when pocket_shift_store = '1' else decodeFunct(1);
   pocket_shift_index <= not pocket_shift_amount(3 downto 0) when pocket_shift_right = '1'
                         else pocket_shift_amount(3 downto 0);
   pocket_shift_sign <= value2(31) and pocket_shift_right and decodeFunct(0) and not pocket_shift_store;
   pocket_shift_operand <= signed(pocket_shift_sign & std_logic_vector(value2));
   p_shift_factor: for i in 0 to 15 generate
      pocket_shift_factor(i) <= '1' when pocket_shift_index = i else '0';
   end generate;
   pocket_shift_factor(16) <= '0';
   pocket_shift_product <= pocket_shift_operand * pocket_shift_factor;
   pocket_shift_pre <= unsigned(pocket_shift_product(46 downto 15)) when pocket_shift_right = '1'
                       else unsigned(pocket_shift_product(31 downto 0));
   pocket_shift_result <= pocket_shift_pre when pocket_shift_amount(4) = '0' else
                          pocket_shift_pre(15 downto 0) & x"0000" when pocket_shift_right = '0' else
                          unsigned'(15 downto 0 => pocket_shift_sign) & pocket_shift_pre(31 downto 16);
   pocket_cop0_cfg_we <= '1' when reset = '0' and ce = '1' and stall = 0 and
       exception(4 downto 2) = 0 and EXECOP0WriteEnable = '1' and
       (EXECOP0WriteDestination = 3 or EXECOP0WriteDestination = 5 or
        EXECOP0WriteDestination = 7 or EXECOP0WriteDestination = 9 or
        EXECOP0WriteDestination = 11) else '0';
   pocket_cop0_cfg_data <= std_logic_vector(EXECOP0WriteValue and x"FF80F03F")
      when EXECOP0WriteDestination = 7 else std_logic_vector(EXECOP0WriteValue);
   pocket_cop0_cfg_ram : entity work.cpu_agent_sdp
      generic map (addr_width => 3, data_width => 32)
      port map (
         clock_a => clk1x, address_a => std_logic_vector(EXECOP0WriteDestination(3 downto 1)),
         data_a => pocket_cop0_cfg_data, wren_a => pocket_cop0_cfg_we, q_a => open,
         clock_b => not clk1x, address_b => std_logic_vector(decodeRD(3 downto 1)),
         wren_b => '0', q_b => pocket_cop0_cfg_q
      );
   pocket_cop0_cfg_value <= unsigned(pocket_cop0_cfg_q)
      when pocket_cop0_cfg_valid(to_integer(decodeRD(3 downto 1))) = '1' else (others => '0');
   process(clk1x)
   begin
      if rising_edge(clk1x) then
         if reset = '1' then
            pocket_cop0_cfg_valid <= (others => '0');
         elsif pocket_cop0_cfg_we = '1' then
            pocket_cop0_cfg_valid(to_integer(EXECOP0WriteDestination(3 downto 1))) <= '1';
         end if;
         -- synthesis translate_off
         assert SS_rden_CPU = '0' and SS_wren_CPU = '0'
            report "Pocket COP0 configuration RAM requires reset-only savestates" severity failure;
         if reset = '1' then
            assert ss_in(3) = x"00000000" and ss_in(4) = x"00000000" and ss_in(6) = x"00000000" and
                   ss_in(8) = x"00000000" and ss_in(9) = x"00000000"
               report "Pocket COP0 configuration RAM requires reset defaults" severity failure;
         end if;
         -- synthesis translate_on
      end if;
   end process;

   EXEBreakpoint <= '1' when ((cop0_DCIC(31 downto 29) = "111" and cop0_DCIC(24 downto 23) = "11") and (((pcOld1 xor cop0_BPC) and cop0_BPCM) = x"00000000")) else '0';

   process (decodeImmData, decodeTarget, decodeJumpTarget, decodeSource1, decodeSource2, decodeValue1, decodeValue2, decodeOP, decodeFunct, decodeShamt, decodeRD, exception, stall3, stall, value1, value2, pcOld0, resultData, executeStalltype,
            pocket_cop0_cfg_value, cop0_JUMPDEST, cop0_BADVADDR, cop0_SR, cop0_CAUSE, cop0_EPC, cop0_PRID, PC, hi, lo, hiloWait, 
            opcode1, gte_readAddr, decode_gte_readAddr, gte_readData, gte_busy, execute_gte_cmdEna, ce, execute_gte_readAddr, EXEBreakpoint, pocket_shift_result, pocket_urom_ctl)
      variable calcResult   : unsigned(31 downto 0);
      variable calcMemAddr  : unsigned(31 downto 0);
      variable sharedStore  : unsigned(31 downto 0);

      variable sharedRight : unsigned(31 downto 0);
      variable sharedSub : std_logic;
      variable sharedSum : unsigned(32 downto 0);
      variable sharedLess : std_logic;
      variable sharedShift : unsigned(31 downto 0);
      variable exe_src : std_logic_vector(23 downto 0) := x"000001";   -- cpu-result-select
      variable exe_lb, exe_logic : unsigned(31 downto 0);
      variable exe_lop : unsigned(1 downto 0);
   begin
   
      branch_reference                  <= '0';
      exceptionNew3           <= '0';
      stallNew3               <= stall3;
      exe_src := x"000001";
      PCbranch_reference                <= pcOld0;
      EXEresultTarget         <= decodeTarget;
      EXEresultWriteEnable    <= '0';          
            
      sharedRight := value2;
      sharedSub := pocket_urom_ctl(35);
      if pocket_urom_ctl(34) = '0' then
         sharedRight := unsigned(resize(signed(decodeImmData), 32));
      end if;
      sharedSum := pocket_addsub(value1,sharedRight,sharedSub);
      sharedLess := not sharedSum(32);
      if value1(31) /= sharedRight(31) then sharedLess := value1(31); end if;
      calcMemAddr             := sharedSum(31 downto 0);
      sharedStore := pocket_shift_result;
      EXEMemAddr              <= calcMemAddr;
      
      EXEMemWriteEnable       <= '0';
      
      EXEMemWriteMask         <= "1111";
      EXEMemWriteException    <= '0';
      
      EXELoadType             <= LOADTYPE_DWORD;
      EXEReadEnable           <= '0';
      EXEReadException        <= '0';
      EXEGTeReadEnable        <= '0';
      
      EXECOP0WriteEnable      <= '0';
      EXECOP0WriteDestination <= decodeRD;
      EXECOP0WriteValue       <= value2;
      
      EXEBranchdelaySlot      <= '0';
      EXEBranchTaken          <= '0';
      
      EXEcalcMULT             <= '0';
      EXEcalcMULTU            <= '0';
      EXEcalcDIV              <= '0';
      EXEcalcDIVU             <= '0';
      
      EXEhiUpdate             <= '0';
      EXEloUpdate             <= '0';
      
      EXElastreadCOP          <= '0';
      
      EXEgte_cmdEna           <= '0';
      EXEgte_cmdData          <= decodeOP & decodeJumpTarget;
      
      EXEgte_writeAddr        <= gte_readAddr;
      
      EXEgte_writeEna         <= '0';
      
      exceptionCode_3         <= x"0";
      
      EXEstalltype            <= EXESTALLTYPE_NONE;
      
      gte_readAddr            <= decode_gte_readAddr;
      gte_readEna             <= '0';
      
      if (executeStalltype = EXESTALLTYPE_GTE and gte_busy = '0' and gte_cmdEna = '0' and ce = '1') then
         gte_readEna         <= '1';
         gte_readAddr        <= execute_gte_readAddr;
      end if;
      
      sharedShift := pocket_shift_result;

      if (EXEBreakpoint = '1') then

         exceptionNew3   <= '1';
         exceptionCode_3 <= x"9";

      elsif (exception(4 downto 2) = 0 and stall = 0) then
             
         -- Common static controls from ROM (also on dynamic actions)
            EXEresultWriteEnable <= pocket_urom_ctl(1);
            EXEhiUpdate <= pocket_urom_ctl(2);
            EXEloUpdate <= pocket_urom_ctl(3);
            EXEcalcMULT <= pocket_urom_ctl(4);
            EXEcalcMULTU <= pocket_urom_ctl(5);
            EXEcalcDIV <= pocket_urom_ctl(6);
            EXEcalcDIVU <= pocket_urom_ctl(7);
            EXEReadEnable <= pocket_urom_ctl(8);
            exceptionNew3 <= pocket_urom_ctl(12);
            branch_reference <= pocket_urom_ctl(29);
            EXEBranchdelaySlot <= pocket_urom_ctl(30);
            EXEBranchTaken <= pocket_urom_ctl(31);
            EXEMemWriteEnable <= pocket_urom_ctl(32);
            EXELoadType <= CPU_LOADTYPE'VAL(to_integer(unsigned(pocket_urom_ctl(11 downto 9))));
            exceptionCode_3 <= unsigned(pocket_urom_ctl(16 downto 13));
            exe_src := (others => '0');
            exe_src(0) := pocket_urom_ctl(17);
            exe_src(1) := pocket_urom_ctl(18);
            exe_src(2) := pocket_urom_ctl(19);
            exe_src(5) := pocket_urom_ctl(20);
            exe_src(6) := pocket_urom_ctl(21);
            exe_src(9) := pocket_urom_ctl(22);
            exe_src(23) := pocket_urom_ctl(23);
            if pocket_urom_ctl(33) = '1' then EXEresultTarget <= to_unsigned(31, 5); end if;
         if pocket_urom_ctl(0) = '0' then
         case to_integer(unsigned(pocket_urom_ctl(28 downto 24))) is
            when 1 =>
                     PCbranch_reference           <= value1;
                     if (value1(1 downto 0) > 0) then
                        exceptionNew3   <= '1';
                        exceptionCode_3 <= x"4";
                     else
                        branch_reference <= '1';
                     end if;
                    
            when 2 =>
                     PCbranch_reference             <= value1;
                     EXEresultTarget      <= decodeRD;
                     if (value1(1 downto 0) > 0) then
                        exceptionNew3   <= '1';
                        exceptionCode_3 <= x"4";
                     else
                        branch_reference <= '1';
                     end if;

            when 3 =>
                     if (hiloWait > 1) then
                        stallNew3    <= '1';
                        EXEstalltype <= EXESTALLTYPE_READHI;
                     else
                        exe_src := x"000008";
                     end if;
                     
            when 4 =>
                     if (hiloWait > 1) then
                        stallNew3    <= '1';
                        EXEstalltype <= EXESTALLTYPE_READLO;
                     else
                        exe_src := x"000010";
                     end if;
                     
            when 5 =>
                     calcResult    := sharedSum(31 downto 0); 
                     if (((calcResult(31) xor value1(31)) and (calcResult(31) xor value2(31))) = '1') then
                        exceptionNew3   <= '1';
                        exceptionCode_3 <= x"C";
                     else
                        EXEresultWriteEnable <= '1';
                     end if;

            when 6 =>
                     calcResult    := sharedSum(31 downto 0); 
                     if (((calcResult(31) xor value1(31)) and (value1(31) xor value2(31))) = '1') then
                        exceptionNew3   <= '1';
                        exceptionCode_3 <= x"C";
                     else
                        EXEresultWriteEnable <= '1';
                     end if;

            when 7 =>
                     if sharedLess = '1' then 
                        exe_src := x"000080";
                     else
                        exe_src := x"000100";
                     end if;  
                   
            when 8 =>
                     if sharedSum(32) = '0' then 
                        exe_src := x"000080";
                     else
                        exe_src := x"000100";
                     end if;   
                     
            when 9 =>
               if (decodeSource2(0) = '1') then
                  if (signed(value1) >= 0) then
                     EXEBranchTaken <= '1';               
                     branch_reference         <= '1';
                  end if;
               else
                  if (signed(value1) < 0) then
                     EXEBranchTaken <= '1';               
                     branch_reference         <= '1';
                  end if;
               end if;
               if (decodeSource2(4 downto 1) = "1000") then
                    EXEresultWriteEnable <= '1';
                    exe_src := x"000004";
                    EXEresultTarget      <= to_unsigned(31, 5);
               end if;
               PCbranch_reference <= pcOld0 + unsigned((resize(signed(decodeImmData), 30) & "00"));
               
            when 10 =>
               PCbranch_reference           <= pcOld0(31 downto 28) & decodeJumpTarget & "00";
               
            when 11 =>
               PCbranch_reference             <= pcOld0(31 downto 28) & decodeJumpTarget & "00";
               
            when 12 =>
               PCbranch_reference             <= pcOld0 + unsigned((resize(signed(decodeImmData), 30) & "00"));
               if (value1 = value2) then
                  EXEBranchTaken    <= '1';               
                  branch_reference            <= '1';
               end if;
            
            when 13 =>
               PCbranch_reference             <= pcOld0 + unsigned((resize(signed(decodeImmData), 30) & "00"));
               if (value1 /= value2) then
                  EXEBranchTaken    <= '1';               
                  branch_reference            <= '1';
               end if;
            
            when 14 =>
               PCbranch_reference             <= pcOld0 + unsigned((resize(signed(decodeImmData), 30) & "00"));
               if (signed(value1) <= 0) then
                  EXEBranchTaken    <= '1';               
                  branch_reference            <= '1';
               end if;
               
            when 15 =>
               PCbranch_reference             <= pcOld0 + unsigned((resize(signed(decodeImmData), 30) & "00"));
               if (signed(value1) > 0) then
                  EXEBranchTaken    <= '1';               
                  branch_reference            <= '1';
               end if;
            
            when 16 =>
               calcResult    := sharedSum(31 downto 0); 
               if (((calcResult(31) xor value1(31)) and (calcResult(31) xor decodeImmData(15))) = '1') then
                  exceptionNew3   <= '1';
                  exceptionCode_3 <= x"C";
               else
                  EXEresultWriteEnable <= '1';
               end if;
            
            when 17 =>
               if sharedLess = '1' then 
                  exe_src := x"000080";
               else
                  exe_src := x"000100";
               end if;
               
            when 18 =>
               if sharedSum(32) = '0' then 
                  exe_src := x"000080";
               else
                  exe_src := x"000100";
               end if;
               
            when 19 =>
               if (cop0_SR(1) = '1' and cop0_SR(28) = '0') then
                  exceptionNew3   <= '1';
                  exceptionCode_3 <= x"B";
               else
                  if (decodeSource1(4) = '1') then
                     case (to_integer(decodeImmData(6 downto 0))) is
                        when 1 | 2 | 4 | 8 =>
                           exceptionNew3   <= '1';
                           exceptionCode_3 <= x"A";

                        when 16 => -- Cop0Op - rfe
                           EXECOP0WriteEnable      <= '1';
                           EXECOP0WriteDestination <= to_unsigned(12, 5);
                           EXECOP0WriteValue       <= cop0_SR(31 downto 4) & cop0_SR(5 downto 2);

                         when others =>
                            -- Reserved COP0 operation: architecturally raise RI
                            -- instead of stopping a full-core simulation.
                            exceptionNew3   <= '1';
                            exceptionCode_3 <= x"A";
                     end case;
                  else
                     case (to_integer(decodeSource1)) is
                     
                        when 0 => -- mfcn
                           EXEresultWriteEnable <= '1';
                           EXElastreadCOP       <= '1';
                           case (to_integer(decodeRD)) is
                              when 16#3# => exe_src := x"000400";
                              when 16#5# => exe_src := x"000400";
                              when 16#6# => exe_src := x"001000";
                              when 16#7# => exe_src := x"000400";
                              when 16#8# => exe_src := x"004000";
                              when 16#9# => exe_src := x"000400";
                              when 16#B# => exe_src := x"000400";
                              when 16#C# => exe_src := x"020000";
                              when 16#D# => exe_src := x"040000";
                              when 16#E# => exe_src := x"080000";
                              when 16#F# => exe_src := x"100000";
                              when others => exe_src := x"200000";
                           end case;

                        when 4 => -- mtcn
                           exeCOP0WriteEnable      <= '1';
                           exeCOP0WriteDestination <= decodeRD;
                           exeCOP0WriteValue       <= value2;
                         
                         when others =>
                            -- Unsupported COP0 rs encoding is a reserved
                            -- instruction, not a simulator-fatal condition.
                            exceptionNew3   <= '1';
                            exceptionCode_3 <= x"A";
                     end case;
                  end if;
               end if;
               
            when 20 =>
               if (cop0_SR(30) = '0') then -- COP2 disabled
                  exceptionNew3   <= '1';
                  exceptionCode_3 <= x"B";
               else
                  if (decodeSource1(4) = '1') then
                     EXEgte_cmdEna <= '1';
                     if (gte_busy = '1' or execute_gte_cmdEna = '1') then
                        stallNew3    <= '1';
                        EXEstalltype <= EXESTALLTYPE_GTECMD;
                     end if;
                  else
                     case (decodeSource1(3 downto 0)) is
                        when x"0" => --mfcn
                           EXEresultWriteEnable <= '1';
                           exe_src := x"400000";
                           EXElastreadCOP       <= '1';
                           if (gte_busy = '1' or gte_cmdEna = '1' or execute_gte_cmdEna = '1' or gte_writeEna = '1') then --gte_cmdEna not needed as will be busy on new request anyway?
                              stallNew3    <= '1';
                              EXEstalltype <= EXESTALLTYPE_GTE;
                           else
                              gte_readEna          <= ce;
                           end if;
                        
                        when x"2" => --cfcn
                           EXEresultWriteEnable <= '1';
                           exe_src := x"400000";
                           EXElastreadCOP       <= '1';
                           if (gte_busy = '1' or gte_cmdEna = '1' or execute_gte_cmdEna = '1' or gte_writeEna = '1') then --gte_cmdEna not needed as will be busy on new request anyway?
                              stallNew3    <= '1';
                              EXEstalltype <= EXESTALLTYPE_GTE;
                           else
                              gte_readEna          <= ce;
                           end if;
                        
                        when x"4" => --mtcn
                           EXEgte_writeEna      <= '1';
                           exe_src := x"800000";
                           if (gte_busy = '1' or execute_gte_cmdEna = '1') then
                              stallNew3    <= '1';
                              EXEstalltype <= EXESTALLTYPE_GTECMD;
                           end if;
                        
                        when x"6" => --cfcn
                           EXEgte_writeEna      <= '1';
                           exe_src := x"800000";
                           if (gte_busy = '1' or execute_gte_cmdEna = '1') then
                              stallNew3    <= '1';
                              EXEstalltype <= EXESTALLTYPE_GTECMD;
                           end if;
                        
                        when others => null;
                     end case;
                  end if;
               end if;
               
            when 21 =>
               if (calcMemAddr(0) = '1') then
                  exceptionNew3    <= '1';
                  exceptionCode_3  <= x"4";
                  EXEReadException <= '1';
               else
                  EXEReadEnable <= '1';
               end if;  

            when 22 =>
               if (calcMemAddr(1 downto 0) /= "00") then
                  exceptionNew3    <= '1';
                  exceptionCode_3  <= x"4";
                  EXEReadException <= '1';
               else
                  EXEReadEnable <= '1';
               end if;  

            when 23 =>
               if (calcMemAddr(0) = '1') then
                  exceptionNew3    <= '1';
                  exceptionCode_3  <= x"4";
                  EXEReadException <= '1';
               else
                  EXEReadEnable <= '1';
               end if; 
               
            when 24 =>
               case (to_integer(calcMemAddr(1 downto 0))) is 
                  when 0 => EXEMemWriteMask <= "0001";  
                  when 1 => EXEMemWriteMask <= "0010";    
                  when 2 => EXEMemWriteMask <= "0100";    
                  when 3 => EXEMemWriteMask <= "1000";    
                  when others => null;
               end case;

            when 25 =>
               if (calcMemAddr(1) = '1') then
                  
                  EXEMemWriteMask <= "1100";
               else
                  
                  EXEMemWriteMask <= "0011";
               end if;
               if (calcMemAddr(0) = '1') then
                  exceptionNew3        <= '1';
                  exceptionCode_3      <= x"5";
                  EXEMemWriteException <= '1';
               else
                  EXEMemWriteEnable <= '1';
               end if;
               
            when 26 =>
               case (to_integer(calcMemAddr(1 downto 0))) is 
                  when 0 => EXEMemWriteMask <= "0001"; 
                  when 1 => EXEMemWriteMask <= "0011"; 
                  when 2 => EXEMemWriteMask <= "0111"; 
                  when 3 => EXEMemWriteMask <= "1111"; 
                  when others => null;
               end case;

            when 27 =>
               if (calcMemAddr(1 downto 0) /= "00") then
                  exceptionNew3        <= '1';
                  exceptionCode_3      <= x"5";
                  EXEMemWriteException <= '1';
               else
                  EXEMemWriteEnable <= '1';
               end if;
               
            when 28 =>
               case (to_integer(calcMemAddr(1 downto 0))) is 
                  when 0 => EXEMemWriteMask <= "1111"; 
                  when 1 => EXEMemWriteMask <= "1110"; 
                  when 2 => EXEMemWriteMask <= "1100"; 
                  when 3 => EXEMemWriteMask <= "1000"; 
                  when others => null;
               end case;
            
            when 29 =>
               if (cop0_SR(30) = '0') then -- COP2 disabled
                  exceptionNew3   <= '1';
                  exceptionCode_3 <= x"B";
               else
                  EXEGTeReadEnable <= '1';
                  EXELoadType      <= LOADTYPE_DWORD;
                  EXEReadEnable    <= '1';
                  if (gte_busy = '1' or execute_gte_cmdEna = '1') then
                     stallNew3    <= '1';
                     EXEstalltype <= EXESTALLTYPE_GTECMD;
                  end if;
               end if;                        
               
            when 30 =>
               if (cop0_SR(30) = '0') then -- COP2 disabled
                  exceptionNew3   <= '1';
                  exceptionCode_3 <= x"B";
               else
                  EXEMemWriteEnable <= '1';
                  exe_src := x"400000";
                  if (gte_busy = '1' or execute_gte_cmdEna = '1' or gte_writeEna = '1') then
                     stallNew3    <= '1';
                     EXEstalltype <= EXESTALLTYPE_GTE;
                  else
                     gte_readEna  <= ce;
                  end if;
               end if; 
               
            when others =>
               exceptionNew3 <= '1';
               exceptionCode_3 <= x"A";
         end case;
         end if;
             
      end if;
      
      -- cpu-result-select: the one result assignment
      if pocket_urom_ctl(34) = '1' then exe_lb := value2;
      else exe_lb := x"0000" & decodeImmData; end if;
      exe_lop := unsigned(pocket_urom_ctl(37 downto 36));
      case (exe_lop) is
         when "00" => exe_logic := value1 and exe_lb;
         when "01" => exe_logic := value1 or exe_lb;
         when "10" => exe_logic := value1 xor exe_lb;
         when others => exe_logic := value1 nor exe_lb;
      end case;
      EXEresultData <= (resultData and pocket_mask32(exe_src(0))) or
                       (sharedShift and pocket_mask32(exe_src(1))) or
                       (PC and pocket_mask32(exe_src(2))) or
                       (hi and pocket_mask32(exe_src(3))) or
                       (lo and pocket_mask32(exe_src(4))) or
                       (sharedSum(31 downto 0) and pocket_mask32(exe_src(5))) or
                       (exe_logic and pocket_mask32(exe_src(6))) or
                       (unsigned'(31 downto 1 => '0') & exe_src(7)) or
                       ((decodeImmData & x"0000") and pocket_mask32(exe_src(9))) or
                       (pocket_cop0_cfg_value and pocket_mask32(exe_src(10))) or
                       (cop0_JUMPDEST and pocket_mask32(exe_src(12))) or
                       (cop0_BADVADDR and pocket_mask32(exe_src(14))) or
                       (cop0_SR and pocket_mask32(exe_src(17))) or
                       (cop0_CAUSE and pocket_mask32(exe_src(18))) or
                       (cop0_EPC and pocket_mask32(exe_src(19))) or
                       (cop0_PRID and pocket_mask32(exe_src(20))) or
                       (gte_readData and pocket_mask32(exe_src(22))) or
                       (value2 and pocket_mask32(exe_src(23)));
   end process;
   
   ss_out( 3)               <= std_logic_vector(cop0_BPC);                   
   ss_out( 4)               <= (others => '0');                   
   ss_out( 5)               <= std_logic_vector(cop0_JUMPDEST);              
   ss_out( 6)               <= std_logic_vector(cop0_DCIC);                  
   ss_out( 8)               <= (others => '0');                  
   ss_out( 9)               <= std_logic_vector(cop0_BPCM);                  
   ss_out(10)               <= std_logic_vector(cop0_SR);                    
   ss_out(11)               <= std_logic_vector(cop0_CAUSE);                 
   ss_out(12)               <= std_logic_vector(cop0_EPC);                   
   ss_out(13)               <= std_logic_vector(cop0_PRID);  
   
   ss_out(16) <= std_logic_vector(opcode2);
   --ss_out(21) <= std_logic_vector(pcOld2);
   
   ss_out(24)(13)           <= blockLoadforward;           
    
   ss_out(41)(24)           <= executeException;          
   ss_out(41)(20)           <= resultWriteEnable;          
   executeMemWriteData <= resultData;
   execute_gte_writeData <= resultData;
   -- synthesis translate_off
   process(clk1x)
   begin
      if rising_edge(clk1x) then
         if reset = '1' then
            assert ss_in(33) = ss_in(35) and ss_in(33) = ss_in(57)
               report "Pocket production reset requires common stage-three payload" severity failure;
         elsif ce = '1' then
            assert not (executeMemWriteEnable = '1' and resultWriteEnable = '1')
               report "Pocket stage-three store/result lane conflict" severity failure;
            assert not (execute_gte_writeEna = '1' and (resultWriteEnable = '1' or executeMemWriteEnable = '1'))
               report "Pocket stage-three GTE write lane conflict" severity failure;
         end if;
      end if;
   end process;
   -- synthesis translate_on
   ss_out(33)               <= std_logic_vector(resultData);                 
   ss_out(40)(4 downto 0)   <= std_logic_vector(resultTarget);               
   ss_out(41)(27)           <= executeBranchdelaySlot;     
   ss_out(41)(26)           <= executeBranchTaken;         
   ss_out(35)               <= std_logic_vector(executeMemWriteData);        
   ss_out(40)(19 downto 16) <= executeMemWriteMask;        
   ss_out(36)               <= std_logic_vector(executeMemWriteAddr);        
   ss_out(41)(23)           <= executeMemWriteEnable;      
   ss_out(41)(18 downto 16) <= std_logic_vector(to_unsigned(CPU_LOADTYPE'POS(executeLoadType), 3));       
   ss_out(34)               <= std_logic_vector(executeReadAddress);        
   ss_out(41)(21)           <= executeReadEnable;          
   ss_out(41)(25)           <= executeCOP0WriteEnable;     
   ss_out(40)(28 downto 24) <= std_logic_vector(executeCOP0WriteDestination);
   ss_out(37)               <= std_logic_vector(executeCOP0WriteValue);      
                
   ss_out(1)                <= std_logic_vector(hi);                         
   ss_out(2)                <= std_logic_vector(lo);                         

   ss_out(41)(22)           <= executeGTEReadEnable;       
   ss_out(40)(12 downto 8)  <= std_logic_vector(executeGTETarget);           

   ss_out(59)(5 downto 0)   <= std_logic_vector(execute_gte_writeAddr);      
   ss_out(57)               <= std_logic_vector(execute_gte_writeData);      
   ss_out(59)(8)            <= execute_gte_writeEna;       
                     
   ss_out(58)               <= std_logic_vector(execute_gte_cmdData);        
   ss_out(59)(9)            <= execute_gte_cmdEna;   
   
   ss_out(59)(10)           <= execute_lastreadCOP;         
   
   process (clk1x)
   begin
      if (rising_edge(clk1x)) then
         if (reset = '1') then
         
            stall3                        <= '0';
            
            cop0_BPC                      <= unsigned(ss_in(3));
            cop0_JUMPDEST                 <= unsigned(ss_in(5));
            cop0_DCIC                     <= unsigned(ss_in(6));
            cop0_BPCM                     <= unsigned(ss_in(9));
            cop0_SR                       <= unsigned(ss_in(10));
            cop0_CAUSE                    <= unsigned(ss_in(11));
            cop0_EPC                      <= unsigned(ss_in(12));
            cop0_PRID                     <= unsigned(ss_in(13)); -- x"00000002";
                       
            --pcOld2                        <= unsigned(ss_in(21));
            opcode2                       <= unsigned(ss_in(16));
                        
            blockLoadforward              <= ss_in(24)(13);
                  
            executeException              <= ss_in(41)(24);
            resultWriteEnable             <= ss_in(41)(20);
            resultData                    <= unsigned(ss_in(33));
            resultTarget                  <= unsigned(ss_in(40)(4 downto 0));
            executeBranchdelaySlot        <= ss_in(41)(27);
            executeBranchTaken            <= ss_in(41)(26);
            executeMemWriteMask           <= ss_in(40)(19 downto 16);

            executeMemWriteEnable         <= ss_in(41)(23);
            executeLoadType               <= CPU_LOADTYPE'VAL(to_integer(unsigned(ss_in(41)(18 downto 16))));
            executeReadAddress            <= unsigned(ss_in(34));
            executeReadEnable             <= ss_in(41)(21);
            executeCOP0WriteEnable        <= ss_in(41)(25);
            executeCOP0WriteDestination   <= unsigned(ss_in(40)(28 downto 24));
            executeCOP0WriteValue         <= unsigned(ss_in(37));
            hiloWait                      <= 0;
            
            hi                            <= unsigned(ss_in(1));
            lo                            <= unsigned(ss_in(2));
            
            executeStalltype              <= EXESTALLTYPE_NONE;
            
            executeGTEReadEnable          <= ss_in(41)(22);
            executeGTETarget              <= unsigned(ss_in(40)(12 downto 8));
            
            execute_gte_writeAddr         <= unsigned(ss_in(59)(5 downto 0));
            execute_gte_writeEna          <= ss_in(59)(8);
                                   
            execute_gte_cmdData           <= unsigned(ss_in(58));
            execute_gte_cmdEna            <= ss_in(59)(9);
            
            execute_lastreadCOP           <= ss_in(59)(10);
            
         elsif (ce = '1') then
            
            -- mul/div calc/wait
            if (hiloWait > 0) then
               hiloWait <= hiloWait - 1;
               if (hiloWait = 1) then
                  case (executeStalltype) is
                     when EXESTALLTYPE_READHI => resultData <= hi; stall3 <= '0'; executeStalltype <= EXESTALLTYPE_NONE;
                     when EXESTALLTYPE_READLO => resultData <= lo; stall3 <= '0'; executeStalltype <= EXESTALLTYPE_NONE;
                     when others => null;
                  end case;
               end if;
            end if;
            
            if hilocalc = HILOCALC_MULT then mulSigned <= '1'; else mulSigned <= '0'; end if;
            mulResult <= signed((mul1(31) and mulSigned) & std_logic_vector(mul1)) *
                         signed((mul2(31) and mulSigned) & std_logic_vector(mul2));
            
            if (hiloWait = 2) then
               case (hilocalc) is
                  when HILOCALC_MULT | HILOCALC_MULTU => hi <= unsigned(mulResult(63 downto 32)); lo <= unsigned(mulResult(31 downto 0));
                  when HILOCALC_DIV   => hi <=  unsigned(DIVremainder(31 downto  0)); lo <=   unsigned(DIVquotient(31 downto 0));
                  when HILOCALC_DIVU  => hi <=  unsigned(DIVremainder(31 downto  0)); lo <=   unsigned(DIVquotient(31 downto 0));
                  when HILOCALC_DIV0  => hi <=           DIV0remainder;               lo <=            DIV0quotient;
               end case;
            end if;
            
            -- GTE
            if (executeStalltype = EXESTALLTYPE_GTE and gte_readEna = '1') then
               resultData          <= gte_readData;
               stall3              <= '0';
               executeStalltype    <= EXESTALLTYPE_NONE;
            end if;
            
            if (executeStalltype = EXESTALLTYPE_GTECMD and gte_busy = '0') then
               stall3              <= '0';
               executeStalltype    <= EXESTALLTYPE_NONE;
            end if;
               
            if (stall = 0) then
            
               if (exception(4 downto 2) > 0) then
               
                  executeException              <= '1';
                                                
                  stall3                        <= '0';
                     
                  resultWriteEnable             <= '0';
                  executeReadEnable             <= '0';
                  executeMemWriteEnable         <= '0';
                  executeGTEReadEnable          <= '0';
                  executeCOP0WriteEnable        <= '0';
                  
                  executeStalltype              <= EXESTALLTYPE_NONE;
                        
               else     
               
-- synthesis translate_off
                  pcOld2                        <= pcOld1;
-- synthesis translate_on
                     
                  executeException              <= decodeException;
                  opcode2                       <= opcode1;
                        
                  stall3                        <= stallNew3;
                        
                  -- from calculation     
                  resultWriteEnable             <= EXEresultWriteEnable;
                        
                  resultData                    <= EXEresultData;    
                  resultTarget                  <= EXEresultTarget;
                        
                  executeBranchdelaySlot        <= EXEBranchdelaySlot;
                  executeBranchTaken            <= EXEBranchTaken;       
      
                  executeMemWriteMask           <= EXEMemWriteMask;             

                  executeMemWriteEnable         <= EXEMemWriteEnable;  

                  executeLoadType               <= EXELoadType;   
                  executeReadAddress            <= EXEMemAddr;
                  executeReadEnable             <= EXEReadEnable; 
                  
                  executeGTEReadEnable          <= EXEGTeReadEnable;
                  executeGTETarget              <= decodeSource2;

                  executeCOP0WriteEnable        <= EXECOP0WriteEnable;     
                  executeCOP0WriteDestination   <= EXECOP0WriteDestination;
                  executeCOP0WriteValue         <= EXECOP0WriteValue; 

                  executeStalltype              <= EXEstalltype; 

                  execute_gte_writeAddr         <= EXEgte_writeAddr;
                  execute_gte_writeEna          <= EXEgte_writeEna;

                  execute_gte_cmdData           <= EXEgte_cmdData;
                  execute_gte_cmdEna            <= EXEgte_cmdEna;  

                  execute_gte_readAddr          <= decode_gte_readAddr;  
                  execute_lastreadCOP           <= EXElastreadCOP;              

                  if (EXECOP0WriteEnable = '1') then
                     case (to_integer(EXECOP0WriteDestination)) is
                        when 16#3# => cop0_BPC   <= EXECOP0WriteValue;
                        when 16#7# => cop0_DCIC  <= EXECOP0WriteValue and x"FF80F03F";
                        when 16#B# => cop0_BPCM  <= EXECOP0WriteValue;
                        when 16#C# => cop0_SR    <= EXECOP0WriteValue and x"F27FFF3F";
                        when 16#D# => cop0_CAUSE <= EXECOP0WriteValue and x"00000300";
                        when others => null;
                     end case;
                  end if;
                  
                  if (executeException = '1') then
                     cop0_SR        <= exception_SR;
                     cop0_CAUSE     <= exception_CAUSE;
                     cop0_EPC       <= exception_EPC;  
                     cop0_JUMPDEST  <= exception_JMP;  
                  end if;
                  
                  cop0_CAUSE(10) <= irqRequest;

                  blockLoadforward <= '0';
                  if (executeReadEnable = '1' and EXEReadEnable = '1' and EXEGTeReadEnable = '0' and resultTarget = EXEresultTarget) then
                     blockLoadforward <= '1';
                  end if;                 
                  
                  -- new mul/div. FAST_MATH=1 bypasses the real-PSX cycle pacing
                  -- (7-14 cycles for MULT, 37 for DIV) by setting hiloWait to its
                  -- minimum runnable value (2 â€” enough for the existing decode of
                  -- "if hiloWait=2 store result" then "if hiloWait=1 clear stall").
                  if (EXEcalcMULT = '1') then
                     hilocalc <= HILOCALC_MULT;
                     mul1     <= value1;
                     mul2     <= value2;
                     if (FAST_MATH = '1') then hiloWait <= 2;
                     elsif (value1(31 downto 11) = 0 or value1(31 downto 11) = 16#1FFFFF#) then hiloWait <= 7;
                     elsif (value1(31 downto 20) = 0 or value1(31 downto 20) = 16#FFF#)    then hiloWait <= 10;
                     else  hiloWait <= 14;
                     end if;
                  end if;

                  if (EXEcalcMULTU = '1') then
                     hilocalc <= HILOCALC_MULTU;
                     mul1     <= value1;
                     mul2     <= value2;
                     if (FAST_MATH = '1') then hiloWait <= 2;
                     elsif (value1(31 downto 11) = 0) then hiloWait <= 7;
                     elsif (value1(31 downto 20) = 0) then hiloWait <= 10;
                     else  hiloWait <= 14;
                     end if;
                  end if;

                  if (EXEcalcDIV = '1') then
                     if (FAST_MATH = '1') then hiloWait <= 2; else hiloWait <= 37; end if;
                     if (value2 = 0) then
                        hilocalc      <= HILOCALC_DIV0;
                        DIV0remainder <= value1;
                        if (signed(value1) >= 0) then
                           DIV0quotient <= (others => '1');
                        else
                           DIV0quotient <= x"00000001";
                        end if;
                     elsif (value1 = x"80000000" and value2 = x"FFFFFFFF") then
                        hilocalc      <= HILOCALC_DIV0;
                        DIV0quotient  <= x"80000000";
                        DIV0remainder <= (others => '0');
                     else
                        hilocalc    <= HILOCALC_DIV;
                        --DIVstart    <= '1';
                        --DIVdividend <= resize(signed(value1), 33);
                        --DIVdivisor  <= resize(signed(value2), 33);
                     end if;
                  end if;
                  
                  if (EXEcalcDIVU = '1') then
                     if (FAST_MATH = '1') then hiloWait <= 2; else hiloWait <= 37; end if;
                     if (value2 = 0) then
                        hilocalc      <= HILOCALC_DIV0;
                        DIV0remainder <= value1;
                        DIV0quotient  <= (others => '1');
                     else
                        hilocalc    <= HILOCALC_DIVU;
                        --DIVstart    <= '1';
                        --DIVdividend <= '0' & signed(value1);
                        --DIVdivisor  <= '0' & signed(value2);
                     end if;
                  end if;
                  
                  if (EXEhiUpdate = '1') then hi <= value1; end if;
                  if (EXEloUpdate = '1') then lo <= value1; end if;
                  
               end if;
               
               
            end if;

         end if;
         
      end if;
   end process;
   
   DIVstart    <= '1' when (reset = '0' and ce = '1' and stall = 0 and exception(4 downto 2) = 0 and (EXEcalcDIV = '1' or EXEcalcDIVU = '1')) else '0';
   DIVdividend <= resize(signed(value1), 33) when (EXEcalcDIV = '1') else '0' & signed(value1);
   DIVdivisor  <= resize(signed(value2), 33) when (EXEcalcDIV = '1') else '0' & signed(value2);
   
   
--##############################################################
--############################### stage 4
--##############################################################
   
   
   -- scratchpad ###############################################
   -- PR2 fixed-reset CPU: the two pipeline address latches have identical
   -- enables and the store one merely clears the low two bits.
   executeMemWriteAddr <= executeReadAddress(31 downto 2) & "00";
   -- synthesis translate_off
   process (clk1x)
   begin
      if rising_edge(clk1x) and reset = '1' then
         assert unsigned(ss_in(36)) = (unsigned(ss_in(34)(31 downto 2)) & "00")
           report "PR2 compact addresses require reset-only CPU state" severity failure;
      end if;
   end process;
   -- synthesis translate_on
   scratchpad_address_a <= std_logic_vector(SS_Adr(7 downto 0)) when (SS_wren_SCP = '1' or SS_rden_SCP = '1') else std_logic_vector(executeMemWriteAddr(9 downto 2));
   scratchpad_data_a    <= SS_DataWrite                         when (SS_wren_SCP = '1') else std_logic_vector(executeMemWriteData);
   
   scratchpad_address_b <= std_logic_vector(executeReadAddress(9 downto 2));
   
   gscratchpad: for i in 0 to 3 generate
   begin
      icache: entity work.dpram
      generic map ( addr_width => 8, data_width => 8)
      port map
      (
         clock_a     => clk1x,
         clken_a     => ce or SS_wren_SCP or SS_rden_SCP,
         address_a   => scratchpad_address_a,
         data_a      => scratchpad_data_a((8*i) + 7 downto (8*i)),
         wren_a      => scratchpad_wren_a(i),
         q_a         => scratchpad_q_a((8*i) + 7 downto (8*i)),
         
         clock_b     => clk2x,
         address_b   => scratchpad_address_b,
         data_b      => x"00",
         wren_b      => '0',
         q_b         => scratchpad_q_b((8*i) + 7 downto (8*i))
      );
   end generate; 
   
   scratchpad_dataread <= unsigned(scratchpad_q_b);
   
   
   -- PR2 production D-cache is forced OFF at the platform ports.
   -- This formerly allocated a 16K x 32 shadow cache just to collect debug telemetry.
   -- synthesis translate_off
   assert TURBO_CACHE = '0' and TURBO_CACHE50 = '0'
      report "PR2 production no-shadow profile requires data cache disabled" severity failure;
   -- synthesis translate_on
   -- P082 data cache ##########################################################
   -- Write-through.  Lines are looked up at the CPU's registered RAM address, the
   -- block RAM is read inside the same clk1x cycle (mid-cycle clk2x edge), exactly like the
   -- scratchpad.  Every way RAM can change is followed: CPU stores (cached and
   -- uncached mirrors), DMA writes (line dropped) and finished loads (line filled).
   -- A load that overlaps any write is never kept.  A DMA write in the same cycle
   -- as a CPU store cannot share the one write port, so that case empties the cache.
   dc_store   <= '1' when (mem4_request = '1' and mem4_rnw = '0' and executeReadAddress(28 downto 23) = 0) else '0';
   dc_fill    <= '1' when (mem_done = '1' and ram_done = '1' and memoryMuxStage4 = '1' and dc_cancel = '0' and
                           writebackReadAddress(28 downto 23) = 0 and writebackReadAddress(31 downto 29) /= "101") else '0';
   dc_match   <= '1' when (dc_clr(12) = '1' and dc_tag_q = '1' & std_logic_vector(executeReadAddress(22 downto 14))) else '0';
   dc_waddr   <= "000000000" & std_logic_vector(dc_clr(11 downto 0)) when (dc_clr(12) = '0') else
                 dma_cache_Adr(22 downto 2)                         when (dma_cache_write = '1') else
                 std_logic_vector(executeReadAddress(22 downto 2))   when (dc_store = '1') else
                 std_logic_vector(writebackReadAddress(22 downto 2));
   dc_wdata   <= mem4_dataWrite when (dc_store = '1') else ram_dataRead;
   dc_be      <= executeMemWriteMask when (dc_store = '1') else "1111";
   dc_we      <= '1' when (dc_clr(12) = '0' or dma_cache_write = '1' or dc_fill = '1' or
                           (dc_store = '1' and (executeMemWriteMask = "1111" or dc_match = '1'))) else '0';
   -- 0x7E8E8-0x7E8F7 is also written from outside the CPU/DMA path: never kept
   dc_special <= '1' when (dc_waddr(20 downto 1) = std_logic_vector(to_unsigned(16#0FD1D#,20)) or
                           dc_waddr(20 downto 1) = std_logic_vector(to_unsigned(16#0FD1E#,20))) else '0';
   dc_tag_d   <= (dc_clr(12) and not dma_cache_write and not dc_special) & dc_waddr(20 downto 12);
   dctag : entity work.cpu_agent_sdp
   generic map (addr_width => 12, data_width => 10)
   port map (
      clock_a => clk1x, address_a => dc_waddr(11 downto 0), data_a => dc_tag_d, wren_a => dc_we, q_a => open,
      clock_b => clk2x, address_b => std_logic_vector(executeReadAddress(13 downto 2)),
      data_b => (others => '0'), wren_b => '0', q_b => dc_tag_q
   );
   gdcdata : for i in 0 to 3 generate
      dcdata : entity work.cpu_agent_sdp
      generic map (addr_width => 12, data_width => 8)
      port map (
         clock_a => clk1x, address_a => dc_waddr(11 downto 0), data_a => dc_wdata(8*i+7 downto 8*i),
         wren_a => dc_we and dc_be(i), q_a => open,
         clock_b => clk2x, address_b => std_logic_vector(executeReadAddress(13 downto 2)),
         data_b => (others => '0'), wren_b => '0', q_b => dc_q(8*i+7 downto 8*i)
      );
   end generate;
   process (clk1x)
   begin
      if (rising_edge(clk1x)) then
         if (reset = '1' or (dma_cache_write = '1' and dc_store = '1')) then
            dc_clr <= (others => '0');
         elsif (dc_clr(12) = '0') then
            dc_clr <= dc_clr + 1;
         end if;
         if (dma_cache_write = '1' or dc_store = '1' or dc_clr(12) = '0') then
            dc_cancel <= '1';
         elsif (mem4_request = '1' and mem4_rnw = '1') then
            dc_cancel <= '0';
         end if;
      end if;
   end process;
   -- synthesis translate_off
   dc_sim_load <= '1' when (ce = '1' and exception(4 downto 3) = 0 and stall = 0 and executeReadEnable = '1' and
                            executeReadAddress(28 downto 23) = 0 and executeReadAddress(31 downto 29) /= "101") else '0';
   ichk : dc_check
   port map (clk => clk1x, load => dc_sim_load, hit => dc_match, store => dc_store and ce, dma => dma_cache_write, fill => dc_fill, pend => mem4_pending,
             clr => not dc_clr(12), raddr => std_logic_vector(executeReadAddress), q => dc_q, wdata => mem4_dataWrite, dmadata => dma_cache_data,
             filldata => ram_dataRead, be => executeMemWriteMask, dmaaddr => dma_cache_Adr);
   -- synthesis translate_on
   dcache_read_hit  <= dc_match;
   dcache_read_data <= dc_q;
   dbg_shadow <= (others => '0');
   
   -- stage 4 processes ########################################
   
   spad_cache_dataread <= scratchpad_dataread when ((executeReadAddress(31 downto 29) = 0 or executeReadAddress(31 downto 29) = 4) and executeReadAddress(28 downto 10) = 16#7E000#) else
                          unsigned(dcache_read_data);
   
   process (stall, exception, executeMemWriteEnable, executeMemWriteAddr, executeMemWriteData, cop0_SR, CACHECONTROL, stall4, executeReadEnable, executeReadAddress, executeLoadType, executeMemWriteMask, 
            SS_wren_SCP, SS_rden_SCP, mem_fifofull, executeCOP0WriteEnable, executeCOP0WriteDestination, executeCOP0WriteValue, dcache_read_hit, TURBO_CACHE, writebackGTEReadEnable,
            mem_done, memoryMuxStage4, mem4_pending, lateReadReqDone, exceptionNew, EXEReadEnable, EXEMemWriteEnable)
      variable skipmem : std_logic;
   begin
   
      mem4_request   <= '0';
      stallNew4      <= stall4;
      
      WBCACHECONTROL <= CACHECONTROL;
      
      mem4_address   <= executeMemWriteAddr;
      mem4_rnw       <= '1';
      mem4_dataWrite <= std_logic_vector(executeMemWriteData);
      mem4_reqsize   <= "10";
      
      WBinvalidateCacheEna  <= '0';
      WBinvalidateCacheLine <= executeMemWriteAddr(11 downto 4);
      
      scratchpad_wren_a    <= "0000";
      
      -- ############
      -- stall handling for data load pipeline
      -- ############
      if (mem4_pending = '1') then
         -- unstalling possible after read request has been sent, but only if next command is no read/write and data is not going to GTE
         if (lateReadReqDone = '1' and executeReadEnable = '0' and writebackGTEReadEnable = '0' and executeMemWriteEnable = '0') then 
            stallNew4 <= '0';
         end if;
         
         -- stall when exception happens next
         if (exceptionNew /= 0) then
            stallNew4 <= '1';
         end if;
         
         -- stall when next action would be a read/write request
         if (EXEReadEnable = '1' or EXEMemWriteEnable = '1') then
            stallNew4 <= '1';
         end if;
         
         -- stall when GTE would be accessed ?
         --if (EXEgte_writeEna = '1' or EXEgte_cmdEna = '1') then
         --   stallNew4 <= '1';
         --end if;
         
         -- must stall for 1 cycle when data is received to have a spot in register write
         if (mem_done = '1' and memoryMuxStage4 = '1' and writebackGTEReadEnable = '0') then 
            stallNew4   <= '1';
         end if;
      end if;
      
      -- ############
      -- Load/Store
      -- ############
      
      if (exception(4 downto 3) = 0 and stall = 0) then
      
         if (executeMemWriteEnable = '1') then
            skipmem := '0';
         
            case (to_integer(unsigned(executeMemWriteAddr(31 downto 29)))) is
            
               when 0 | 4 => -- cached
                  if (cop0_SR(16) = '1') then -- cache isolation
                     skipmem               := '1';
                     WBinvalidateCacheEna  <= '1';
                  end if;
                  
                  if (executeMemWriteAddr(28 downto 10) = 16#7E000#) then -- scratchpad
                     skipmem := '1';
                     scratchpad_wren_a <= executeMemWriteMask;
                  end if;
                  
               when 6 | 7 => -- KSEG2
                  skipmem := '1';
                  if (executeMemWriteAddr = x"FFFE0130") then
                     WBCACHECONTROL <= executeMemWriteData;
                  end if;
               
               when others => null;
               
            end case;
            
            if (skipmem = '0') then
               mem4_request   <= '1';
               mem4_address   <= executeMemWriteAddr;
               mem4_rnw       <= '0';
               mem4_dataWrite <= std_logic_vector(executeMemWriteData);
               stallNew4      <= mem_fifofull;
            end if;
         
         end if;
         
        if (executeReadEnable = '1') then

            case (executeLoadType) is
               when LOADTYPE_SBYTE => mem4_reqsize <= "00";
               when LOADTYPE_SWORD => mem4_reqsize <= "01";
               when LOADTYPE_LEFT  => mem4_reqsize <= "10"; 
               when LOADTYPE_DWORD => mem4_reqsize <= "10";
               when LOADTYPE_BYTE  => mem4_reqsize <= "00"; 
               when LOADTYPE_WORD  => mem4_reqsize <= "01"; 
               when LOADTYPE_RIGHT => mem4_reqsize <= "10";
            end case;

            if ((executeReadAddress(31 downto 29) = 0 or executeReadAddress(31 downto 29) = 4) and executeReadAddress(28 downto 10) = 16#7E000#) then
               --report "scratchpad access" severity failure;
            elsif (executeReadAddress(28 downto 23) = 0 and executeReadAddress(31 downto 29) /= "101" and dcache_read_hit = '1') then
               -- cache hit
            elsif (executeReadAddress = x"FFFE0130") then
               -- cachecontrol
            else 
               mem4_request   <= '1';
               mem4_address   <= executeReadAddress;
               if (executeLoadType = LOADTYPE_LEFT or executeLoadType = LOADTYPE_RIGHT) then 
                  mem4_address(1 downto 0) <= "00";
               end if;
               mem4_rnw       <= '1';
               stallNew4      <= '1';
            end if;
         
         end if;
         
      end if;
      
      -- savestate scratchpad handling
      if (SS_wren_SCP = '1') then
         scratchpad_wren_a     <= "1111";
      end if;
      
      if (SS_rden_SCP = '1') then
         scratchpad_wren_a <= "0000";
      end if;
      
   end process;
   
   --ss_out(22)               <= std_logic_vector(pcOld3);                     
   --ss_out(17)               <= std_logic_vector(opcode3);                                     
                                                 
   ss_out(56)               <= std_logic_vector(CACHECONTROL);               
                                             
   ss_out(47)(4 downto 0)   <= std_logic_vector(writebackTarget);            
   ss_out(42)               <= std_logic_vector(writebackData);              
   ss_out(47)(24)           <= writebackWriteEnable;       

   ss_out(47)(26)           <= writebackException;         
                    
   ss_out(47)(30)           <= writebackGTEReadEnable;     
   ss_out(48)(5 downto 0)   <= std_logic_vector(WBgte_writeAddr);          
   
   process (clk1x)
      variable dataReadData : unsigned(31 downto 0);
      variable oldData      : unsigned(31 downto 0);
   begin
      if (rising_edge(clk1x)) then
      
         if (ce = '1') then
            gte_writeEna  <= '0';
            gte_cmdEna    <= '0';
         end if;
      
         if (reset = '1') then
         
            stall4                           <= '0';
                              
            --pcOld3                           <= unsigned(ss_in(22));
            --opcode3                          <= unsigned(ss_in(17));
                              
            CACHECONTROL                     <= unsigned(ss_in(56));
                        
            writebackTarget                  <= unsigned(ss_in(47)(4 downto 0));
            writebackData                    <= unsigned(ss_in(42));
            writebackWriteEnable             <= ss_in(47)(24);
         
            writebackInvalidateCacheEna      <= '0'; -- todo: only used in BIOS?
            
            writebackException               <= ss_in(47)(26);
            
            writebackGTEReadEnable           <= ss_in(47)(30);
            WBgte_writeAddr                  <= unsigned(ss_in(48)(5 downto 0));
            
            gte_writeEna                     <= '0';
            gte_cmdEna                       <= '0';
            
            lateReadWrite                    <= '0';
            lateReadBypass                   <= '0';
            lateReadReqDone                  <= '0';
            
         elsif (ce = '1') then
         
            stall4         <= stallNew4;
            dataReadData   := unsigned(mem_dataRead);
            oldData        := writebackData;
            
            writebackInvalidateCacheEna  <= WBinvalidateCacheEna; 
            writebackInvalidateCacheLine <= WBinvalidateCacheLine;   
            
            if (lateReadBypass = '1' and stall4 = '0') then
               lateReadRam <= '0';
            end if;
            
            lateReadReqDone <= '0';
            if (mem4_request = '1' and mem4_rnw = '1') then
               lateReadReqDone <= '1';

               -- need to compensate for timing in original design on back to back reads:
               -- this is due to unclear reason why the original design is slower here than it could be
               if (lateReadBypass = '1') then
                  -- one additional wait cycle if target of first read is to be used after second read
                  if ((decodeReqSource1 = '1' and decodeSource1 = lateReadTarget) or (decodeReqSource2 = '1' and decodeSource2 = lateReadTarget)) then
                     lateReadStall <= not TURBO;
                  end if;
                  -- one additional wait cycle if target of both reads is the same and goes to ram
                  if (resultTarget = lateReadTarget and executeReadAddress(28 downto 0) < 16#800000# and lateReadRam = '1') then
                     lateReadStall <= not TURBO;
                  end if;
               end if;
               if (executeReadAddress(28 downto 0) < 16#800000#) then
                  lateReadRam <= '1';
               end if;
            end if;
            
            if (resultWriteEnable = '1' and mem4_pending = '1' and resultTarget = lateReadTarget) then
               lateReadWriteAfterWrite <= '1';
            end if;
            
            
            if (stall = 0) then
            
               lateReadBypass <= '0';

               if (exception(4 downto 3) > 0) then
               
                  writebackException           <= '1'; 
                  
               else
-- synthesis translate_off
                  pcOld3                       <= pcOld2;
                  opcode3                      <= opcode2;
-- synthesis translate_on
               
                  writebackTarget              <= resultTarget;
                  writebackData                <= resultData;
                  
                  writebackException           <= executeException;
                           
                  CACHECONTROL                 <= WBCACHECONTROL;
                  
                  writebackGTEReadEnable       <= executeGTEReadEnable;
                  WBgte_writeAddr              <= '0' & executeGTETarget;
                  
                  oldData := resultData;
                  if (lateReadTarget = resultTarget and lateReadBypass = '1') then
                     oldData := lateReadData;
                  elsif (writebackTarget = resultTarget and writebackWriteEnable = '1') then
                     oldData := writebackData;
                  end if;
                  
                  writebackWriteEnable <= '0';
                  if (executeReadEnable = '1') then
                     if (((executeReadAddress(31 downto 29) = 0 or executeReadAddress(31 downto 29) = 4) and executeReadAddress(28 downto 10) = 16#7E000#) or -- scratchpad read
                        (executeReadAddress(28 downto 23) = 0 and executeReadAddress(31 downto 29) /= "101" and dcache_read_hit = '1')) then -- data cache read
                        if (executeGTEReadEnable = '1') then
                           gte_writeAddr <= '0' & executeGTETarget;
                           gte_writeData <= spad_cache_dataread;
                           gte_writeEna  <= '1';
                        else
                           writebackWriteEnable <= '1';

                           writebackData <= pocket_load_lane(spad_cache_dataread, oldData,
                                                               executeReadAddress(1 downto 0), executeLoadType, true);

                        end if;
                     elsif (executeReadAddress = x"FFFE0130") then
                        writebackWriteEnable <= '1';
                        writebackData        <= CACHECONTROL;
                     else
                        writebackLoadType       <= executeLoadType;
                        writebackReadAddress    <= executeReadAddress;
                        lateReadTarget          <= resultTarget;
                        lateReadOldData         <= oldData;
                        lateReadWriteAfterWrite <= '0';
                     end if;
                  else
                     writebackWriteEnable <= resultWriteEnable;
                  end if;
                  
                  if (execute_gte_writeEna = '1') then
                     gte_writeAddr <= execute_gte_writeAddr;
                     gte_writeData <= execute_gte_writeData;
                     gte_writeEna  <= '1';
                  end if;
                  
                  if (execute_gte_cmdEna = '1') then
                     gte_cmdData <= execute_gte_cmdData;
                     gte_cmdEna  <= '1';
                  end if;
                  
                  
               end if;
               
            else

               if (mem_fifofull = '0' and mem4_pending = '0') then
                  lateReadStall <= '0';
                  if (lateReadStall = '0') then
                     stall4 <= '0';
                  end if;
               end if;
               
               lateReadWrite <= '0';
               
               if (lateReadWrite = '1') then
                  lateReadBypass <= '1';
               end if;
               
            end if;
            
            if (mem_done = '1' and memoryMuxStage4 = '1') then
               if (writebackGTEReadEnable = '1') then
                  gte_writeAddr <= WBgte_writeAddr;
                  gte_writeData <= dataReadData;
                  gte_writeEna  <= '1';
               else
                  if (lateReadTarget > 0 and lateReadWriteAfterWrite = '0') then
                     if (resultWriteEnable = '0' or resultTarget /= lateReadTarget) then -- write after write in same cycle -> ignore
                        lateReadWrite <= '1';
                     else
                        lateReadRam   <= '0';
                     end if;
                  end if;

                  lateReadData <= pocket_load_lane(dataReadData, lateReadOldData,
                                                      writebackReadAddress(1 downto 0), writebackLoadType, false);

               end if;   
            end if;
            
            
   
         end if;
         
         if (SS_wren_SCP = '1') then
            writebackInvalidateCacheEna  <= '1';
            writebackInvalidateCacheLine <= SS_Adr(7 downto 0);
         end if;
         
      end if;
   end process;
   
   --ss_out(23)              <= std_logic_vector(pcOld4);
   --ss_out(18)              <= std_logic_vector(opcode4);
   
   ss_out(50)(12 downto 8) <= std_logic_vector(writeDoneTarget);
   ss_out(49)              <= std_logic_vector(writeDoneData);
   ss_out(50)(16)          <= writeDoneWriteEnable;
   
--##############################################################
--############################### stage 5
--##############################################################
   process (clk1x)
   begin
      if (rising_edge(clk1x)) then
      
-- synthesis translate_off
         cpu_done <= '0';
         
         debugTmr <= debugTmr + 1;
-- synthesis translate_on
      
         if (reset = '1') then
            
            --pcOld4               <= unsigned(ss_in(23));
            --opcode4              <= unsigned(ss_in(18));
            
            writeDoneTarget      <= unsigned(ss_in(50)(12 downto 8));
            writeDoneData        <= unsigned(ss_in(49));
            writeDoneWriteEnable <= ss_in(50)(16);
            
-- synthesis translate_off
            debugCnt             <= (others => '0');
            debugSum             <= (others => '0');
            debugTmr             <= (others => '0');
-- synthesis translate_on
         
         elsif (ce = '1') then
            
            if (stall = 0) then
            
-- synthesis translate_off
               pcOld4               <= pcOld3;
               opcode4              <= opcode3;
-- synthesis translate_on
            
               writeDoneTarget      <= writebackTarget;     
               writeDoneData        <= writebackData;       
               writeDoneWriteEnable <= writebackWriteEnable;
               
               -- export
               if (writebackWriteEnable = '1' and writebackException = '0') then 
                  if (writebackTarget > 0) then
-- synthesis translate_off
                     regs(to_integer(writebackTarget)) <= writebackData;
                     debugSum <= debugSum + writebackData;
-- synthesis translate_on
                  end if;
               end if;
               
-- synthesis translate_off
               debugCnt          <= debugCnt+ 1;

               cpu_done          <= '1';
               cpu_export.pc     <= pcOld4;
               cpu_export.opcode <= opcode4;
               cpu_export.cause  <= cop0_CAUSE;
               for i in 0 to 31 loop
                  cpu_export.regs(i) <= regs(i);
               end loop;
               
               if (debugCnt(31) = '1' and debugSum(31) = '1' and debugTmr(31) = '1' and writebackTarget = 0) then
                  writeDoneWriteEnable <= '0';
               end if;
-- synthesis translate_on
               
            end if;
            
-- synthesis translate_off
            if (lateReadBypass = '1') then
               regs(to_integer(lateReadTarget)) <= lateReadData;
            end if;
-- synthesis translate_on
   
         end if;
         
         -- export
-- synthesis translate_off
         if (ss_regs_load = '1') then
            regs(to_integer(ss_regs_addr)) <= unsigned(ss_regs_data);
         end if; 
-- synthesis translate_on
         
      end if;
   end process;
   
--##############################################################
--############################### exception handling
--##############################################################

   ss_out(24)(9 downto 5)  <= std_logic_vector(exception);      

   ss_out(7)               <= std_logic_vector(cop0_BADVADDR);  

   ss_out(51)              <= std_logic_vector(exception_SR);   
   ss_out(52)              <= std_logic_vector(exception_CAUSE);
   ss_out(53)              <= std_logic_vector(exception_EPC);  
   ss_out(54)              <= std_logic_vector(exception_JMP);  

   process (clk1x)
   begin
      if (rising_edge(clk1x)) then
      
         if (reset = '1') then
         
            exception            <= unsigned(ss_in(24)(9 downto 5));
            exceptionBreakpoint <= '0';
         
            cop0_BADVADDR        <= unsigned(ss_in(7));
            
            exception_SR         <= unsigned(ss_in(51));
            exception_CAUSE      <= unsigned(ss_in(52));
            exception_EPC        <= unsigned(ss_in(53));
            exception_JMP        <= unsigned(ss_in(54));

         elsif (ce = '1') then
            
            if (stall = 0) then
         
               exception           <= exceptionNew;
               exceptionBreakpoint <= EXEBreakpoint;
               if (exceptionNew1 = '1') then    -- PC out of bounds
                  exceptionCode     <= x"6";
                  exceptionInstr    <= opcode2(27 downto 26);
                  exception_PC      <= PCnext;
                  exception_branch  <= executeBranchTaken;
                  exception_brslot  <= executeBranchdelaySlot;
               elsif (exceptionNew5 = '1') then -- interrupt
                  exceptionCode     <= x"0";
                  exceptionInstr    <= opcode1(27 downto 26);
                  exception_PC      <= pcOld1;
                  exception_branch  <= executeBranchTaken;
                  exception_brslot  <= executeBranchdelaySlot;
               else                             -- execute stage
                  exceptionCode     <= exceptionCode_3;
                  exceptionInstr    <= opcode1(27 downto 26);
                  if (EXEBranchTaken = '1') then
                     exception_PC      <= PCbranch;
                     exception_branch  <= '0';
                     exception_brslot  <= '0';
                     if (exceptionNew3 = '1') then
                        cop0_BADVADDR     <= PCbranch;
                     end if;
                  else
                     exception_PC      <= PCold1;
                     exception_branch  <= executeBranchTaken;
                     exception_brslot  <= executeBranchdelaySlot;
                     if (EXEMemWriteException = '1' or EXEReadException = '1') then
                        cop0_BADVADDR  <= EXEMemAddr;
                     end if;
                  end if;
               end if;
               exception_JMPnext <= PCold0;
               
               if (exception > 0) then
                  exception_SR    <= cop0_SR(31 downto 6) & cop0_SR(3 downto 0) & "00";
                  exception_CAUSE <= cop0_CAUSE;
                  exception_CAUSE(5 downto 2)   <= exceptionCode;
                  exception_CAUSE(29 downto 28) <= exceptionInstr; 
                  exception_CAUSE(30) <= exception_branch;
                  exception_CAUSE(31) <= exception_brslot;
                  if (exception_brslot = '1') then
                     exception_EPC <= exception_PC - 4;
                     exception_JMP <= exception_JMPnext;
                  else
                     exception_EPC <= exception_PC;
                  end if;
               end if;
               
            end if;
   
         end if;
      end if;
   end process;
   
--##############################################################
--############################### submodules
--##############################################################
   
   idivider : entity work.divider
   port map
   (
      clk       => clk1x,      
      start     => DIVstart,
      done      => open,      
      busy      => open,
      dividend  => DIVdividend, 
      divisor   => DIVdivisor,  
      quotient  => DIVquotient, 
      remainder => DIVremainder
   );
   
--##############################################################
--############################### savestates
--##############################################################

   process (clk1x)
   begin
      if (rising_edge(clk1x)) then
      
         ss_regs_load <= '0';
      
         if (SS_reset = '1') then
         
            for i in 0 to 56 loop
               ss_in(i) <= (others => '0');
            end loop;
            
            ss_in(0)  <= x"BFC00000"; -- PC
            ss_in(13) <= x"00000002"; -- cop0_PRID
            
            ss_regs_loading <= '1';
            ss_regs_addr    <= (others => '0');
            ss_regs_data    <= (others => '0');
            
         elsif (SS_wren_CPU = '1' and SS_Adr < 96) then
            ss_in(to_integer(SS_Adr)) <= SS_DataWrite;
            
         elsif (SS_wren_CPU = '1' and SS_Adr >= 96 and SS_Adr < 128) then
            ss_regs_load <= '1';
            ss_regs_addr <= resize(SS_Adr - 96, 5);
            ss_regs_data <= SS_DataWrite;
         end if;
         
         if (ss_regs_loading = '1') then
            ss_regs_load <= '1';
            ss_regs_addr <= ss_regs_addr + 1;
            if (ss_regs_addr = 31) then
               ss_regs_loading <= '0';
            end if;
         end if;
      
         -- also check this?
         -- cop0_SR(10 downto 8) and cop0_CAUSE(10 downto 8)) /= "000"
         SS_idle <= '0';
         if (hiloWait = 0 and blockIRQ = '0' and (irqRequest = '0' or cop0_SR(0) = '0') and mem_done = '0' and lateReadWrite = '0' and lateReadBypass = '0') then
            SS_idle <= '1';
         end if;
      
         regsSS_rden <= '0';
         if (SS_rden_CPU = '1' and SS_Adr >= 96 and SS_Adr < 128) then
            regsSS_address_b <= std_logic_vector(resize(SS_Adr - 96, 5));
            regsSS_rden      <= '1';
         end if;
         
         if (regsSS_rden = '1') then
            SS_DataRead_CPU <= regsSS_q_b;
         elsif (SS_rden_CPU = '1' and SS_Adr < 96) then
            SS_DataRead_CPU <= ss_out(to_integer(SS_Adr));
         end if;
      
         ss_scp_rden_1 <= SS_rden_SCP;
         if (ss_scp_rden_1 = '1') then
            SS_DataRead_SCP <= scratchpad_q_a;
         end if;
      
      end if;
   end process;
   
--##############################################################
--############################### debug
--##############################################################

   process (clk1x)
   begin
      if (rising_edge(clk1x)) then
      
         error  <= '0';
         error2 <= '0';
      
         if (reset = '1') then
         
            debugStallcounter <= (others => '0');
            debug300exception <= '0';
            
-- synthesis translate_off
            stallcountNo      <= 0;
            stallcount1       <= 0;
            stallcount3       <= 0;
            stallcount4       <= 0;
            stallcountDMA     <= 0;
-- synthesis translate_on
      
         elsif (ce = '1') then
         
            if (stall = 0) then
               debugStallcounter <= (others => '0');
            elsif (cpuPaused = '0') then  
               debugStallcounter <= debugStallcounter + 1;
            end if;
            
            debug300exception <= '0';
            if (mem_request = '1' and mem_isData = '1' and mem_rnw = '1' and mem_addressData = x"00000300") then
               debug300exception <= '1';
            end if;
            
            if (debug300exception = '1') then
               error        <= '1';
            end if;            
            
            if (debugStallcounter(9) = '1') then
               error2       <= '1';
            end if;
            
-- synthesis translate_off
            
            if (stallcountNo = 0 and stallcount4 = 0 and stallcount3 = 0 and stallcount1 = 0 and stallcountDMA = 0) then
               stallcountNo <= 0;
            end if;
            
            -- performance counters
            if (stall = 0) then
               stallcountNo <= stallcountNo + 1;
            elsif (stall4 = '1') then
               stallcount4 <= stallcount4 + 1;
            elsif (stall3 = '1') then
               stallcount3 <= stallcount3 + 1;
            elsif (stall1 = '1') then
               stallcount1 <= stallcount1 + 1;
            end if;
            
         else
            
            stallcountDMA <= stallcountDMA + 1;
            
-- synthesis translate_on
            
         end if;
         
      end if;
   end process;
   
   

end architecture;







library ieee;
use ieee.std_logic_1164.all;
library altera_mf;
use altera_mf.altera_mf_components.all;

-- P082: one byte plane of the instruction tags, 256 x 4 images written, 1024 read
entity cpu_itag_ram is
   port (
      clock_a   : in  std_logic;
      address_a : in  std_logic_vector(7 downto 0);
      data_a    : in  std_logic_vector(7 downto 0);
      way_a     : in  std_logic_vector(3 downto 0);
      wren_a    : in  std_logic;
      clock_b   : in  std_logic;
      address_b : in  std_logic_vector(9 downto 0);
      q_b       : out std_logic_vector(7 downto 0)
   );
end entity;

architecture syn of cpu_itag_ram is
   signal wide : std_logic_vector(31 downto 0);
begin
   wide <= data_a & data_a & data_a & data_a;
   ram : altsyncram
   generic map (
      address_reg_b => "CLOCK1", byte_size => 8, intended_device_family => "Cyclone V",
      clock_enable_input_a => "BYPASS", clock_enable_input_b => "BYPASS", clock_enable_output_b => "BYPASS",
      lpm_type => "altsyncram", operation_mode => "DUAL_PORT", ram_block_type => "M10K",
      numwords_a => 256, numwords_b => 1024, widthad_a => 8, widthad_b => 10,
      width_a => 32, width_b => 8, width_byteena_a => 4,
      outdata_aclr_b => "NONE", outdata_reg_b => "UNREGISTERED", power_up_uninitialized => "FALSE",
      read_during_write_mode_mixed_ports => "DONT_CARE")
   port map (
      clock0 => clock_a, address_a => address_a, data_a => wide, byteena_a => way_a, wren_a => wren_a,
      clock1 => clock_b, address_b => address_b, q_b => q_b);
end architecture;
