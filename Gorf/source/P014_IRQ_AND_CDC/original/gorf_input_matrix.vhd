-- Copyright (c) 2026 BAZSET.
-- SPDX-License-Identifier: GPL-2.0-or-later
-- Original Gorf input row adapter. Pad inputs active high; arcade matrix active low.
library ieee;
use ieee.std_logic_1164.all;
entity gorf_input_matrix is
    port (
        col : in std_logic_vector(7 downto 0);
        p1_up,p1_down,p1_left,p1_right,p1_fire,p1_start,p1_coin,p1_slam : in std_logic;
        p2_up,p2_down,p2_left,p2_right,p2_fire,p2_start,p2_coin : in std_logic;
        speech_on, upright, service_n, frame_advance_n, speech_status : in std_logic;
        dip_coin_lives : in std_logic_vector(7 downto 0);
        row_value : out std_logic_vector(7 downto 0)
    );
end entity;
architecture rtl of gorf_input_matrix is
begin
    process(all)
        variable r : std_logic_vector(7 downto 0);
    begin
        r := x"FF";
        case col is
            when x"01" =>
                r(7):=speech_on; r(6):=upright;
                r(5):=not p2_start; r(4):=not p1_start; r(3):=not p1_slam;
                r(2):=service_n; r(1):=not p2_coin; r(0):=not p1_coin;
            when x"02" =>
                r(7 downto 5):="001";
                r(4):=not p2_fire; r(3):=not p2_right; r(2):=not p2_left;
                r(1):=not p2_down; r(0):=not p2_up;
            when x"04" =>
                r(7):=speech_status; r(6 downto 5):="01";
                r(4):=not p1_fire; r(3):=not p1_right; r(2):=not p1_left;
                r(1):=not p1_down; r(0):=not p1_up;
            when x"08" => r:=dip_coin_lives;
            when x"10" =>
                r(4):=not p1_start; r(2):=frame_advance_n;
            when others => null;
        end case;
        row_value <= r;
    end process;
end architecture;

