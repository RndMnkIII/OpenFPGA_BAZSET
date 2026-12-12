-- BAZSET System E-only Pocket board adapter, GPL-3.0-or-later.
-- The original SMS_MiSTer system and video entities are retained.
-- clk_sys must be 53.693175 MHz; ROM transport is external to this adapter.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity systeme_board is
  port(
    clk_sys, reset, load_active : in std_logic;
    load_we : in std_logic;
    load_addr : in std_logic_vector(18 downto 0);
    load_data : in std_logic_vector(7 downto 0);
    rom_rd : out std_logic;
    rom_addr : out std_logic_vector(23 downto 0);
    rom_data : in std_logic_vector(7 downto 0);
    p1, p2 : in std_logic_vector(7 downto 0); -- active-high R,L,D,U,A,B,Start,Coin
    paddle1, paddle2, pedal : in std_logic_vector(7 downto 0);
    pause_btn, menu_pause : in std_logic;
    pixel_ce, hsync, vsync, hblank, vblank, vertical_game : out std_logic;
    color : out std_logic_vector(11 downto 0);
    audio_l, audio_r : out std_logic_vector(15 downto 0)
  );
end entity;

architecture rtl of systeme_board is
  signal phase : integer range 0 to 29 := 0;
  signal ce_cpu, ce_vdp, ce_pix, ce_sp : std_logic := '0';
  signal x, y : std_logic_vector(8 downto 0);
  signal vc : std_logic_vector(7 downto 0);
  signal m1,m2,m3,m4,mask,vb : std_logic;
  signal rgb : std_logic_vector(11 downto 0);
  signal al,ar : std_logic_vector(15 downto 0);
  signal mode : std_logic_vector(7 downto 0) := x"00";
  signal swa,swb,swc : std_logic_vector(7 downto 0) := x"FF";
  signal ka : std_logic_vector(12 downto 0);
  signal kd : std_logic_vector(7 downto 0);
  signal wa : std_logic_vector(13 downto 0);
  signal wd,wq : std_logic_vector(7 downto 0);
  signal ww : std_logic;
  type key_mem is array(0 to 8191) of std_logic_vector(7 downto 0);
  type work_mem is array(0 to 16383) of std_logic_vector(7 downto 0);
  signal key : key_mem;
  signal wram : work_mem;
  signal pause_old, paused, pause_req, vb_old : std_logic := '0';
  signal pause_gate, board_reset : std_logic;
  signal clear_index : unsigned(13 downto 0) := (others=>'0');
  signal clear_active : std_logic := '1';
