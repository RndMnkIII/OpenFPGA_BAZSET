# Pocket timing patch: register sprite RAM bytes 15 and 13 before the Y / X position maths (one extra state each).
import re, sys
src, dst = sys.argv[1:]
t = open(src, encoding='utf-8').read()
def sub(old, new, count=1):
    global t
    assert t.count(old) == count, (old, t.count(old))
    t = t.replace(old, new)
# new states and registers
t, n = re.subn(r'\bS_G15\b(?=[^;:}]*\}\s*st_t)', 'S_G15, S_YC, S_XC', t); assert n == 1, 'enum'
sub("logic  [7:0] b10, b11, b12, b14;", "logic  [7:0] b10, b11, b12, b13, b14, b15;")
sub("flip ? i.ram_q + s_yo + 8'd17 : 8'd17 - i.ram_q - ", "flip ? b15 + s_yo + 8'd17 : 8'd17 - b15 - ")
sub("{2'b00, i.ram_q} + {1'b0, b12[0], 8'd0}", "{2'b00, b13} + {1'b0, b12[0], 8'd0}")
sub("        S_G15: begin\n", "        S_G15: begin b15 <= i.ram_q; st <= S_YC; end\n        S_YC: begin\n")
sub("        S_G13: begin\n", "        S_G13: begin b13 <= i.ram_q; st <= S_XC; end\n        S_XC: begin\n")
open(dst, 'w', encoding='utf-8').write(t)
