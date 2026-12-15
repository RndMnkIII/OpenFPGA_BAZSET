# Generic synthetic hardware loader/reset fixture
This is an independent platform-neutral qualification example, not an APF
bridge or a game core. Inputs are already synchronized, writes use
little-endian byte lanes, and only strictly ordered contiguous writes with a
partial last beat are accepted. Inspect data is a testing aid, not a
production memory interface. No external ROMs, game code, or assets are used.

With Icarus Verilog installed:

    iverilog -g2012 -s tb_asset_loader_fixture -o /tmp/asset_loader_tb asset_loader_fixture.sv tb_asset_loader_fixture.sv
    vvp /tmp/asset_loader_tb

Expected summary: PASS: generic synthetic asset-load/reset qualification.
The harness exercises incomplete, reordered, overlong, and late writes,
recovery, byte order, command sequencing, stop/resume, and ready loss.