begin
  board_reset <= reset or load_active or clear_active;
  pause_gate <= paused or menu_pause;
  pixel_ce <= ce_pix;
  vertical_game <= mode(2) and not mode(3);
  vblank <= vb;
  color <= rgb when board_reset='0' else (others=>'0');
  audio_l <= al when board_reset='0' and pause_gate='0' else (others=>'0');
  audio_r <= ar when board_reset='0' and pause_gate='0' else (others=>'0');

  -- Same relative phase as the upstream SMS.sv negedge CE generator.
  process(clk_sys)
  begin
    if falling_edge(clk_sys) then
      ce_cpu <= '0'; ce_vdp <= '0'; ce_pix <= '0'; ce_sp <= '0';
      if phase mod 2=1 then ce_sp <= '1'; end if;
      if phase mod 5=4 then ce_vdp <= '1'; end if;
      if phase mod 10=9 then ce_pix <= '1'; end if;
      if phase=9 or phase=24 then ce_cpu <= '1'; end if;
      if phase=29 then phase <= 0; else phase <= phase+1; end if;
    end if;
  end process;

  process(clk_sys)
  begin
    if rising_edge(clk_sys) then
      pause_old <= pause_btn; vb_old <= vb;
      if board_reset='1' then paused<='0'; pause_req<='0';
      else
        if pause_btn='1' and pause_old='0' then pause_req<=not pause_req; end if;
        if vb_old='1' and vb='0' then
          if pause_req='1' then paused<=not paused; pause_req<='0'; end if;
        end if;
      end if;
      if load_we='1' and load_active='1' then
        case load_addr is
          when "1001010000000000000" => mode<=load_data; -- 0x4a000
          when "1001010000000000001" => swa<=load_data;
          when "1001010000000000010" => swb<=load_data;
          when "1001010000000000011" => swc<=load_data;
          when others => null;
        end case;
        if unsigned(load_addr)>=16#48000# and unsigned(load_addr)<16#4a000# then
          key(to_integer(unsigned(load_addr(12 downto 0))))<=load_data;
        end if;
      end if;
      kd<=key(to_integer(unsigned(ka)));
      -- Follow the upstream reset/RAM clear sequence; no stale game state.
      if reset='1' or load_active='1' then
        clear_index<=(others=>'0'); clear_active<='1';
      elsif clear_active='1' then
        wram(to_integer(clear_index))<=(others=>'0');
        if clear_index=16383 then clear_active<='0';
        else clear_index<=clear_index+1; end if;
      elsif ww='1' then wram(to_integer(unsigned(wa)))<=wd; end if;
      wq<=wram(to_integer(unsigned(wa)));
    end if;
  end process;

  raster : entity work.video port map(
    clk=>clk_sys, ce_pix=>ce_pix, pal=>'0', border=>'0', ggres=>'0',
    mask_column=>mask, cut_mask=>'0', smode_M1=>m1, smode_M2=>m2,
    smode_M3=>m3, smode_M4=>m4, video_state_out=>open,
    x=>x,y=>y,vcounter_cpu=>vc,hsync=>hsync,vsync=>vsync,hblank=>hblank,vblank=>vb);

  -- Core instance is generated from the exact upstream interface to ensure
  -- every mandatory port is mapped and every unused output is explicit.
  board : entity work.system generic map(MAX_SPPL=>7) port map(
    clk_sys => clk_sys,
    ce_cpu => ce_cpu and not pause_gate,
    ce_vdp => ce_vdp,
    ce_pix => ce_pix,
    ce_sp => ce_sp,
    turbo => '0',
    gg => '0',
    ggres => '0',
    systeme => '1',
    bios_en => '0',
    ext_bios_sel => '0',
    ext_bios_loaded => '0',
    gg_bios_en => '0',
    ext_gg_bios_loaded => '0',
    GG_BIOSWEN => '0',
    GG_EN => '0',
    GG_CODE => (others=>'0'),
    GG_RESET => '0',
    GG_AVAIL => open,
    gg_link_en => '0',
    gg_link_in => (others=>'1'),
    gg_link_out => open,
    RESET_n => not board_reset,
    rom_rd => rom_rd,
    rom_a => rom_addr,
    rom_do => rom_data,
    j1_up => not p1(3),
    j1_down => not p1(2),
    j1_left => not p1(1),
    j1_right => not p1(0),
    j1_tl => not p1(4),
    j1_tr => not p1(5),
    j1_th => '1',
    j1_start => p1(6),
    j1_coin => p1(7),
    j1_a3 => p1(6),
    j2_up => not p2(3),
    j2_down => not p2(2),
    j2_left => not p2(1),
    j2_right => not p2(0),
    j2_tl => not p2(4),
    j2_tr => not p2(5),
    j2_th => '1',
    j2_start => p2(6),
    j2_coin => p2(7),
    j2_a3 => p2(6),
    pause => '1',
    soft_reset => '0',
    E0Type => mode(5 downto 4),
    E1Use => mode(6),
    E2Use => mode(7),
    E0 => swc,
    F2 => swa,
    F3 => swb,
    has_paddle => mode(2),
    has_pedal => mode(3),
    paddle => paddle1,
    paddle2 => paddle2,
    pedal => pedal,
    sc3000_en => '0',
    sc_multicart_en => '0',
    sc_megacart_en => '0',
    sc_cart_ram => (others=>'0'),
    sk1100_en => '0',
    sk1100_row_sel => open,
    sk1100_row_data => (others=>'1'),
    j1_tr_out => open,
    j1_th_out => open,
    j2_tr_out => open,
    j2_th_out => open,
    x => x,
    y => y,
    vcounter_cpu => vc,
    color => rgb,
    palettemode => '0',
    mask_column => mask,
    black_column => '0',
    smode_M1 => m1,
    smode_M2 => m2,
    smode_M3 => m3,
    smode_M4 => m4,
    ysj_quirk => '0',
    pal => '0',
    region => '0',
    mapper_lock => '0',
    mapper_codies_force => '0',
    mapper_dahjee_a_force => '0',
    mapper_linear_force => '0',
    mapper_zemina_force => '0',
    mapper_evolution_force => '0',
    evolution_gg_active => open,
    evolution_active => open,
    mapper_eeprom_out => open,
    vdp_enables => (others=>'0'),
    psg_enables => (others=>'0'),
    audioL => al,
    audioR => ar,
    fm_ena => '0',
    dbr => '1',
    sp64 => '0',
    ram_a => wa,
    ram_d => wd,
    ram_we => ww,
    ram_q => wq,
    nvram_a => open,
    nvram_d => open,
    nvram_we => open,
    nvram_q => x"FF",
    encrypt => mode(1 downto 0),
    key_a => ka,
    key_d => kd,
    ROMCL => clk_sys,
    ROMAD => "000000" & load_addr,
    ROMDT => load_data,
    ROMEN => load_we and load_active,
    BIOSWEN => '0',
    z80_reg_out => open,
    z80_dir => (others => '0'),
    z80_set => '0',
    vdp_regs_out => open,
    vdp_regs_in => (others => '0'),
    vdp_regs_set => '0',
    vdp_cram_out => open,
    ss_cram_wr => '0',
    ss_cram_A => (others => '0'),
    ss_cram_D => (others => '0'),
    ss_vram_en => '0',
    ss_vram_A => (others => '0'),
    ss_vram_D => open,
    ss_vram_WE => '0',
    ss_vram_WA => (others => '0'),
    ss_vram_WD => (others => '0'),
    psg_out => open,
    psg_in => (others => '0'),
    psg_set => '0',
    psg_ext_out => open,
    psg2_ext_out => open,
    psg_ext_in => (others => '0'),
    psg2_ext_in => (others => '0'),
    psg_div_out => open,
    psg_div_in => (others => '0'),
    audio_control_out => open,
    audio_control_in => (others => '0'),
    audio_quiescent => open,
    audio_phase_out => open,
    audio_phase_in => '0',
    audio_phase_set => '0',
    audio_ext_set => '0',
    mapper_out => open,
    mapper_in => (others => '0'),
    mapper_set => '0',
    evolution_ss_out => open,
    evolution_ss_in => (others => '0'),
    evolution_ss_set => '0',
    eeprom_ss_out => open,
    eeprom_ss_in => (others => '0'),
    eeprom_ss_set => '0',
    z80_m1_n => open,
    z80_mreq_n => open,
    z80_iset => open,
    vdp2_regs_out => open,
    vdp2_regs_in => (others => '0'),
    vdp2_regs_set => '0',
    vdp2_cram_out => open,
    ss_cram2_wr => '0',
    ss_cram2_A => (others => '0'),
    ss_cram2_D => (others => '0'),
    ss_vram2_en => '0',
    ss_vram2_A => (others => '0'),
    ss_vram2_D => open,
    ss_vram2_WE => '0',
    ss_vram2_WA => (others => '0'),
    ss_vram2_WD => (others => '0'),
    psg2_out => open,
    psg2_in => (others => '0'),
    psg2_set => '0',
    io_state_out => open,
    io_state_in => (others => '0'),
    io_state_set => '0',
    se_pause => pause_gate,
    fm_state_addr => (others=>'0'),
    fm_state_read => '0',
    fm_state_write => '0',
    fm_state_wdata => (others=>'0'),
    fm_state_rdata => open,
    fm_initialized => open,
    fm_legacy_reset => '0',
    fm_initialization_run => '0',
    ss_freeze => '0'
	
  );
end architecture;
