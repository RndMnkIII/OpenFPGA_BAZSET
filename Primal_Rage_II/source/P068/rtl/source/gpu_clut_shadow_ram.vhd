library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
library altera_mf;
use altera_mf.altera_mf_components.all;
entity gpu_clut_shadow_ram is
  port(clk : in std_logic;
       wr_en : in std_logic; wr_addr : in unsigned(2 downto 0);
       wr_data : in std_logic_vector(63 downto 0);
       rd_en : in std_logic; rd_addr : in unsigned(2 downto 0);
       q : out std_logic_vector(63 downto 0));
end entity;
architecture rtl of gpu_clut_shadow_ram is
begin
  ip : altsyncram
    generic map(operation_mode=>"DUAL_PORT",width_a=>64,widthad_a=>3,numwords_a=>8,
      width_b=>64,widthad_b=>3,numwords_b=>8,width_byteena_a=>1,
      address_reg_b=>"CLOCK0",rdcontrol_reg_b=>"CLOCK0",outdata_reg_b=>"UNREGISTERED",
      clock_enable_input_a=>"NORMAL",clock_enable_input_b=>"NORMAL",
      clock_enable_output_b=>"BYPASS",
      read_during_write_mode_mixed_ports=>"OLD_DATA",
      power_up_uninitialized=>"FALSE",ram_block_type=>"M10K",
      intended_device_family=>"Cyclone V",lpm_type=>"altsyncram")
    port map(clock0=>clk,address_a=>std_logic_vector(wr_addr),data_a=>wr_data,wren_a=>wr_en,
      address_b=>std_logic_vector(rd_addr),rden_b=>rd_en,q_b=>q);
end architecture;
