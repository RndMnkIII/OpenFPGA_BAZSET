library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
library altera_mf;
use altera_mf.altera_mf_components.all;
entity gpu_dsp_mac20 is
  port(a,c : in unsigned(19 downto 0); b : in signed(12 downto 0); result : out unsigned(19 downto 0));
end entity;
architecture rtl of gpu_dsp_mac20 is
  signal dsp_bits : std_logic_vector(19 downto 0);
  signal highA,highC,correction,productHigh : unsigned(1 downto 0);
begin
  -- Two 18x13 signed products in sum mode, output low20 (mod 2**20).
  -- The second multiplier's coefficient 1 is exact; the first is a live
  -- 13-bit coordinate/step operand. No internal pipeline stages.
  mac : altmult_add
    generic map (
      width_a=>18,width_b=>13,width_result=>20,number_of_multipliers=>2,
      representation_a=>"SIGNED",representation_b=>"SIGNED",
      port_signa=>"PORT_UNUSED",port_signb=>"PORT_UNUSED",
      input_register_a0=>"UNREGISTERED",input_register_a1=>"UNREGISTERED",
      input_register_b0=>"UNREGISTERED",input_register_b1=>"UNREGISTERED",
      multiplier_register0=>"UNREGISTERED",multiplier_register1=>"UNREGISTERED",
      addnsub_multiplier_register1=>"UNREGISTERED",
      addnsub_multiplier_pipeline_register1=>"UNREGISTERED", signed_pipeline_register_a=>"UNREGISTERED", signed_pipeline_register_b=>"UNREGISTERED", addnsub_multiplier_pipeline_register3=>"UNREGISTERED", accum_sload_pipeline_register=>"UNREGISTERED",
      output_register=>"UNREGISTERED",
      multiplier1_direction=>"ADD",port_addnsub1=>"PORT_UNUSED",port_addnsub3=>"PORT_UNUSED",
      dedicated_multiplier_circuitry=>"YES",
      intended_device_family=>"Cyclone V",
      lpm_type=>"altmult_add"
    )
    port map (
      dataa=>std_logic_vector(c(17 downto 0)) & std_logic_vector(a(17 downto 0)),
      datab=>std_logic_vector(to_signed(1,13)) & std_logic_vector(b),
      result=>dsp_bits
    );
  -- A = signed(A[17:0]) + 2**18*(A[19:18]+A[17]) modulo 2**20.
  -- Restore high bits of A and C; highA * b only needs b[1:0].
  highA <= a(19 downto 18) + ('0' & a(17));
  highC <= c(19 downto 18) + ('0' & c(17));
  correction(0) <= highA(0) and b(0);
  correction(1) <= (highA(1) and b(0)) xor (highA(0) and b(1));
  productHigh <= unsigned(dsp_bits(19 downto 18)) + correction + highC;
  result <= productHigh & unsigned(dsp_bits(17 downto 0));
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
library altera_mf;
use altera_mf.altera_mf_components.all;
entity gpu_dsp_cross is
  generic(WA:positive:=13;WB:positive:=13;WO:positive:=26);
  port(a,b:in signed(WA-1 downto 0); c,d:in signed(WB-1 downto 0); result:out signed(WO-1 downto 0));
end entity;
architecture rtl of gpu_dsp_cross is
  signal r : std_logic_vector(WO-1 downto 0);
begin
  mac : altmult_add
    generic map (
      width_a=>WA,width_b=>WB,width_result=>WO,number_of_multipliers=>2,
      representation_a=>"SIGNED",representation_b=>"SIGNED",
      port_signa=>"PORT_UNUSED",port_signb=>"PORT_UNUSED",
      input_register_a0=>"UNREGISTERED",input_register_a1=>"UNREGISTERED",
      input_register_b0=>"UNREGISTERED",input_register_b1=>"UNREGISTERED",
      multiplier_register0=>"UNREGISTERED",multiplier_register1=>"UNREGISTERED",
      addnsub_multiplier_register1=>"UNREGISTERED",
      addnsub_multiplier_pipeline_register1=>"UNREGISTERED", signed_pipeline_register_a=>"UNREGISTERED", signed_pipeline_register_b=>"UNREGISTERED", addnsub_multiplier_pipeline_register3=>"UNREGISTERED", accum_sload_pipeline_register=>"UNREGISTERED",
      output_register=>"UNREGISTERED",
      multiplier1_direction=>"SUB",port_addnsub1=>"PORT_UNUSED",port_addnsub3=>"PORT_UNUSED",
      dedicated_multiplier_circuitry=>"YES",
      intended_device_family=>"Cyclone V",
      lpm_type=>"altmult_add"
    )
    port map (dataa=>std_logic_vector(b)&std_logic_vector(a),
      datab=>std_logic_vector(d)&std_logic_vector(c),result=>r);
  result<=signed(r);
end architecture;
