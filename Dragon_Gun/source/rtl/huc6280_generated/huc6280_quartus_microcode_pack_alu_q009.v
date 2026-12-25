module bit_adder_Brtl
  (input  a,
   input  b,
   input  ci,
   output s,
   output co);
  wire n2006;
  wire n2007;
  wire n2008;
  wire n2009;
  wire n2010;
  wire n2011;
  wire n2012;
  wire n2013;
  wire n2014;
  wire n2015;
  wire n2016;
  wire n2017;
  wire n2018;
  wire n2019;
  wire n2020;
  wire n2021;
  wire n2022;
  wire n2023;
  wire n2024;
  wire n2025;
  wire n2026;
  wire n2027;
  wire n2028;
  wire n2029;
  wire n2030;
  wire n2031;
  wire n2032;
  wire n2033;
  wire n2034;
  wire n2035;
  wire n2036;
  assign s = n2022; //(module output)
  assign co = n2036; //(module output)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:21:15 */
  assign n2006 = ~a;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:21:25 */
  assign n2007 = ~b;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:21:21 */
  assign n2008 = n2006 & n2007;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:21:31 */
  assign n2009 = n2008 & ci;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:22:20 */
  assign n2010 = ~a;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:22:26 */
  assign n2011 = n2010 & b;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:22:40 */
  assign n2012 = ~ci;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:22:36 */
  assign n2013 = n2011 & n2012;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:21:43 */
  assign n2014 = n2009 | n2013;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:23:30 */
  assign n2015 = ~b;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:23:26 */
  assign n2016 = a & n2015;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:23:40 */
  assign n2017 = ~ci;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:23:36 */
  assign n2018 = n2016 & n2017;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:22:48 */
  assign n2019 = n2014 | n2018;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:24:26 */
  assign n2020 = a & b;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:24:36 */
  assign n2021 = n2020 & ci;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:23:48 */
  assign n2022 = n2019 | n2021;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:26:16 */
  assign n2023 = ~a;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:26:22 */
  assign n2024 = n2023 & b;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:26:32 */
  assign n2025 = n2024 & ci;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:27:36 */
  assign n2026 = ~b;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:27:32 */
  assign n2027 = a & n2026;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:27:42 */
  assign n2028 = n2027 & ci;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:26:44 */
  assign n2029 = n2025 | n2028;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:28:32 */
  assign n2030 = a & b;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:28:46 */
  assign n2031 = ~ci;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:28:42 */
  assign n2032 = n2030 & n2031;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:27:54 */
  assign n2033 = n2029 | n2032;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:29:32 */
  assign n2034 = a & b;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:29:42 */
  assign n2035 = n2034 & ci;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:28:54 */
  assign n2036 = n2033 | n2035;
endmodule

