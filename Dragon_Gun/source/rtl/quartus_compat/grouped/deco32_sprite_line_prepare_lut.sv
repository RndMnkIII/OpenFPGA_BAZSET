// Prepare clipped sprite tile descriptors during vblank, preserving list order.

// Two parallel iterative dividers calculate the exact original source steps.

module deco32_sprite_line_prepare_lut #(parameter bit DEFER_STEPS=0)(

 input wire clk,reset,command_valid,output wire command_ready,

 input wire [146:0] command_data,

 output wire desc_valid,input wire desc_ready,output wire [204:0] desc_data

);

 localparam IDLE=0,LAUNCH=1,DIVWAIT=2,OUT=3;

 reg [1:0] state;

 reg [146:0] cmd_q;

 reg [7:0] top_q,bottom_q;

 reg [2:0] dx_hi,dy_hi;

 reg step_valid;

 wire [17:0] dx_lo,dy_lo;

 wire [20:0] dx_q=DEFER_STEPS?21'b0:(step_valid?{dx_hi,dx_lo}:21'b0);

 wire [20:0] dy_q=DEFER_STEPS?21'b0:(step_valid?{dy_hi,dy_lo}:21'b0);

 wire signed [15:0] x,y;wire [9:0] w,h;wire fx,fy;

 wire [15:0] tile,off,ctrl;wire [4:0] color;

 wire [9:0] cl,cr,ct,cb;

 assign {x,y,w,h,fx,fy,tile,off,ctrl,color,cl,cr,ct,cb}=command_data;

 wire signed [16:0] ex=$signed(x)+$signed({1'b0,w})-17'sd1;

 wire signed [16:0] ey=$signed(y)+$signed({1'b0,h})-17'sd1;

 // Horizontal clipping only determines acceptance, never the descriptor payload.
 wire signed [16:0] clip_left=$signed({7'b0,cl}),clip_right=$signed({7'b0,cr});
 wire signed [16:0] uy=$signed(y)>$signed({7'b0,ct})?$signed(y):$signed({7'b0,ct});
 wire signed [16:0] by=ey<$signed({7'b0,cb})?ey:$signed({7'b0,cb});
 wire signed [16:0] top=uy<8?17'sd8:uy,bottom=by>247?17'sd247:by;
 wire horizontal_ok=($signed(x)<=clip_right)&&($signed(x)<=17'sd319)&&
 (clip_left<=ex)&&(cl<=cr)&&(cl<=10'd319)&&(ex>=0);
 wire skip=w==0||h==0||tile[15]||!horizontal_ok||top>bottom;
 wire [9:0] width_q=cmd_q[114:105],height_q=cmd_q[104:95];

 // Exact floor(16*65536 / dimension) for every legal 10-bit dimension.

 // True dual-port read-only memory, identical 18-bit low words.

 // The four exceptional dimensions have upper bits 4,2,1,1.

 function automatic [2:0] high_step(input [9:0] n);

 case(n)

 1:high_step=4;

 2:high_step=2;

 3,4:high_step=1;

 default:high_step=0;

 endcase

 endfunction

 wire read_steps=!reset&&state==LAUNCH;

 altsyncram #(

 .operation_mode("BIDIR_DUAL_PORT"),.width_a(18),.widthad_a(10),.numwords_a(1024),

 .width_b(18),.widthad_b(10),.numwords_b(1024),.width_byteena_a(1),.width_byteena_b(1),

 .address_reg_b("CLOCK1"),.rdcontrol_reg_b("CLOCK1"),.indata_reg_b("CLOCK1"),.wrcontrol_wraddress_reg_b("CLOCK1"),

 .outdata_reg_a("UNREGISTERED"),.outdata_reg_b("UNREGISTERED"),

 .clock_enable_input_a("NORMAL"),.clock_enable_input_b("NORMAL"),

 .clock_enable_output_a("NORMAL"),.clock_enable_output_b("NORMAL"),

 .read_during_write_mode_port_a("DONT_CARE"),.read_during_write_mode_port_b("DONT_CARE"),

 .read_during_write_mode_mixed_ports("DONT_CARE"),

 .intended_device_family("Cyclone V"),.ram_block_type("M10K"),

 .init_file("rtl/deco32_sprite_step18.mif"),.init_file_layout("PORT_A"),.power_up_uninitialized("FALSE")

 ) step_rom(.clock0(clk),.clock1(clk),.clocken0(read_steps),.clocken1(read_steps),.clocken2(1'b1),.clocken3(1'b1),

 .address_a(width_q),.data_a(18'b0),.wren_a(1'b0),.rden_a(1'b1),.q_a(dx_lo),

 .address_b(height_q),.data_b(18'b0),.wren_b(1'b0),.rden_b(1'b1),.q_b(dy_lo),

 .byteena_a(1'b1),.byteena_b(1'b1),.addressstall_a(1'b0),.addressstall_b(1'b0),.aclr0(1'b0),.aclr1(1'b0),.eccstatus());

 assign command_ready=state==IDLE;

 assign desc_valid=state==OUT;

 assign desc_data={cmd_q,dx_q,dy_q,top_q,bottom_q};

 always @(posedge clk)begin

  if(reset)begin state<=IDLE;cmd_q<=0;top_q<=0;bottom_q<=0;dx_hi<=0;dy_hi<=0;step_valid<=0;end

  else case(state)

   IDLE:if(command_valid&&!skip)begin cmd_q<=command_data;top_q<=top[7:0];bottom_q<=bottom[7:0];state<=DEFER_STEPS?OUT:LAUNCH;end

   LAUNCH:begin dx_hi<=high_step(width_q);dy_hi<=high_step(height_q);step_valid<=1;state<=OUT;end

   OUT:if(desc_ready)state<=IDLE;

   default:state<=IDLE;

  endcase

 end

endmodule

