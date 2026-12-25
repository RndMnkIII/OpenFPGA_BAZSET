// Experimental FX68K external-RAM bus adapter; not integrated production.
// Strobe gap rearms read-modify-write cycles where AS can remain asserted.
// Captures single transaction; DTACK gate may open on backend response edge.
module spacegun_pocket_cpu_ram_port_forwarded (
 input wire clk,reset,selected,asn,rwn,uds_n,lds_n,
 input wire [15:0] addr,wdata,
 output wire req,
 output wire [15:0] req_addr,req_wdata,
 output wire [1:0] req_mask,
 input wire accept,done,
 input wire [15:0] rdata,
 output wire ready, read_active_o,
 output wire [15:0] cpu_rdata
);
 wire active=selected&&!asn&&(!uds_n||!lds_n);
 reg pending,completed,killed;
 reg [15:0] held_rdata;
 assign req=!reset&&active&&!pending&&!completed;
 assign req_addr=addr;
 assign req_wdata=wdata;
 assign req_mask=rwn ? 2'b00 : {~uds_n,~lds_n};
 // Gap / pre-write strobe phase must not create a DTACK bubble if AS stays low.
 // Posted write accept means irrevocable queue capture on this very edge.
 assign read_active_o=!reset&&active&&rwn;
 assign ready=!reset&&selected&&!asn&&(!active||completed||(pending&&done&&!killed)||(!rwn&&req&&accept));
 // Backend exposes updated q through the sampled read phase, including writes
 // accepted by the other port after the physical read.
 assign cpu_rdata=((pending&&done&&!killed)||(completed&&read_active_o)) ? rdata : held_rdata;
 always @(posedge clk) begin
  if(reset) begin pending<=0; completed<=0; killed<=0; held_rdata<=0; end
  else begin
   if(!active) begin
    completed<=0;
    if(pending) killed<=1;
   end
   if(req&&accept) begin pending<=1; killed<=0; end
   if(pending&&done) begin
    pending<=0; killed<=0;
    if(active&&!killed) begin completed<=1; held_rdata<=rdata; end
   end
  end
 end
endmodule
