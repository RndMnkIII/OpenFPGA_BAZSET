-- Copyright (c) 2026 BAZSET.
-- SPDX-License-Identifier: GPL-2.0-or-later
-- Gorf's eight program chips form one 16KiB linear local asset.
-- All host signals must already be synchronized to clk by the APF ingress.
-- Start, write and finish are distinct pulses; any malformed transfer fails closed.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity gorf_program_store is
    port (
        clk, reset_n : in std_logic;
        load_start, load_write, load_finish : in std_logic;
        load_addr : in std_logic_vector(15 downto 0);
        load_data : in std_logic_vector(7 downto 0);
        bios_addr : in std_logic_vector(15 downto 0);
        bios_data : out std_logic_vector(7 downto 0);
        asset_ready, asset_error : out std_logic
    );
end entity;

architecture rtl of gorf_program_store is
    type mem_t is array(0 to 16383) of std_logic_vector(7 downto 0);
    signal mem : mem_t;
    signal count : natural range 0 to 16384 := 0;
    signal receiving, ready, fault : std_logic := '0';
    signal rd : std_logic_vector(7 downto 0) := (others=>'0');
begin
    asset_ready <= ready;
    asset_error <= fault;
    bios_data <= rd when ready='1' else (others=>'0');
    process(clk)
    begin
        if rising_edge(clk) then
            if reset_n='0' then
                count<=0; receiving<='0'; ready<='0'; fault<='0'; rd<=(others=>'0');
            elsif load_start='1' then
                ready<='0'; count<=0; rd<=(others=>'0');
                if load_write='1' or load_finish='1' then receiving<='0'; fault<='1';
                else receiving<='1'; fault<='0'; end if;
            elsif load_write='1' then
                if receiving='1' and load_finish='0' and count<16384 and
                   not is_x(load_addr) and unsigned(load_addr)=count then
                    mem(count)<=load_data; count<=count+1;
                else
                    receiving<='0';ready<='0';fault<='1';
                end if;
            elsif load_finish='1' then
                receiving<='0';
                if receiving='1' and count=16384 and fault='0' then ready<='1';
                else ready<='0'; fault<='1'; end if;
            elsif ready='1' then
                -- High ROM isn't populated on the Gorf World MRA. Keep the
                -- original decoded high region zero-filled, not a low-ROM mirror.
                if bios_addr(15 downto 14)="00" and not is_x(bios_addr) then
                    rd<=mem(to_integer(unsigned(bios_addr(13 downto 0))));
                else rd<=(others=>'0');end if;
            end if;
        end if;
    end process;
end architecture;

