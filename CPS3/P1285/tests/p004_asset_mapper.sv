// P004 first-title only asset writer. Header is never external memory.
// Input word bridge big endian; backend address is physical byte address,
// data[7:0] is lowest byte address. done means durable 4-byte write.
module p004_asset_mapper(
 input logic clk,rst,req,
 input logic [31:0] addr,data,
 output logic retire,header_bad,
 output logic header_we,
 output logic [23:0] header_addr,
 output logic [7:0] header_data,
 output logic asset_wr,
 output logic [1:0] asset_bank,
 output logic [25:0] asset_addr,
 output logic [31:0] asset_data,
 input logic asset_done
);
 typedef enum logic [2:0]{IDLE,HDR,WR,WAIT_DROP,FAULT} state_t;
 state_t state;
 logic [31:0] word_l,addr_l;
 logic [1:0] byte_l;
 logic [26:0] virt;
 logic valid;
 logic [1:0] bank;
 logic [25:0] phys;
 function automatic logic [31:0] hdr_word(input logic [2:0] n);
   case(n)
    0:return 32'h00000100;
    1:return 32'h11003100;
    2:return 32'h51005900;
    3:return 32'h59000000;
    4:return 32'hb5fe053e;
    5:return 32'hfc03925a;
    6:return 32'h01110000;
    7:return 32'h00000000;
   endcase
 endfunction
 // Payload thresholds from P002 native map: BIOS follows header; program at
 // 0x1000000 virtual; GFX banks 2/3/4 contiguous 36 MiB virtual from 0x2000000.
 always_comb begin
   virt=0;
   if(addr_l>=32'h20 && addr_l<32'h80020) virt=27'(addr_l-32'h20);
   else if(addr_l>=32'h80020 && addr_l<32'h880020) virt=27'(addr_l-32'h80020+32'h1000000);
   else if(addr_l>=32'h880020 && addr_l<32'h2c80020) virt=27'(addr_l-32'h880020+32'h2000000);
   asset_wr=state==WR && valid;
   asset_bank=bank;asset_addr=phys;
   asset_data={word_l[7:0],word_l[15:8],word_l[23:16],word_l[31:24]};
   header_we=state==HDR;
   header_addr=24'(addr_l)+{22'b0,byte_l};
   header_data=word_l[(3-int'(byte_l))*8+:8];
 end
 p002_remap map(.vaddr(virt),.nbytes(5'd4),.valid,.bank,.paddr(phys));
 always_ff @(posedge clk or posedge rst) begin
   if(rst) begin state<=IDLE;retire<=0;header_bad<=0;word_l<=0;addr_l<=0;byte_l<=0;end
   else begin
     retire<=0;
     case(state)
       IDLE: if(req)begin
         word_l<=data;addr_l<=addr;byte_l<=0;
         if(addr[1:0]!=0 || addr>=32'h2c80020) begin state<=FAULT;header_bad<=1;end
         else if(addr<32)begin
           if(addr==0)header_bad<=(data!=hdr_word(0));
           else if(data!=hdr_word(addr[4:2]))header_bad<=1;
           state<=HDR;
         end else state<=WR;
       end
       HDR: if(byte_l==3)begin retire<=1;state<=WAIT_DROP;end else byte_l<=byte_l+1'b1;
       WR: if(!valid)begin header_bad<=1;state<=FAULT;end
           else if(asset_done)begin retire<=1;state<=WAIT_DROP;end
       WAIT_DROP: if(!req&&!asset_done)state<=IDLE;
       FAULT: state<=FAULT;
       default: state<=FAULT;
     endcase
   end
 end
endmodule
