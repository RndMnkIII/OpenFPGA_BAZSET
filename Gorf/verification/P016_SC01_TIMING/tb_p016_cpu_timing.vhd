-- Private local ROM startup activity test; never distribute ROM contents.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.std_logic_textio.all;
use std.textio.all;
entity tb_p016_cpu_timing is end;
architecture bench of tb_p016_cpu_timing is
    signal clk,snd,reset_l,pause : std_logic := '0';
    signal bios_addr,hs_addr : std_logic_vector(15 downto 0) := (others=>'0');
    signal bios_data,hs_out : std_logic_vector(7 downto 0) := (others=>'0');
    signal bios_cs : std_logic;
    signal status : std_logic; signal ar_ready : std_logic := '1'; signal speech_strobe : std_logic; signal speech_addr : std_logic_vector(23 downto 0); signal commands : natural := 0; signal coin : std_logic := '0';
    signal col, row_value : std_logic_vector(7 downto 0);
    signal samp_l,samp_r : std_logic_vector(15 downto 0);
    type program_t is array(0 to 32767) of std_logic_vector(7 downto 0);
    impure function load_program return program_t is
        file rom_text : text open read_mode is "../private_rom_hex.txt";
        variable l : line;
        variable result : program_t;
    begin
        for i in result'range loop readline(rom_text,l);hread(l,result(i));end loop;
        return result;
    end function;
    constant program : program_t := load_program;
    type params_t is array(0 to 63) of std_logic_vector(47 downto 0);
    impure function load_params return params_t is
        file f : text open read_mode is "../private_sc01_params.hex";
        variable l : line; variable result : params_t;
    begin
        for i in result'range loop readline(f,l);hread(l,result(i));end loop;
        return result;
    end function;
    constant params : params_t := load_params;
    signal commits, ready_edges : natural := 0;
    signal r,g,b : std_logic_vector(7 downto 0);
    signal hcount : std_logic_vector(8 downto 0);
    signal vcount : std_logic_vector(10 downto 0);
    signal al,ar : std_logic_vector(5 downto 0);
    signal low_fetch,high_fetch,nonzero_pixels,nonzero_audio : natural := 0;