module adder4_Brtl
  (input  [3:0] a,
   input  [3:0] b,
   input  ci,
   output [3:0] s,
   output co);
  wire co0;
  wire co1;
  wire co2;
  wire n1971;
  wire n1972;
  wire b_add0_n1973;
  wire b_add0_n1974;
  wire n1979;
  wire n1980;
  wire b_add1_n1981;
  wire b_add1_n1982;
  wire n1987;
  wire n1988;
  wire b_add2_n1989;
  wire b_add2_n1990;
  wire n1995;
  wire n1996;
  wire b_add3_n1997;
  wire b_add3_n1998;
  wire [3:0] n2003;
  assign s = n2003; //(module output)
  assign co = b_add3_n1998; //(module output)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:63:16 */
  assign co0 = b_add0_n1974; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:63:21 */
  assign co1 = b_add1_n1982; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:63:26 */
  assign co2 = b_add2_n1990; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:67:38 */
  assign n1971 = a[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:67:44 */
  assign n1972 = b[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:67:9 */
  bit_adder_Brtl b_add0 (
    .a(n1971),
    .b(n1972),
    .ci(ci),
    .s(b_add0_n1973),
    .co(b_add0_n1974));
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:68:38 */
  assign n1979 = a[1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:68:44 */
  assign n1980 = b[1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:68:9 */
  bit_adder_Brtl b_add1 (
    .a(n1979),
    .b(n1980),
    .ci(co0),
    .s(b_add1_n1981),
    .co(b_add1_n1982));
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:69:38 */
  assign n1987 = a[2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:69:44 */
  assign n1988 = b[2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:69:9 */
  bit_adder_Brtl b_add2 (
    .a(n1987),
    .b(n1988),
    .ci(co1),
    .s(b_add2_n1989),
    .co(b_add2_n1990));
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:70:38 */
  assign n1995 = a[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:70:44 */
  assign n1996 = b[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:70:9 */
  bit_adder_Brtl b_add3 (
    .a(n1995),
    .b(n1996),
    .ci(co2),
    .s(b_add3_n1997),
    .co(b_add3_n1998));
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:46:17 */
  assign n2003 = {b_add3_n1997, b_add2_n1989, b_add1_n1981, b_add0_n1973};
endmodule

module bcdadder_Brtl
  (input  [3:0] a,
   input  [3:0] b,
   input  ci,
   output [3:0] s,
   output co,
   output vo,
   input  add,
   input  bcd);
  wire [3:0] b2;
  wire [3:0] bin_s;
  wire bin_co;
  wire [3:0] bcd_b;
  wire bcd_co;
  wire ci2;
  wire n1926;
  wire n1927;
  wire n1928;
  wire n1929;
  wire [3:0] n1930;
  wire [3:0] n1931;
  wire n1934;
  wire n1935;
  wire n1936;
  wire n1937;
  wire n1938;
  wire n1939;
  wire n1940;
  wire n1941;
  wire n1942;
  wire n1943;
  wire n1944;
  wire n1945;
  wire n1946;
  wire n1947;
  wire [1:0] n1948;
  wire n1949;
  wire n1950;
  wire n1951;
  wire [2:0] n1952;
  wire n1953;
  wire [3:0] n1954;
  wire n1955;
  wire [3:0] ghdl_id_6263645f636f72725f61646465722e73 ;
  wire ghdl_id_6263645f636f72725f61646465722e636f ;
  wire n1957;
  wire n1958;
  wire n1959;
  wire n1960;
  wire n1961;
  wire n1962;
  wire n1963;
  wire n1964;
  wire n1965;
  wire n1966;
  wire n1967;
  wire n1968;
  assign s = ghdl_id_6263645f636f72725f61646465722e73 ; //(module output)
  assign co = n1958; //(module output)
  assign vo = n1968; //(module output)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:98:16 */
  assign b2 = n1931; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:101:16 */
  assign bcd_b = n1954; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:102:16 */
  assign bcd_co = n1943; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:104:16 */
  assign ci2 = n1955; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:108:36 */
  assign n1926 = ~add;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:108:36 */
  assign n1927 = ~add;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:108:36 */
  assign n1928 = ~add;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:108:36 */
  assign n1929 = ~add;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:108:21 */
  assign n1930 = {n1929, n1928, n1927, n1926};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:108:17 */
  assign n1931 = b ^ n1930;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:110:9 */
  adder4_Brtl bin_adder (
    .a(a),
    .b(b2),
    .ci(ci),
    .s(bin_s),
    .co(bin_co));
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:119:25 */
  assign n1934 = bin_s[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:119:38 */
  assign n1935 = bin_s[2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:119:29 */
  assign n1936 = n1934 & n1935;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:119:52 */
  assign n1937 = bin_s[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:119:65 */
  assign n1938 = bin_s[1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:119:56 */
  assign n1939 = n1937 & n1938;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:119:43 */
  assign n1940 = n1936 | n1939;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:119:85 */
  assign n1941 = ~add;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:119:81 */
  assign n1942 = bin_co ^ n1941;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:119:70 */
  assign n1943 = n1940 | n1942;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:120:18 */
  assign n1944 = ~add;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:120:37 */
  assign n1945 = bcd_co & bcd;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:120:50 */
  assign n1946 = ~add;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:120:46 */
  assign n1947 = n1945 ^ n1946;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:120:26 */
  assign n1948 = {n1944, n1947};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:120:70 */
  assign n1949 = bcd_co & bcd;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:120:83 */
  assign n1950 = ~add;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:120:79 */
  assign n1951 = n1949 ^ n1950;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:120:59 */
  assign n1952 = {n1948, n1951};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:120:94 */
  assign n1953 = ~add;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:120:92 */
  assign n1954 = {n1952, n1953};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:122:16 */
  assign n1955 = ~add;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:123:9 */
  adder4_Brtl bcd_corr_adder (
    .a(bin_s),
    .b(bcd_b),
    .ci(ci2),
    .s(ghdl_id_6263645f636f72725f61646465722e73 ),
    .co());
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:131:31 */
  assign n1957 = ~bcd;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:131:22 */
  assign n1958 = n1957 ? bin_co : n1960;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:131:53 */
  assign n1959 = ~add;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:131:49 */
  assign n1960 = bcd_co ^ n1959;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:132:22 */
  assign n1961 = a[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:132:32 */
  assign n1962 = b2[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:132:26 */
  assign n1963 = n1961 ^ n1962;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:132:16 */
  assign n1964 = ~n1963;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:132:44 */
  assign n1965 = a[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:132:57 */
  assign n1966 = bin_s[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:132:48 */
  assign n1967 = n1965 ^ n1966;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:132:38 */
  assign n1968 = n1964 & n1967;
endmodule

module addsubbcd_Brtl
  (input  [7:0] a,
   input  [7:0] b,
   input  ci,
   input  add,
   input  bcd,
   output [7:0] s,
   output co,
   output vo);
  wire vo1;
  wire co0;
  wire co1;
  wire [3:0] ghdl_id_616464302e73 ;
  wire ghdl_id_616464302e766f ;
  wire [3:0] n1913;
  wire [3:0] n1914;
  wire [3:0] ghdl_id_616464312e73 ;
  wire [3:0] n1917;
  wire [3:0] n1918;
  wire [7:0] n1922;
  assign s = n1922; //(module output)
  assign co = co1; //(module output)
  assign vo = vo1; //(module output)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:162:9 */
  bcdadder_Brtl add0 (
    .a(n1913),
    .b(n1914),
    .ci(ci),
    .add(add),
    .bcd(bcd),
    .s(ghdl_id_616464302e73 ),
    .co(co0),
    .vo());
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:164:23 */
  assign n1913 = a[3:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:165:23 */
  assign n1914 = b[3:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:175:9 */
  bcdadder_Brtl add1 (
    .a(n1917),
    .b(n1918),
    .ci(co0),
    .add(add),
    .bcd(bcd),
    .s(ghdl_id_616464312e73 ),
    .co(co1),
    .vo(vo1));
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:177:23 */
  assign n1917 = a[7:4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:178:23 */
  assign n1918 = b[7:4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/AddSubBCD.vhd:149:17 */
  assign n1922 = {ghdl_id_616464312e73 , ghdl_id_616464302e73 };
endmodule

module huc6280_ag_Brtl
  (input  clk,
   input  rst_n,
   input  ce,
   input  [2:0] pc_ctrl,
   input  [5:0] addr_ctrl,
   input  got_int,
   input  [7:0] di,
   input  [7:0] x,
   input  [7:0] y,
   input  [7:0] dr,
   output [15:0] pc,
   output [15:0] aa,
   output [32:0] ss_do,
   input  [32:0] ss_di,
   input  ss_wr);
  wire [7:0] aal;
  wire [7:0] aah;
  wire savedcarry;
  wire [8:0] newaal;
  wire [7:0] newaah;
  wire [15:0] pcr;
  wire [15:0] nextpc;
  wire [15:0] newpcwithoffset;
  wire n1769;
  wire n1770;
  wire n1771;
  wire n1772;
  wire n1773;
  wire n1774;
  wire n1775;
  wire n1776;
  wire [7:0] n1777;
  wire [15:0] n1778;
  wire [15:0] n1779;
  wire n1783;
  wire n1784;
  wire [15:0] n1786;
  wire [15:0] n1787;
  wire n1789;
  wire [7:0] n1790;
  wire [15:0] n1791;
  wire n1793;
  wire [7:0] n1794;
  wire [15:0] n1795;
  wire n1797;
  wire n1799;
  wire [15:0] n1800;
  wire n1802;
  wire [5:0] n1803;
  reg [15:0] n1804;
  wire n1805;
  wire [15:0] n1807;
  wire [15:0] n1808;
  wire [15:0] n1809;
  wire [2:0] n1816;
  wire [8:0] n1818;
  wire n1820;
  wire [8:0] n1822;
  wire n1824;
  wire [8:0] n1826;
  wire [8:0] n1828;
  wire n1830;
  wire [8:0] n1832;
  wire [8:0] n1834;
  wire [8:0] n1835;
  wire n1837;
  wire [8:0] n1839;
  wire [8:0] n1841;
  wire [8:0] n1842;
  wire n1844;
  wire [8:0] n1846;
  wire n1848;
  wire [8:0] n1850;
  wire [8:0] n1852;
  wire [8:0] n1853;
  wire n1855;
  wire [8:0] n1857;
  wire [6:0] n1858;
  reg [8:0] n1859;
  wire [2:0] n1860;
  wire n1862;
  wire n1864;
  wire [7:0] n1866;
  wire n1868;
  wire [7:0] n1870;
  wire [7:0] n1871;
  wire n1873;
  wire [3:0] n1874;
  reg [7:0] n1875;
  wire n1879;
  wire [7:0] n1881;
  wire [7:0] n1882;
  wire n1883;
  wire [7:0] n1884;
  wire n1885;
  wire [7:0] n1886;
  wire [7:0] n1887;
  wire n1888;
  wire [7:0] n1889;
  wire [7:0] n1890;
  wire n1891;
  wire [15:0] n1902;
  wire [8:0] n1903;
  wire [16:0] n1904;
  wire [32:0] n1905;
  reg [7:0] n1906;
  reg [7:0] n1907;
  reg n1908;
  reg [15:0] n1909;
  assign pc = pcr; //(module output)
  assign aa = n1902; //(module output)
  assign ss_do = n1905; //(module output)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:37:16 */
  assign aal = n1906; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:37:21 */
  assign aah = n1907; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:38:16 */
  assign savedcarry = n1908; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:40:16 */
  assign newaal = n1859; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:41:16 */
  assign newaah = n1875; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:43:16 */
  assign pcr = n1909; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:44:16 */
  assign nextpc = n1804; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:44:24 */
  assign newpcwithoffset = n1779; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:48:88 */
  assign n1769 = aal[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:48:88 */
  assign n1770 = aal[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:48:88 */
  assign n1771 = aal[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:48:88 */
  assign n1772 = aal[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:48:88 */
  assign n1773 = aal[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:48:88 */
  assign n1774 = aal[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:48:88 */
  assign n1775 = aal[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:48:88 */
  assign n1776 = aal[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:48:70 */
  assign n1777 = {n1776, n1775, n1774, n1773, n1772, n1771, n1770, n1769};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:48:93 */
  assign n1778 = {n1777, aal};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:48:59 */
  assign n1779 = pcr + n1778;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:53:25 */
  assign n1783 = pc_ctrl == 3'b000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:56:44 */
  assign n1784 = ~got_int;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:57:82 */
  assign n1786 = pcr + 16'b0000000000000001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:56:33 */
  assign n1787 = n1784 ? n1786 : pcr;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:55:25 */
  assign n1789 = pc_ctrl == 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:62:46 */
  assign n1790 = pcr[15:8]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:62:60 */
  assign n1791 = {n1790, di};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:61:25 */
  assign n1793 = pc_ctrl == 3'b010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:64:51 */
  assign n1794 = pcr[7:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:64:46 */
  assign n1795 = {di, n1794};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:63:25 */
  assign n1797 = pc_ctrl == 3'b011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:65:25 */
  assign n1799 = pc_ctrl == 3'b100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:68:47 */
  assign n1800 = {aah, aal};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:67:25 */
  assign n1802 = pc_ctrl == 3'b110;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:52:17 */
  assign n1803 = {n1802, n1799, n1797, n1793, n1789, n1783};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:52:17 */
  always @*
    case (n1803)
      6'b100000: n1804 = n1800;
      6'b010000: n1804 = newpcwithoffset;
      6'b001000: n1804 = n1795;
      6'b000100: n1804 = n1791;
      6'b000010: n1804 = n1787;
      6'b000001: n1804 = pcr;
      default: n1804 = pcr;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:73:26 */
  assign n1805 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:77:45 */
  assign n1807 = ss_di[15:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:78:25 */
  assign n1808 = ce ? nextpc : pcr;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:76:25 */
  assign n1809 = ss_wr ? n1807 : n1808;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:86:31 */
  assign n1816 = addr_ctrl[5:3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:88:47 */
  assign n1818 = {1'b0, aal};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:87:25 */
  assign n1820 = n1816 == 3'b000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:90:47 */
  assign n1822 = {1'b0, di};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:89:25 */
  assign n1824 = n1816 == 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:92:73 */
  assign n1826 = {1'b0, aal};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:92:80 */
  assign n1828 = n1826 + 9'b000000001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:91:25 */
  assign n1830 = n1816 == 3'b010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:94:73 */
  assign n1832 = {1'b0, aal};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:94:95 */
  assign n1834 = {1'b0, x};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:94:80 */
  assign n1835 = n1832 + n1834;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:93:25 */
  assign n1837 = n1816 == 3'b011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:96:73 */
  assign n1839 = {1'b0, aal};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:96:95 */
  assign n1841 = {1'b0, y};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:96:80 */
  assign n1842 = n1839 + n1841;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:95:25 */
  assign n1844 = n1816 == 3'b100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:98:47 */
  assign n1846 = {1'b0, dr};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:97:25 */
  assign n1848 = n1816 == 3'b101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:100:73 */
  assign n1850 = {1'b0, dr};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:100:94 */
  assign n1852 = {1'b0, y};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:100:79 */
  assign n1853 = n1850 + n1852;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:99:25 */
  assign n1855 = n1816 == 3'b110;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:102:47 */
  assign n1857 = {1'b0, x};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:86:17 */
  assign n1858 = {n1855, n1848, n1844, n1837, n1830, n1824, n1820};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:86:17 */
  always @*
    case (n1858)
      7'b1000000: n1859 = n1853;
      7'b0100000: n1859 = n1846;
      7'b0010000: n1859 = n1842;
      7'b0001000: n1859 = n1835;
      7'b0000100: n1859 = n1828;
      7'b0000010: n1859 = n1822;
      7'b0000001: n1859 = n1818;
      default: n1859 = n1857;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:105:31 */
  assign n1860 = addr_ctrl[2:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:106:25 */
  assign n1862 = n1860 == 3'b000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:108:25 */
  assign n1864 = n1860 == 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:111:74 */
  assign n1866 = aah + 8'b00000001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:110:25 */
  assign n1868 = n1860 == 3'b010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:113:86 */
  assign n1870 = {7'b0000000, savedcarry};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:113:74 */
  assign n1871 = aah + n1870;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:112:25 */
  assign n1873 = n1860 == 3'b011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:105:17 */
  assign n1874 = {n1873, n1868, n1864, n1862};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:105:17 */
  always @*
    case (n1874)
      4'b1000: n1875 = n1871;
      4'b0100: n1875 = n1866;
      4'b0010: n1875 = di;
      4'b0001: n1875 = aah;
      default: n1875 = aah;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:122:26 */
  assign n1879 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:128:52 */
  assign n1881 = ss_di[23:16]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:129:52 */
  assign n1882 = ss_di[31:24]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:130:52 */
  assign n1883 = ss_di[32]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:132:46 */
  assign n1884 = newaal[7:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:133:53 */
  assign n1885 = newaal[8]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:131:25 */
  assign n1886 = ce ? n1884 : aal;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:131:25 */
  assign n1887 = ce ? newaah : aah;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:131:25 */
  assign n1888 = ce ? n1885 : savedcarry;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:127:25 */
  assign n1889 = ss_wr ? n1881 : n1886;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:127:25 */
  assign n1890 = ss_wr ? n1882 : n1887;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:127:25 */
  assign n1891 = ss_wr ? n1883 : n1888;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:139:19 */
  assign n1902 = {aah, aal};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:143:29 */
  assign n1903 = {savedcarry, aah};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:143:35 */
  assign n1904 = {n1903, aal};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:143:41 */
  assign n1905 = {n1904, pcr};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:126:17 */
  always @(posedge clk or posedge n1879)
    if (n1879)
      n1906 <= 8'b00000000;
    else
      n1906 <= n1889;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:126:17 */
  always @(posedge clk or posedge n1879)
    if (n1879)
      n1907 <= 8'b00000000;
    else
      n1907 <= n1890;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:126:17 */
  always @(posedge clk or posedge n1879)
    if (n1879)
      n1908 <= 1'b0;
    else
      n1908 <= n1891;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_AG.vhd:75:17 */
  always @(posedge clk or posedge n1805)
    if (n1805)
      n1909 <= 16'b0000000000000000;
    else
      n1909 <= n1809;
endmodule

module alu_Brtl
  (input  clk,
   input  en,
   input  [7:0] l,
   input  [7:0] r,
   input  [2:0] ghdl_id_6374726c5b6673746f705d ,
   input  [2:0] ghdl_id_6374726c5b7365636f705d ,
   input  ghdl_id_6374726c5b66635d ,
   input  bcd,
   input  ci,
   input  vi,
   input  ni,
   output co,
   output vo,
   output no,
   output zo,
   output [7:0] res,
   output ss_savedc_o,
   input  ss_savedc_i,
   input  ss_wr);
  wire [6:0] n1625;
  wire [7:0] intl;
  wire [7:0] intr;
  wire cr;
  wire addin;
  wire bcdin;
  wire ciin;
  wire savedc;
  wire [7:0] adds;
  wire addco;
  wire addvo;
  wire [7:0] result;
  wire [2:0] n1634;
  wire n1635;
  wire [6:0] n1636;
  wire [7:0] n1638;
  wire n1640;
  wire n1641;
  wire [6:0] n1642;
  wire [7:0] n1643;
  wire n1645;
  wire n1646;
  wire [6:0] n1647;
  wire [7:0] n1649;
  wire n1651;
  wire n1652;
  wire [6:0] n1653;
  wire [7:0] n1654;
  wire n1656;
  wire n1657;
  wire n1658;
  wire n1659;
  wire n1660;
  wire n1662;
  wire n1664;
  wire n1665;
  wire n1667;
  wire n1669;
  wire [7:0] n1670;
  wire [7:0] n1671;
  wire [7:0] n1678;
  reg n1679;
  reg n1681;
  wire n1684;
  wire n1685;
  wire n1686;
  wire n1687;
  wire n1688;
  wire n1695;
  wire n1696;
  wire [2:0] n1701;
  wire [7:0] n1702;
  wire n1704;
  wire [7:0] n1705;
  wire n1707;
  wire [7:0] n1708;
  wire n1710;
  wire n1712;
  wire n1714;
  wire n1715;
  wire n1717;
  wire n1718;
  wire n1720;
  wire n1721;
  wire n1722;
  wire [7:0] n1723;
  wire [7:0] n1724;
  wire [7:0] n1725;
  wire [7:0] n1726;
  wire n1728;
  wire [5:0] n1729;
  reg n1730;
  wire [7:0] n1731;
  wire n1735;
  wire [2:0] n1736;
  wire n1737;
  wire n1738;
  wire n1739;
  wire n1740;
  wire n1741;
  wire n1743;
  wire n1744;
  wire n1745;
  wire n1747;
  wire n1748;
  wire n1749;
  wire n1751;
  wire n1752;
  wire n1753;
  wire n1755;
  wire [3:0] n1756;
  reg n1757;
  reg n1758;
  wire n1762;
  wire n1763;
  reg n1765;
  assign co = n1730; //(module output)
  assign vo = n1757; //(module output)
  assign no = n1758; //(module output)
  assign zo = n1763; //(module output)
  assign res = result; //(module output)
  assign ss_savedc_o = savedc; //(module output)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:12:8 */
  assign n1625 = {ghdl_id_6374726c5b66635d , ghdl_id_6374726c5b7365636f705d , ghdl_id_6374726c5b6673746f705d };
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:37:16 */
  assign intl = n1671; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:38:16 */
  assign intr = n1678; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:39:16 */
  assign cr = n1679; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:40:16 */
  assign addin = n1688; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:41:16 */
  assign bcdin = n1681; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:42:16 */
  assign ciin = n1686; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:43:16 */
  assign savedc = n1765; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:48:16 */
  assign result = n1731; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:56:27 */
  assign n1634 = n1625[2:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:58:40 */
  assign n1635 = l[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:59:42 */
  assign n1636 = l[6:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:59:55 */
  assign n1638 = {n1636, 1'b0};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:57:25 */
  assign n1640 = n1634 == 3'b000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:62:40 */
  assign n1641 = l[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:63:42 */
  assign n1642 = l[6:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:63:55 */
  assign n1643 = {n1642, ci};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:61:25 */
  assign n1645 = n1634 == 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:66:40 */
  assign n1646 = l[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:67:48 */
  assign n1647 = l[7:1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:67:45 */
  assign n1649 = {1'b0, n1647};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:65:25 */
  assign n1651 = n1634 == 3'b010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:70:40 */
  assign n1652 = l[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:71:47 */
  assign n1653 = l[7:1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:71:44 */
  assign n1654 = {ci, n1653};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:69:25 */
  assign n1656 = n1634 == 3'b011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:76:60 */
  assign n1657 = n1625[4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:76:46 */
  assign n1658 = bcd & n1657;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:76:78 */
  assign n1659 = n1625[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:76:64 */
  assign n1660 = n1658 & n1659;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:73:25 */
  assign n1662 = n1634 == 3'b100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:77:25 */
  assign n1664 = n1634 == 3'b101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:83:49 */
  assign n1665 = n1625[5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:80:25 */
  assign n1667 = n1634 == 3'b110;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:84:25 */
  assign n1669 = n1634 == 3'b111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:56:17 */
  assign n1670 = {n1669, n1667, n1664, n1662, n1656, n1651, n1645, n1640};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:56:17 */
  // Q009: complete first-op binary decode, no combinational feedback.
  function [7:0] q009_first_l;
    input [2:0] op;
    input [7:0] v0,v1,v2,v3,v4;
    begin
      case (op)
        3'b000: q009_first_l = v0;
        3'b001: q009_first_l = v1;
        3'b010: q009_first_l = v2;
        3'b011: q009_first_l = v3;
        3'b100, 3'b101, 3'b110, 3'b111: q009_first_l = v4;
        default: q009_first_l = 8'h00;
      endcase
    end
  endfunction
  assign n1671 = q009_first_l(n1634,n1638,n1643,n1649,n1654,l);
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:56:17 */
  // Q009: complete first-op binary decode, no combinational feedback.
  function [7:0] q009_first_r;
    input [2:0] op;
    input [7:0] right;
    begin
      case (op)
        3'b000, 3'b001, 3'b010, 3'b011, 3'b111: q009_first_r = 8'h00;
        3'b100, 3'b101: q009_first_r = right;
        3'b110: q009_first_r = 8'h01;
        default: q009_first_r = 8'h00;
      endcase
    end
  endfunction
  assign n1678 = q009_first_r(n1634,r);
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:56:17 */
  always @*
    case (n1670)
      8'b10000000: n1679 = savedc;
      8'b01000000: n1679 = n1665;
      8'b00100000: n1679 = ci;
      8'b00010000: n1679 = ci;
      8'b00001000: n1679 = n1652;
      8'b00000100: n1679 = n1646;
      8'b00000010: n1679 = n1641;
      8'b00000001: n1679 = n1635;
      default: n1679 = ci;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:56:17 */
  always @*
    case (n1670)
      8'b10000000: n1681 = 1'b0;
      8'b01000000: n1681 = 1'b0;
      8'b00100000: n1681 = 1'b0;
      8'b00010000: n1681 = n1660;
      8'b00001000: n1681 = 1'b0;
      8'b00000100: n1681 = 1'b0;
      8'b00000010: n1681 = 1'b0;
      8'b00000001: n1681 = 1'b0;
      default: n1681 = 1'b0;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:92:37 */
  assign n1684 = n1625[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:92:23 */
  assign n1685 = ~n1684;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:92:20 */
  assign n1686 = cr | n1685;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:93:32 */
  assign n1687 = n1625[5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:93:18 */
  assign n1688 = ~n1687;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:95:9 */
  addsubbcd_Brtl addsub (
    .a(intl),
    .b(intr),
    .ci(ciin),
    .add(addin),
    .bcd(bcdin),
    .s(adds),
    .co(addco),
    .vo(addvo));
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:112:25 */
  assign n1695 = en ? addco : savedc;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:110:25 */
  assign n1696 = ss_wr ? ss_savedc_i : n1695;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:122:27 */
  assign n1701 = n1625[5:3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:125:48 */
  assign n1702 = intl | intr;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:123:25 */
  assign n1704 = n1701 == 3'b000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:128:48 */
  assign n1705 = intl & intr;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:126:25 */
  assign n1707 = n1701 == 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:131:48 */
  assign n1708 = intl ^ intr;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:129:25 */
  assign n1710 = n1701 == 3'b010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:132:25 */
  assign n1712 = n1701 == 3'b011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:132:36 */
  assign n1714 = n1701 == 3'b110;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:132:36 */
  assign n1715 = n1712 | n1714;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:132:44 */
  assign n1717 = n1701 == 3'b111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:132:44 */
  assign n1718 = n1715 | n1717;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:135:25 */
  assign n1720 = n1701 == 3'b100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:140:41 */
  assign n1721 = n1625[6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:140:44 */
  assign n1722 = ~n1721;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:141:61 */
  assign n1723 = ~intl;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:141:56 */
  assign n1724 = intr & n1723;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:143:56 */
  assign n1725 = intr | intl;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:140:33 */
  assign n1726 = n1722 ? n1724 : n1725;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:138:25 */
  assign n1728 = n1701 == 3'b101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:122:17 */
  assign n1729 = {n1728, n1720, n1718, n1710, n1707, n1704};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:122:17 */
  // Exhaustive binary secOp: eliminate GHDL one-hot latch feedback.
  always @*
    case (n1701)
      3'b011, 3'b110, 3'b111: n1730 = addco;
      default: n1730 = cr;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:122:17 */
  // Q009: all eight legal second-op values; no result latch feedback.
  function [7:0] q009_second;
    input [2:0] op;
    input [7:0] vor,vand,vxor,vasum,vleft,vtest;
    begin
      case (op)
        3'b000: q009_second = vor;
        3'b001: q009_second = vand;
        3'b010: q009_second = vxor;
        3'b011, 3'b110, 3'b111: q009_second = vasum;
        3'b100: q009_second = vleft;
        3'b101: q009_second = vtest;
        default: q009_second = 8'h00;
      endcase
    end
  endfunction
  assign n1731 = q009_second(n1701,n1702,n1705,n1708,adds,intl,n1726);
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:152:29 */
  assign n1735 = result[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:153:27 */
  assign n1736 = n1625[5:3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:155:41 */
  assign n1737 = n1625[6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:156:51 */
  assign n1738 = intr[6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:157:51 */
  assign n1739 = intr[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:155:33 */
  assign n1740 = n1737 ? n1738 : vi;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:155:33 */
  assign n1741 = n1737 ? n1739 : n1735;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:154:25 */
  assign n1743 = n1736 == 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:160:42 */
  assign n1744 = ~bcdin;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:160:33 */
  assign n1745 = n1744 ? addvo : vi;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:159:25 */
  assign n1747 = n1736 == 3'b011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:164:43 */
  assign n1748 = intr[6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:165:43 */
  assign n1749 = intr[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:163:25 */
  assign n1751 = n1736 == 3'b101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:167:42 */
  assign n1752 = ~bcdin;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:167:33 */
  assign n1753 = n1752 ? addvo : vi;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:166:25 */
  assign n1755 = n1736 == 3'b111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:153:17 */
  assign n1756 = {n1755, n1751, n1747, n1743};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:153:17 */
  always @*
    case (n1756)
      4'b1000: n1757 = n1753;
      4'b0100: n1757 = n1748;
      4'b0010: n1757 = n1745;
      4'b0001: n1757 = n1740;
      default: n1757 = vi;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:153:17 */
  always @*
    case (n1756)
      4'b1000: n1758 = n1735;
      4'b0100: n1758 = n1749;
      4'b0010: n1758 = n1735;
      4'b0001: n1758 = n1741;
      default: n1758 = n1735;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:175:31 */
  assign n1762 = result == 8'b00000000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:175:19 */
  assign n1763 = n1762 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_ALU.vhd:109:17 */
  always @(posedge clk)
    n1765 <= n1696;
endmodule

module huc6280_mc_Brtl
  (input  clk,
   input  rst_n,
   input  en,
   input  [7:0] ir,
   input  [4:0] state,
   output [1:0] ghdl_id_6d5b73746174655f6374726c5d ,
   output [2:0] ghdl_id_6d5b616464725f6275735d ,
   output [1:0] ghdl_id_6d5b6c6f61645f73646c685d ,
   output [2:0] ghdl_id_6d5b6c6f61645f705d ,
   output [2:0] ghdl_id_6d5b6c6f61645f745d ,
   output [5:0] ghdl_id_6d5b616464725f6374726c5d ,
   output [2:0] ghdl_id_6d5b6c6f61645f70635d ,
   output [2:0] ghdl_id_6d5b6c6f61645f73705d ,
   output [2:0] ghdl_id_6d5b6178795f6374726c5d ,
   output [3:0] ghdl_id_6d5b616c756275735f6374726c5d ,
   output [3:0] ghdl_id_6d5b6f75745f6275735d ,
   output ghdl_id_6d5b6d656d5f6379636c655d ,
   output [6:0] ghdl_id_6d5b616c755f6374726c5d ,
   input  [41:0] ss_di,
   output [41:0] ss_do,
   input  ss_wr);
  wire [1:0] n1488;
  wire [2:0] n1489;
  wire [1:0] n1490;
  wire [2:0] n1491;
  wire [2:0] n1492;
  wire [5:0] n1493;
  wire [2:0] n1494;
  wire [2:0] n1495;
  wire [2:0] n1496;
  wire [3:0] n1497;
  wire [3:0] n1498;
  wire n1499;
  wire [6:0] n1500;
  wire [41:0] mi;
  wire [6:0] aluflags;
  wire [4:0] n1502;
  wire n1512;
  wire [1:0] n1514;
  wire [2:0] n1515;
  wire [1:0] n1516;
  wire [2:0] n1517;
  wire [2:0] n1518;
  wire [5:0] n1519;
  wire [2:0] n1520;
  wire [2:0] n1521;
  wire [2:0] n1522;
  wire [3:0] n1523;
  wire [4:0] n1524;
  wire [3:0] n1525;
  wire n1526;
  wire [41:0] n1527;
  wire [2:0] n1528;
  wire [10:0] n1529;
  wire n1531;
  wire [1:0] n1532;
  wire n1534;
  wire [1:0] n1541;
  wire n1543;
  wire [1:0] n1550;
  wire n1552;
  wire [41:0] n1559;
  wire [41:0] n1560;
  wire [41:0] n1561;
  wire [41:0] n1563;
  wire [41:0] n1564;
  wire [41:0] n1566;
  wire [1:0] n1574;
  wire [2:0] n1575;
  wire [4:0] n1576;
  wire [1:0] n1577;
  wire [6:0] n1578;
  wire [2:0] n1579;
  wire [9:0] n1580;
  wire [2:0] n1581;
  wire [12:0] n1582;
  wire [5:0] n1583;
  wire [18:0] n1584;
  wire [2:0] n1585;
  wire [21:0] n1586;
  wire [2:0] n1587;
  wire [24:0] n1588;
  wire [2:0] n1589;
  wire [27:0] n1590;
  wire [3:0] n1591;
  wire [31:0] n1592;
  wire [4:0] n1593;
  wire [36:0] n1594;
  wire [3:0] n1595;
  wire [40:0] n1596;
  wire n1597;
  wire [41:0] n1598;
  wire [1:0] n1599;
  wire [2:0] n1600;
  wire [1:0] n1601;
  wire [2:0] n1602;
  wire [2:0] n1603;
  wire [5:0] n1604;
  wire [2:0] n1605;
  wire [2:0] n1606;
  wire [2:0] n1607;
  wire [3:0] n1608;
  wire [3:0] n1609;
  wire n1610;
  wire [43:0] n1611;
  wire [41:0] n1612;
  wire [6:0] n1615; // mem_rd
  wire [41:0] n1618; // mem_rd
  wire [41:0] n1621; // mem_rd
  wire [41:0] n1624; // mem_rd
  assign ghdl_id_6d5b73746174655f6374726c5d  = n1488; //(module output)
  assign ghdl_id_6d5b616464725f6275735d  = n1489; //(module output)
  assign ghdl_id_6d5b6c6f61645f73646c685d  = n1490; //(module output)
  assign ghdl_id_6d5b6c6f61645f705d  = n1491; //(module output)
  assign ghdl_id_6d5b6c6f61645f745d  = n1492; //(module output)
  assign ghdl_id_6d5b616464725f6374726c5d  = n1493; //(module output)
  assign ghdl_id_6d5b6c6f61645f70635d  = n1494; //(module output)
  assign ghdl_id_6d5b6c6f61645f73705d  = n1495; //(module output)
  assign ghdl_id_6d5b6178795f6374726c5d  = n1496; //(module output)
  assign ghdl_id_6d5b616c756275735f6374726c5d  = n1497; //(module output)
  assign ghdl_id_6d5b6f75745f6275735d  = n1498; //(module output)
  assign ghdl_id_6d5b6d656d5f6379636c655d  = n1499; //(module output)
  assign ghdl_id_6d5b616c755f6374726c5d  = n1500; //(module output)
  assign ss_do = n1598; //(module output)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:12:8 */
  assign n1488 = n1611[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:12:8 */
  assign n1489 = n1611[4:2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:12:8 */
  assign n1490 = n1611[6:5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:12:8 */
  assign n1491 = n1611[9:7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:12:8 */
  assign n1492 = n1611[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:12:8 */
  assign n1493 = n1611[18:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:12:8 */
  assign n1494 = n1611[21:19]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:12:8 */
  assign n1495 = n1611[24:22]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:12:8 */
  assign n1496 = n1611[27:25]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:12:8 */
  assign n1497 = n1611[31:28]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:12:8 */
  assign n1498 = n1611[35:32]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:12:8 */
  assign n1499 = n1611[36]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:12:8 */
  assign n1500 = n1611[43:37]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6977:16 */
  assign mi = n1612; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6978:16 */
  assign aluflags = n1615; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6982:52 */
  assign n1502 = mi[36:32]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6987:26 */
  assign n1512 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6992:45 */
  assign n1514 = ss_di[41:40]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6992:66 */
  assign n1515 = ss_di[39:37]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6992:87 */
  assign n1516 = ss_di[36:35]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6993:45 */
  assign n1517 = ss_di[34:32]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6993:66 */
  assign n1518 = ss_di[31:29]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6993:87 */
  assign n1519 = ss_di[28:23]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6994:45 */
  assign n1520 = ss_di[22:20]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6994:66 */
  assign n1521 = ss_di[19:17]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6994:87 */
  assign n1522 = ss_di[16:14]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6995:45 */
  assign n1523 = ss_di[13:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6995:66 */
  assign n1524 = ss_di[9:5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6995:87 */
  assign n1525 = ss_di[4:1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6996:45 */
  assign n1526 = ss_di[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6992:39 */
  assign n1527 = {n1526, n1525, n1524, n1523, n1522, n1521, n1520, n1519, n1518, n1517, n1516, n1515, n1514};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6998:56 */
  assign n1528 = state[2:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6998:50 */
  assign n1529 = {ir, n1528};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6999:42 */
  assign n1531 = state == 5'b00000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7001:44 */
  assign n1532 = state[4:3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7001:57 */
  assign n1534 = n1532 == 2'b00;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7003:44 */
  assign n1541 = state[4:3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7003:57 */
  assign n1543 = n1541 == 2'b01;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7005:44 */
  assign n1550 = state[4:3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7005:57 */
  assign n1552 = n1550 == 2'b10;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7005:33 */

  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7013:21 */
  assign n1574 = mi[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7013:37 */
  assign n1575 = mi[4:2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7013:32 */
  assign n1576 = {n1574, n1575};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7013:51 */
  assign n1577 = mi[6:5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7013:46 */
  assign n1578 = {n1576, n1577};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7013:66 */
  assign n1579 = mi[9:7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7013:61 */
  assign n1580 = {n1578, n1579};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7013:78 */
  assign n1581 = mi[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7013:73 */
  assign n1582 = {n1580, n1581};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7014:21 */
  assign n1583 = mi[18:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7013:85 */
  assign n1584 = {n1582, n1583};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7014:36 */
  assign n1585 = mi[21:19]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7014:31 */
  assign n1586 = {n1584, n1585};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7014:49 */
  assign n1587 = mi[24:22]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7014:44 */
  assign n1588 = {n1586, n1587};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7014:62 */
  assign n1589 = mi[27:25]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7014:57 */
  assign n1590 = {n1588, n1589};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7014:76 */
  assign n1591 = mi[31:28]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7014:71 */
  assign n1592 = {n1590, n1591};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7015:21 */
  assign n1593 = mi[36:32]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7014:88 */
  assign n1594 = {n1592, n1593};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7015:34 */
  assign n1595 = mi[40:37]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7015:29 */
  assign n1596 = {n1594, n1595};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7015:47 */
  assign n1597 = mi[41]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7015:42 */
  assign n1598 = {n1596, n1597};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7017:18 */
  assign n1599 = mi[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7018:28 */
  assign n1600 = mi[4:2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7019:28 */
  assign n1601 = mi[6:5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7020:28 */
  assign n1602 = mi[9:7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7021:28 */
  assign n1603 = mi[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7022:28 */
  assign n1604 = mi[18:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7023:28 */
  assign n1605 = mi[21:19]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7024:28 */
  assign n1606 = mi[24:22]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7025:28 */
  assign n1607 = mi[27:25]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7026:28 */
  assign n1608 = mi[31:28]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7027:28 */
  assign n1609 = mi[40:37]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7028:28 */
  assign n1610 = mi[41]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7017:14 */
  assign n1611 = {aluflags, n1610, n1609, n1608, n1607, n1606, n1605, n1604, n1603, n1602, n1601, n1600, n1599};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6989:17 */

  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6982:29 */
  reg [6:0] n1613[17:0] ; // memory
  initial begin
    n1613[17] = 7'b0011111;
    n1613[16] = 7'b0111111;
    n1613[15] = 7'b0110100;
    n1613[14] = 7'b1101100;
    n1613[13] = 7'b0101100;
    n1613[12] = 7'b1001100;
    n1613[11] = 7'b0100011;
    n1613[10] = 7'b0100001;
    n1613[9] = 7'b0100010;
    n1613[8] = 7'b0100000;
    n1613[7] = 7'b0011110;
    n1613[6] = 7'b0111110;
    n1613[5] = 7'b1111100;
    n1613[4] = 7'b0011100;
    n1613[3] = 7'b0010100;
    n1613[2] = 7'b0000100;
    n1613[1] = 7'b0001100;
    n1613[0] = 7'b0100100;
    end
  assign n1615 = n1613[n1502];
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:6982:29 */
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7002:54 */

  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7002:54 */
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7004:54 */

  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7004:54 */
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7006:54 */

  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_MC.vhd:7006:54 */

  // Synchronous index ROM, with exact 42-bit dictionary expansion.
  // Preserve original MI register latency, async reset, restore and holds.
  // P007: two synchronous 256x36 ROMs hold state-local index fields.
  // Preserve original table-read, held address, reset, and save-state overrides.
  (* ramstyle="M10K" *) reg [35:0] micro_pack_0[0:255];
  (* ramstyle="M10K" *) reg [35:0] micro_pack_1[0:255];
  reg [35:0] pack_q0, pack_q1;
  reg [4:0] micro_state;
  reg [7:0] micro_code;
  reg [12:0] held_addr;
  reg override_active;
  reg [41:0] override_mi;
  wire table_read = en && !ss_wr && state!=0 && state[4:3]!=2'b11;
  wire [12:0] addr = table_read ? {state[4:3],ir,state[2:0]} : held_addr;
  always @(posedge clk) begin
    micro_state <= {addr[12:11],addr[2:0]};
    pack_q0 <= micro_pack_0[addr[10:3]];
    pack_q1 <= micro_pack_1[addr[10:3]];
  end
  always @* begin
    micro_code=8'hxx;
    case(micro_state)
      5'd0: micro_code=8'd36;
      5'd1: case(pack_q0[0 +: 6])
        6'd0: micro_code=8'd0;
        6'd1: micro_code=8'd1;
        6'd2: micro_code=8'd23;
        6'd3: micro_code=8'd24;
        6'd4: micro_code=8'd27;
        6'd5: micro_code=8'd28;
        6'd6: micro_code=8'd36;
        6'd7: micro_code=8'd40;
        6'd8: micro_code=8'd42;
        6'd9: micro_code=8'd43;
        6'd10: micro_code=8'd59;
        6'd11: micro_code=8'd65;
        6'd12: micro_code=8'd72;
        6'd13: micro_code=8'd73;
        6'd14: micro_code=8'd74;
        6'd15: micro_code=8'd75;
        6'd16: micro_code=8'd76;
        6'd17: micro_code=8'd77;
        6'd18: micro_code=8'd78;
        6'd19: micro_code=8'd79;
        6'd20: micro_code=8'd80;
        6'd21: micro_code=8'd81;
        6'd22: micro_code=8'd82;
        6'd23: micro_code=8'd83;
        6'd24: micro_code=8'd84;
        6'd25: micro_code=8'd87;
        6'd26: micro_code=8'd91;
        6'd27: micro_code=8'd95;
        6'd28: micro_code=8'd99;
        6'd29: micro_code=8'd104;
        6'd30: micro_code=8'd107;
        6'd31: micro_code=8'd108;
        6'd32: micro_code=8'd110;
        6'd33: micro_code=8'd113;
        6'd34: micro_code=8'd114;
        6'd35: micro_code=8'd116;
        6'd36: micro_code=8'd119;
        6'd37: micro_code=8'd122;
        6'd38: micro_code=8'd125;
        6'd39: micro_code=8'd128;
        6'd40: micro_code=8'd131;
        6'd41: micro_code=8'd142;
        6'd42: micro_code=8'd145;
        6'd43: micro_code=8'd148;
        6'd44: micro_code=8'd159;
        default: micro_code=8'hxx;
      endcase
      5'd2: case(pack_q1[6 +: 5])
        5'd0: micro_code=8'd0;
        5'd1: micro_code=8'd1;
        5'd2: micro_code=8'd3;
        5'd3: micro_code=8'd4;
        5'd4: micro_code=8'd10;
        5'd5: micro_code=8'd11;
        5'd6: micro_code=8'd12;
        5'd7: micro_code=8'd13;
        5'd8: micro_code=8'd23;
        5'd9: micro_code=8'd31;
        5'd10: micro_code=8'd41;
        5'd11: micro_code=8'd42;
        5'd12: micro_code=8'd44;
        5'd13: micro_code=8'd45;
        5'd14: micro_code=8'd151;
        5'd15: micro_code=8'd152;
        5'd16: micro_code=8'd156;
        5'd17: micro_code=8'd160;
        5'd18: micro_code=8'd169;
        5'd19: micro_code=8'd170;
        5'd20: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd3: case(pack_q1[0 +: 6])
        6'd0: micro_code=8'd0;
        6'd1: micro_code=8'd2;
        6'd2: micro_code=8'd3;
        6'd3: micro_code=8'd8;
        6'd4: micro_code=8'd9;
        6'd5: micro_code=8'd10;
        6'd6: micro_code=8'd14;
        6'd7: micro_code=8'd26;
        6'd8: micro_code=8'd33;
        6'd9: micro_code=8'd41;
        6'd10: micro_code=8'd44;
        6'd11: micro_code=8'd56;
        6'd12: micro_code=8'd57;
        6'd13: micro_code=8'd62;
        6'd14: micro_code=8'd63;
        6'd15: micro_code=8'd69;
        6'd16: micro_code=8'd70;
        6'd17: micro_code=8'd86;
        6'd18: micro_code=8'd90;
        6'd19: micro_code=8'd94;
        6'd20: micro_code=8'd98;
        6'd21: micro_code=8'd103;
        6'd22: micro_code=8'd106;
        6'd23: micro_code=8'd112;
        6'd24: micro_code=8'd118;
        6'd25: micro_code=8'd121;
        6'd26: micro_code=8'd124;
        6'd27: micro_code=8'd127;
        6'd28: micro_code=8'd130;
        6'd29: micro_code=8'd135;
        6'd30: micro_code=8'd136;
        6'd31: micro_code=8'd138;
        6'd32: micro_code=8'd139;
        6'd33: micro_code=8'd141;
        6'd34: micro_code=8'd144;
        6'd35: micro_code=8'd147;
        6'd36: micro_code=8'd150;
        6'd37: micro_code=8'd154;
        6'd38: micro_code=8'd155;
        6'd39: micro_code=8'd158;
        6'd40: micro_code=8'd164;
        6'd41: micro_code=8'd170;
        6'd42: micro_code=8'd171;
        6'd43: micro_code=8'd173;
        6'd44: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd4: case(pack_q0[6 +: 6])
        6'd0: micro_code=8'd0;
        6'd1: micro_code=8'd1;
        6'd2: micro_code=8'd2;
        6'd3: micro_code=8'd25;
        6'd4: micro_code=8'd34;
        6'd5: micro_code=8'd35;
        6'd6: micro_code=8'd42;
        6'd7: micro_code=8'd47;
        6'd8: micro_code=8'd53;
        6'd9: micro_code=8'd54;
        6'd10: micro_code=8'd55;
        6'd11: micro_code=8'd61;
        6'd12: micro_code=8'd64;
        6'd13: micro_code=8'd68;
        6'd14: micro_code=8'd85;
        6'd15: micro_code=8'd89;
        6'd16: micro_code=8'd93;
        6'd17: micro_code=8'd97;
        6'd18: micro_code=8'd101;
        6'd19: micro_code=8'd102;
        6'd20: micro_code=8'd105;
        6'd21: micro_code=8'd111;
        6'd22: micro_code=8'd117;
        6'd23: micro_code=8'd120;
        6'd24: micro_code=8'd123;
        6'd25: micro_code=8'd126;
        6'd26: micro_code=8'd129;
        6'd27: micro_code=8'd134;
        6'd28: micro_code=8'd137;
        6'd29: micro_code=8'd140;
        6'd30: micro_code=8'd143;
        6'd31: micro_code=8'd146;
        6'd32: micro_code=8'd149;
        6'd33: micro_code=8'd153;
        6'd34: micro_code=8'd157;
        6'd35: micro_code=8'd170;
        6'd36: micro_code=8'd171;
        6'd37: micro_code=8'd172;
        6'd38: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd5: case(pack_q0[12 +: 4])
        4'd0: micro_code=8'd0;
        4'd1: micro_code=8'd1;
        4'd2: micro_code=8'd2;
        4'd3: micro_code=8'd32;
        4'd4: micro_code=8'd37;
        4'd5: micro_code=8'd43;
        4'd6: micro_code=8'd49;
        4'd7: micro_code=8'd54;
        4'd8: micro_code=8'd163;
        4'd9: micro_code=8'd168;
        4'd10: micro_code=8'd171;
        4'd11: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd6: case(pack_q1[11 +: 5])
        5'd0: micro_code=8'd0;
        5'd1: micro_code=8'd6;
        5'd2: micro_code=8'd7;
        5'd3: micro_code=8'd9;
        5'd4: micro_code=8'd46;
        5'd5: micro_code=8'd48;
        5'd6: micro_code=8'd50;
        5'd7: micro_code=8'd52;
        5'd8: micro_code=8'd55;
        5'd9: micro_code=8'd71;
        5'd10: micro_code=8'd85;
        5'd11: micro_code=8'd89;
        5'd12: micro_code=8'd93;
        5'd13: micro_code=8'd97;
        5'd14: micro_code=8'd101;
        5'd15: micro_code=8'd133;
        5'd16: micro_code=8'd140;
        5'd17: micro_code=8'd149;
        5'd18: micro_code=8'd161;
        5'd19: micro_code=8'd163;
        5'd20: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd7: case(pack_q1[20 +: 3])
        3'd0: micro_code=8'd1;
        3'd1: micro_code=8'd8;
        3'd2: micro_code=8'd24;
        3'd3: micro_code=8'd38;
        3'd4: micro_code=8'd51;
        3'd5: micro_code=8'd132;
        3'd6: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd8: case(pack_q1[32 +: 2])
        2'd0: micro_code=8'd40;
        2'd1: micro_code=8'd42;
        2'd2: micro_code=8'd58;
        2'd3: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd9: case(pack_q1[23 +: 3])
        3'd0: micro_code=8'd0;
        3'd1: micro_code=8'd3;
        3'd2: micro_code=8'd5;
        3'd3: micro_code=8'd39;
        3'd4: micro_code=8'd41;
        3'd5: micro_code=8'd44;
        3'd6: micro_code=8'd45;
        3'd7: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd10: case(pack_q0[16 +: 4])
        4'd0: micro_code=8'd0;
        4'd1: micro_code=8'd2;
        4'd2: micro_code=8'd30;
        4'd3: micro_code=8'd33;
        4'd4: micro_code=8'd88;
        4'd5: micro_code=8'd92;
        4'd6: micro_code=8'd96;
        4'd7: micro_code=8'd100;
        4'd8: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd11: case(pack_q0[24 +: 3])
        3'd0: micro_code=8'd0;
        3'd1: micro_code=8'd5;
        3'd2: micro_code=8'd29;
        3'd3: micro_code=8'd34;
        3'd4: micro_code=8'd35;
        3'd5: micro_code=8'd162;
        3'd6: micro_code=8'd163;
        3'd7: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd12: case(pack_q1[16 +: 4])
        4'd0: micro_code=8'd0;
        4'd1: micro_code=8'd1;
        4'd2: micro_code=8'd2;
        4'd3: micro_code=8'd5;
        4'd4: micro_code=8'd15;
        4'd5: micro_code=8'd88;
        4'd6: micro_code=8'd92;
        4'd7: micro_code=8'd96;
        4'd8: micro_code=8'd100;
        4'd9: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd13: case(pack_q0[20 +: 4])
        4'd0: micro_code=8'd19;
        4'd1: micro_code=8'd29;
        4'd2: micro_code=8'd88;
        4'd3: micro_code=8'd92;
        4'd4: micro_code=8'd96;
        4'd5: micro_code=8'd100;
        4'd6: micro_code=8'd162;
        4'd7: micro_code=8'd163;
        4'd8: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd14: case(pack_q1[26 +: 3])
        3'd0: micro_code=8'd1;
        3'd1: micro_code=8'd5;
        3'd2: micro_code=8'd109;
        3'd3: micro_code=8'd115;
        3'd4: micro_code=8'd162;
        3'd5: micro_code=8'd163;
        3'd6: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd15: case(pack_q0[27 +: 3])
        3'd0: micro_code=8'd1;
        3'd1: micro_code=8'd17;
        3'd2: micro_code=8'd21;
        3'd3: micro_code=8'd88;
        3'd4: micro_code=8'd92;
        3'd5: micro_code=8'd96;
        3'd6: micro_code=8'd100;
        3'd7: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd16: case(pack_q1[29 +: 3])
        3'd0: micro_code=8'd162;
        3'd1: micro_code=8'd163;
        3'd2: micro_code=8'd165;
        3'd3: micro_code=8'd166;
        3'd4: micro_code=8'd167;
        3'd5: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd17: case(pack_q0[30 +: 3])
        3'd0: micro_code=8'd0;
        3'd1: micro_code=8'd1;
        3'd2: micro_code=8'd18;
        3'd3: micro_code=8'd22;
        3'd4: micro_code=8'd24;
        3'd5: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd18: case(pack_q0[33 +: 1])
        1'd0: micro_code=8'd16;
        1'd1: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd19: case(pack_q0[34 +: 1])
        1'd0: micro_code=8'd20;
        1'd1: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd20: case(pack_q1[34 +: 1])
        1'd0: micro_code=8'd66;
        1'd1: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd21: case(pack_q0[35 +: 1])
        1'd0: micro_code=8'd60;
        1'd1: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd22: case(pack_q1[35 +: 1])
        1'd0: micro_code=8'd67;
        1'd1: micro_code=8'd174;
        default: micro_code=8'hxx;
      endcase
      5'd23: micro_code=8'd174;
      default: micro_code=8'hxx;
    endcase
  end
  always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
      held_addr<=0; override_active<=1;
      override_mi<=42'b100000000000000000000010000000000000000000;
    end else if(ss_wr) begin override_active<=1; override_mi<=n1527; end
    else if(en && state==0) begin override_active<=1;
      override_mi<=42'b100000000000000000000010000000000000000000;
    end else if(table_read) begin held_addr<=addr; override_active<=0; end
  end
  function [41:0] expand(input [7:0] id);
    case(id)
      8'd0: expand=42'b000000000000000000000000000000000000000000;
      8'd1: expand=42'b000000000000000000000000000000000000000010;
      8'd2: expand=42'b000000000000000000000000000110000000000000;
      8'd3: expand=42'b000000000000000000000000110000000000000000;
      8'd4: expand=42'b000000000000000000000001000000000000000000;
      8'd5: expand=42'b000000000000000000000001110000000000000000;
      8'd6: expand=42'b000000000000000000000010000000000000000010;
      8'd7: expand=42'b000000000000000000001000000000000000000000;
      8'd8: expand=42'b000000000000000000001000000000000000000010;
      8'd9: expand=42'b000000000000000000001100000000000000000010;
      8'd10: expand=42'b000000000000000000100000000000000000000000;
      8'd11: expand=42'b000000000001000010000000000000000000000010;
      8'd12: expand=42'b000000000001010010000000000000000000000010;
      8'd13: expand=42'b000000000001011000000000000000000000000010;
      8'd14: expand=42'b000000000010110010000000000000000000000010;
      8'd15: expand=42'b000000011000010000000000000000000000000000;
      8'd16: expand=42'b000000011000010010000000000000000000000000;
      8'd17: expand=42'b000001000010000000000000000000000000100000;
      8'd18: expand=42'b000001000010010000000000000000000001000000;
      8'd19: expand=42'b000001000010100000000000000000000000000000;
      8'd20: expand=42'b000001000010100000000000000000000001100011;
      8'd21: expand=42'b000001000110000000000000000000000000100000;
      8'd22: expand=42'b000001000110010000000000000000000001000000;
      8'd23: expand=42'b100000000000000000000000000000000000000000;
      8'd24: expand=42'b100000000000000000000000000000000000000010;
      8'd25: expand=42'b100000000000000000000000000000000000001100;
      8'd26: expand=42'b100000000000000000000000000000000110001010;
      8'd27: expand=42'b100000000000000000000000000000001000000010;
      8'd28: expand=42'b100000000000000000000000000000001100000010;
      8'd29: expand=42'b100000000000000000000000000000010000000100;
      8'd30: expand=42'b100000000000000000000000000000010000001100;
      8'd31: expand=42'b100000000000000000000000000010000000000000;
      8'd32: expand=42'b100000000000000000000000000110000000000000;
      8'd33: expand=42'b100000000000000000000000100000000000001100;
      8'd34: expand=42'b100000000000000000000001010010000000001100;
      8'd35: expand=42'b100000000000000000000001100010000000001100;
      8'd36: expand=42'b100000000000000000000010000000000000000000;
      8'd37: expand=42'b100000000000000000000010000000000000100000;
      8'd38: expand=42'b100000000000000000000010000000000001000000;
      8'd39: expand=42'b100000000000000000000010000000000001100000;
      8'd40: expand=42'b100000000000000000000010000000010000000000;
      8'd41: expand=42'b100000000000000000000010000010000000000000;
      8'd42: expand=42'b100000000000000000000010010000000000000000;
      8'd43: expand=42'b100000000000000000000010010000000000000010;
      8'd44: expand=42'b100000000000000000000010110010000000000000;
      8'd45: expand=42'b100000000000000000000011000010000000000000;
      8'd46: expand=42'b100000000000000000000100000000000100010000;
      8'd47: expand=42'b100000000000000000000100100000000000000100;
      8'd48: expand=42'b100000000000000000000110000000000000000110;
      8'd49: expand=42'b100000000000000000000110000000000000001000;
      8'd50: expand=42'b100000000000000000000110000000000000001010;
      8'd51: expand=42'b100000000000000000000110000000000000010010;
      8'd52: expand=42'b100000000000000000001000000000000000000000;
      8'd53: expand=42'b100000000000000000100000000000000110001000;
      8'd54: expand=42'b100000000000000000100100000000000000001000;
      8'd55: expand=42'b100000000000000010000000000000000010000110;
      8'd56: expand=42'b100000000000000010000000000000000010001010;
      8'd57: expand=42'b100000000000000010000000000000000010001110;
      8'd58: expand=42'b100000000000000010000010000000000000000000;
      8'd59: expand=42'b100000000000000010000010000000000010000010;
      8'd60: expand=42'b100000000000000010100000000000000000001000;
      8'd61: expand=42'b100000000000000100000000000000000010000110;
      8'd62: expand=42'b100000000000000100000000000000000010001010;
      8'd63: expand=42'b100000000000000100000000000000000010001110;
      8'd64: expand=42'b100000000000000100000010000000000000000000;
      8'd65: expand=42'b100000000000000100000010000000000010000010;
      8'd66: expand=42'b100000000000000100100000000000000000001000;
      8'd67: expand=42'b100000000000001000000000000000000000001010;
      8'd68: expand=42'b100000000000001000000000000000000010000110;
      8'd69: expand=42'b100000000000001000000000000000000010001010;
      8'd70: expand=42'b100000000000001000000000000000000010001110;
      8'd71: expand=42'b100000000000001000000010000000000000000000;
      8'd72: expand=42'b100000000000001000000010000000000010000010;
      8'd73: expand=42'b100000000000010100000000000000000010000010;
      8'd74: expand=42'b100000000000010100000000000000100000000000;
      8'd75: expand=42'b100000000000011000000000000000000010000010;
      8'd76: expand=42'b100000000000100000010000000000000000000010;
      8'd77: expand=42'b100000000000100010000000000000000010000010;
      8'd78: expand=42'b100000000000110010000000000000000010000010;
      8'd79: expand=42'b100000000000110100000000000000100000000000;
      8'd80: expand=42'b100000000001000100000000000000000010000010;
      8'd81: expand=42'b100000000001001000000000000000110000000000;
      8'd82: expand=42'b100000000011110010000000000000000000000010;
      8'd83: expand=42'b100000000011110100000000000000000000000010;
      8'd84: expand=42'b100000000011111000000000000000000000000010;
      8'd85: expand=42'b100000000100010010000000000000000010000110;
      8'd86: expand=42'b100000000100010010000000000000000010001110;
      8'd87: expand=42'b100000000100010010000010000000000010000010;
      8'd88: expand=42'b100000000101010000000000000000010010001100;
      8'd89: expand=42'b100000001000010010000000000000000010000110;
      8'd90: expand=42'b100000001000010010000000000000000010001110;
      8'd91: expand=42'b100000001000010010000010000000000010000010;
      8'd92: expand=42'b100000001001010000000000000000010010001100;
      8'd93: expand=42'b100000001100010010000000000000000010000110;
      8'd94: expand=42'b100000001100010010000000000000000010001110;
      8'd95: expand=42'b100000001100010010000010000000000010000010;
      8'd96: expand=42'b100000001101010000000000000000010010001100;
      8'd97: expand=42'b100000010000010010000000000000001010000101;
      8'd98: expand=42'b100000010000010010000000000000001010001101;
      8'd99: expand=42'b100000010000010010000010000000001010000001;
      8'd100: expand=42'b100000010001010000000000000000011010001100;
      8'd101: expand=42'b100000010100010010000000000000001010000101;
      8'd102: expand=42'b100000010100010010000000000000001010000110;
      8'd103: expand=42'b100000010100010010000000000000001010001101;
      8'd104: expand=42'b100000010100010010000010000000001010000001;
      8'd105: expand=42'b100000011000000000000000000000010010000100;
      8'd106: expand=42'b100000011000000000000000000000010010001100;
      8'd107: expand=42'b100000011000010010000000000000000010000010;
      8'd108: expand=42'b100000011000100100000000000000000010000010;
      8'd109: expand=42'b100000011000100100000000000001000000011000;
      8'd110: expand=42'b100000011000111000000000000000000010000010;
      8'd111: expand=42'b100000011100000000000000000000010010000100;
      8'd112: expand=42'b100000011100000000000000000000010010001100;
      8'd113: expand=42'b100000011100010010000000000000000010000010;
      8'd114: expand=42'b100000011100100100000000000000000010000010;
      8'd115: expand=42'b100000011100100100000000000001000000011000;
      8'd116: expand=42'b100000011100111000000000000000000010000010;
      8'd117: expand=42'b100000100000000000000000000000011010000100;
      8'd118: expand=42'b100000100000000000000000000000011010001100;
      8'd119: expand=42'b100000100000010010000000000000001010000010;
      8'd120: expand=42'b100000100100000000000000000000011010000100;
      8'd121: expand=42'b100000100100000000000000000000011010001100;
      8'd122: expand=42'b100000100100010010000000000000001010000010;
      8'd123: expand=42'b100000101000000000000000000000011010000100;
      8'd124: expand=42'b100000101000000000000000000000011010001100;
      8'd125: expand=42'b100000101000010010000000000000001010000010;
      8'd126: expand=42'b100000101100000000000000000000011010000100;
      8'd127: expand=42'b100000101100000000000000000000011010001100;
      8'd128: expand=42'b100000101100010010000000000000001010000010;
      8'd129: expand=42'b100000110000010000000000000000001010000110;
      8'd130: expand=42'b100000110000010000000000000000001010001110;
      8'd131: expand=42'b100000110000010000000010000000001010000010;
      8'd132: expand=42'b100000110001010000000000000000001010000110;
      8'd133: expand=42'b100000110001010000000000000000001010001110;
      8'd134: expand=42'b100000110100010000000000000000011010000100;
      8'd135: expand=42'b100000110100010000000000000000011010001100;
      8'd136: expand=42'b100000110111000000000000000000010000001100;
      8'd137: expand=42'b100000111000010000000000000000011010000100;
      8'd138: expand=42'b100000111000010000000000000000011010001100;
      8'd139: expand=42'b100000111011000000000000000000010000001100;
      8'd140: expand=42'b100000111100010000000000000000001010000110;
      8'd141: expand=42'b100000111100010000000000000000001010001110;
      8'd142: expand=42'b100000111100010000000010000000001010000010;
      8'd143: expand=42'b100000111100100000000000000000001010000110;
      8'd144: expand=42'b100000111100100000000000000000001010001110;
      8'd145: expand=42'b100000111100100000000010000000001010000010;
      8'd146: expand=42'b100000111100110000000000000000001010000110;
      8'd147: expand=42'b100000111100110000000000000000001010001110;
      8'd148: expand=42'b100000111100110000000010000000001010000010;
      8'd149: expand=42'b100010000000000000000000000000000000000110;
      8'd150: expand=42'b100010000000000000000000000000000000001110;
      8'd151: expand=42'b100010000000000000110000000000000000001000;
      8'd152: expand=42'b100010000000000000110000000000000000001010;
      8'd153: expand=42'b100100000000000000000000000000000000000110;
      8'd154: expand=42'b100100000000000000000000000000000000001000;
      8'd155: expand=42'b100100000000000000000000000000000000001110;
      8'd156: expand=42'b100100000000000000110000000000000000001010;
      8'd157: expand=42'b100110000000000000000000000000000000000110;
      8'd158: expand=42'b100110000000000000000000000000000000001110;
      8'd159: expand=42'b100110000000000000110000000000000000001000;
      8'd160: expand=42'b100110000000000000110000000000000000001010;
      8'd161: expand=42'b101000000000000000000000000000000000000110;
      8'd162: expand=42'b101000000000000000000000000000000000001101;
      8'd163: expand=42'b101000000000000000000000000000000000001110;
      8'd164: expand=42'b101000000000000000000000000000000000010110;
      8'd165: expand=42'b101000000000000000000000000000000000011100;
      8'd166: expand=42'b101000011000111000000000000000000000011100;
      8'd167: expand=42'b101000011100111000000000000000000000011100;
      8'd168: expand=42'b101010000000000000110000000000000000001000;
      8'd169: expand=42'b101010000000000000110000000000000000001010;
      8'd170: expand=42'b101100000000000000110000000000000000001000;
      8'd171: expand=42'b101110000000000000110000000000000000001000;
      8'd172: expand=42'b111110000000000000000000000000000000000110;
      8'd173: expand=42'b111110000000000000000000000000000000001110;
      8'd174: expand=42'bxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx;
      default: expand=42'bxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx;
    endcase
  endfunction
  assign n1612=override_active?override_mi:expand(micro_code);
  initial begin
    micro_pack_0[0]=36'hf7f889906;
    micro_pack_0[1]=36'hf63130108;
    micro_pack_0[2]=36'hf7f88b993;
    micro_pack_0[3]=36'hf7f88b987;
    micro_pack_0[4]=36'hf7f888008;
    micro_pack_0[5]=36'hf7972b988;
    micro_pack_0[6]=36'hf7f888008;
    micro_pack_0[7]=36'hf7f880008;
    micro_pack_0[8]=36'hf7f88b982;
    micro_pack_0[9]=36'hf7e85b99a;
    micro_pack_0[10]=36'hf7f88b9a4;
    micro_pack_0[11]=36'hf7f88b981;
    micro_pack_0[12]=36'hf7f880708;
    micro_pack_0[13]=36'hf7a30b3c8;
    micro_pack_0[14]=36'hf7f880588;
    micro_pack_0[15]=36'hf7f8850c8;
    micro_pack_0[16]=36'hf7f88b989;
    micro_pack_0[17]=36'hf64133148;
    micro_pack_0[18]=36'hf63130108;
    micro_pack_0[19]=36'hf7f88b987;
    micro_pack_0[20]=36'hf7f888008;
    micro_pack_0[21]=36'hf7972b988;
    micro_pack_0[22]=36'hf7f888008;
    micro_pack_0[23]=36'hf7f880008;
    micro_pack_0[24]=36'hf7f88b984;
    micro_pack_0[25]=36'hf7a31b3c8;
    micro_pack_0[26]=36'hf7f88b9a1;
    micro_pack_0[27]=36'hf7f88b981;
    micro_pack_0[28]=36'hf7f8806c8;
    micro_pack_0[29]=36'hf7a31b3c8;
    micro_pack_0[30]=36'hf7f880588;
    micro_pack_0[31]=36'hf7f8850c8;
    micro_pack_0[32]=36'hf7f88a8c8;
    micro_pack_0[33]=36'hf5b130108;
    micro_pack_0[34]=36'hf7f88b98e;
    micro_pack_0[35]=36'hf7f88b987;
    micro_pack_0[36]=36'hf7f88b988;
    micro_pack_0[37]=36'hf7972b988;
    micro_pack_0[38]=36'hf7f888008;
    micro_pack_0[39]=36'hf7f880008;
    micro_pack_0[40]=36'hf7f88b980;
    micro_pack_0[41]=36'hf7e84b999;
    micro_pack_0[42]=36'hf7f88b9a6;
    micro_pack_0[43]=36'hf7f88b981;
    micro_pack_0[44]=36'hf7f88b688;
    micro_pack_0[45]=36'hf7a20b388;
    micro_pack_0[46]=36'hf7f880608;
    micro_pack_0[47]=36'hf7f8850c8;
    micro_pack_0[48]=36'hf7f88b989;
    micro_pack_0[49]=36'hf5c132148;
    micro_pack_0[50]=36'hf5b130108;
    micro_pack_0[51]=36'hf7f88b981;
    micro_pack_0[52]=36'hf7f88b988;
    micro_pack_0[53]=36'hf7972b988;
    micro_pack_0[54]=36'hf7f888008;
    micro_pack_0[55]=36'hf7f880008;
    micro_pack_0[56]=36'hf7f88b984;
    micro_pack_0[57]=36'hf7a21b388;
    micro_pack_0[58]=36'hf7f88b99e;
    micro_pack_0[59]=36'hf7f88b981;
    micro_pack_0[60]=36'hf7f88b688;
    micro_pack_0[61]=36'hf7a21b388;
    micro_pack_0[62]=36'hf7f880608;
    micro_pack_0[63]=36'hf7f8850c8;
    micro_pack_0[64]=36'hf7f887200;
    micro_pack_0[65]=36'hf6b130108;
    micro_pack_0[66]=36'hf7f88b995;
    micro_pack_0[67]=36'hf7f88b987;
    micro_pack_0[68]=36'hf7f880180;
    micro_pack_0[69]=36'hf7972b988;
    micro_pack_0[70]=36'hf7f888008;
    micro_pack_0[71]=36'hf7f880008;
    micro_pack_0[72]=36'hf7f88b982;
    micro_pack_0[73]=36'hf7e86b99b;
    micro_pack_0[74]=36'hf7f88b9a5;
    micro_pack_0[75]=36'hf7f88b981;
    micro_pack_0[76]=36'hf7f88b988;
    micro_pack_0[77]=36'hf7a40b408;
    micro_pack_0[78]=36'hf7f8805c8;
    micro_pack_0[79]=36'hf7f8850c8;
    micro_pack_0[80]=36'hf7f88b989;
    micro_pack_0[81]=36'hf6c132148;
    micro_pack_0[82]=36'hf6b130108;
    micro_pack_0[83]=36'hf7f88b047;
    micro_pack_0[84]=36'hf7f88b982;
    micro_pack_0[85]=36'hf7972b988;
    micro_pack_0[86]=36'hf7f888008;
    micro_pack_0[87]=36'hf7f880008;
    micro_pack_0[88]=36'hf7f88b984;
    micro_pack_0[89]=36'hf7a41b408;
    micro_pack_0[90]=36'hf7f88b982;
    micro_pack_0[91]=36'hf7f88b981;
    micro_pack_0[92]=36'hf7f88b981;
    micro_pack_0[93]=36'hf7a41b408;
    micro_pack_0[94]=36'hf7f8805c8;
    micro_pack_0[95]=36'hf7f8850c8;
    micro_pack_0[96]=36'hf7f886240;
    micro_pack_0[97]=36'he73130108;
    micro_pack_0[98]=36'hf7f88b996;
    micro_pack_0[99]=36'hf7f88b981;
    micro_pack_0[100]=36'hf7f88b988;
    micro_pack_0[101]=36'hf7962b048;
    micro_pack_0[102]=36'hf7f888008;
    micro_pack_0[103]=36'hf7f880008;
    micro_pack_0[104]=36'hf7f88b980;
    micro_pack_0[105]=36'hf7d87b99c;
    micro_pack_0[106]=36'hf7f88b9a7;
    micro_pack_0[107]=36'hf7f88b981;
    micro_pack_0[108]=36'hf7f8821c8;
    micro_pack_0[109]=36'hf42501448;
    micro_pack_0[110]=36'hf7f880648;
    micro_pack_0[111]=36'hf7f8850c8;
    micro_pack_0[112]=36'hf7f88b989;
    micro_pack_0[113]=36'he74132148;
    micro_pack_0[114]=36'hf33130108;
    micro_pack_0[115]=36'h0d000432c;
    micro_pack_0[116]=36'hf7f88b988;
    micro_pack_0[117]=36'hf7962b048;
    micro_pack_0[118]=36'hf7f888008;
    micro_pack_0[119]=36'hf7f880008;
    micro_pack_0[120]=36'hf7f88b984;
    micro_pack_0[121]=36'hf42511448;
    micro_pack_0[122]=36'hf7f88b980;
    micro_pack_0[123]=36'hf7f88b981;
    micro_pack_0[124]=36'hf7f8821c8;
    micro_pack_0[125]=36'hf42511448;
    micro_pack_0[126]=36'hf7f880648;
    micro_pack_0[127]=36'hf7f8850c8;
    micro_pack_0[128]=36'hf7f88b988;
    micro_pack_0[129]=36'hf7f880108;
    micro_pack_0[130]=36'hf7f88b997;
    micro_pack_0[131]=36'hf7f880007;
    micro_pack_0[132]=36'hf7f88b988;
    micro_pack_0[133]=36'hf7f88b988;
    micro_pack_0[134]=36'hf7f88b988;
    micro_pack_0[135]=36'hf7f880008;
    micro_pack_0[136]=36'hf7f88b9a0;
    micro_pack_0[137]=36'hf7f88b9a8;
    micro_pack_0[138]=36'hf7f88b991;
    micro_pack_0[139]=36'hf7f88b981;
    micro_pack_0[140]=36'hf7f88b888;
    micro_pack_0[141]=36'hf7f88b808;
    micro_pack_0[142]=36'hf7f88b848;
    micro_pack_0[143]=36'hf7f8850c8;
    micro_pack_0[144]=36'hf7f88b989;
    micro_pack_0[145]=36'hf7f882148;
    micro_pack_0[146]=36'hf7f880108;
    micro_pack_0[147]=36'hf7f880007;
    micro_pack_0[148]=36'hf7f88b988;
    micro_pack_0[149]=36'hf7f88b988;
    micro_pack_0[150]=36'hf7f88b988;
    micro_pack_0[151]=36'hf7f880008;
    micro_pack_0[152]=36'hf7f88b992;
    micro_pack_0[153]=36'hf7f88b808;
    micro_pack_0[154]=36'hf7f88b990;
    micro_pack_0[155]=36'hf7f88b981;
    micro_pack_0[156]=36'hf7f88b948;
    micro_pack_0[157]=36'hf7f88b808;
    micro_pack_0[158]=36'hf7f88b948;
    micro_pack_0[159]=36'hf7f8850c8;
    micro_pack_0[160]=36'hf7f88b98c;
    micro_pack_0[161]=36'hf7f880108;
    micro_pack_0[162]=36'hf7f88b98b;
    micro_pack_0[163]=36'hf7f880007;
    micro_pack_0[164]=36'hf7f88b988;
    micro_pack_0[165]=36'hf7f88b988;
    micro_pack_0[166]=36'hf7f88b988;
    micro_pack_0[167]=36'hf7f880008;
    micro_pack_0[168]=36'hf7f88b98f;
    micro_pack_0[169]=36'hf7f88b98a;
    micro_pack_0[170]=36'hf7f88b98d;
    micro_pack_0[171]=36'hf7f88b981;
    micro_pack_0[172]=36'hf7f88b348;
    micro_pack_0[173]=36'hf7f88b288;
    micro_pack_0[174]=36'hf7f88b2c8;
    micro_pack_0[175]=36'hf7f8850c8;
    micro_pack_0[176]=36'hf7f88b989;
    micro_pack_0[177]=36'hf7f882148;
    micro_pack_0[178]=36'hf7f880108;
    micro_pack_0[179]=36'hf7f880087;
    micro_pack_0[180]=36'hf7f88b988;
    micro_pack_0[181]=36'hf7f88b988;
    micro_pack_0[182]=36'hf7f88b988;
    micro_pack_0[183]=36'hf7f880008;
    micro_pack_0[184]=36'hf7f88b984;
    micro_pack_0[185]=36'hf7f88b288;
    micro_pack_0[186]=36'hf7f88b994;
    micro_pack_0[187]=36'hf7f88b981;
    micro_pack_0[188]=36'hf7f88b348;
    micro_pack_0[189]=36'hf7f88b288;
    micro_pack_0[190]=36'hf7f88b2c8;
    micro_pack_0[191]=36'hf7f8850c8;
    micro_pack_0[192]=36'hf7f88b9ab;
    micro_pack_0[193]=36'hf7f880108;
    micro_pack_0[194]=36'hf7f88b998;
    micro_pack_0[195]=36'h08800432c;
    micro_pack_0[196]=36'hf7f88b988;
    micro_pack_0[197]=36'hf7f88b988;
    micro_pack_0[198]=36'hf7f888008;
    micro_pack_0[199]=36'hf7f880008;
    micro_pack_0[200]=36'hf7f88b9a3;
    micro_pack_0[201]=36'hf7f88b9a9;
    micro_pack_0[202]=36'hf7f88b99f;
    micro_pack_0[203]=36'hf7f88b981;
    micro_pack_0[204]=36'hf7f88b7c8;
    micro_pack_0[205]=36'hf7f88b748;
    micro_pack_0[206]=36'hf7f880508;
    micro_pack_0[207]=36'hf7f8850c8;
    micro_pack_0[208]=36'hf7f88b989;
    micro_pack_0[209]=36'hf7f882148;
    micro_pack_0[210]=36'hf7f880108;
    micro_pack_0[211]=36'h01000432c;
    micro_pack_0[212]=36'hf7f88b982;
    micro_pack_0[213]=36'hf7f88b988;
    micro_pack_0[214]=36'hf7f888008;
    micro_pack_0[215]=36'hf7f880008;
    micro_pack_0[216]=36'hf7f88b984;
    micro_pack_0[217]=36'hf7f88b748;
    micro_pack_0[218]=36'hf7f88b982;
    micro_pack_0[219]=36'hf7f88b981;
    micro_pack_0[220]=36'hf7f88b981;
    micro_pack_0[221]=36'hf7f88b748;
    micro_pack_0[222]=36'hf7f880508;
    micro_pack_0[223]=36'hf7f8850c8;
    micro_pack_0[224]=36'hf7f88b9aa;
    micro_pack_0[225]=36'hf7f880108;
    micro_pack_0[226]=36'hf7f88b981;
    micro_pack_0[227]=36'h09000432c;
    micro_pack_0[228]=36'hf7f88b988;
    micro_pack_0[229]=36'hf7f88b048;
    micro_pack_0[230]=36'hf7f888008;
    micro_pack_0[231]=36'hf7f880008;
    micro_pack_0[232]=36'hf7f88b9a2;
    micro_pack_0[233]=36'hf7f88b99d;
    micro_pack_0[234]=36'hf7f88b983;
    micro_pack_0[235]=36'hf7f88b981;
    micro_pack_0[236]=36'hf7f88b788;
    micro_pack_0[237]=36'hf7f8814c8;
    micro_pack_0[238]=36'hf7f880548;
    micro_pack_0[239]=36'hf7f8850c8;
    micro_pack_0[240]=36'hf7f88b989;
    micro_pack_0[241]=36'hf7f882148;
    micro_pack_0[242]=36'hf7f880108;
    micro_pack_0[243]=36'h0c800432c;
    micro_pack_0[244]=36'hf7f88b985;
    micro_pack_0[245]=36'hf7f88b048;
    micro_pack_0[246]=36'hf7f888008;
    micro_pack_0[247]=36'hf7f880008;
    micro_pack_0[248]=36'hf7f88b984;
    micro_pack_0[249]=36'hf7f881488;
    micro_pack_0[250]=36'hf7f88b980;
    micro_pack_0[251]=36'hf7f88b981;
    micro_pack_0[252]=36'hf7f88b981;
    micro_pack_0[253]=36'hf7f881488;
    micro_pack_0[254]=36'hf7f880548;
    micro_pack_0[255]=36'hf7f8850c8;
    micro_pack_1[0]=36'hfbbc92029;
    micro_pack_1[1]=36'hd24e05888;
    micro_pack_1[2]=36'hfbbe9a1ec;
    micro_pack_1[3]=36'hfbbe9a028;
    micro_pack_1[4]=36'hfbbe9a01f;
    micro_pack_1[5]=36'hdb866a012;
    micro_pack_1[6]=36'hfbbe9a018;
    micro_pack_1[7]=36'hfbbe9981e;
    micro_pack_1[8]=36'hfbbe9a4ac;
    micro_pack_1[9]=36'hcb969a52c;
    micro_pack_1[10]=36'hfbbe9a52c;
    micro_pack_1[11]=36'hfbbe9a52c;
    micro_pack_1[12]=36'hfbbe99280;
    micro_pack_1[13]=36'hdb663a280;
    micro_pack_1[14]=36'hfbbe99280;
    micro_pack_1[15]=36'hfbb891000;
    micro_pack_1[16]=36'hfbbe9a203;
    micro_pack_1[17]=36'hd24625808;
    micro_pack_1[18]=36'hd24605808;
    micro_pack_1[19]=36'hfbbe9a028;
    micro_pack_1[20]=36'hfbbe9a01d;
    micro_pack_1[21]=36'hdb8e6a092;
    micro_pack_1[22]=36'hfbbe9a098;
    micro_pack_1[23]=36'hfbbe9981e;
    micro_pack_1[24]=36'hfbbe9a52c;
    micro_pack_1[25]=36'hdb763a341;
    micro_pack_1[26]=36'hfbbe9a52c;
    micro_pack_1[27]=36'hfbbe9a52c;
    micro_pack_1[28]=36'hfbbe99280;
    micro_pack_1[29]=36'hdb6e3a301;
    micro_pack_1[30]=36'hfbbe99301;
    micro_pack_1[31]=36'hfbb891000;
    micro_pack_1[32]=36'hfbbe91a40;
    micro_pack_1[33]=36'hd24e05088;
    micro_pack_1[34]=36'hfbbe9a1ac;
    micro_pack_1[35]=36'hfbbe9a028;
    micro_pack_1[36]=36'hfbbe9a01c;
    micro_pack_1[37]=36'hdb865a011;
    micro_pack_1[38]=36'hfbbe9a01a;
    micro_pack_1[39]=36'hfbbe9981e;
    micro_pack_1[40]=36'hfbbe9a107;
    micro_pack_1[41]=36'hcb969a52c;
    micro_pack_1[42]=36'hfbbe9a52c;
    micro_pack_1[43]=36'hfbbe9a52c;
    micro_pack_1[44]=36'hfbbe9a280;
    micro_pack_1[45]=36'hdb663a280;
    micro_pack_1[46]=36'hfbbe99280;
    micro_pack_1[47]=36'hfbb891000;
    micro_pack_1[48]=36'hfbbe9a203;
    micro_pack_1[49]=36'hd24625008;
    micro_pack_1[50]=36'hd24605008;
    micro_pack_1[51]=36'hfbbe9a52c;
    micro_pack_1[52]=36'hfbbe9a09c;
    micro_pack_1[53]=36'hdb8e5a091;
    micro_pack_1[54]=36'hfbbe9a09a;
    micro_pack_1[55]=36'hfbbe9981e;
    micro_pack_1[56]=36'hfbbe9a52c;
    micro_pack_1[57]=36'hdb763a341;
    micro_pack_1[58]=36'hfbbe9a52c;
    micro_pack_1[59]=36'hfbbe9a52c;
    micro_pack_1[60]=36'hfbbe9a301;
    micro_pack_1[61]=36'hdb6e3a301;
    micro_pack_1[62]=36'hfbbe99301;
    micro_pack_1[63]=36'hfbb891000;
    micro_pack_1[64]=36'hfbbe93005;
    micro_pack_1[65]=36'hd24e06088;
    micro_pack_1[66]=36'hfbbe9a16c;
    micro_pack_1[67]=36'hfbbe9a006;
    micro_pack_1[68]=36'hfbb9904ea;
    micro_pack_1[69]=36'hdb867a013;
    micro_pack_1[70]=36'hfbbe9a019;
    micro_pack_1[71]=36'hfbbe9981e;
    micro_pack_1[72]=36'hfbbe9a3ec;
    micro_pack_1[73]=36'hcb969a52c;
    micro_pack_1[74]=36'hfbbe9a52c;
    micro_pack_1[75]=36'hfbbe9a52c;
    micro_pack_1[76]=36'hfbbe9a244;
    micro_pack_1[77]=36'hdb663a280;
    micro_pack_1[78]=36'hfbbe99280;
    micro_pack_1[79]=36'hfbb891000;
    micro_pack_1[80]=36'hfbbe9a203;
    micro_pack_1[81]=36'hd24626008;
    micro_pack_1[82]=36'hd24606008;
    micro_pack_1[83]=36'hfbbe9a000;
    micro_pack_1[84]=36'hfbbe9a06c;
    micro_pack_1[85]=36'hdb8e7a093;
    micro_pack_1[86]=36'hfbbe9a099;
    micro_pack_1[87]=36'hfbbe9981e;
    micro_pack_1[88]=36'hfbbe9a52c;
    micro_pack_1[89]=36'hdb763a341;
    micro_pack_1[90]=36'hfbbe9a46c;
    micro_pack_1[91]=36'hfbbe9a52c;
    micro_pack_1[92]=36'hfbbe9a52c;
    micro_pack_1[93]=36'hdb6e3a301;
    micro_pack_1[94]=36'hfbbe99301;
    micro_pack_1[95]=36'hfbb891000;
    micro_pack_1[96]=36'hfbbe90805;
    micro_pack_1[97]=36'hd04a06888;
    micro_pack_1[98]=36'hfbbe9a52c;
    micro_pack_1[99]=36'hfbbe9a52c;
    micro_pack_1[100]=36'hfbbe9a02b;
    micro_pack_1[101]=36'hda068a014;
    micro_pack_1[102]=36'hfbbe9a01b;
    micro_pack_1[103]=36'hfbbe9981e;
    micro_pack_1[104]=36'hfbbe9a10b;
    micro_pack_1[105]=36'hcb961a06c;
    micro_pack_1[106]=36'hfbbe9a52c;
    micro_pack_1[107]=36'hfbbe9a52c;
    micro_pack_1[108]=36'hfbbe92a80;
    micro_pack_1[109]=36'hdb263a280;
    micro_pack_1[110]=36'hfbbe99280;
    micro_pack_1[111]=36'hfbb891000;
    micro_pack_1[112]=36'hfbbe9a203;
    micro_pack_1[113]=36'hd04026808;
    micro_pack_1[114]=36'hd04006808;
    micro_pack_1[115]=36'h28db44ba5;
    micro_pack_1[116]=36'hfbbe9a0ab;
    micro_pack_1[117]=36'hda0e8a094;
    micro_pack_1[118]=36'hfbbe9a09b;
    micro_pack_1[119]=36'hfbbe9981e;
    micro_pack_1[120]=36'hfbbe9a52c;
    micro_pack_1[121]=36'hdb363a341;
    micro_pack_1[122]=36'hfbbe9a10f;
    micro_pack_1[123]=36'hfbbe9a52c;
    micro_pack_1[124]=36'hfbbe92b01;
    micro_pack_1[125]=36'hdb2e3a301;
    micro_pack_1[126]=36'hfbbe99301;
    micro_pack_1[127]=36'hfbb893800;
    micro_pack_1[128]=36'hfbbe9a003;
    micro_pack_1[129]=36'hfbbe98888;
    micro_pack_1[130]=36'hfbbe9a52c;
    micro_pack_1[131]=36'hfbbe97ac0;
    micro_pack_1[132]=36'hfbbe9a027;
    micro_pack_1[133]=36'hfbbe9a024;
    micro_pack_1[134]=36'hfbbe9a026;
    micro_pack_1[135]=36'hfbbe99820;
    micro_pack_1[136]=36'hfbbe9a52c;
    micro_pack_1[137]=36'hfbbe9a52c;
    micro_pack_1[138]=36'hfbbe9a52c;
    micro_pack_1[139]=36'hfbbe9a52c;
    micro_pack_1[140]=36'hfbbe9a280;
    micro_pack_1[141]=36'hfbbe9a280;
    micro_pack_1[142]=36'hfbbe9a280;
    micro_pack_1[143]=36'hfbb891000;
    micro_pack_1[144]=36'hfbbe9a203;
    micro_pack_1[145]=36'hfbbe98808;
    micro_pack_1[146]=36'hfbbe98808;
    micro_pack_1[147]=36'hfbbd902c9;
    micro_pack_1[148]=36'hfbbe9a0a7;
    micro_pack_1[149]=36'hfbbe9a0a4;
    micro_pack_1[150]=36'hfbbe9a0e6;
    micro_pack_1[151]=36'hfbbe99820;
    micro_pack_1[152]=36'hfbbe9a52c;
    micro_pack_1[153]=36'hfbbe9a341;
    micro_pack_1[154]=36'hfbbe9a52c;
    micro_pack_1[155]=36'hfbbe9a52c;
    micro_pack_1[156]=36'hfbbe9a280;
    micro_pack_1[157]=36'hfbbe9a301;
    micro_pack_1[158]=36'hfbbe9a301;
    micro_pack_1[159]=36'hfbb891000;
    micro_pack_1[160]=36'hfbbe9a52c;
    micro_pack_1[161]=36'hfbbe94088;
    micro_pack_1[162]=36'hfbbe9a52c;
    micro_pack_1[163]=36'hfbbe97ac2;
    micro_pack_1[164]=36'hfbbe9a010;
    micro_pack_1[165]=36'hfbbe9a00c;
    micro_pack_1[166]=36'hfbbe9a00e;
    micro_pack_1[167]=36'hfbbe99820;
    micro_pack_1[168]=36'hfbbe9a52c;
    micro_pack_1[169]=36'hfbbe9a52c;
    micro_pack_1[170]=36'hfbbe9a52c;
    micro_pack_1[171]=36'hfbbe9a52c;
    micro_pack_1[172]=36'hfbbe9a280;
    micro_pack_1[173]=36'hfbbe9a280;
    micro_pack_1[174]=36'hfbbe9a280;
    micro_pack_1[175]=36'hfbb891000;
    micro_pack_1[176]=36'hfbbe9a203;
    micro_pack_1[177]=36'hfbbe94008;
    micro_pack_1[178]=36'hfbbe94008;
    micro_pack_1[179]=36'hfbbd902ca;
    micro_pack_1[180]=36'hfbbe9a090;
    micro_pack_1[181]=36'hfbbe9a08c;
    micro_pack_1[182]=36'hfbbe9a0ce;
    micro_pack_1[183]=36'hfbbe99820;
    micro_pack_1[184]=36'hfbbe9a52c;
    micro_pack_1[185]=36'hfbbe9a341;
    micro_pack_1[186]=36'hfbbe9a52c;
    micro_pack_1[187]=36'hfbbe9a52c;
    micro_pack_1[188]=36'hfbbe9a301;
    micro_pack_1[189]=36'hfbbe9a301;
    micro_pack_1[190]=36'hfbbe9a341;
    micro_pack_1[191]=36'hfbb891000;
    micro_pack_1[192]=36'hfbbe9a52c;
    micro_pack_1[193]=36'hfbbe98088;
    micro_pack_1[194]=36'hfbbe9a52c;
    micro_pack_1[195]=36'h269b44ba5;
    micro_pack_1[196]=36'hfbbe9a023;
    micro_pack_1[197]=36'hfbbe9a021;
    micro_pack_1[198]=36'hfbbe9a016;
    micro_pack_1[199]=36'hfbbe99820;
    micro_pack_1[200]=36'hfbbe9a52c;
    micro_pack_1[201]=36'hfbbe9a52c;
    micro_pack_1[202]=36'hfbbe9a52c;
    micro_pack_1[203]=36'hfbbe9a52c;
    micro_pack_1[204]=36'hfbbe9a280;
    micro_pack_1[205]=36'hfbbe9a280;
    micro_pack_1[206]=36'hfbbe99280;
    micro_pack_1[207]=36'hfbb891000;
    micro_pack_1[208]=36'hfbbe9a003;
    micro_pack_1[209]=36'hfbbe98008;
    micro_pack_1[210]=36'hfbbe98008;
    micro_pack_1[211]=36'h24db44ba5;
    micro_pack_1[212]=36'hfbbe9a06c;
    micro_pack_1[213]=36'hfbbe9a0a1;
    micro_pack_1[214]=36'hfbbe9a096;
    micro_pack_1[215]=36'hfbbe99820;
    micro_pack_1[216]=36'hfbbe9a52c;
    micro_pack_1[217]=36'hfbbe9a341;
    micro_pack_1[218]=36'hfbbe9a42c;
    micro_pack_1[219]=36'hfbbe9a52c;
    micro_pack_1[220]=36'hfbbe9a52c;
    micro_pack_1[221]=36'hfbbe9a301;
    micro_pack_1[222]=36'hfbbe99301;
    micro_pack_1[223]=36'hfbb891000;
    micro_pack_1[224]=36'hfbbe9a52c;
    micro_pack_1[225]=36'hfbb897088;
    micro_pack_1[226]=36'hfbbe9a52c;
    micro_pack_1[227]=36'h26db44ba5;
    micro_pack_1[228]=36'hfbbe9a022;
    micro_pack_1[229]=36'hfbbe9a015;
    micro_pack_1[230]=36'hfbbe9a017;
    micro_pack_1[231]=36'hfbbe99820;
    micro_pack_1[232]=36'hfbbe9a52c;
    micro_pack_1[233]=36'hfbbe9a06c;
    micro_pack_1[234]=36'hfbbe9a52c;
    micro_pack_1[235]=36'hfbbe9a52c;
    micro_pack_1[236]=36'hfbbe9a280;
    micro_pack_1[237]=36'hfbbe9a280;
    micro_pack_1[238]=36'hfbbe99280;
    micro_pack_1[239]=36'hfbb891000;
    micro_pack_1[240]=36'hfbbe9a203;
    micro_pack_1[241]=36'hfbb897008;
    micro_pack_1[242]=36'hfbb897008;
    micro_pack_1[243]=36'h289b44ba5;
    micro_pack_1[244]=36'hfbbe9a52c;
    micro_pack_1[245]=36'hfbbe9a095;
    micro_pack_1[246]=36'hfbbe9a097;
    micro_pack_1[247]=36'hfbbe99820;
    micro_pack_1[248]=36'hfbbe9a52c;
    micro_pack_1[249]=36'hfbbe9a341;
    micro_pack_1[250]=36'hfbbe9a10d;
    micro_pack_1[251]=36'hfbbe9a52c;
    micro_pack_1[252]=36'hfbbe9a52c;
    micro_pack_1[253]=36'hfbbe9a301;
    micro_pack_1[254]=36'hfbbe99301;
    micro_pack_1[255]=36'hfbb891000;
  end
endmodule

module huc6280_cpu_Brtl
  (input  clk,
   input  rst_n,
   input  ce,
   output [20:0] a_out,
   input  [7:0] di,
   output [7:0] ghdl_id_646f ,
   output we_n,
   input  rdy,
   input  nmi_n,
   input  irq1_n,
   input  irq2_n,
   input  irqt_n,
   input  vdcnum,
   output mcycle,
   output cs,
   output [251:0] ss_do,
   input  [251:0] ss_di,
   input  ss_wr);
  wire en;
  wire [7:0] a;
  wire [7:0] x;
  wire [7:0] y;
  wire [7:0] sp;
  wire [7:0] p;
  wire [15:0] pc;
  wire [15:0] aa;
  wire [7:0] t;
  wire [7:0] dr;
  wire [7:0] sh;
  wire [7:0] dh;
  wire [7:0] lh;
  wire [63:0] mpr;
  wire [7:0] ir;
  wire [4:0] state;
  wire [43:0] mc;
  wire [7:0] next_ir;
  wire [4:0] next_state;
  wire last_cycle;
  wire branch_taken;
  wire mem_inst;
  wire talt;
  wire [15:0] addr_bus;
  wire [7:0] mpr_out;
  wire [7:0] mpr_last;
  wire [6:0] alu_ctrl;
  wire alu_savedc;
  wire [7:0] alu_l;
  wire [7:0] alu_out;
  wire co;
  wire vo;
  wire no;
  wire zo;
  wire [7:0] mask;
  wire got_int;
  wire res_int;
  wire nmi_int;
  wire irq1_int;
  wire irq2_int;
  wire irqt_int;
  wire brk_int;
  wire old_nmi_n;
  wire nmi_sync;
  wire nmi_active;
  wire [32:0] ag_ss_do;
  wire ag_ss_wr;
  wire [41:0] mc_ss_do;
  wire cs_int;
  wire [7:0] n472;
  wire [7:0] n473;
  wire [7:0] n474;
  wire [7:0] n475;
  wire [7:0] n476;
  wire [7:0] n477;
  wire [7:0] n478;
  wire [7:0] n479;
  wire [7:0] n480;
  wire [7:0] n481;
  wire [7:0] n482;
  wire [7:0] n483;
  wire [4:0] n484;
  wire n485;
  wire n486;
  wire [32:0] n487;
  wire [41:0] n488;
  wire n489;
  wire n491;
  wire [7:0] n492;
  wire [7:0] n494;
  wire [4:0] n497;
  wire n499;
  wire n501;
  wire n502;
  wire [2:0] n503;
  wire n504;
  wire n505;
  wire n507;
  wire n508;
  wire n510;
  wire n511;
  wire n512;
  wire n514;
  wire n515;
  wire n517;
  wire n518;
  wire n519;
  wire n521;
  wire n522;
  wire n524;
  wire n525;
  wire n526;
  wire n528;
  wire n529;
  wire n531;
  wire [7:0] n532;
  reg n534;
  wire [3:0] n535;
  wire n537;
  wire n539;
  wire n540;
  wire [2:0] n541;
  wire n545;
  wire n546;
  wire n549;
  wire n551;
  wire n552;
  wire n557;
  wire n559;
  wire n560;
  wire n562;
  wire n563;
  wire n565;
  wire n566;
  wire n568;
  wire n569;
  wire n571;
  wire n572;
  wire n574;
  wire n575;
  wire n577;
  wire n578;
  wire n580;
  wire n581;
  wire n583;
  wire n584;
  wire n586;
  wire n587;
  wire n589;
  wire n590;
  wire n592;
  wire n593;
  wire n595;
  wire n596;
  wire n598;
  wire n599;
  wire n601;
  wire n602;
  wire n604;
  wire n605;
  wire n607;
  wire n608;
  wire n610;
  wire n611;
  wire n613;
  wire n614;
  wire n616;
  wire n617;
  wire n619;
  wire n620;
  wire n622;
  wire n623;
  wire n625;
  wire n626;
  wire n628;
  wire n629;
  wire n631;
  wire n632;
  wire n634;
  wire n635;
  wire n637;
  wire n638;
  wire n640;
  wire n641;
  wire n643;
  wire n644;
  wire n646;
  wire n647;
  wire n649;
  wire n650;
  wire n652;
  wire n653;
  wire n655;
  wire n656;
  wire n658;
  wire n659;
  wire n661;
  wire n662;
  wire n663;
  wire [1:0] n667;
  wire n668;
  wire n669;
  wire n671;
  wire n672;
  wire n673;
  wire n674;
  wire [4:0] n676;
  wire [4:0] n678;
  wire n680;
  wire n681;
  wire n682;
  wire [4:0] n684;
  wire [4:0] n686;
  wire n688;
  wire [4:0] n690;
  wire [4:0] n692;
  wire n694;
  wire n696;
  wire n698;
  wire n699;
  wire [4:0] n701;
  wire [4:0] n703;
  wire n705;
  wire [3:0] n706;
  reg [4:0] n707;
  wire n711;
  wire [7:0] n713;
  wire [4:0] n714;
  wire [7:0] n715;
  wire [4:0] n716;
  wire n726;
  wire n727;
  wire n731;
  wire n733;
  wire n735;
  wire n737;
  wire n738;
  wire n739;
  wire n741;
  wire n742;
  wire n743;
  wire [1:0] ghdl_id_6d636f64652e6d5b73746174655f6374726c5d ;
  wire [2:0] ghdl_id_6d636f64652e6d5b616464725f6275735d ;
  wire [1:0] ghdl_id_6d636f64652e6d5b6c6f61645f73646c685d ;
  wire [2:0] ghdl_id_6d636f64652e6d5b6c6f61645f705d ;
  wire [2:0] ghdl_id_6d636f64652e6d5b6c6f61645f745d ;
  wire [5:0] ghdl_id_6d636f64652e6d5b616464725f6374726c5d ;
  wire [2:0] ghdl_id_6d636f64652e6d5b6c6f61645f70635d ;
  wire [2:0] ghdl_id_6d636f64652e6d5b6c6f61645f73705d ;
  wire [2:0] ghdl_id_6d636f64652e6d5b6178795f6374726c5d ;
  wire [3:0] ghdl_id_6d636f64652e6d5b616c756275735f6374726c5d ;
  wire [3:0] ghdl_id_6d636f64652e6d5b6f75745f6275735d ;
  wire ghdl_id_6d636f64652e6d5b6d656d5f6379636c655d ;
  wire [6:0] ghdl_id_6d636f64652e6d5b616c755f6374726c5d ;
  wire [43:0] n748;
  wire n755;
  wire n757;
  wire n759;
  wire n760;
  wire n761;
  wire n763;
  wire n765;
  wire n767;
  wire n768;
  wire n769;
  wire n770;
  wire n771;
  wire n772;
  wire n773;
  wire [4:0] n774;
  wire [2:0] n778;
  wire n780;
  wire n782;
  wire n784;
  wire n786;
  wire n788;
  wire n790;
  wire n792;
  wire [6:0] n793;
  reg [7:0] n802;
  wire [3:0] n804;
  wire n806;
  wire n808;
  wire n810;
  wire n812;
  wire n814;
  wire n816;
  wire n818;
  wire n820;
  wire n822;
  wire n824;
  wire n826;
  wire [10:0] n828;
  reg [7:0] n829;
  wire [2:0] n830;
  wire [2:0] n831;
  wire n832;
  wire n833;
  wire n834;
  wire n835;
  wire n836;
  wire n845;
  wire n847;
  wire [7:0] n848;
  wire n849;
  wire [7:0] n850;
  wire n851;
  wire [7:0] n852;
  wire n853;
  wire n854;
  wire n855;
  wire [7:0] n856;
  wire [7:0] n857;
  wire [7:0] n858;
  wire n871;
  wire [2:0] n873;
  wire n875;
  wire n877;
  wire n879;
  wire n881;
  wire [3:0] n882;
  reg [7:0] n883;
  wire [7:0] n884;
  wire [7:0] n885;
  wire n892;
  wire [2:0] n894;
  wire n896;
  wire [7:0] n898;
  wire n900;
  wire [7:0] n902;
  wire n904;
  wire [2:0] n905;
  reg [7:0] n906;
  wire [7:0] n907;
  wire [7:0] n908;
  wire n915;
  wire [2:0] n917;
  wire n919;
  wire n923;
  wire n925;
  wire [1:0] n926;
  wire n927;
  wire n929;
  wire n930;
  wire n932;
  wire n935;
  wire n936;
  wire n938;
  wire [3:0] n939;
  wire n940;
  reg n941;
  wire n942;
  reg n943;
  wire n944;
  reg n945;
  wire n946;
  reg n947;
  wire n949;
  wire n951;
  wire n954;
  wire n957;
  wire [6:0] n958;
  wire n959;
  wire n960;
  reg n961;
  wire n962;
  wire n963;
  reg n964;
  wire n965;
  wire n966;
  reg n967;
  wire n968;
  wire n969;
  reg n970;
  wire n971;
  wire n972;
  reg n973;
  wire n974;
  wire n975;
  reg n976;
  wire n977;
  wire n978;
  reg n979;
  wire n980;
  wire n981;
  reg n982;
  wire n984;
  wire n986;
  wire n987;
  wire n989;
  wire [7:0] n990;
  wire [7:0] n991;
  wire [7:0] n992;
  wire n999;
  wire [1:0] n1001;
  wire n1003;
  wire n1005;
  wire n1007;
  wire [2:0] n1008;
  reg [7:0] n1009;
  reg [7:0] n1010;
  reg [7:0] n1011;
  wire [7:0] n1012;
  wire [7:0] n1013;
  wire [7:0] n1014;
  wire [7:0] n1015;
  wire [7:0] n1016;
  wire [7:0] n1017;
  wire n1030;
  wire [7:0] n1040;
  wire [7:0] n1041;
  wire [7:0] n1042;
  wire [7:0] n1043;
  wire [7:0] n1044;
  wire [7:0] n1045;
  wire [7:0] n1046;
  wire [7:0] n1047;
  wire n1049;
  wire n1050;
  wire n1051;
  wire [7:0] n1052;
  wire [7:0] n1053;
  wire n1054;
  wire [7:0] n1055;
  wire [7:0] n1056;
  wire n1057;
  wire [7:0] n1058;
  wire [7:0] n1059;
  wire n1060;
  wire [7:0] n1061;
  wire [7:0] n1062;
  wire n1063;
  wire [7:0] n1064;
  wire [7:0] n1065;
  wire n1066;
  wire [7:0] n1067;
  wire [7:0] n1068;
  wire n1069;
  wire [7:0] n1070;
  wire [7:0] n1071;
  wire n1072;
  wire [7:0] n1073;
  wire [7:0] n1074;
  wire [63:0] n1075;
  wire [63:0] n1076;
  wire [7:0] n1077;
  wire n1078;
  wire n1079;
  wire [63:0] n1080;
  wire [63:0] n1081;
  wire [7:0] n1082;
  wire [63:0] n1085;
  wire [7:0] n1089;
  wire n1090;
  wire [7:0] n1091;
  wire [7:0] n1092;
  wire n1093;
  wire [7:0] n1094;
  wire [7:0] n1095;
  wire n1096;
  wire [7:0] n1097;
  wire [7:0] n1098;
  wire n1099;
  wire [7:0] n1100;
  wire [7:0] n1101;
  wire n1102;
  wire [7:0] n1103;
  wire [7:0] n1104;
  wire n1105;
  wire [7:0] n1106;
  wire [7:0] n1107;
  wire n1108;
  wire [7:0] n1109;
  wire [7:0] n1110;
  wire n1111;
  wire [7:0] n1112;
  wire [3:0] n1113;
  wire n1115;
  wire n1117;
  wire n1119;
  wire n1121;
  wire [2:0] n1122;
  wire n1123;
  wire [3:0] n1124;
  wire [3:0] n1125;
  wire [7:0] n1126;
  wire n1128;
  wire [7:0] n1129;
  wire n1131;
  wire [7:0] n1132;
  wire n1134;
  wire [6:0] n1136;
  reg [7:0] n1137;
  wire [3:0] n1140;
  wire n1142;
  wire n1143;
  wire n1144;
  wire n1147;
  wire n1152;
  wire [7:0] n1154;
  wire [7:0] n1155;
  wire [2:0] n1160;
  wire [5:0] n1161;
  wire n1167;
  wire n1169;
  wire n1170;
  wire n1171;
  wire n1172;
  wire n1173;
  wire n1174;
  wire n1175;
  wire n1176;
  wire n1177;
  wire n1179;
  wire n1181;
  wire n1182;
  wire n1183;
  wire n1184;
  wire n1185;
  wire n1195;
  wire n1197;
  wire n1198;
  wire n1199;
  wire n1200;
  wire n1201;
  wire n1202;
  wire n1203;
  wire n1204;
  wire n1205;
  wire n1206;
  wire n1207;
  wire n1208;
  wire n1209;
  wire n1210;
  wire n1211;
  wire n1212;
  wire n1213;
  wire n1214;
  wire n1215;
  wire n1217;
  wire n1219;
  wire n1220;
  wire n1221;
  wire n1222;
  wire n1223;
  wire n1224;
  wire n1225;
  wire n1226;
  wire n1227;
  wire n1228;
  wire n1229;
  wire n1230;
  wire n1231;
  wire n1232;
  wire n1233;
  wire n1235;
  wire n1236;
  wire n1237;
  wire n1238;
  wire n1239;
  wire n1240;
  wire n1241;
  wire n1242;
  wire n1243;
  wire n1244;
  wire n1245;
  wire n1246;
  wire n1247;
  wire n1248;
  wire n1249;
  wire n1250;
  wire n1251;
  wire n1252;
  wire n1253;
  wire n1254;
  wire n1279;
  wire n1280;
  wire n1281;
  wire n1282;
  wire [2:0] n1286;
  wire n1288;
  wire n1290;
  wire [15:0] n1292;
  wire n1294;
  wire [7:0] n1295;
  wire [15:0] n1297;
  wire n1299;
  wire n1301;
  wire [3:0] n1303;
  wire n1304;
  wire [3:0] n1306;
  wire n1307;
  wire [3:0] n1309;
  wire n1310;
  wire [3:0] n1312;
  wire n1313;
  wire [3:0] n1315;
  wire n1316;
  wire [3:0] n1318;
  wire n1319;
  wire [3:0] n1321;
  wire [3:0] n1322;
  wire [3:0] n1323;
  wire [3:0] n1324;
  wire [3:0] n1325;
  wire [3:0] n1326;
  wire [3:0] n1327;
  wire n1329;
  wire [11:0] n1331;
  wire [13:0] n1333;
  wire [1:0] n1334;
  wire n1337;
  wire n1340;
  wire [1:0] n1342;
  reg [1:0] n1343;
  wire n1345;
  wire [15:0] n1346;
  wire n1348;
  wire [15:0] n1349;
  wire n1351;
  wire [7:0] n1352;
  wire [1:0] n1353;
  wire [1:0] n1354;
  wire [1:0] n1355;
  wire [1:0] n1356;
  wire [1:0] n1357;
  wire [1:0] n1358;
  wire [1:0] n1359;
  wire [1:0] n1360;
  reg [1:0] n1361;
  wire [1:0] n1362;
  wire [1:0] n1363;
  wire [1:0] n1364;
  wire [1:0] n1365;
  wire [1:0] n1366;
  wire [1:0] n1367;
  wire [1:0] n1368;
  wire [1:0] n1369;
  wire [1:0] n1370;
  reg [1:0] n1371;
  wire [11:0] n1372;
  wire [11:0] n1373;
  wire [11:0] n1374;
  wire [11:0] n1375;
  wire [11:0] n1376;
  wire [11:0] n1377;
  wire [11:0] n1378;
  wire [11:0] n1379;
  reg [11:0] n1380;
  wire [12:0] n1382;
  wire [2:0] n1384;
  wire n1386;
  wire [7:0] n1387;
  wire [2:0] n1388;
  wire [2:0] n1391;
  wire n1396;
  wire [6:0] n1398;
  wire n1400;
  wire n1402;
  wire n1403;
  wire n1404;
  wire n1405;
  wire n1406;
  wire n1407;
  wire n1412;
  wire [42:0] n1413;
  wire [43:0] n1414;
  wire [76:0] n1415;
  wire [84:0] n1416;
  wire [92:0] n1417;
  wire [100:0] n1418;
  wire [108:0] n1419;
  wire [116:0] n1420;
  wire [124:0] n1421;
  wire [132:0] n1422;
  wire [140:0] n1423;
  wire [148:0] n1424;
  wire [156:0] n1425;
  wire [7:0] n1426;
  wire [164:0] n1427;
  wire [7:0] n1428;
  wire [172:0] n1429;
  wire [7:0] n1430;
  wire [180:0] n1431;
  wire [7:0] n1432;
  wire [188:0] n1433;
  wire [7:0] n1434;
  wire [196:0] n1435;
  wire [7:0] n1436;
  wire [204:0] n1437;
  wire [7:0] n1438;
  wire [212:0] n1439;
  wire [7:0] n1440;
  wire [220:0] n1441;
  wire [228:0] n1442;
  wire [236:0] n1443;
  wire [241:0] n1444;
  wire [242:0] n1445;
  wire [243:0] n1446;
  wire [244:0] n1447;
  wire [245:0] n1448;
  wire [246:0] n1449;
  wire [247:0] n1450;
  wire [248:0] n1451;
  wire [249:0] n1452;
  wire [250:0] n1453;
  wire [251:0] n1454;
  wire [15:0] n1455;
  wire [6:0] n1456;
  wire [20:0] n1457;
  reg [7:0] n1458;
  reg [7:0] n1459;
  reg [7:0] n1460;
  reg [7:0] n1461;
  reg [7:0] n1462;
  reg [7:0] n1463;
  reg [7:0] n1464;
  reg [7:0] n1465;
  reg [7:0] n1466;
  reg [7:0] n1467;
  reg [63:0] n1468;
  reg [7:0] n1469;
  reg [4:0] n1470;
  reg n1471;
  wire n1472;
  wire [7:0] n1473;
  reg [7:0] n1474;
  reg n1475;
  reg n1476;
  reg n1477;
  reg n1478;
  reg n1479;
  reg n1480;
  reg n1481;
  reg n1482;
  reg n1483;
  reg n1484;
  wire n1485;
  wire [7:0] n1486;
  assign a_out = n1457; //(module output)
  assign ghdl_id_646f  = n1137; //(module output)
  assign we_n = n1147; //(module output)
  assign mcycle = n1412; //(module output)
  assign cs = cs_int; //(module output)
  assign ss_do = n1454; //(module output)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:43:16 */
  assign en = n489; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:46:16 */
  assign a = n1458; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:47:16 */
  assign x = n1459; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:48:16 */
  assign y = n1460; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:49:16 */
  assign sp = n1461; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:50:16 */
  assign p = n1462; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:53:16 */
  assign t = n1463; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:54:16 */
  assign dr = n1464; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:55:16 */
  assign sh = n1465; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:56:16 */
  assign dh = n1466; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:57:16 */
  assign lh = n1467; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:58:16 */
  assign mpr = n1468; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:61:16 */
  assign ir = n1469; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:62:16 */
  assign state = n1470; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:63:16 */
  assign mc = n748; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:64:16 */
  assign next_ir = n492; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:65:16 */
  assign next_state = n707; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:66:16 */
  assign last_cycle = n727; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:67:16 */
  assign branch_taken = n552; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:68:16 */
  assign mem_inst = n663; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:69:16 */
  assign talt = n1471; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:72:16 */
  assign addr_bus = n1455; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:73:16 */
  assign mpr_out = n1091; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:74:16 */
  assign mpr_last = n1474; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:77:16 */
  assign alu_ctrl = n1456; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:79:16 */
  assign alu_l = n829; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:85:16 */
  assign mask = n802; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:88:16 */
  assign got_int = n1475; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:89:16 */
  assign res_int = n1476; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:90:16 */
  assign nmi_int = n1477; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:91:16 */
  assign irq1_int = n1478; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:92:16 */
  assign irq2_int = n1479; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:93:16 */
  assign irqt_int = n1480; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:94:16 */
  assign brk_int = n1282; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:95:16 */
  assign old_nmi_n = n1481; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:96:16 */
  assign nmi_sync = n1482; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:97:16 */
  assign nmi_active = n1483; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:104:16 */
  assign ag_ss_wr = ss_wr; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:106:16 */
  assign cs_int = n1484; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:119:16 */
  assign n472 = ss_di[174:167]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:120:16 */
  assign n473 = ss_di[166:159]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:121:16 */
  assign n474 = ss_di[158:151]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:122:16 */
  assign n475 = ss_di[150:143]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:123:16 */
  assign n476 = ss_di[142:135]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:124:16 */
  assign n477 = ss_di[134:127]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:125:16 */
  assign n478 = ss_di[126:119]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:126:16 */
  assign n479 = ss_di[118:111]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:127:16 */
  assign n480 = ss_di[110:103]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:128:16 */
  assign n481 = ss_di[102:95]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:130:16 */
  assign n482 = ss_di[30:23]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:131:16 */
  assign n483 = ss_di[22:15]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:132:16 */
  assign n484 = ss_di[14:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:133:16 */
  assign n485 = ss_di[208]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:134:16 */
  assign n486 = ss_di[209]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:135:16 */
  assign n487 = ss_di[207:175]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:136:16 */
  assign n488 = ss_di[251:210]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:142:19 */
  assign n489 = rdy & ce;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:144:35 */
  assign n491 = state != 5'b00000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:144:23 */
  assign n492 = n491 ? ir : n494;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:144:47 */
  assign n494 = got_int ? 8'b00000000 : di;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:152:22 */
  assign n497 = ir[4:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:152:35 */
  assign n499 = n497 == 5'b10000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:152:55 */
  assign n501 = state == 5'b00001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:152:45 */
  assign n502 = n501 & n499;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:153:32 */
  assign n503 = ir[7:5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:154:68 */
  assign n504 = p[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:154:63 */
  assign n505 = ~n504;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:154:33 */
  assign n507 = n503 == 3'b000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:155:68 */
  assign n508 = p[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:155:33 */
  assign n510 = n503 == 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:156:68 */
  assign n511 = p[6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:156:63 */
  assign n512 = ~n511;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:156:33 */
  assign n514 = n503 == 3'b010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:157:68 */
  assign n515 = p[6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:157:33 */
  assign n517 = n503 == 3'b011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:158:68 */
  assign n518 = p[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:158:63 */
  assign n519 = ~n518;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:158:33 */
  assign n521 = n503 == 3'b100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:159:68 */
  assign n522 = p[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:159:33 */
  assign n524 = n503 == 3'b101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:160:68 */
  assign n525 = p[1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:160:63 */
  assign n526 = ~n525;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:160:33 */
  assign n528 = n503 == 3'b110;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:161:68 */
  assign n529 = p[1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:161:33 */
  assign n531 = n503 == 3'b111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:153:25 */
  assign n532 = {n531, n528, n524, n521, n517, n514, n510, n507};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:153:25 */
  always @*
    case (n532)
      8'b10000000: n534 = n529;
      8'b01000000: n534 = n526;
      8'b00100000: n534 = n522;
      8'b00010000: n534 = n519;
      8'b00001000: n534 = n515;
      8'b00000100: n534 = n512;
      8'b00000010: n534 = n508;
      8'b00000001: n534 = n505;
      default: n534 = 1'b0;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:164:25 */
  assign n535 = ir[3:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:164:38 */
  assign n537 = n535 == 4'b1111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:164:57 */
  assign n539 = state == 5'b00101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:164:47 */
  assign n540 = n539 & n537;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:165:53 */
  assign n541 = ir[6:4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:165:73 */
  assign n545 = ir[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:165:69 */
  assign n546 = n1485 == n545;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:165:25 */
  assign n549 = n546 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:164:17 */
  assign n551 = n540 ? n549 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:152:17 */
  assign n552 = n502 ? n534 : n551;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:33 */
  assign n557 = di == 8'b01101001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:47 */
  assign n559 = di == 8'b01100101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:41 */
  assign n560 = n557 | n559;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:61 */
  assign n562 = di == 8'b01110101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:55 */
  assign n563 = n560 | n562;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:75 */
  assign n565 = di == 8'b01110010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:69 */
  assign n566 = n563 | n565;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:89 */
  assign n568 = di == 8'b01100001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:83 */
  assign n569 = n566 | n568;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:103 */
  assign n571 = di == 8'b01110001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:97 */
  assign n572 = n569 | n571;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:117 */
  assign n574 = di == 8'b01101101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:111 */
  assign n575 = n572 | n574;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:131 */
  assign n577 = di == 8'b01111101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:125 */
  assign n578 = n575 | n577;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:145 */
  assign n580 = di == 8'b01111001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:139 */
  assign n581 = n578 | n580;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:68 */
  assign n583 = di == 8'b00101001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:153 */
  assign n584 = n581 | n583;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:82 */
  assign n586 = di == 8'b00100101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:76 */
  assign n587 = n584 | n586;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:96 */
  assign n589 = di == 8'b00110101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:90 */
  assign n590 = n587 | n589;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:110 */
  assign n592 = di == 8'b00110010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:104 */
  assign n593 = n590 | n592;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:124 */
  assign n595 = di == 8'b00100001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:118 */
  assign n596 = n593 | n595;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:138 */
  assign n598 = di == 8'b00110001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:132 */
  assign n599 = n596 | n598;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:152 */
  assign n601 = di == 8'b00101101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:146 */
  assign n602 = n599 | n601;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:166 */
  assign n604 = di == 8'b00111101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:160 */
  assign n605 = n602 | n604;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:180 */
  assign n607 = di == 8'b00111001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:174 */
  assign n608 = n605 | n607;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:68 */
  assign n610 = di == 8'b00001001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:172:188 */
  assign n611 = n608 | n610;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:82 */
  assign n613 = di == 8'b00000101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:76 */
  assign n614 = n611 | n613;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:96 */
  assign n616 = di == 8'b00010101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:90 */
  assign n617 = n614 | n616;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:110 */
  assign n619 = di == 8'b00010010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:104 */
  assign n620 = n617 | n619;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:124 */
  assign n622 = di == 8'b00000001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:118 */
  assign n623 = n620 | n622;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:138 */
  assign n625 = di == 8'b00010001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:132 */
  assign n626 = n623 | n625;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:152 */
  assign n628 = di == 8'b00001101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:146 */
  assign n629 = n626 | n628;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:166 */
  assign n631 = di == 8'b00011101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:160 */
  assign n632 = n629 | n631;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:180 */
  assign n634 = di == 8'b00011001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:174 */
  assign n635 = n632 | n634;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:68 */
  assign n637 = di == 8'b01001001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:173:188 */
  assign n638 = n635 | n637;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:82 */
  assign n640 = di == 8'b01000101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:76 */
  assign n641 = n638 | n640;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:96 */
  assign n643 = di == 8'b01010101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:90 */
  assign n644 = n641 | n643;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:110 */
  assign n646 = di == 8'b01010010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:104 */
  assign n647 = n644 | n646;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:124 */
  assign n649 = di == 8'b01000001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:118 */
  assign n650 = n647 | n649;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:138 */
  assign n652 = di == 8'b01010001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:132 */
  assign n653 = n650 | n652;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:152 */
  assign n655 = di == 8'b01001101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:146 */
  assign n656 = n653 | n655;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:166 */
  assign n658 = di == 8'b01011101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:160 */
  assign n659 = n656 | n658;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:180 */
  assign n661 = di == 8'b01011001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:174:174 */
  assign n662 = n659 | n661;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:171:25 */
  assign n663 = n662 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:180:25 */
  assign n667 = mc[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:182:56 */
  assign n668 = p[5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:182:51 */
  assign n669 = n668 & mem_inst;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:182:81 */
  assign n671 = state == 5'b00000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:182:71 */
  assign n672 = n671 & n669;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:182:103 */
  assign n673 = ~got_int;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:182:91 */
  assign n674 = n673 & n672;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:185:61 */
  assign n676 = state + 5'b00001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:182:33 */
  assign n678 = n674 ? 5'b01000 : n676;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:181:25 */
  assign n680 = n667 == 2'b00;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:188:37 */
  assign n681 = p[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:188:46 */
  assign n682 = ~n681;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:191:61 */
  assign n684 = state + 5'b00001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:188:33 */
  assign n686 = n682 ? 5'b00000 : n684;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:187:25 */
  assign n688 = n667 == 2'b01;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:195:61 */
  assign n690 = state + 5'b00001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:194:33 */
  assign n692 = branch_taken ? n690 : 5'b00000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:193:25 */
  assign n694 = n667 == 2'b10;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:200:38 */
  assign n696 = a == 8'b00000000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:200:53 */
  assign n698 = lh == 8'b00000000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:200:46 */
  assign n699 = n698 & n696;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:201:61 */
  assign n701 = state + 5'b00001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:200:33 */
  assign n703 = n699 ? n701 : 5'b01110;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:199:25 */
  assign n705 = n667 == 2'b11;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:180:17 */
  assign n706 = {n705, n694, n688, n680};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:180:17 */
  always @*
    case (n706)
      4'b1000: n707 = n703;
      4'b0100: n707 = n692;
      4'b0010: n707 = n686;
      4'b0001: n707 = n678;
      default: n707 = state;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:213:26 */
  assign n711 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:219:25 */
  assign n713 = en ? next_ir : ir;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:219:25 */
  assign n714 = en ? next_state : state;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:217:25 */
  assign n715 = ss_wr ? n483 : n713;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:217:25 */
  assign n716 = ss_wr ? n484 : n714;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:226:43 */
  assign n726 = next_state == 5'b00000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:226:27 */
  assign n727 = n726 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:230:26 */
  assign n731 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:234:46 */
  assign n733 = ss_di[9]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:236:42 */
  assign n735 = state == 5'b01101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:238:45 */
  assign n737 = state == 5'b10011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:239:49 */
  assign n738 = ~talt;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:238:33 */
  assign n739 = n737 ? n738 : talt;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:236:33 */
  assign n741 = n735 ? 1'b0 : n739;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:235:25 */
  assign n742 = en ? n741 : talt;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:233:25 */
  assign n743 = ss_wr ? n733 : n742;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:245:9 */
  huc6280_mc_Brtl mcode (
    .clk(clk),
    .rst_n(rst_n),
    .en(en),
    .ir(next_ir),
    .state(next_state),
    .ss_di(n488),
    .ss_wr(ss_wr),
    .ghdl_id_6d5b73746174655f6374726c5d (ghdl_id_6d636f64652e6d5b73746174655f6374726c5d ),
    .ghdl_id_6d5b616464725f6275735d (ghdl_id_6d636f64652e6d5b616464725f6275735d ),
    .ghdl_id_6d5b6c6f61645f73646c685d (ghdl_id_6d636f64652e6d5b6c6f61645f73646c685d ),
    .ghdl_id_6d5b6c6f61645f705d (ghdl_id_6d636f64652e6d5b6c6f61645f705d ),
    .ghdl_id_6d5b6c6f61645f745d (ghdl_id_6d636f64652e6d5b6c6f61645f745d ),
    .ghdl_id_6d5b616464725f6374726c5d (ghdl_id_6d636f64652e6d5b616464725f6374726c5d ),
    .ghdl_id_6d5b6c6f61645f70635d (ghdl_id_6d636f64652e6d5b6c6f61645f70635d ),
    .ghdl_id_6d5b6c6f61645f73705d (ghdl_id_6d636f64652e6d5b6c6f61645f73705d ),
    .ghdl_id_6d5b6178795f6374726c5d (ghdl_id_6d636f64652e6d5b6178795f6374726c5d ),
    .ghdl_id_6d5b616c756275735f6374726c5d (ghdl_id_6d636f64652e6d5b616c756275735f6374726c5d ),
    .ghdl_id_6d5b6f75745f6275735d (ghdl_id_6d636f64652e6d5b6f75745f6275735d ),
    .ghdl_id_6d5b6d656d5f6379636c655d (ghdl_id_6d636f64652e6d5b6d656d5f6379636c655d ),
    .ghdl_id_6d5b616c755f6374726c5d (ghdl_id_6d636f64652e6d5b616c755f6374726c5d ),
    .ss_do(mc_ss_do));
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:245:9 */
  assign n748 = {ghdl_id_6d636f64652e6d5b616c755f6374726c5d , ghdl_id_6d636f64652e6d5b6d656d5f6379636c655d , ghdl_id_6d636f64652e6d5b6f75745f6275735d , ghdl_id_6d636f64652e6d5b616c756275735f6374726c5d , ghdl_id_6d636f64652e6d5b6178795f6374726c5d , ghdl_id_6d636f64652e6d5b6c6f61645f73705d , ghdl_id_6d636f64652e6d5b6c6f61645f70635d , ghdl_id_6d636f64652e6d5b616464725f6374726c5d , ghdl_id_6d636f64652e6d5b6c6f61645f745d , ghdl_id_6d636f64652e6d5b6c6f61645f705d , ghdl_id_6d636f64652e6d5b6c6f61645f73646c685d , ghdl_id_6d636f64652e6d5b616464725f6275735d , ghdl_id_6d636f64652e6d5b73746174655f6374726c5d };
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:261:23 */
  assign n755 = ir == 8'b11100011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:261:42 */
  assign n757 = state == 5'b10000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:261:56 */
  assign n759 = state == 5'b10001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:261:47 */
  assign n760 = n757 | n759;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:261:31 */
  assign n761 = n760 & n755;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:263:26 */
  assign n763 = ir == 8'b11110011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:263:45 */
  assign n765 = state == 5'b01110;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:263:59 */
  assign n767 = state == 5'b01111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:263:50 */
  assign n768 = n765 | n767;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:263:34 */
  assign n769 = n768 & n763;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:77:16 */
  assign n770 = mc[42]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:263:17 */
  assign n771 = n769 ? talt : n770;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:261:17 */
  assign n772 = n761 ? talt : n771;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:77:16 */
  assign n773 = mc[43]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:77:16 */
  assign n774 = mc[41:37]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:270:24 */
  assign n778 = ir[6:4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:271:25 */
  assign n780 = n778 == 3'b000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:272:25 */
  assign n782 = n778 == 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:273:25 */
  assign n784 = n778 == 3'b010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:274:25 */
  assign n786 = n778 == 3'b011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:275:25 */
  assign n788 = n778 == 3'b100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:276:25 */
  assign n790 = n778 == 3'b101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:277:25 */
  assign n792 = n778 == 3'b110;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:270:17 */
  assign n793 = {n792, n790, n788, n786, n784, n782, n780};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:270:17 */
  always @*
    case (n793)
      7'b1000000: n802 = 8'b01000000;
      7'b0100000: n802 = 8'b00100000;
      7'b0010000: n802 = 8'b00010000;
      7'b0001000: n802 = 8'b00001000;
      7'b0000100: n802 = 8'b00000100;
      7'b0000010: n802 = 8'b00000010;
      7'b0000001: n802 = 8'b00000001;
      default: n802 = 8'b10000000;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:282:17 */
  assign n804 = mc[31:28]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:283:41 */
  assign n806 = n804 == 4'b0000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:284:50 */
  assign n808 = n804 == 4'b0001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:285:50 */
  assign n810 = n804 == 4'b0010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:286:50 */
  assign n812 = n804 == 4'b0011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:287:65 */
  assign n814 = n804 == 4'b0100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:288:50 */
  assign n816 = n804 == 4'b0101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:289:50 */
  assign n818 = n804 == 4'b1000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:290:50 */
  assign n820 = n804 == 4'b1001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:291:57 */
  assign n822 = n804 == 4'b1010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:292:57 */
  assign n824 = n804 == 4'b1011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:293:50 */
  assign n826 = n804 == 4'b1100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:282:9 */
  assign n828 = {n826, n824, n822, n820, n818, n816, n814, n812, n810, n808, n806};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:282:9 */
  always @*
    case (n828)
      11'b10000000000: n829 = mask;
      11'b01000000000: n829 = mpr_out;
      11'b00100000000: n829 = lh;
      11'b00010000000: n829 = dh;
      11'b00001000000: n829 = sh;
      11'b00000100000: n829 = t;
      11'b00000010000: n829 = sp;
      11'b00000001000: n829 = y;
      11'b00000000100: n829 = x;
      11'b00000000010: n829 = a;
      11'b00000000001: n829 = di;
      default: n829 = 8'b00000000;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:296:9 */
  alu_Brtl alu (
    .clk(clk),
    .en(en),
    .l(alu_l),
    .r(di),
    .ghdl_id_6374726c5b6673746f705d (n830),
    .ghdl_id_6374726c5b7365636f705d (n831),
    .ghdl_id_6374726c5b66635d (n832),
    .bcd(n833),
    .ci(n834),
    .vi(n835),
    .ni(n836),
    .ss_savedc_i(n486),
    .ss_wr(ss_wr),
    .co(co),
    .vo(vo),
    .no(no),
    .zo(zo),
    .res(alu_out),
    .ss_savedc_o(alu_savedc));
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:296:9 */
  assign n830 = alu_ctrl[2:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:296:9 */
  assign n831 = alu_ctrl[5:3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:296:9 */
  assign n832 = alu_ctrl[6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:303:37 */
  assign n833 = p[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:304:37 */
  assign n834 = p[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:305:37 */
  assign n835 = p[6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:306:37 */
  assign n836 = p[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:320:26 */
  assign n845 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:328:47 */
  assign n847 = mc[25]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:327:25 */
  assign n848 = n853 ? alu_out : a;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:331:47 */
  assign n849 = mc[26]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:327:25 */
  assign n850 = n854 ? alu_out : x;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:334:47 */
  assign n851 = mc[27]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:327:25 */
  assign n852 = n855 ? alu_out : y;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:327:25 */
  assign n853 = n847 & en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:327:25 */
  assign n854 = n849 & en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:327:25 */
  assign n855 = n851 & en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:325:25 */
  assign n856 = ss_wr ? n472 : n848;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:325:25 */
  assign n857 = ss_wr ? n473 : n850;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:325:25 */
  assign n858 = ss_wr ? n474 : n852;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:343:26 */
  assign n871 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:349:41 */
  assign n873 = mc[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:350:41 */
  assign n875 = n873 == 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:351:41 */
  assign n877 = n873 == 3'b010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:352:41 */
  assign n879 = n873 == 3'b011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:353:41 */
  assign n881 = n873 == 3'b100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:349:33 */
  assign n882 = {n881, n879, n877, n875};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:349:33 */
  always @*
    case (n882)
      4'b1000: n883 = di;
      4'b0100: n883 = y;
      4'b0010: n883 = x;
      4'b0001: n883 = alu_out;
      default: n883 = t;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:348:25 */
  assign n884 = en ? n883 : t;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:346:25 */
  assign n885 = ss_wr ? n477 : n884;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:362:26 */
  assign n892 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:368:41 */
  assign n894 = mc[24:22]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:369:41 */
  assign n896 = n894 == 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:372:85 */
  assign n898 = sp + 8'b00000001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:371:41 */
  assign n900 = n894 == 3'b010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:374:85 */
  assign n902 = sp - 8'b00000001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:373:41 */
  assign n904 = n894 == 3'b011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:368:33 */
  assign n905 = {n904, n900, n896};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:368:33 */
  always @*
    case (n905)
      3'b100: n906 = n902;
      3'b010: n906 = n898;
      3'b001: n906 = alu_out;
      default: n906 = sp;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:367:25 */
  assign n907 = en ? n906 : sp;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:365:25 */
  assign n908 = ss_wr ? n475 : n907;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:384:26 */
  assign n915 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:390:41 */
  assign n917 = mc[9:7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:391:41 */
  assign n919 = n917 == 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:394:41 */
  assign n923 = n917 == 3'b010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:397:41 */
  assign n925 = n917 == 3'b011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:400:56 */
  assign n926 = ir[7:6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:401:85 */
  assign n927 = ir[5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:401:57 */
  assign n929 = n926 == 2'b00;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:402:85 */
  assign n930 = ir[5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:402:57 */
  assign n932 = n926 == 2'b01;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:403:57 */
  assign n935 = n926 == 2'b10;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:404:85 */
  assign n936 = ir[5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:404:57 */
  assign n938 = n926 == 2'b11;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:400:49 */
  assign n939 = {n938, n935, n932, n929};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:50:16 */
  assign n940 = p[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:400:49 */
  always @*
    case (n939)
      4'b1000: n941 = n940;
      4'b0100: n941 = n940;
      4'b0010: n941 = n940;
      4'b0001: n941 = n927;
      default: n941 = n940;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:50:16 */
  assign n942 = p[2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:400:49 */
  always @*
    case (n939)
      4'b1000: n943 = n942;
      4'b0100: n943 = n942;
      4'b0010: n943 = n930;
      4'b0001: n943 = n942;
      default: n943 = n942;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:50:16 */
  assign n944 = p[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:400:49 */
  always @*
    case (n939)
      4'b1000: n945 = n936;
      4'b0100: n945 = n944;
      4'b0010: n945 = n944;
      4'b0001: n945 = n944;
      default: n945 = n944;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:50:16 */
  assign n946 = p[6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:400:49 */
  always @*
    case (n939)
      4'b1000: n947 = n946;
      4'b0100: n947 = 1'b0;
      4'b0010: n947 = n946;
      4'b0001: n947 = n946;
      default: n947 = n946;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:399:41 */
  assign n949 = n917 == 3'b100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:407:41 */
  assign n951 = n917 == 3'b101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:412:41 */
  assign n954 = n917 == 3'b110;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:414:41 */
  assign n957 = n917 == 3'b111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:390:33 */
  assign n958 = {n957, n954, n951, n949, n925, n923, n919};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:12:8 */
  assign n959 = di[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:50:16 */
  assign n960 = p[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:390:33 */
  always @*
    case (n958)
      7'b1000000: n961 = n960;
      7'b0100000: n961 = n960;
      7'b0010000: n961 = co;
      7'b0001000: n961 = n941;
      7'b0000100: n961 = n959;
      7'b0000010: n961 = n960;
      7'b0000001: n961 = n960;
      default: n961 = n960;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:12:8 */
  assign n962 = di[1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:50:16 */
  assign n963 = p[1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:390:33 */
  always @*
    case (n958)
      7'b1000000: n964 = n963;
      7'b0100000: n964 = n963;
      7'b0010000: n964 = zo;
      7'b0001000: n964 = n963;
      7'b0000100: n964 = n962;
      7'b0000010: n964 = n963;
      7'b0000001: n964 = zo;
      default: n964 = n963;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:12:8 */
  assign n965 = di[2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:50:16 */
  assign n966 = p[2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:390:33 */
  always @*
    case (n958)
      7'b1000000: n967 = n966;
      7'b0100000: n967 = n966;
      7'b0010000: n967 = n966;
      7'b0001000: n967 = n943;
      7'b0000100: n967 = n965;
      7'b0000010: n967 = 1'b1;
      7'b0000001: n967 = n966;
      default: n967 = n966;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:12:8 */
  assign n968 = di[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:50:16 */
  assign n969 = p[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:390:33 */
  always @*
    case (n958)
      7'b1000000: n970 = n969;
      7'b0100000: n970 = n969;
      7'b0010000: n970 = n969;
      7'b0001000: n970 = n945;
      7'b0000100: n970 = n968;
      7'b0000010: n970 = 1'b0;
      7'b0000001: n970 = n969;
      default: n970 = n969;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:12:8 */
  assign n971 = di[4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:50:16 */
  assign n972 = p[4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:390:33 */
  always @*
    case (n958)
      7'b1000000: n973 = n972;
      7'b0100000: n973 = n972;
      7'b0010000: n973 = n972;
      7'b0001000: n973 = n972;
      7'b0000100: n973 = n971;
      7'b0000010: n973 = n972;
      7'b0000001: n973 = n972;
      default: n973 = n972;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:12:8 */
  assign n974 = di[5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:50:16 */
  assign n975 = p[5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:390:33 */
  always @*
    case (n958)
      7'b1000000: n976 = 1'b0;
      7'b0100000: n976 = 1'b1;
      7'b0010000: n976 = n975;
      7'b0001000: n976 = n975;
      7'b0000100: n976 = n974;
      7'b0000010: n976 = n975;
      7'b0000001: n976 = n975;
      default: n976 = n975;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:12:8 */
  assign n977 = di[6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:50:16 */
  assign n978 = p[6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:390:33 */
  always @*
    case (n958)
      7'b1000000: n979 = n978;
      7'b0100000: n979 = n978;
      7'b0010000: n979 = vo;
      7'b0001000: n979 = n947;
      7'b0000100: n979 = n977;
      7'b0000010: n979 = n978;
      7'b0000001: n979 = n978;
      default: n979 = n978;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:12:8 */
  assign n980 = di[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:50:16 */
  assign n981 = p[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:390:33 */
  always @*
    case (n958)
      7'b1000000: n982 = n981;
      7'b0100000: n982 = n981;
      7'b0010000: n982 = no;
      7'b0001000: n982 = n981;
      7'b0000100: n982 = n980;
      7'b0000010: n982 = n981;
      7'b0000001: n982 = no;
      default: n982 = n981;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:419:44 */
  assign n984 = next_ir != 8'b00000000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:419:63 */
  assign n986 = state == 5'b00000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:419:53 */
  assign n987 = n986 & n984;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:419:33 */
  assign n989 = n987 ? 1'b0 : n976;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:389:25 */
  assign n990 = {n982, n979, n989, n973, n970, n967, n964, n961};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:389:25 */
  assign n991 = en ? n990 : p;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:387:25 */
  assign n992 = ss_wr ? n476 : n991;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:428:26 */
  assign n999 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:436:41 */
  assign n1001 = mc[6:5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:437:41 */
  assign n1003 = n1001 == 2'b01;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:438:41 */
  assign n1005 = n1001 == 2'b10;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:439:41 */
  assign n1007 = n1001 == 2'b11;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:436:33 */
  assign n1008 = {n1007, n1005, n1003};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:436:33 */
  always @*
    case (n1008)
      3'b100: n1009 = sh;
      3'b010: n1009 = sh;
      3'b001: n1009 = alu_out;
      default: n1009 = sh;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:436:33 */
  always @*
    case (n1008)
      3'b100: n1010 = dh;
      3'b010: n1010 = alu_out;
      3'b001: n1010 = dh;
      default: n1010 = dh;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:436:33 */
  always @*
    case (n1008)
      3'b100: n1011 = alu_out;
      3'b010: n1011 = lh;
      3'b001: n1011 = lh;
      default: n1011 = lh;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:435:25 */
  assign n1012 = en ? n1009 : sh;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:435:25 */
  assign n1013 = en ? n1010 : dh;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:435:25 */
  assign n1014 = en ? n1011 : lh;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:433:25 */
  assign n1015 = ss_wr ? n479 : n1012;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:433:25 */
  assign n1016 = ss_wr ? n480 : n1013;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:433:25 */
  assign n1017 = ss_wr ? n481 : n1014;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:448:26 */
  assign n1030 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:461:56 */
  assign n1040 = ss_di[94:87]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:461:56 */
  assign n1041 = ss_di[86:79]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:461:56 */
  assign n1042 = ss_di[78:71]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:461:56 */
  assign n1043 = ss_di[70:63]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:461:56 */
  assign n1044 = ss_di[62:55]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:461:56 */
  assign n1045 = ss_di[54:47]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:461:56 */
  assign n1046 = ss_di[46:39]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:461:56 */
  assign n1047 = ss_di[38:31]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:465:39 */
  assign n1049 = ir == 8'b01010011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:465:47 */
  assign n1050 = last_cycle & n1049;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:53 */
  assign n1051 = t[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:58:16 */
  assign n1052 = mpr[63:56]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:49 */
  assign n1053 = n1051 ? a : n1052;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:53 */
  assign n1054 = t[1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:58:16 */
  assign n1055 = mpr[55:48]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:49 */
  assign n1056 = n1054 ? a : n1055;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:53 */
  assign n1057 = t[2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:58:16 */
  assign n1058 = mpr[47:40]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:49 */
  assign n1059 = n1057 ? a : n1058;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:53 */
  assign n1060 = t[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:58:16 */
  assign n1061 = mpr[39:32]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:49 */
  assign n1062 = n1060 ? a : n1061;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:53 */
  assign n1063 = t[4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:58:16 */
  assign n1064 = mpr[31:24]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:49 */
  assign n1065 = n1063 ? a : n1064;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:53 */
  assign n1066 = t[5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:58:16 */
  assign n1067 = mpr[23:16]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:49 */
  assign n1068 = n1066 ? a : n1067;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:53 */
  assign n1069 = t[6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:58:16 */
  assign n1070 = mpr[15:8]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:49 */
  assign n1071 = n1069 ? a : n1070;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:53 */
  assign n1072 = t[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:58:16 */
  assign n1073 = mpr[7:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:467:49 */
  assign n1074 = n1072 ? a : n1073;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:465:33 */
  assign n1075 = {n1053, n1056, n1059, n1062, n1065, n1068, n1071, n1074};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:464:25 */
  assign n1076 = n1078 ? n1075 : mpr;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:464:25 */
  assign n1077 = n1079 ? a : mpr_last;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:464:25 */
  assign n1078 = n1050 & en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:464:25 */
  assign n1079 = n1050 & en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:458:25 */
  assign n1080 = {n1040, n1041, n1042, n1043, n1044, n1045, n1046, n1047};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:458:25 */
  assign n1081 = ss_wr ? n1080 : n1076;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:458:25 */
  assign n1082 = ss_wr ? n482 : n1077;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:448:17 */
  assign n1085 = {8'b00000000, 8'b00000000, 8'b00000000, 8'b00000000, 8'b00000000, 8'b00000000, 8'b00000000, 8'b00000000};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:477:23 */
  assign n1089 = mpr[63:56]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:477:33 */
  assign n1090 = t[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:477:27 */
  assign n1091 = n1090 ? n1089 : n1094;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:478:38 */
  assign n1092 = mpr[55:48]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:478:48 */
  assign n1093 = t[1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:477:43 */
  assign n1094 = n1093 ? n1092 : n1097;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:479:38 */
  assign n1095 = mpr[47:40]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:479:48 */
  assign n1096 = t[2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:478:58 */
  assign n1097 = n1096 ? n1095 : n1100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:480:38 */
  assign n1098 = mpr[39:32]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:480:48 */
  assign n1099 = t[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:479:58 */
  assign n1100 = n1099 ? n1098 : n1103;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:481:38 */
  assign n1101 = mpr[31:24]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:481:48 */
  assign n1102 = t[4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:480:58 */
  assign n1103 = n1102 ? n1101 : n1106;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:482:38 */
  assign n1104 = mpr[23:16]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:482:48 */
  assign n1105 = t[5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:481:58 */
  assign n1106 = n1105 ? n1104 : n1109;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:483:38 */
  assign n1107 = mpr[15:8]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:483:48 */
  assign n1108 = t[6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:482:58 */
  assign n1109 = n1108 ? n1107 : n1112;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:484:38 */
  assign n1110 = mpr[7:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:484:48 */
  assign n1111 = t[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:483:58 */
  assign n1112 = n1111 ? n1110 : mpr_last;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:488:17 */
  assign n1113 = mc[35:32]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:489:25 */
  assign n1115 = n1113 == 4'b0001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:490:35 */
  assign n1117 = n1113 == 4'b0010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:491:35 */
  assign n1119 = n1113 == 4'b0011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:492:35 */
  assign n1121 = n1113 == 4'b0100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:493:34 */
  assign n1122 = p[7:5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:493:50 */
  assign n1123 = ~got_int;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:493:47 */
  assign n1124 = {n1122, n1123};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:493:66 */
  assign n1125 = p[3:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:493:63 */
  assign n1126 = {n1124, n1125};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:493:79 */
  assign n1128 = n1113 == 4'b0101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:494:35 */
  assign n1129 = pc[15:8]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:494:49 */
  assign n1131 = n1113 == 4'b0110;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:495:35 */
  assign n1132 = pc[7:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:495:48 */
  assign n1134 = n1113 == 4'b0111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:488:9 */
  assign n1136 = {n1134, n1131, n1128, n1121, n1119, n1117, n1115};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:488:9 */
  always @*
    case (n1136)
      7'b1000000: n1137 = n1132;
      7'b0100000: n1137 = n1129;
      7'b0010000: n1137 = n1126;
      7'b0001000: n1137 = t;
      7'b0000100: n1137 = y;
      7'b0000010: n1137 = x;
      7'b0000001: n1137 = a;
      default: n1137 = 8'b00000000;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:501:23 */
  assign n1140 = mc[35:32]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:501:31 */
  assign n1142 = n1140 != 4'b0000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:501:53 */
  assign n1143 = ~res_int;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:501:41 */
  assign n1144 = n1143 & n1142;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:501:17 */
  assign n1147 = n1144 ? 1'b0 : 1'b1;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:508:26 */
  assign n1152 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:513:25 */
  assign n1154 = en ? di : dr;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:511:25 */
  assign n1155 = ss_wr ? n478 : n1154;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:519:9 */
  huc6280_ag_Brtl ag (
    .clk(clk),
    .rst_n(rst_n),
    .ce(en),
    .pc_ctrl(n1160),
    .addr_ctrl(n1161),
    .got_int(got_int),
    .di(di),
    .x(x),
    .y(y),
    .dr(dr),
    .ss_di(n487),
    .ss_wr(ag_ss_wr),
    .pc(pc),
    .aa(aa),
    .ss_do(ag_ss_do));
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:524:39 */
  assign n1160 = mc[21:19]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:525:39 */
  assign n1161 = mc[18:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:541:26 */
  assign n1167 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:546:51 */
  assign n1169 = ss_di[2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:546:74 */
  assign n1170 = ss_di[1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:547:39 */
  assign n1171 = ~res_int;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:549:42 */
  assign n1172 = ~nmi_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:549:48 */
  assign n1173 = old_nmi_n & n1172;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:549:81 */
  assign n1174 = ~nmi_sync;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:549:68 */
  assign n1175 = n1174 & n1173;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:551:56 */
  assign n1176 = last_cycle & nmi_active;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:551:77 */
  assign n1177 = en & n1176;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:551:33 */
  assign n1179 = n1177 ? 1'b0 : nmi_sync;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:549:33 */
  assign n1181 = n1175 ? 1'b1 : n1179;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:547:25 */
  assign n1182 = n1171 ? nmi_n : old_nmi_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:547:25 */
  assign n1183 = n1171 ? n1181 : nmi_sync;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:545:25 */
  assign n1184 = ss_wr ? n1169 : n1182;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:545:25 */
  assign n1185 = ss_wr ? n1170 : n1183;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:560:26 */
  assign n1195 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:570:49 */
  assign n1197 = ss_di[8]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:570:71 */
  assign n1198 = ss_di[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:570:93 */
  assign n1199 = ss_di[6]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:571:50 */
  assign n1200 = ss_di[5]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:571:72 */
  assign n1201 = ss_di[4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:571:94 */
  assign n1202 = ss_di[3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:572:52 */
  assign n1203 = ss_di[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:573:41 */
  assign n1204 = ce & rdy;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:576:53 */
  assign n1205 = en & last_cycle;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:577:52 */
  assign n1206 = ~got_int;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:578:62 */
  assign n1207 = ~irq1_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:578:76 */
  assign n1208 = ~irq2_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:578:73 */
  assign n1209 = n1207 | n1208;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:578:90 */
  assign n1210 = ~irqt_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:578:87 */
  assign n1211 = n1209 | n1210;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:578:111 */
  assign n1212 = p[2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:578:106 */
  assign n1213 = ~n1212;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:578:102 */
  assign n1214 = n1211 & n1213;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:578:121 */
  assign n1215 = n1214 | nmi_active;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:576:33 */
  assign n1217 = n1240 ? 1'b0 : nmi_sync;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:577:41 */
  assign n1219 = n1206 ? n1215 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:577:41 */
  assign n1220 = nmi_active & n1206;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:588:53 */
  assign n1221 = ~irq1_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:588:73 */
  assign n1222 = p[2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:588:68 */
  assign n1223 = ~n1222;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:588:64 */
  assign n1224 = n1221 & n1223;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:589:53 */
  assign n1225 = ~irq2_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:589:73 */
  assign n1226 = p[2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:589:68 */
  assign n1227 = ~n1226;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:589:64 */
  assign n1228 = n1225 & n1227;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:590:53 */
  assign n1229 = ~irqt_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:590:73 */
  assign n1230 = p[2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:590:68 */
  assign n1231 = ~n1230;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:590:64 */
  assign n1232 = n1229 & n1231;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:573:25 */
  assign n1233 = n1241 ? n1219 : got_int;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:573:25 */
  assign n1235 = n1242 ? 1'b0 : res_int;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:573:25 */
  assign n1236 = n1243 ? nmi_active : nmi_int;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:573:25 */
  assign n1237 = n1244 ? n1224 : irq1_int;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:573:25 */
  assign n1238 = n1245 ? n1228 : irq2_int;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:573:25 */
  assign n1239 = n1246 ? n1232 : irqt_int;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:576:33 */
  assign n1240 = n1220 & n1205;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:573:25 */
  assign n1241 = n1205 & n1204;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:573:25 */
  assign n1242 = n1205 & n1204;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:573:25 */
  assign n1243 = n1205 & n1204;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:573:25 */
  assign n1244 = n1205 & n1204;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:573:25 */
  assign n1245 = n1205 & n1204;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:573:25 */
  assign n1246 = n1205 & n1204;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:573:25 */
  assign n1247 = n1204 ? n1217 : nmi_active;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:569:25 */
  assign n1248 = ss_wr ? n1197 : n1233;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:569:25 */
  assign n1249 = ss_wr ? n1198 : n1235;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:569:25 */
  assign n1250 = ss_wr ? n1199 : n1236;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:569:25 */
  assign n1251 = ss_wr ? n1200 : n1237;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:569:25 */
  assign n1252 = ss_wr ? n1201 : n1238;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:569:25 */
  assign n1253 = ss_wr ? n1202 : n1239;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:569:25 */
  assign n1254 = ss_wr ? n1203 : n1247;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:596:32 */
  assign n1279 = ir == 8'b00000000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:596:52 */
  assign n1280 = ~got_int;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:596:40 */
  assign n1281 = n1280 & n1279;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:596:24 */
  assign n1282 = n1281 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:601:25 */
  assign n1286 = mc[4:2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:602:25 */
  assign n1288 = n1286 == 3'b000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:604:25 */
  assign n1290 = n1286 == 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:607:51 */
  assign n1292 = {8'b00100001, sp};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:606:25 */
  assign n1294 = n1286 == 3'b010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:609:55 */
  assign n1295 = aa[7:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:609:51 */
  assign n1297 = {8'b00100000, n1295};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:608:25 */
  assign n1299 = n1286 == 3'b011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:613:78 */
  assign n1301 = state[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:613:71 */
  assign n1303 = {3'b111, n1301};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:615:78 */
  assign n1304 = state[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:615:71 */
  assign n1306 = {3'b110, n1304};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:617:78 */
  assign n1307 = state[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:617:71 */
  assign n1309 = {3'b011, n1307};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:619:78 */
  assign n1310 = state[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:619:71 */
  assign n1312 = {3'b101, n1310};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:621:78 */
  assign n1313 = state[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:621:71 */
  assign n1315 = {3'b100, n1313};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:623:78 */
  assign n1316 = state[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:623:71 */
  assign n1318 = {3'b011, n1316};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:625:78 */
  assign n1319 = state[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:625:71 */
  assign n1321 = {3'b111, n1319};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:622:33 */
  assign n1322 = irq2_int ? n1318 : n1321;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:620:33 */
  assign n1323 = irq1_int ? n1315 : n1322;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:618:33 */
  assign n1324 = irqt_int ? n1312 : n1323;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:616:33 */
  assign n1325 = brk_int ? n1309 : n1324;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:614:33 */
  assign n1326 = nmi_int ? n1306 : n1325;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:612:33 */
  assign n1327 = res_int ? n1303 : n1326;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:610:25 */
  assign n1329 = n1286 == 3'b100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:628:72 */
  assign n1331 = {11'b00000000000, vdcnum};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:628:81 */
  assign n1333 = {n1331, 2'b00};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:629:40 */
  assign n1334 = ir[5:4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:630:41 */
  assign n1337 = n1334 == 2'b00;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:631:41 */
  assign n1340 = n1334 == 2'b01;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:629:33 */
  assign n1342 = {n1340, n1337};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:629:33 */
  always @*
    case (n1342)
      2'b10: n1343 = 2'b10;
      2'b01: n1343 = 2'b00;
      default: n1343 = 2'b11;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:627:25 */
  assign n1345 = n1286 == 3'b101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:635:48 */
  assign n1346 = {sh, x};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:634:25 */
  assign n1348 = n1286 == 3'b110;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:637:48 */
  assign n1349 = {dh, y};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:636:25 */
  assign n1351 = n1286 == 3'b111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:601:17 */
  assign n1352 = {n1351, n1348, n1345, n1329, n1299, n1294, n1290, n1288};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:51:16 */
  assign n1353 = pc[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:52:16 */
  assign n1354 = aa[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:607:51 */
  assign n1355 = n1292[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:609:51 */
  assign n1356 = n1297[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:612:33 */
  assign n1357 = n1327[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:635:48 */
  assign n1358 = n1346[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:637:48 */
  assign n1359 = n1349[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:72:16 */
  assign n1360 = addr_bus[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:601:17 */
  always @*
    case (n1352)
      8'b10000000: n1361 = n1359;
      8'b01000000: n1361 = n1358;
      8'b00100000: n1361 = n1343;
      8'b00010000: n1361 = n1357;
      8'b00001000: n1361 = n1356;
      8'b00000100: n1361 = n1355;
      8'b00000010: n1361 = n1354;
      8'b00000001: n1361 = n1353;
      default: n1361 = 2'b0;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:51:16 */
  assign n1362 = pc[3:2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:52:16 */
  assign n1363 = aa[3:2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:607:51 */
  assign n1364 = n1292[3:2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:609:51 */
  assign n1365 = n1297[3:2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:612:33 */
  assign n1366 = n1327[3:2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:628:81 */
  assign n1367 = n1333[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:635:48 */
  assign n1368 = n1346[3:2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:637:48 */
  assign n1369 = n1349[3:2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:72:16 */
  assign n1370 = addr_bus[3:2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:601:17 */
  always @*
    case (n1352)
      8'b10000000: n1371 = n1369;
      8'b01000000: n1371 = n1368;
      8'b00100000: n1371 = n1367;
      8'b00010000: n1371 = n1366;
      8'b00001000: n1371 = n1365;
      8'b00000100: n1371 = n1364;
      8'b00000010: n1371 = n1363;
      8'b00000001: n1371 = n1362;
      default: n1371 = 2'b0;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:51:16 */
  assign n1372 = pc[15:4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:52:16 */
  assign n1373 = aa[15:4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:607:51 */
  assign n1374 = n1292[15:4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:609:51 */
  assign n1375 = n1297[15:4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:628:81 */
  assign n1376 = n1333[13:2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:635:48 */
  assign n1377 = n1346[15:4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:637:48 */
  assign n1378 = n1349[15:4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:72:16 */
  assign n1379 = addr_bus[15:4]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:601:17 */
  always @*
    case (n1352)
      8'b10000000: n1380 = n1378;
      8'b01000000: n1380 = n1377;
      8'b00100000: n1380 = n1376;
      8'b00010000: n1380 = 12'b111111111111;
      8'b00001000: n1380 = n1375;
      8'b00000100: n1380 = n1374;
      8'b00000010: n1380 = n1373;
      8'b00000001: n1380 = n1372;
      default: n1380 = 12'b0;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:642:39 */
  assign n1382 = addr_bus[12:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:643:46 */
  assign n1384 = mc[4:2]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:643:55 */
  assign n1386 = n1384 == 3'b101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:643:38 */
  assign n1387 = n1386 ? 8'b11111111 : n1486;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:643:100 */
  assign n1388 = addr_bus[15:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:643:72 */
  assign n1391 = 3'b111 - n1388;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:647:26 */
  assign n1396 = ~rst_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:653:38 */
  assign n1398 = ir[6:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:653:51 */
  assign n1400 = n1398 == 7'b1010100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:653:73 */
  assign n1402 = state == 5'b00001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:653:63 */
  assign n1403 = n1402 & n1400;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:654:53 */
  assign n1404 = ir[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:652:25 */
  assign n1405 = n1406 ? n1404 : cs_int;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:652:25 */
  assign n1406 = n1403 & en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:650:25 */
  assign n1407 = ss_wr ? n485 : n1405;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:662:22 */
  assign n1412 = mc[36]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:667:16 */
  assign n1413 = {mc_ss_do, alu_savedc};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:668:16 */
  assign n1414 = {n1413, cs_int};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:669:16 */
  assign n1415 = {n1414, ag_ss_do};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:670:16 */
  assign n1416 = {n1415, a};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:670:20 */
  assign n1417 = {n1416, x};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:670:24 */
  assign n1418 = {n1417, y};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:670:28 */
  assign n1419 = {n1418, sp};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:670:33 */
  assign n1420 = {n1419, p};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:671:16 */
  assign n1421 = {n1420, t};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:671:20 */
  assign n1422 = {n1421, dr};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:671:25 */
  assign n1423 = {n1422, sh};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:671:30 */
  assign n1424 = {n1423, dh};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:671:35 */
  assign n1425 = {n1424, lh};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:21 */
  assign n1426 = mpr[63:56]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:16 */
  assign n1427 = {n1425, n1426};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:30 */
  assign n1428 = mpr[55:48]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:25 */
  assign n1429 = {n1427, n1428};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:39 */
  assign n1430 = mpr[47:40]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:34 */
  assign n1431 = {n1429, n1430};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:48 */
  assign n1432 = mpr[39:32]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:43 */
  assign n1433 = {n1431, n1432};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:57 */
  assign n1434 = mpr[31:24]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:52 */
  assign n1435 = {n1433, n1434};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:66 */
  assign n1436 = mpr[23:16]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:61 */
  assign n1437 = {n1435, n1436};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:75 */
  assign n1438 = mpr[15:8]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:70 */
  assign n1439 = {n1437, n1438};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:84 */
  assign n1440 = mpr[7:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:672:79 */
  assign n1441 = {n1439, n1440};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:673:16 */
  assign n1442 = {n1441, mpr_last};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:674:16 */
  assign n1443 = {n1442, ir};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:674:21 */
  assign n1444 = {n1443, state};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:674:47 */
  assign n1445 = {n1444, talt};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:675:16 */
  assign n1446 = {n1445, got_int};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:675:26 */
  assign n1447 = {n1446, res_int};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:675:36 */
  assign n1448 = {n1447, nmi_int};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:675:46 */
  assign n1449 = {n1448, irq1_int};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:675:57 */
  assign n1450 = {n1449, irq2_int};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:675:68 */
  assign n1451 = {n1450, irqt_int};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:676:16 */
  assign n1452 = {n1451, old_nmi_n};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:676:28 */
  assign n1453 = {n1452, nmi_sync};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:676:39 */
  assign n1454 = {n1453, nmi_active};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:72:16 */
  assign n1455 = {n1380, n1371, n1361};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:77:16 */
  assign n1456 = {n773, n772, n774};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:18:17 */
  assign n1457 = {n1387, n1382};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:324:17 */
  always @(posedge clk or posedge n845)
    if (n845)
      n1458 <= 8'b00000000;
    else
      n1458 <= n856;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:324:17 */
  always @(posedge clk or posedge n845)
    if (n845)
      n1459 <= 8'b00000000;
    else
      n1459 <= n857;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:324:17 */
  always @(posedge clk or posedge n845)
    if (n845)
      n1460 <= 8'b00000000;
    else
      n1460 <= n858;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:364:17 */
  always @(posedge clk or posedge n892)
    if (n892)
      n1461 <= 8'b00000000;
    else
      n1461 <= n908;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:386:17 */
  always @(posedge clk or posedge n915)
    if (n915)
      n1462 <= 8'b00000100;
    else
      n1462 <= n992;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:345:17 */
  always @(posedge clk or posedge n871)
    if (n871)
      n1463 <= 8'b00000000;
    else
      n1463 <= n885;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:510:17 */
  always @(posedge clk or posedge n1152)
    if (n1152)
      n1464 <= 8'b00000000;
    else
      n1464 <= n1155;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:432:17 */
  always @(posedge clk or posedge n999)
    if (n999)
      n1465 <= 8'b00000000;
    else
      n1465 <= n1015;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:432:17 */
  always @(posedge clk or posedge n999)
    if (n999)
      n1466 <= 8'b00000000;
    else
      n1466 <= n1016;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:432:17 */
  always @(posedge clk or posedge n999)
    if (n999)
      n1467 <= 8'b00000000;
    else
      n1467 <= n1017;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:457:17 */
  always @(posedge clk or posedge n1030)
    if (n1030)
      n1468 <= n1085;
    else
      n1468 <= n1081;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:216:17 */
  always @(posedge clk or posedge n711)
    if (n711)
      n1469 <= 8'b00000000;
    else
      n1469 <= n715;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:216:17 */
  always @(posedge clk or posedge n711)
    if (n711)
      n1470 <= 5'b00000;
    else
      n1470 <= n716;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:232:17 */
  always @(posedge clk or posedge n731)
    if (n731)
      n1471 <= 1'b0;
    else
      n1471 <= n743;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:74:16 */
  assign n1472 = ~n1030;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:457:17 */
  assign n1473 = n1472 ? n1082 : mpr_last;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:457:17 */
  always @(posedge clk)
    n1474 <= n1473;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:568:17 */
  always @(posedge clk or posedge n1195)
    if (n1195)
      n1475 <= 1'b1;
    else
      n1475 <= n1248;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:568:17 */
  always @(posedge clk or posedge n1195)
    if (n1195)
      n1476 <= 1'b1;
    else
      n1476 <= n1249;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:568:17 */
  always @(posedge clk or posedge n1195)
    if (n1195)
      n1477 <= 1'b0;
    else
      n1477 <= n1250;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:568:17 */
  always @(posedge clk or posedge n1195)
    if (n1195)
      n1478 <= 1'b0;
    else
      n1478 <= n1251;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:568:17 */
  always @(posedge clk or posedge n1195)
    if (n1195)
      n1479 <= 1'b0;
    else
      n1479 <= n1252;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:568:17 */
  always @(posedge clk or posedge n1195)
    if (n1195)
      n1480 <= 1'b0;
    else
      n1480 <= n1253;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:544:17 */
  always @(posedge clk or posedge n1167)
    if (n1167)
      n1481 <= 1'b1;
    else
      n1481 <= n1184;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:544:17 */
  always @(posedge clk or posedge n1167)
    if (n1167)
      n1482 <= 1'b0;
    else
      n1482 <= n1185;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:568:17 */
  always @(posedge clk or posedge n1195)
    if (n1195)
      n1483 <= 1'b0;
    else
      n1483 <= n1254;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:649:17 */
  always @(posedge clk or posedge n1396)
    if (n1396)
      n1484 <= 1'b0;
    else
      n1484 <= n1407;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:165:31 */
  assign n1485 = dr[n541 * 1 +: 1]; //(Bmux)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280_CPU.vhd:643:72 */
  assign n1486 = mpr[n1391 * 8 +: 8]; //(Bmux)
endmodule

module HUC6280
  (input  CLK,
   input  CE_IN,
   input  RST_N,
   input  WAIT_N,
   output SX,
   output [20:0] A,
   input  [7:0] DI,
   output [7:0] DO,
   output WR_N,
   output RD_N,
   input  RDY,
   input  NMI_N,
   input  IRQ1_N,
   input  IRQ2_N,
   output CE,
   output CEK_N,
   output CE7_N,
   output CER_N,
   output PRE_RD,
   output PRE_WR,
   output HSM,
   output [7:0] O,
   input  [7:0] K,
   input  VDCNUM,
   output [23:0] AUD_LDATA,
   output [23:0] AUD_RDATA,
   output [297:0] SS_DO,
   input  [297:0] SS_DI,
   input  SS_WR);
  wire cpu_ce;
  wire cpu_cer;
  wire io_ce;
  wire en;
  wire [7:0] cpu_di;
  wire [7:0] cpu_do;
  wire [20:0] cpu_a;
  wire cpu_we_n;
  wire cpu_cs;
  wire cpu_mcycle;
  wire cpu_irq1_n;
  wire cpu_irq2_n;
  wire cpu_irqt_n;
  wire cpu_rdy;
  wire [4:0] cpu_clk_cnt;
  wire [2:0] io_clk_cnt;
  wire vdc_sel_old;
  wire [7:0] io_buf;
  wire ram_sel;
  wire vdc_sel;
  wire vce_sel;
  wire iop_sel;
  wire psg_sel;
  wire tmr_sel;
  wire int_sel;
  wire io_sel;
  wire [2:0] int_mask;
  wire [9:0] tmr_pre_cnt;
  wire [6:0] tmr_value;
  wire [6:0] tmr_latch;
  wire tmr_en;
  wire tmr_reload;
  wire tmr_irq;
  wire tmr_irq_ack;
  wire [251:0] cpu_ss_do;
  wire ss_wr_d;
  wire n18;
  wire n21;
  wire n22;
  wire n24;
  wire n25;
  wire n26;
  wire n27;
  wire n30;
  wire n32;
  wire n33;
  wire n35;
  wire n36;
  wire n37;
  wire n38;
  wire n41;
  wire [4:0] n43;
  wire [4:0] n45;
  wire n47;
  wire [4:0] n48;
  wire n50;
  wire n53;
  wire [2:0] n56;
  wire n58;
  wire n61;
  wire [2:0] n64;
  wire n66;
  wire n69;
  wire n72;
  wire n75;
  wire [4:0] n77;
  wire [2:0] n78;
  wire [4:0] n79;
  wire [2:0] n80;
  wire [4:0] n81;
  wire [2:0] n82;
  wire n102;
  wire n103;
  wire [251:0] n110;
  wire n111;
  wire n112;
  wire n113;
  wire n114;
  wire [5:0] n117;
  wire n119;
  wire n120;
  wire [7:0] n123;
  wire n125;
  wire [2:0] n126;
  wire n128;
  wire n129;
  wire n130;
  wire [7:0] n133;
  wire n135;
  wire [2:0] n136;
  wire n138;
  wire n139;
  wire n140;
  wire n144;
  wire n147;
  wire n148;
  wire n149;
  wire n151;
  wire n153;
  wire n154;
  wire n155;
  wire n156;
  wire n157;
  wire n158;
  wire n159;
  wire n160;
  wire n162;
  wire n164;
  wire n166;
  wire n167;
  wire n168;
  wire n169;
  wire n170;
  wire n171;
  wire n172;
  wire n173;
  wire n174;
  wire n175;
  wire n176;
  wire n177;
  wire n194;
  wire n195;
  wire n196;
  wire n197;
  wire n198;
  wire n199;
  wire n200;
  wire n201;
  wire [7:0] n203;
  wire n205;
  wire [2:0] n206;
  wire n208;
  wire n209;
  wire n210;
  wire n214;
  wire n216;
  wire n217;
  wire n219;
  wire [7:0] n225;
  wire n227;
  wire [2:0] n228;
  wire n230;
  wire n231;
  wire n232;
  wire n236;
  wire [2:0] n238;
  wire n239;
  wire n240;
  wire [1:0] n241;
  wire [2:0] n242;
  wire n244;
  wire n246;
  wire [1:0] n247;
  reg [2:0] n248;
  reg n251;
  wire [1:0] n252;
  wire n254;
  reg n257;
  wire [2:0] n258;
  wire n259;
  wire n260;
  wire n262;
  wire [2:0] n263;
  wire n265;
  wire [7:0] n275;
  wire n277;
  wire [2:0] n278;
  wire n280;
  wire n281;
  wire n282;
  wire n286;
  wire [6:0] n288;
  wire [6:0] n289;
  wire [9:0] n290;
  wire n291;
  wire n292;
  wire n293;
  wire n294;
  wire n295;
  wire n296;
  wire n297;
  wire n298;
  wire [6:0] n299;
  wire n300;
  wire n301;
  wire n302;
  wire n303;
  wire [9:0] n305;
  wire [6:0] n306;
  wire [9:0] n307;
  wire [6:0] n308;
  wire [6:0] n309;
  wire n310;
  wire [9:0] n311;
  wire [6:0] n312;
  wire n313;
  wire n314;
  wire [9:0] n315;
  wire [6:0] n316;
  wire [6:0] n317;
  wire n318;
  wire n319;
  wire n320;
  wire n321;
  wire n323;
  wire [9:0] n325;
  wire n327;
  wire [6:0] n329;
  wire n331;
  wire n334;
  wire n336;
  wire [6:0] n337;
  wire n339;
  wire n340;
  wire [9:0] n341;
  wire n342;
  wire n344;
  wire n346;
  wire [6:0] n347;
  wire n348;
  wire [6:0] n349;
  wire n350;
  wire n351;
  wire n352;
  wire n353;
  wire n354;
  wire n355;
  wire [7:0] n376;
  wire n378;
  wire [2:0] n379;
  wire n381;
  wire n382;
  wire n383;
  wire n385;
  wire n386;
  wire n387;
  wire n390;
  wire [7:0] n392;
  wire n393;
  wire [7:0] n394;
  wire [7:0] n395;
  wire n396;
  wire [7:0] n397;
  wire n405;
  wire [1:0] n406;
  wire [4:0] n407;
  wire [7:0] n408;
  wire n410;
  wire [4:0] n411;
  wire [5:0] n412;
  wire n413;
  wire [6:0] n414;
  wire n415;
  wire [7:0] n416;
  wire n418;
  wire [1:0] n419;
  reg [7:0] n420;
  wire n421;
  wire [7:0] n422;
  wire [7:0] n423;
  wire [7:0] n424;
  wire [7:0] n425;
  wire [7:0] n427;
  wire [7:0] n428;
  wire [7:0] n431;
  wire [259:0] n432;
  wire [262:0] n433;
  wire [269:0] n434;
  wire [276:0] n435;
  wire [286:0] n436;
  wire [287:0] n437;
  wire [288:0] n438;
  wire [289:0] n439;
  wire [297:0] n440;
  localparam [23:0] n441 = 24'bZ;
  localparam [23:0] n442 = 24'bZ;
  reg n443;
  reg n444;
  reg n445;
  wire [7:0] n446;
  reg [7:0] n447;
  reg n448;
  reg n449;
  reg n450;
  reg [7:0] n451;
  reg n452;
  reg [4:0] n453;
  reg [2:0] n454;
  reg n455;
  reg [7:0] n456;
  reg [2:0] n457;
  reg [9:0] n458;
  reg [6:0] n459;
  reg [6:0] n460;
  reg n461;
  reg n462;
  reg n463;
  reg n464;
  reg n465;
  wire [7:0] n2037;
  assign SX = n443; //(module output)
  assign A = cpu_a; //(module output)
  assign DO = cpu_do; //(module output)
  assign WR_N = n444; //(module output)
  assign RD_N = n445; //(module output)
  assign CE = n102; //(module output)
  assign CEK_N = n201; //(module output)
  assign CE7_N = n200; //(module output)
  assign CER_N = n199; //(module output)
  assign PRE_RD = n195; //(module output)
  assign PRE_WR = n198; //(module output)
  assign HSM = cpu_cs; //(module output)
  assign O = n447; //(module output)
  assign AUD_LDATA = n441; //(module output)
  assign AUD_RDATA = n442; //(module output)
  assign SS_DO = n440; //(module output)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:59:16 */
  assign cpu_ce = n448; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:60:16 */
  assign cpu_cer = n449; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:61:16 */
  assign io_ce = n450; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:62:16 */
  assign en = n103; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:64:16 */
  assign cpu_di = n451; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:65:16 */
  assign cpu_do = n2037; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:70:16 */
  assign cpu_irq1_n = n112; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:71:16 */
  assign cpu_irq2_n = n114; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:72:16 */
  assign cpu_irqt_n = 1'b1; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:73:16 */
  assign cpu_rdy = n452; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:75:16 */
  assign cpu_clk_cnt = n453; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:76:16 */
  assign io_clk_cnt = n454; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:77:16 */
  assign vdc_sel_old = n455; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:80:16 */
  assign io_buf = n456; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:81:16 */
  assign ram_sel = n120; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:82:16 */
  assign vdc_sel = n130; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:83:16 */
  assign vce_sel = n140; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:84:16 */
  assign iop_sel = n210; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:85:16 */
  assign psg_sel = n383; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:86:16 */
  assign tmr_sel = n282; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:87:16 */
  assign int_sel = n232; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:88:16 */
  assign io_sel = n387; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:90:16 */
  assign int_mask = n457; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:91:16 */
  assign tmr_pre_cnt = n458; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:92:16 */
  assign tmr_value = n459; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:93:16 */
  assign tmr_latch = n460; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:94:16 */
  assign tmr_en = n461; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:95:16 */
  assign tmr_reload = n462; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:96:16 */
  assign tmr_irq = n463; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:97:16 */
  assign tmr_irq_ack = n464; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:101:16 */
  assign ss_wr_d = n465; // (signal)
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:113:26 */
  assign n18 = ~RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:131:49 */
  assign n21 = cpu_clk_cnt == 5'b00010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:131:53 */
  assign n22 = cpu_cs & n21;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:131:87 */
  assign n24 = cpu_clk_cnt == 5'b01011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:131:103 */
  assign n25 = ~cpu_cs;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:131:92 */
  assign n26 = n25 & n24;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:131:71 */
  assign n27 = n22 | n26;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:131:33 */
  assign n30 = n27 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:49 */
  assign n32 = cpu_clk_cnt == 5'b00101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:53 */
  assign n33 = cpu_cs & n32;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:87 */
  assign n35 = cpu_clk_cnt == 5'b10111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:103 */
  assign n36 = ~cpu_cs;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:92 */
  assign n37 = n36 & n35;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:71 */
  assign n38 = n33 | n37;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:137:41 */
  assign n41 = WAIT_N ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:137:41 */
  assign n43 = WAIT_N ? 5'b00000 : cpu_clk_cnt;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:142:68 */
  assign n45 = cpu_clk_cnt + 5'b00001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:33 */
  assign n47 = n38 ? n41 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:136:33 */
  assign n48 = n38 ? n43 : n45;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:146:48 */
  assign n50 = cpu_clk_cnt == 5'b00001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:146:33 */
  assign n53 = n50 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:151:58 */
  assign n56 = io_clk_cnt + 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:152:47 */
  assign n58 = io_clk_cnt == 3'b101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:152:33 */
  assign n61 = n58 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:152:33 */
  assign n64 = n58 ? 3'b000 : n56;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:130:25 */
  assign n66 = CE_IN ? n30 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:130:25 */
  assign n69 = CE_IN ? n47 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:130:25 */
  assign n72 = CE_IN ? n53 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:130:25 */
  assign n75 = CE_IN ? n61 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:130:25 */
  assign n77 = CE_IN ? n48 : cpu_clk_cnt;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:130:25 */
  assign n78 = CE_IN ? n64 : io_clk_cnt;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:162:62 */
  assign n79 = SS_DI[297:293]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:163:62 */
  assign n80 = SS_DI[292:290]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:161:25 */
  assign n81 = SS_WR ? n79 : n77;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:161:25 */
  assign n82 = SS_WR ? n80 : n78;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:168:22 */
  assign n102 = cpu_ce & cpu_rdy;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:170:22 */
  assign n103 = cpu_ce & cpu_rdy;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:173:9 */
  huc6280_cpu_Brtl core (
    .clk(CLK),
    .rst_n(RST_N),
    .ce(cpu_ce),
    .di(cpu_di),
    .rdy(cpu_rdy),
    .nmi_n(NMI_N),
    .irq1_n(cpu_irq1_n),
    .irq2_n(cpu_irq2_n),
    .irqt_n(cpu_irqt_n),
    .vdcnum(VDCNUM),
    .ss_di(n110),
    .ss_wr(SS_WR),
    .a_out(cpu_a),
    .ghdl_id_646f (n2037),
    .we_n(cpu_we_n),
    .mcycle(cpu_mcycle),
    .cs(cpu_cs),
    .ss_do(cpu_ss_do));
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:192:41 */
  assign n110 = SS_DI[289:38]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:196:41 */
  assign n111 = int_mask[1]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:196:30 */
  assign n112 = IRQ1_N | n111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:197:41 */
  assign n113 = int_mask[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:197:30 */
  assign n114 = IRQ2_N | n113;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:207:34 */
  assign n117 = cpu_a[20:15]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:207:49 */
  assign n119 = n117 == 6'b111110;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:207:24 */
  assign n120 = n119 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:208:34 */
  assign n123 = cpu_a[20:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:208:49 */
  assign n125 = n123 == 8'b11111111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:208:66 */
  assign n126 = cpu_a[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:208:81 */
  assign n128 = n126 == 3'b000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:208:57 */
  assign n129 = n128 & n125;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:208:24 */
  assign n130 = n129 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:209:34 */
  assign n133 = cpu_a[20:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:209:49 */
  assign n135 = n133 == 8'b11111111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:209:66 */
  assign n136 = cpu_a[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:209:81 */
  assign n138 = n136 == 3'b001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:209:57 */
  assign n139 = n138 & n135;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:209:24 */
  assign n140 = n139 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:213:26 */
  assign n144 = ~RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:228:48 */
  assign n147 = $unsigned(cpu_clk_cnt) >= $unsigned(5'b00010);
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:228:53 */
  assign n148 = cpu_mcycle & n147;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:230:49 */
  assign n149 = ~cpu_we_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:228:33 */
  assign n151 = n148 ? cpu_we_n : 1'b1;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:228:33 */
  assign n153 = n148 ? n149 : 1'b1;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:238:49 */
  assign n154 = ~cpu_we_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:236:33 */
  assign n155 = cpu_mcycle ? cpu_we_n : n444;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:236:33 */
  assign n156 = cpu_mcycle ? n154 : n445;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:241:56 */
  assign n157 = vdc_sel | vce_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:242:51 */
  assign n158 = vdc_sel | vce_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:242:85 */
  assign n159 = ~vdc_sel_old;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:242:69 */
  assign n160 = n159 & n158;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:242:33 */
  assign n162 = n160 ? 1'b0 : cpu_rdy;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:245:25 */
  assign n164 = n167 ? 1'b1 : n444;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:245:25 */
  assign n166 = n168 ? 1'b1 : n445;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:245:25 */
  assign n167 = cpu_rdy & cpu_ce;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:245:25 */
  assign n168 = cpu_rdy & cpu_ce;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:245:25 */
  assign n169 = cpu_ce ? RDY : cpu_rdy;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:235:25 */
  assign n170 = cpu_cer ? n155 : n164;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:235:25 */
  assign n171 = cpu_cer ? n156 : n166;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:235:25 */
  assign n172 = cpu_cer ? n162 : n169;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:235:25 */
  assign n173 = cpu_cer ? n157 : vdc_sel_old;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:221:25 */
  assign n174 = ss_wr_d ? n151 : n170;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:221:25 */
  assign n175 = ss_wr_d ? n153 : n171;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:221:25 */
  assign n176 = ss_wr_d ? cpu_rdy : n172;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:221:25 */
  assign n177 = ss_wr_d ? vdc_sel_old : n173;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:255:28 */
  assign n194 = cpu_we_n & cpu_mcycle;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:255:43 */
  assign n195 = n194 & RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:256:19 */
  assign n196 = ~cpu_we_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:256:32 */
  assign n197 = n196 & cpu_mcycle;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:256:47 */
  assign n198 = n197 & RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:260:18 */
  assign n199 = ~ram_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:261:18 */
  assign n200 = ~vdc_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:262:18 */
  assign n201 = ~vce_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:268:34 */
  assign n203 = cpu_a[20:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:268:49 */
  assign n205 = n203 == 8'b11111111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:268:66 */
  assign n206 = cpu_a[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:268:81 */
  assign n208 = n206 == 3'b100;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:268:57 */
  assign n209 = n208 & n205;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:268:24 */
  assign n210 = n209 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:271:26 */
  assign n214 = ~RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:275:63 */
  assign n216 = ~cpu_we_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:275:50 */
  assign n217 = n216 & iop_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:274:25 */
  assign n219 = n217 & en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:283:34 */
  assign n225 = cpu_a[20:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:283:49 */
  assign n227 = n225 == 8'b11111111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:283:66 */
  assign n228 = cpu_a[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:283:81 */
  assign n230 = n228 == 3'b101;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:283:57 */
  assign n231 = n230 & n227;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:283:24 */
  assign n232 = n231 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:286:26 */
  assign n236 = ~RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:292:50 */
  assign n238 = SS_DI[37:35]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:293:45 */
  assign n239 = cpu_cer & int_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:294:45 */
  assign n240 = ~cpu_we_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:295:51 */
  assign n241 = cpu_a[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:297:75 */
  assign n242 = cpu_do[2:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:296:49 */
  assign n244 = n241 == 2'b10;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:298:49 */
  assign n246 = n241 == 2'b11;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:295:41 */
  assign n247 = {n246, n244};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:295:41 */
  always @*
    case (n247)
      2'b10: n248 = int_mask;
      2'b01: n248 = n242;
      default: n248 = int_mask;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:295:41 */
  always @*
    case (n247)
      2'b10: n251 = 1'b1;
      2'b01: n251 = 1'b0;
      default: n251 = 1'b0;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:303:51 */
  assign n252 = cpu_a[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:304:49 */
  assign n254 = n252 == 2'b10;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:303:41 */
  always @*
    case (n254)
      1'b1: n257 = 1'b1;
      default: n257 = 1'b0;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:293:25 */
  assign n258 = n260 ? n248 : int_mask;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:294:33 */
  assign n259 = n240 ? n251 : n257;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:293:25 */
  assign n260 = n240 & n239;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:293:25 */
  assign n262 = n239 ? n259 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:291:25 */
  assign n263 = SS_WR ? n238 : n258;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:291:25 */
  assign n265 = SS_WR ? 1'b0 : n262;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:315:34 */
  assign n275 = cpu_a[20:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:315:49 */
  assign n277 = n275 == 8'b11111111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:315:66 */
  assign n278 = cpu_a[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:315:81 */
  assign n280 = n278 == 3'b011;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:315:57 */
  assign n281 = n280 & n277;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:315:24 */
  assign n282 = n281 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:318:26 */
  assign n286 = ~RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:328:53 */
  assign n288 = SS_DI[34:28]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:329:53 */
  assign n289 = SS_DI[27:21]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:330:62 */
  assign n290 = SS_DI[20:11]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:331:53 */
  assign n291 = SS_DI[10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:332:53 */
  assign n292 = SS_DI[9]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:333:53 */
  assign n293 = SS_DI[8]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:58 */
  assign n294 = ~cpu_we_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:45 */
  assign n295 = n294 & tmr_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:64 */
  assign n296 = cpu_cer & n295;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:335:41 */
  assign n297 = cpu_a[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:335:45 */
  assign n298 = ~n297;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:337:60 */
  assign n299 = cpu_do[6:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:340:57 */
  assign n300 = cpu_do[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:341:51 */
  assign n301 = ~tmr_en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:341:67 */
  assign n302 = cpu_do[0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:341:57 */
  assign n303 = n302 & n301;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:341:41 */
  assign n305 = n303 ? 10'b1111111111 : tmr_pre_cnt;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:341:41 */
  assign n306 = n303 ? tmr_latch : tmr_value;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:335:33 */
  assign n307 = n298 ? tmr_pre_cnt : n305;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:335:33 */
  assign n308 = n298 ? tmr_value : n306;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:25 */
  assign n309 = n313 ? n299 : tmr_latch;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:335:33 */
  assign n310 = n298 ? tmr_en : n300;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:25 */
  assign n311 = n296 ? n307 : tmr_pre_cnt;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:25 */
  assign n312 = n296 ? n308 : tmr_value;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:25 */
  assign n313 = n298 & n296;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:334:25 */
  assign n314 = n296 ? n310 : tmr_en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:326:25 */
  assign n315 = SS_WR ? n290 : n311;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:326:25 */
  assign n316 = SS_WR ? n288 : n312;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:326:25 */
  assign n317 = SS_WR ? n289 : n309;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:326:25 */
  assign n318 = SS_WR ? n291 : n314;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:326:25 */
  assign n319 = SS_WR ? n292 : tmr_reload;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:326:25 */
  assign n320 = SS_WR ? n293 : tmr_irq;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:34 */
  assign n321 = ~SS_WR;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:350:33 */
  assign n323 = tmr_irq_ack ? 1'b0 : n320;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:357:76 */
  assign n325 = tmr_pre_cnt - 10'b0000000001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:358:64 */
  assign n327 = tmr_pre_cnt == 10'b0000000000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:359:108 */
  assign n329 = tmr_value - 7'b0000001;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:360:70 */
  assign n331 = tmr_value == 7'b0000000;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:360:57 */
  assign n334 = n331 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:354:33 */
  assign n336 = n351 ? 1'b1 : n323;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:356:41 */
  assign n337 = n342 ? n329 : n316;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:358:49 */
  assign n339 = n327 ? n334 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:358:49 */
  assign n340 = n331 & n327;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:25 */
  assign n341 = n352 ? n325 : n315;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:356:41 */
  assign n342 = n327 & tmr_en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:356:41 */
  assign n344 = tmr_en ? n339 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:356:41 */
  assign n346 = n340 & tmr_en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:367:41 */
  assign n347 = tmr_reload ? tmr_latch : n337;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:354:33 */
  assign n348 = tmr_en & io_ce;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:25 */
  assign n349 = n353 ? n347 : n316;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:25 */
  assign n350 = n354 ? n344 : n319;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:354:33 */
  assign n351 = n346 & io_ce;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:25 */
  assign n352 = n348 & n321;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:25 */
  assign n353 = io_ce & n321;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:25 */
  assign n354 = io_ce & n321;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:349:25 */
  assign n355 = n321 ? n336 : n320;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:376:34 */
  assign n376 = cpu_a[20:13]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:376:49 */
  assign n378 = n376 == 8'b11111111;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:376:66 */
  assign n379 = cpu_a[12:10]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:376:81 */
  assign n381 = n379 == 3'b010;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:376:57 */
  assign n382 = n381 & n378;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:376:24 */
  assign n383 = n382 ? 1'b1 : 1'b0;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:393:27 */
  assign n385 = iop_sel | int_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:393:38 */
  assign n386 = n385 | tmr_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:393:49 */
  assign n387 = n386 | psg_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:396:26 */
  assign n390 = ~RST_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:400:48 */
  assign n392 = SS_DI[7:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:403:53 */
  assign n393 = ~cpu_we_n;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:403:41 */
  assign n394 = n393 ? cpu_do : cpu_di;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:401:25 */
  assign n395 = n396 ? n394 : io_buf;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:401:25 */
  assign n396 = io_sel & en;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:399:25 */
  assign n397 = SS_WR ? n392 : n395;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:416:35 */
  assign n405 = ~io_sel;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:423:43 */
  assign n406 = cpu_a[1:0]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:425:65 */
  assign n407 = io_buf[7:3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:425:78 */
  assign n408 = {n407, int_mask};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:424:41 */
  assign n410 = n406 == 2'b10;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:427:65 */
  assign n411 = io_buf[7:3]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:427:78 */
  assign n412 = {n411, tmr_irq};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:427:90 */
  assign n413 = ~IRQ1_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:427:88 */
  assign n414 = {n412, n413};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:427:103 */
  assign n415 = ~IRQ2_N;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:427:101 */
  assign n416 = {n414, n415};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:426:41 */
  assign n418 = n406 == 2'b11;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:423:33 */
  assign n419 = {n418, n410};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:423:33 */
  always @*
    case (n419)
      2'b10: n420 = n416;
      2'b01: n420 = n408;
      default: n420 = io_buf;
    endcase
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:432:49 */
  assign n421 = io_buf[7]; // extract
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:432:53 */
  assign n422 = {n421, tmr_value};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:431:25 */
  assign n423 = tmr_sel ? n422 : io_buf;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:422:25 */
  assign n424 = int_sel ? n420 : n423;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:420:25 */
  assign n425 = iop_sel ? K : n424;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:418:25 */
  assign n427 = psg_sel ? 8'b00000000 : n425;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:416:25 */
  assign n428 = n405 ? DI : n427;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:441:48 */
  assign n431 = {cpu_clk_cnt, io_clk_cnt};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:442:16 */
  assign n432 = {n431, cpu_ss_do};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:443:16 */
  assign n433 = {n432, int_mask};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:443:27 */
  assign n434 = {n433, tmr_value};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:443:39 */
  assign n435 = {n434, tmr_latch};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:443:51 */
  assign n436 = {n435, tmr_pre_cnt};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:444:16 */
  assign n437 = {n436, tmr_en};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:444:25 */
  assign n438 = {n437, tmr_reload};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:444:38 */
  assign n439 = {n438, tmr_irq};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:444:48 */
  assign n440 = {n439, io_buf};
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:120:17 */
  always @(posedge CLK or posedge n18)
    if (n18)
      n443 <= 1'b0;
    else
      n443 <= n66;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:219:17 */
  always @(posedge CLK or posedge n144)
    if (n144)
      n444 <= 1'b1;
    else
      n444 <= n174;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:219:17 */
  always @(posedge CLK or posedge n144)
    if (n144)
      n445 <= 1'b1;
    else
      n445 <= n175;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:273:17 */
  assign n446 = n219 ? cpu_do : n447;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:273:17 */
  always @(posedge CLK or posedge n214)
    if (n214)
      n447 <= 8'b00000000;
    else
      n447 <= n446;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:120:17 */
  always @(posedge CLK or posedge n18)
    if (n18)
      n448 <= 1'b0;
    else
      n448 <= n69;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:120:17 */
  always @(posedge CLK or posedge n18)
    if (n18)
      n449 <= 1'b0;
    else
      n449 <= n72;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:120:17 */
  always @(posedge CLK or posedge n18)
    if (n18)
      n450 <= 1'b0;
    else
      n450 <= n75;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:415:17 */
  always @(posedge CLK)
    n451 <= n428;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:219:17 */
  always @(posedge CLK or posedge n144)
    if (n144)
      n452 <= 1'b1;
    else
      n452 <= n176;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:120:17 */
  always @(posedge CLK or posedge n18)
    if (n18)
      n453 <= 5'b00000;
    else
      n453 <= n81;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:120:17 */
  always @(posedge CLK or posedge n18)
    if (n18)
      n454 <= 3'b000;
    else
      n454 <= n82;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:219:17 */
  always @(posedge CLK or posedge n144)
    if (n144)
      n455 <= 1'b0;
    else
      n455 <= n177;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:398:17 */
  always @(posedge CLK or posedge n390)
    if (n390)
      n456 <= 8'b11111111;
    else
      n456 <= n397;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:289:17 */
  always @(posedge CLK or posedge n236)
    if (n236)
      n457 <= 3'b000;
    else
      n457 <= n263;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:325:17 */
  always @(posedge CLK or posedge n286)
    if (n286)
      n458 <= 10'b1111111111;
    else
      n458 <= n341;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:325:17 */
  always @(posedge CLK or posedge n286)
    if (n286)
      n459 <= 7'b0000000;
    else
      n459 <= n349;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:325:17 */
  always @(posedge CLK or posedge n286)
    if (n286)
      n460 <= 7'b0000000;
    else
      n460 <= n317;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:325:17 */
  always @(posedge CLK or posedge n286)
    if (n286)
      n461 <= 1'b0;
    else
      n461 <= n318;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:325:17 */
  always @(posedge CLK or posedge n286)
    if (n286)
      n462 <= 1'b0;
    else
      n462 <= n350;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:325:17 */
  always @(posedge CLK or posedge n286)
    if (n286)
      n463 <= 1'b0;
    else
      n463 <= n355;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:289:17 */
  always @(posedge CLK or posedge n236)
    if (n236)
      n464 <= 1'b0;
    else
      n464 <= n265;
  /*# C:\Users\bazba\Desktop\MisterCores\BAZSET\Data East DECO32 Gun/reference/BoogieWings/rtl/HUC6280/HUC6280.vhd:219:17 */
  always @(posedge CLK or posedge n144)
    if (n144)
      n465 <= 1'b0;
    else
      n465 <= SS_WR;
endmodule

