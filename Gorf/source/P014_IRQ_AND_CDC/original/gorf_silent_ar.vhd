-- Copyright (c) 2026 BAZSET.
-- SPDX-License-Identifier: GPL-2.0-or-later
-- Silent speech compatibility handshake, not a phoneme synthesizer.
library ieee;
use ieee.std_logic_1164.all;
entity gorf_silent_ar is
    generic (BUSY_CYCLES : positive := 14318);
    port (clk, reset_n, enabled, strobe : in std_logic;
          ready : out std_logic);
end entity;
architecture rtl of gorf_silent_ar is
    signal remaining : natural range 0 to BUSY_CYCLES := 0;
    signal previous : std_logic := '0';
begin
    ready <= '1' when remaining = 0 else '0';
    process(clk)
    begin
        if rising_edge(clk) then
            if reset_n = '0' or enabled = '0' then
                remaining <= 0;
                previous <= '0';
            else
                previous <= strobe;
                if strobe = '1' and previous = '0' then
                    remaining <= BUSY_CYCLES;
                elsif remaining /= 0 then
                    remaining <= remaining - 1;
                end if;
            end if;
        end if;
    end process;
end architecture;
