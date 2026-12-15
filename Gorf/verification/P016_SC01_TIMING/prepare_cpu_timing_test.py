from pathlib import Path
p=Path(__file__).resolve().parent
a=(p/'tb_p015_cpu_speech.vhd').read_text().replace('tb_p015_cpu_speech','tb_p016_cpu_timing')
a=a.replace("    constant program : program_t := load_program;","""    constant program : program_t := load_program;
    type params_t is array(0 to 63) of std_logic_vector(47 downto 0);
    impure function load_params return params_t is
        file f : text open read_mode is "../private_sc01_params.hex";
        variable l : line; variable result : params_t;
    begin
        for i in result'range loop readline(f,l);hread(l,result(i));end loop;
        return result;
    end function;
    constant params : params_t := load_params;
    signal commits, ready_edges : natural := 0;""")
start=a.index('    -- Transaction surrogate only')
end=a.index('    matrix:',start)
a=a[:start]+'''    -- Independent behavioral handshake mirror of the generic SC-01 timing RTL.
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
'''+a[end:]
a=a.replace('for i in 1 to 12 loop','for i in 1 to 5 loop')
a=a.replace('" audio_cycles="','" commits=" & integer\'image(commits)& " ready_edges=" & integer\'image(ready_edges)& " audio_cycles="')
a=a.replace('assert low_fetch>100 and high_fetch>0 report "ROM not executing" severity failure;', '''assert low_fetch>100 and high_fetch>0 report "ROM not executing" severity failure;
        assert nonzero_pixels>0 and commands>0 and commits>0 and ready_edges>1 report "Speech handshake or video did not progress" severity failure;''')
a=a.replace('PASS: verified local ROM executing on actual arcade RTL; this is an activity test, not gameplay parity','PASS: real CPU startup with parameter-timed handshake surrogate; not mixed-language audio proof')
(p/'tb_p016_cpu_timing.vhd').write_text(a)
