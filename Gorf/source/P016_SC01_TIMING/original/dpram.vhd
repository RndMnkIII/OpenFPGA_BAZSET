-- Copyright (c) 2026 BAZSET.
-- SPDX-License-Identifier: GPL-2.0-or-later
-- Original Pocket-compatible synchronous dual-port RAM candidate.
-- No contents from the upstream vendor-specific bram implementation.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity dpram is
    generic (
        addr_width : integer := 8;
        data_width : integer := 8;
        mem_init_file : string := " "
    );
    port (
        clock : in std_logic;
        address_a : in std_logic_vector(addr_width-1 downto 0);
        data_a : in std_logic_vector(data_width-1 downto 0) := (others => '0');
        enable_a : in std_logic := '1';
        wren_a : in std_logic := '0';
        q_a : out std_logic_vector(data_width-1 downto 0);
        cs_a : in std_logic := '1';
        address_b : in std_logic_vector(addr_width-1 downto 0) := (others => '0');
        data_b : in std_logic_vector(data_width-1 downto 0) := (others => '0');
        enable_b : in std_logic := '1';
        wren_b : in std_logic := '0';
        q_b : out std_logic_vector(data_width-1 downto 0);
        cs_b : in std_logic := '1'
    );
end entity;

architecture inferred of dpram is
    subtype word_t is std_logic_vector(data_width-1 downto 0);
    type storage_t is array (0 to 2**addr_width-1) of word_t;
    signal storage : storage_t := (others => (others => '0'));
    signal read_a, read_b : word_t := (others => '0');
begin
    -- No embedded ROM files. External asset loading is handled separately.
    assert mem_init_file = " " or mem_init_file = ""
        report "P009 RAM does not accept an embedded initialization file" severity failure;
    q_a <= read_a when cs_a = '1' else (others => '1');
    q_b <= read_b when cs_b = '1' else (others => '1');

    process(clock)
        variable ia, ib : natural;
    begin
        if rising_edge(clock) then
            -- synthesis translate_off
            if enable_a='1' and enable_b='1' and wren_a='1' and wren_b='1' then
                assert address_a /= address_b
                    report "Unsupported simultaneous same-address dual write" severity failure;
            end if;
            -- synthesis translate_on
            if enable_a='1' then
                ia := to_integer(unsigned(address_a));
                if wren_a='1' then
                    storage(ia) <= data_a;
                    read_a <= data_a;
                else
                    read_a <= storage(ia);
                end if;
            end if;
            if enable_b='1' then
                ib := to_integer(unsigned(address_b));
                if wren_b='1' then
                    storage(ib) <= data_b;
                    read_b <= data_b;
                else
                    read_b <= storage(ib);
                end if;
            end if;
        end if;
    end process;
end architecture;