signal ena_div : std_logic := '0';
begin
    process(clk) begin if rising_edge(clk) then ena_div <= not ena_div; end if; end process;
    clk <= not clk after 35 ns; snd <= not snd after 17.5 ns;
    process(clk)
        variable n : natural;
    begin
        if rising_edge(clk) then
            if not is_x(bios_addr) then
                n:=to_integer(unsigned(bios_addr(13 downto 0)));
                if bios_addr(15)='1' then n:=n+16384;end if;
                if bios_addr(14)='0' then bios_data<=program(n);else bios_data<=x"00";end if;
            end if;
        end if;
    end process;
    dut: entity work.BALLY port map(
        GORF1=>'0',O_AUDIO_L=>al,O_AUDIO_R=>ar,O_SPEECH=>open,
        O_VIDEO_R=>r,O_VIDEO_G=>g,O_VIDEO_B=>b,O_CE_PIX=>open,
        O_HBLANK_V=>open,O_VBLANK_V=>open,O_HSYNC=>open,O_VSYNC=>open,
        O_COMP_SYNC_L=>open,O_FPSYNC=>open,O_HCOUNT=>hcount,O_VCOUNT=>vcount,
        I_HIGH_ROM=>'1',I_EXTRA_ROM=>'0',I_SPARKLE=>'1',I_LIGHTPEN=>'1',
        I_GORF=>'1',I_SEAWOLF=>'0',I_WOW=>'0',I_BRIGHTSTAR=>'0',
        O_SAMP_L=>samp_l,O_SAMP_R=>samp_r,O_SAMP_ADDR=>speech_addr,O_SAMP_READ=>speech_strobe,
        I_SAMP_DATA=>(others=>'0'),O_SAMP_BUSY=>status,I_SAMP_READY=>ar_ready,
        O_BIOS_ADDR=>bios_addr,I_BIOS_DATA=>bios_data,O_BIOS_CS_L=>bios_cs,
        O_SWITCH_COL=>col,I_SWITCH_ROW=>row_value,O_POT=>open,I_POT=>x"00",
        O_TRACK_S=>open,O_LAMPS=>open,CPU_PAUSE=>pause,
        HS_ADDR=>hs_addr,HS_DIN=>x"00",HS_DOT=>hs_out,HS_WR=>'0',
        I_RESET_L=>reset_l,ENA=>ena_div,CLK=>clk,CLK_SND=>clk);
    -- Independent behavioral handshake mirror of the generic SC-01 timing RTL.
    -- Trace is local-only; no command values are printed in the progress log.
    process(clk)
        file trace : text open write_mode is "private_cpu_handshake.txt";
        variable l : line;
        variable prev, ce, next_ce : std_logic := '0';
        variable phase : natural := 0;
        variable state, remaining, old_state, old_remaining : natural := 0;
        variable phone : natural := 63;
        variable cycle : natural := 0;
        variable next_ready, old_ready : std_logic := '1';
    begin
        if rising_edge(clk) then
            if reset_l='0' then
                prev:='0'; ce:='0'; phase:=0; state:=0; remaining:=0;
                phone:=63;cycle:=0;ar_ready<='1'; commands<=0; commits<=0;ready_edges<=0;
            else
                cycle:=cycle+1; old_ready:=ar_ready;next_ready:=ar_ready;
                old_state:=state;old_remaining:=remaining;
                if phase>=14318000-756000 then
                    phase:=phase-(14318000-756000);next_ce:='1';
                else phase:=phase+756000; next_ce:='0'; end if;
                if ce='1' and state/=0 then
                    if remaining>1 then remaining:=remaining-1;
                    elsif state=1 then
                        state:=2;remaining:=578+2304*to_integer(unsigned(params(phone)(42 downto 36)));
                        commits<=commits+1;
                    else state:=0;remaining:=0;next_ready:='1';end if;
                end if;
                if speech_strobe='1' and prev='0' then
                    assert not is_x(speech_addr(7 downto 0)) report "unknown speech command" severity failure;
                    phone:=to_integer(unsigned(speech_addr(5 downto 0)));
                    commands<=commands+1;next_ready:='0';
                    if old_state/=1 or (ce='1' and old_remaining<=1) then
                        state:=1;remaining:=72;
                    end if;
                    write(l,cycle);write(l,string'(" S "));hwrite(l,speech_addr(7 downto 0));writeline(trace,l);
                end if;
                if old_ready/=next_ready then
                    ready_edges<=ready_edges+1;
                    write(l,cycle);write(l,string'(" A "));write(l,next_ready);writeline(trace,l);
                end if;
                ar_ready<=next_ready;prev:=speech_strobe;ce:=next_ce;
            end if;
        end if;
    end process;
    matrix: entity work.gorf_input_matrix port map(
        col=>col,p1_up=>'0',p1_down=>'0',p1_left=>'0',p1_right=>'0',p1_fire=>'0',
        p1_start=>'0',p1_coin=>coin,p1_slam=>'0',p2_up=>'0',p2_down=>'0',p2_left=>'0',
        p2_right=>'0',p2_fire=>'0',p2_start=>'0',p2_coin=>'0',speech_on=>'1',
        upright=>'1',service_n=>'1',frame_advance_n=>'1',speech_status=>status,
        dip_coin_lives=>x"FF",row_value=>row_value);
    process(clk)
        variable last_bios : std_logic_vector(15 downto 0):=(others=>'1');
    begin
        if rising_edge(clk) and reset_l='1' then
            if bios_cs='0' and not is_x(bios_addr) and bios_addr/=last_bios then
                if bios_addr(15 downto 14)="00" then low_fetch<=low_fetch+1;
                elsif bios_addr(15 downto 14)="10" then high_fetch<=high_fetch+1;end if;
                last_bios:=bios_addr;
            end if;
            if not is_x(r&g&b) and (r&g&b)/=x"000000" then nonzero_pixels<=nonzero_pixels+1;end if;
            if not is_x(al&ar) and (al&ar)/=x"000" then nonzero_audio<=nonzero_audio+1;end if;
        end if;
    end process;
    process
        variable l : line;
    begin
        wait for 10 us; reset_l<='1';
        for i in 1 to 5 loop
            wait for 100 ms; if i=4 then coin<='1'; elsif i=5 then coin<='0'; end if;
            write(l, string'("real ROM activity: low_reads=" & integer'image(low_fetch)& " high_reads=" & integer'image(high_fetch)&" colored_cycles=" & integer'image(nonzero_pixels)&" speech_commands=" & integer'image(commands) & " commits=" & integer'image(commits)& " ready_edges=" & integer'image(ready_edges)& " audio_cycles=" & integer'image(nonzero_audio) & " h=" & integer'image(to_integer(unsigned(hcount))) & " v=" & integer'image(to_integer(unsigned(vcount)))));
            writeline(output,l); flush(output);
        end loop;
        assert low_fetch>100 and high_fetch>0 report "ROM not executing" severity failure;
        assert nonzero_pixels>0 and commands>0 and commits>0 and ready_edges>1 report "Speech handshake or video did not progress" severity failure;
        report "PASS: real CPU startup with parameter-timed handshake surrogate; not mixed-language audio proof";
        std.env.stop;wait;
    end process;
end architecture;



