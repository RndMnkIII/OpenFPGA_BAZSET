// Shared base/Rack sprite-object RAM and packed attribute mirror.
// Same clock, OLD_DATA reads, independent CPU read enable and renderer read.
// Global game loading guarantees all locations scrubbed before board release.
module bazset_shared_object_ram(input wire clk,load_hold,input wire [39:0] obj,input wire [27:0] attr,output wire [31:0] rsp);
 reg [10:0] scrub=0;
 always @(posedge clk) if(!load_hold)scrub<=0;else if(scrub<1024)scrub<=scrub+1'b1;
 wire clear=load_hold&&scrub<1024,aclear=clear&&scrub<32;
 wire we=clear||(!load_hold&&obj[39]);
 wire [9:0] wa=clear?scrub[9:0]:obj[37:28];
 wire [7:0] wd=clear?8'd0:obj[7:0];
 wire [1:0] ab=aclear?2'b11:load_hold?2'b00:attr[27:26];
 wire [4:0] awa=aclear?scrub[4:0]:attr[25:21];
 wire [15:0] awd=aclear?16'd0:attr[15:0];
 bazset_m10k_sdp8 #(10) cpu_store(clk,we,obj[38],wa,obj[27:18],wd,rsp[31:24]);
 bazset_m10k_sdp8 #(10) render_store(clk,we,1'b1,wa,obj[17:8],wd,rsp[23:16]);
 bazset_profile_attr_sdp16 attr_store(clk,ab,awa,attr[20:16],awd,rsp[15:0]);
endmodule
