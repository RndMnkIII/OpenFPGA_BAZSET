from pathlib import Path
p=Path("reference/APF_QIX_P036/io_bridge_peripheral.v")
s=p.read_bytes().decode("utf-8",errors="surrogateescape")
# Adjust only the vendor's legal Quartus syntax for Icarus elaboration.
s=s.replace("inout   reg", "inout   wire")
for n in ("phy_spiclk","phy_spimosi","phy_spimiso"):
    old=f"{n} <="
    assert old in s
    s=s.replace(old,f"{n}_driver <=")
decl="\n    reg phy_spiclk_driver, phy_spimosi_driver, phy_spimiso_driver;\n"
for n in ("phy_spiclk","phy_spimosi","phy_spimiso"):
    decl+=f"    assign {n} = {n}_driver;\n"
anchor="    wire reset_n_s;"
assert anchor in s
s=s.replace(anchor,decl+anchor)
for a,b in (
("s00(reset_n, reset_n_s, clk);","s00(reset_n, reset_n_s, clk, , );"),
("s01(endian_little, endian_little_s, clk);","s01(endian_little, endian_little_s, clk, , );"),
("s03(rx_byte_done, rx_byte_done_s, clk, rx_byte_done_r);","s03(rx_byte_done, rx_byte_done_s, clk, rx_byte_done_r, );")):
    assert a in s
    s=s.replace(a,b)
Path("verification/APF_SPI_REF_ICARUS_ONLY.v").write_bytes(s.encode("utf-8",errors="surrogateescape"))

