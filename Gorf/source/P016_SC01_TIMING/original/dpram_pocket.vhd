-- Copyright (c) 2026 BAZSET.
-- SPDX-License-Identifier: GPL-2.0-or-later
-- Original Pocket-compatible synchronous dual-port RAM candidate.
-- No contents from the upstream vendor-specific bram implementation.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
library altera_mf;
use altera_mf.altera_mf_components.all;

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

architecture native_m10k of dpram is
    signal qa,qb : std_logic_vector(data_width-1 downto 0);
begin
    assert mem_init_file = " " or mem_init_file = ""
        report "RAM does not accept embedded initialization" severity failure;
    q_a <= qa when cs_a='1' else (others=>'1');
    q_b <= qb when cs_b='1' else (others=>'1');
    -- Registered addresses, combinational memory output: one-clock latency.
    -- Keep both port enables independent. Same-address dual write unsupported.
    ram : altsyncram
      generic map (
        operation_mode => "BIDIR_DUAL_PORT",
        intended_device_family => "Cyclone V",
        ram_block_type => "M10K",
        width_a => data_width, widthad_a => addr_width, numwords_a => 2**addr_width,
        width_b => data_width, widthad_b => addr_width, numwords_b => 2**addr_width,
        width_byteena_a => 1, width_byteena_b => 1,
        address_reg_b => "CLOCK1", indata_reg_b => "CLOCK1",
        wrcontrol_wraddress_reg_b => "CLOCK1",
        outdata_reg_a => "UNREGISTERED", outdata_reg_b => "UNREGISTERED",
        clock_enable_input_a => "NORMAL", clock_enable_input_b => "NORMAL",
        clock_enable_output_a => "BYPASS", clock_enable_output_b => "BYPASS",
        read_during_write_mode_port_a => "NEW_DATA_NO_NBE_READ",
        read_during_write_mode_port_b => "NEW_DATA_NO_NBE_READ",
        read_during_write_mode_mixed_ports => "OLD_DATA",
        power_up_uninitialized => "FALSE",
        init_file => "UNUSED", lpm_type => "altsyncram")
      port map (
        clock0=>clock,clock1=>clock,clocken0=>enable_a,clocken1=>enable_b,
        address_a=>address_a,address_b=>address_b,
        data_a=>data_a,data_b=>data_b,wren_a=>wren_a,wren_b=>wren_b,
        q_a=>qa,q_b=>qb);
end architecture;
