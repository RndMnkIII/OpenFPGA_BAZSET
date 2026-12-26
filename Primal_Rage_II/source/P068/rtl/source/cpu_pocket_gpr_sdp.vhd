library ieee;
use ieee.std_logic_1164.all;
library altera_mf;
use altera_mf.altera_mf_components.all;

-- Same-clock GPR read-old-data memory. Clock0 owns both ports;
-- do not use the opposite-edge CPU tag/config cache primitive here.
entity cpu_pocket_gpr_sdp is
   port (
      clk    : in std_logic;
      wr_en  : in std_logic;
      wr_addr : in std_logic_vector(4 downto 0);
      wr_data : in std_logic_vector(31 downto 0);
      rd_en  : in std_logic;
      rd_addr : in std_logic_vector(4 downto 0);
      q : out std_logic_vector(31 downto 0)
   );
end entity;

architecture rtl of cpu_pocket_gpr_sdp is
begin
   ip : altsyncram
      generic map (
         operation_mode => "DUAL_PORT",
         width_a => 32, widthad_a => 5, numwords_a => 32,
         width_b => 32, widthad_b => 5, numwords_b => 32,
         width_byteena_a => 1,
         address_reg_b => "CLOCK0",
         rdcontrol_reg_b => "CLOCK0",
         outdata_reg_b => "UNREGISTERED",
         clock_enable_input_a => "NORMAL",
         clock_enable_input_b => "NORMAL",
         clock_enable_output_b => "BYPASS",
         read_during_write_mode_mixed_ports => "OLD_DATA",
         power_up_uninitialized => "FALSE",
         ram_block_type => "M10K",
         intended_device_family => "Cyclone V",
         lpm_type => "altsyncram"
      )
      port map (
         clock0 => clk,
         address_a => wr_addr, data_a => wr_data, wren_a => wr_en,
         address_b => rd_addr, rden_b => rd_en, q_b => q
      );
end architecture;
