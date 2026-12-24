// Board IOC adapter for APF controller protocol. The APF pad payload
// must be coherently transferred into clk_sys before use.
module chase_pocket_controls_b02 #(
 parameter integer STEER_DIV=80000
)(
 input wire clk_sys,input wire reset,
 input wire [15:0] pad_key,
 input wire [7:0] pad_lstick_x, // APF unsigned, midpoint 80
 input wire analog_enable, // steering opt-in
 input wire [7:0] dip_dsa,
 input wire [7:0] pad_gas, // unsigned, explicit validated pedal source
 input wire analog_gas_enable, // off by default, digital accel remains full
 input wire in_menu, // synchronized APF menu flag; suppress controls
 output wire [7:0] ioc_in_1p,ioc_in_2p,ioc_coin_in,
 output wire [7:0] ioc_steer,
 output wire pause
);
 localparam integer CW=$clog2(STEER_DIV+1);
 localparam [CW-1:0] DIV_LIMIT=CW'(STEER_DIV);
 reg [CW-1:0] steer_cnt=0;
 reg [7:0] steer_centre=8'h80;
 reg gear_state=0,gear_btn_d=0;
 reg paused=0,pause_btn_d=0;
 wire active=!reset&&!in_menu;
 wire left=active&&pad_key[2],right=active&&pad_key[3];
 // 1.0.0 layout: Y brake, B accelerate, A turbo, R gear. X unused.
 wire accel=active&&pad_key[5],brake=active&&pad_key[7];
 wire turbo=active&&pad_key[4],start=active&&pad_key[15];
 wire coin1=active&&pad_key[14],coin2=1'b0;
 wire service=active&&pad_key[8];
 wire pause_btn=pad_key[12]; // optional L3; Pocket menu does not need this
 wire ana_active=active&&analog_enable&&(pad_lstick_x!=8'h80);
 wire [7:0] ana_steer=(pad_lstick_x<8'h20)?8'h20:
                     (pad_lstick_x>8'he0)?8'he0:pad_lstick_x;
 always @(posedge clk_sys)begin
   gear_btn_d<=pad_key[9];
   pause_btn_d<=pause_btn;
   if(reset)begin
     gear_state<=0;paused<=0;steer_cnt<=0;steer_centre<=8'h80;
   end else begin
     if(active&&pad_key[9]&&!gear_btn_d)gear_state<=~gear_state;
     if(active&&pause_btn&&!pause_btn_d)paused<=~paused;
     if(steer_cnt==DIV_LIMIT)begin
       steer_cnt<=0;
       if(steer_centre>8'h80)steer_centre<=steer_centre-1'b1;
       else if(steer_centre<8'h80)steer_centre<=steer_centre+1'b1;
     end else steer_cnt<=steer_cnt+1'b1;
     if(left&&!right)steer_centre<=8'h20;
     if(right&&!left)steer_centre<=8'he0;
   end
 end
 // B02 exact cabinet pedal coding, with guarded Pocket gas source.
 function automatic [2:0] pedal_gray(input [2:0] raw);
    case (raw)
        3'd0: pedal_gray=3'd0; 3'd1: pedal_gray=3'd1;
        3'd2: pedal_gray=3'd3; 3'd3: pedal_gray=3'd2;
        3'd4: pedal_gray=3'd6; 3'd5: pedal_gray=3'd7;
        3'd6: pedal_gray=3'd5; default: pedal_gray=3'd4;
    endcase
endfunction
wire analog_pedal_mode = ~dip_dsa[1];
wire [2:0] gas_raw = accel ? 3'd7 : ((active&&analog_gas_enable)?pad_gas[7:5]:3'd0);
wire [2:0] gas_field = analog_pedal_mode ? pedal_gray(gas_raw) :
                       (accel ? 3'b000 : 3'b001);
// Brake remains a fully bindable digital control; in analog cabinet mode the
// button maps to the pedal's two physical endpoints until a second dedicated
// analog-pedal source is standardized in the MiSTer metadata for this core.
wire [2:0] brake_field = analog_pedal_mode ? pedal_gray(brake ? 3'd7 : 3'd0) :
                         (brake ? 3'b000 : 3'b001);

// Coin bits live IN IN0 itself for this game -- tc0040ioc's separate
// port 7 (ioc_coin_in) isn't referenced by chasehq_input_bypass_r's
// default branch, so it's tied idle rather than carrying real coin input.

 assign ioc_in_1p={brake_field,~service,coin2,coin1,2'b11};
 assign ioc_in_2p={gas_field,~gear_state,~start,2'b11,~turbo};
 assign ioc_coin_in=8'hff;
 assign ioc_steer=(left&&!right)?8'h20:(right&&!left)?8'he0:
                  ana_active?ana_steer:steer_centre;
 // Menu pause is independent of the manual L3 latch.
 assign pause=paused|in_menu;
endmodule
