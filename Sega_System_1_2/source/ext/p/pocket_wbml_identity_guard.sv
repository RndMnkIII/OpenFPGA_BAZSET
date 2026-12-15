// Variant identity gate for the two checksum-verified retained WBML recipes.
// CRC identifies the exact 512 KiB padded legacy payload; it is not cryptographic
// authentication. A2 alone is also present in unrelated System 2 games.
// Feed accepted ordered payload bytes, not APF bus words or transformed SDRAM.
module pocket_wbml_identity_guard(
 input wire clk,reset,session_start,transport_fault,
 input wire payload_write,input wire [24:0] payload_addr,input wire [7:0] payload_byte,
 input wire loaded,input wire [31:0] sysmode,
 output wire [1:0] identity,output wire compatible
);
 localparam [31:0] JP_MODE=32'ha2000001, EN_MODE=32'ha3000001;
 localparam [31:0] JP_CRC=32'hc17aea5d, EN_CRC=32'hda80e76a;
 reg [31:0] crc;
 reg [19:0] count;
 reg invalid,committed;
 reg [1:0] saved_id;
 function automatic [31:0] append_crc(input [31:0] state,input [7:0] b);
 reg [31:0] c; begin
 c=state^{24'd0,b};
 for(integer i=0;i<8;i=i+1)c=(c>>1)^(c[0]?32'hedb88320:32'd0);
 append_crc=c;
 end endfunction
 assign identity=(!reset&&!session_start&&!transport_fault&&loaded&&committed&&!invalid)?saved_id:2'd0;
 assign compatible=identity!=0;
 always @(posedge clk or posedge reset)begin
 if(reset)begin crc<=32'hffffffff;count<=0;invalid<=0;committed<=0;saved_id<=0;end
 else if(session_start||transport_fault)begin crc<=32'hffffffff;count<=0;invalid<=0;committed<=0;saved_id<=0;end
 else begin
 if(payload_write)begin
 if(committed||count==20'd524288||payload_addr!={5'd0,count})invalid<=1;
 else begin crc<=append_crc(crc,payload_byte);count<=count+1'b1;end
 end
 if(loaded&&!committed)begin
 committed<=1;saved_id<=0;
 if(!invalid&&!payload_write&&count==20'd524288)begin
 if(sysmode==JP_MODE&&~crc==JP_CRC)saved_id<=1;
 else if(sysmode==EN_MODE&&~crc==EN_CRC)saved_id<=2;
 end
 end
 end end
endmodule
