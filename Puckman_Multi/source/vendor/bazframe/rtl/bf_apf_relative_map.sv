// Decoded single-clock bridge address translation for a restricted APF
// mailbox candidate. This is not the vendor SPI peripheral, slot table,
// firmware, clock crossing or complete command/response implementation.
// Stock host relative pointers 0x20/0x40 are independent of the private
// decoded addresses used internally by BAZFRAME. Target relative pointers
// are reviewable parameters; physical target transactions remain to qualify.
module bf_apf_relative_map #(
    parameter [31:0] HOST_PARAM=32'h00f40000,
    parameter [31:0] HOST_RESP=32'h00f40010,
    parameter [31:0] TARGET_PARAM=32'h00f30000,
    parameter bit TARGET_RELATIVE_ENABLE=1'b1,
    parameter [31:0] TARGET_PARAM_OFFSET=32'h20,
    parameter [31:0] TARGET_RESP_OFFSET=32'h40
) (
    input wire host_write,
    input wire [31:0] host_addr,host_wdata,
    output wire [31:0] host_rdata,
    output wire host_selected,blocked_access,
    output wire bus_write,
    output wire [31:0] bus_addr,bus_wdata,
    input wire [31:0] bus_rdata,
    input wire bus_selected
);
    localparam [31:0] HOST_BASE=32'hf8000000, TARGET_BASE=32'hf8001000;
    localparam [31:0] HOST_PARAM_BUS=HOST_BASE+32'h20, HOST_RESP_BUS=HOST_BASE+32'h40;
    localparam [31:0] TARGET_PARAM_BUS=TARGET_BASE+TARGET_PARAM_OFFSET;
    function automatic bit overlaps(input [31:0] a,n,b,m);
        overlaps=({1'b0,a}<{1'b0,b}+{1'b0,m}) &&
                 ({1'b0,b}<{1'b0,a}+{1'b0,n});
    endfunction
    function automatic bit in_bank(input [31:0] a,b,n);
        in_bank=({1'b0,a}>={1'b0,b}) && ({1'b0,a}<{1'b0,b}+{1'b0,n});
    endfunction
    function automatic bit region_ok(input [31:0] a,n);
        region_ok=a[1:0]==0 &&
            ({1'b0,a}+{1'b0,n}<=33'h100000000) &&
            !overlaps(a,n,32'hf8000000,32'h01000000);
    endfunction
    initial begin
        if(!region_ok(HOST_PARAM,12) || !region_ok(HOST_RESP,12) ||
           !region_ok(TARGET_PARAM,16) ||
           overlaps(HOST_PARAM,12,HOST_RESP,12) ||
           overlaps(HOST_PARAM,12,TARGET_PARAM,16) ||
           overlaps(HOST_RESP,12,TARGET_PARAM,16) ||
           // Offset spaces limited to the reviewed 256-byte target page.
           // Reserve the unused response bank as if it contained four words.
           TARGET_PARAM_OFFSET[1:0]!=0 || TARGET_RESP_OFFSET[1:0]!=0 ||
           TARGET_PARAM_OFFSET<12 || TARGET_RESP_OFFSET<12 ||
           TARGET_PARAM_OFFSET>32'hf0 || TARGET_RESP_OFFSET>32'hf0 ||
           overlaps(TARGET_PARAM_OFFSET,16,TARGET_RESP_OFFSET,16))
           $fatal(1,"Invalid APF relative map");
    end
    wire apf=host_addr[31:24]==8'hf8;
    wire private_alias=in_bank(host_addr,HOST_PARAM,12) ||
                       in_bank(host_addr,HOST_RESP,12) ||
                       in_bank(host_addr,TARGET_PARAM,16);
    // Independent board/pilot services own these addresses. Do not forward
    // them to the private endpoint, claim them, or label them a map error.
    wire delegated=in_bank(host_addr,32'hf8002000,256) ||
                   in_bank(host_addr,32'hf8002380,12);

    reg route,allow_write,local_selected,blocked;
    reg [31:0] addr_mux,local_data;
    always @* begin
        route=0;allow_write=0;local_selected=0;blocked=0;
        // Unselected downstream address: output mux never consumes its data.
        addr_mux=32'hffffffff;local_data=0;
        if(delegated) begin
            // Deliberately leave both this shim and private bus unselected.
        end else if(private_alias) begin
            local_selected=1;blocked=1;
        end else if(!apf) begin
            // Ordinary external registers (trace, etc.) pass through.
            route=1;allow_write=1;addr_mux=host_addr;
        end else begin
            // Own the remaining APF aperture. All supported translated
            // words are exact aligned addresses with compile-time destinations.
            // Parallel full-address decoding avoids variable add/sub in the
            // host address -> translated endpoint -> immediate abort cone.
            local_selected=1;
            case(host_addr)
              HOST_BASE: begin
                  route=1;allow_write=1;addr_mux=HOST_BASE;
              end
              HOST_BASE+32'd4: local_data=32'h20;
              HOST_BASE+32'd8: local_data=32'h40;
              HOST_PARAM_BUS: begin
                  route=1;allow_write=1;addr_mux=HOST_PARAM;
              end
              HOST_PARAM_BUS+32'd4: begin
                  route=1;allow_write=1;addr_mux=HOST_PARAM+32'd4;
              end
              HOST_PARAM_BUS+32'd8: begin
                  route=1;allow_write=1;addr_mux=HOST_PARAM+32'd8;
              end
              HOST_RESP_BUS: begin
                  route=1;addr_mux=HOST_RESP;
              end
              HOST_RESP_BUS+32'd4: begin
                  route=1;addr_mux=HOST_RESP+32'd4;
              end
              HOST_RESP_BUS+32'd8: begin
                  route=1;addr_mux=HOST_RESP+32'd8;
              end
              TARGET_BASE: begin
                  if(TARGET_RELATIVE_ENABLE) begin
                      route=1;allow_write=1;addr_mux=TARGET_BASE;
                  end else blocked=1;
              end
              TARGET_BASE+32'd4: begin
                  if(TARGET_RELATIVE_ENABLE) local_data=TARGET_PARAM_OFFSET;
                  else blocked=1;
              end
              TARGET_BASE+32'd8: begin
                  if(TARGET_RELATIVE_ENABLE) local_data=TARGET_RESP_OFFSET;
                  else blocked=1;
              end
              TARGET_PARAM_BUS: begin
                  if(TARGET_RELATIVE_ENABLE) begin
                      route=1;addr_mux=TARGET_PARAM;
                  end else blocked=1;
              end
              TARGET_PARAM_BUS+32'd4: begin
                  if(TARGET_RELATIVE_ENABLE) begin
                      route=1;addr_mux=TARGET_PARAM+32'd4;
                  end else blocked=1;
              end
              TARGET_PARAM_BUS+32'd8: begin
                  if(TARGET_RELATIVE_ENABLE) begin
                      route=1;addr_mux=TARGET_PARAM+32'd8;
                  end else blocked=1;
              end
              TARGET_PARAM_BUS+32'd12: begin
                  if(TARGET_RELATIVE_ENABLE) begin
                      route=1;addr_mux=TARGET_PARAM+32'd12;
                  end else blocked=1;
              end
              default: blocked=1;
            endcase
        end
    end
    // Ownership depends on addresses/decode only, not read/write timing.
    assign host_selected=local_selected || (route && bus_selected);
    assign host_rdata=route?(bus_selected?bus_rdata:32'b0):local_data;
    assign blocked_access=blocked || (local_selected && host_write && !allow_write);
    assign bus_write=route && allow_write && host_write && bus_selected;
    assign bus_addr=addr_mux;
    assign bus_wdata=host_wdata;
endmodule
