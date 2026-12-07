// Adapted from GPL-compatible BAZSET Chase H.Q. MRA14 implementation.
// CHQM674 PRIVATE: BAZSET MRA V4 index249 CRC-committed nine-field consumer.
// Every field updates from the SAME MRA BZM1 payload; never from baked RTL names.
// ASCII policy: printable 0x20..0x7e as-is; nonprintable/UTF8 continuation -> '?';
// JSON backslash quote and slash decoded, \\uXXXX rendered as '?' (4 hex ignored).
module chack_mra14_pause_v4 (
 input wire clk,reset,metadata_valid,
 input wire [15:0] payload_len,
 output reg [10:0] packet_rd_addr,
 input wire [7:0] packet_rd_data,
 output reg ready,
 output reg [7:0] marquee_frames,
 output reg [2:0] menu_hide_mask,
 output reg defaults_found,
 output reg [1:0] default_aspect,
 output reg default_crt_adjust,
 output reg signed [5:0] default_h,default_v,
 output reg [255:0] title_line, output reg [255:0] build_line, output reg [255:0] core_line, output reg [255:0] patreon_link_line, output reg [255:0] x_line, output reg [7:0] beta_len, input wire [7:0] beta_idx, output wire [7:0] beta_ch, output reg [7:0] supporters_len, input wire [7:0] supporters_idx, output wire [7:0] supporters_ch, output reg [255:0] thanks_line, output reg [255:0] bug_line, output reg [255:0] style_accent_line, output reg [255:0] style_background_line, output reg [255:0] style_border_line, output reg [255:0] style_card_line, output reg [255:0] style_dim_line, output reg [255:0] style_text_line, output reg [255:0] style_layout_line
);
  (* ramstyle="M10K" *) reg [7:0] beta_ram [0:63];
(* ramstyle="M10K" *) reg [7:0] supporters_ram [0:191];
  assign beta_ch=(!ready || beta_len==0)?8'h20:beta_ram[(beta_idx<beta_len)?beta_idx:8'd0];
assign supporters_ch=(!ready || supporters_len==0)?8'h20:supporters_ram[(supporters_idx<supporters_len)?supporters_idx:8'd0];
  reg [1:0] state;
  localparam S_IDLE=0,S_SET=1,S_WAIT=2,S_TAKE=3;
  reg [10:0] scan_addr;
  reg [191:0] history;
  reg capturing,escape,valid_d;
  reg [2:0] skip_hex;
  reg [4:0] field_id;
  reg [7:0] field_count;
  reg [15:0] seen_fields;
  reg pause_scope_active,pause_seen,json_first_ok;
  reg [119:0] visibility_tail;
  reg visible_video,visible_game,visible_credits;
  reg visibility_found;
  reg [255:0] default_token;
  reg [5:0] default_token_len;
  reg [3:0] default_seen;
  reg default_bad;
  // No variable-length synthesis strings or unbounded formatting.
  function automatic [6:0] decode_signed(input [255:0] tok,input [255:0] prefix);
    integer val;
    reg ok,negative;
    reg [7:0] a,b,c;
    begin
      val=0;ok=0;negative=0;
      a=tok[23:16];b=tok[15:8];c=tok[7:0];
      if((tok>>8)==prefix && c>=8'h30 && c<=8'h39) begin
        ok=1;val=c-8'h30;
      end else if((tok>>16)==prefix && c>=8'h30 && c<=8'h39) begin
        if(b==8'h2d || b==8'h2b)begin
          negative=(b==8'h2d);ok=1;val=c-8'h30;
        end else if(b>=8'h31 && b<=8'h39)begin
          ok=1;val=(b-8'h30)*10+(c-8'h30);
        end
      end else if((tok>>24)==prefix &&
        c>=8'h30 && c<=8'h39 && b>=8'h31 && b<=8'h39 &&
        (a==8'h2b || a==8'h2d))begin
          negative=(a==8'h2d);
          ok=1;val=(b-8'h30)*10+(c-8'h30);
      end
      if(negative)val=-val;
      if(val < -32 || val > 31)ok=0;
      decode_signed={ok,6'(val)};
    end
  endfunction
  function automatic [8:0] decode_default(input [255:0] tok);
    reg [6:0] number;
    begin
      decode_default=0;
      case(tok)
        "Aspect=Original": decode_default={1'b1,2'd0,6'd0};
        "Aspect=Full Screen": decode_default={1'b1,2'd0,6'd1};
        "CRT Adjust=On": decode_default={1'b1,2'd1,6'd0};
        "CRT Adjust=Off": decode_default={1'b1,2'd1,6'd1};
        default: begin
          number=decode_signed(tok,"CRT H Position=");
          if(number[6])decode_default={1'b1,2'd2,number[5:0]};
          else begin
            number=decode_signed(tok,"CRT V Position=");
            if(number[6])decode_default={1'b1,2'd3,number[5:0]};
          end
        end
      endcase
    end
  endfunction
  wire [8:0] default_decoded=decode_default(default_token);

  wire [7:0] sane_ch=(packet_rd_data>=8'h20 && packet_rd_data<=8'h7e) ? packet_rd_data : 8'h3f;
  always @(posedge clk) begin
    if(reset || !metadata_valid) begin
      ready<=0;marquee_frames<=8'd12;valid_d<=0;state<=S_IDLE;packet_rd_addr<=0;
      menu_hide_mask<=0;visibility_tail<=0;visible_video<=0;visible_game<=0;
      visible_credits<=0;visibility_found<=0;
      defaults_found<=0;default_aspect<=0;default_crt_adjust<=0;default_h<=0;default_v<=0;
      default_token<=0;default_token_len<=0;default_seen<=0;default_bad<=0;
      scan_addr<=11'd12;history<=0;capturing<=0;escape<=0;field_count<=0;
      field_id<=0;skip_hex<=0;seen_fields<=0;
      pause_scope_active<=0;pause_seen<=0;json_first_ok<=0;
      menu_hide_mask<=0;visibility_tail<=0;visible_video<=0;visible_game<=0;
      visible_credits<=0;visibility_found<=0;
      defaults_found<=0;default_aspect<=0;default_crt_adjust<=0;default_h<=0;default_v<=0;
      default_token<=0;default_token_len<=0;default_seen<=0;default_bad<=0;
      title_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      build_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      core_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      patreon_link_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      x_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      beta_len<=0;
      supporters_len<=0;
      thanks_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      bug_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      style_accent_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      style_background_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      style_border_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      style_card_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      style_dim_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      style_text_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      style_layout_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
    end else begin
      valid_d<=metadata_valid;
      if(!valid_d) begin
        ready<=0;marquee_frames<=8'd12;state<=S_SET;scan_addr<=11'd12;history<=0;capturing<=0;
        escape<=0;field_id<=0;field_count<=0;skip_hex<=0;seen_fields<=0;
        pause_scope_active<=0;pause_seen<=0;json_first_ok<=0;
      menu_hide_mask<=0;visibility_tail<=0;visible_video<=0;visible_game<=0;
      visible_credits<=0;visibility_found<=0;
      defaults_found<=0;default_aspect<=0;default_crt_adjust<=0;default_h<=0;default_v<=0;
      default_token<=0;default_token_len<=0;default_seen<=0;default_bad<=0;
      title_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      build_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      core_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      patreon_link_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      x_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      beta_len<=0;
      supporters_len<=0;
      thanks_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      bug_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      style_accent_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      style_background_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      style_border_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      style_card_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      style_dim_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      style_text_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      style_layout_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
      end else case(state)
        S_SET: begin packet_rd_addr<=scan_addr;state<=S_WAIT; end
        S_WAIT: state<=S_TAKE;
        S_TAKE: begin
          if ({5'b0,scan_addr} >= 16'd12+payload_len || scan_addr==11'd2047) begin
             // Complete scan. Header CRC already checked by the receiver.
             ready <= seen_fields[8:0]==9'h1ff && pause_seen && json_first_ok && history[7:0]==8'h7d && visibility_found && defaults_found && !default_bad;
             state<=S_IDLE;
          end else begin
            if(capturing || (packet_rd_data!=8'h20 && packet_rd_data!=8'h09 && packet_rd_data!=8'h0a && packet_rd_data!=8'h0d)) history<={history[183:0],packet_rd_data};
            if(scan_addr==11'd12) json_first_ok <= packet_rd_data==8'h7b;
            if(capturing) begin
              if(field_id==5'd19) begin
                // Split strict four-token MRA defaults on ';' and the final '"'.
                // No invalid/duplicate token may make the packet ready.
                if(packet_rd_data==8'h3b || packet_rd_data==8'h22) begin
                  if(!default_decoded[8] || default_seen[default_decoded[7:6]])
                    default_bad<=1;
                  else begin
                    default_seen[default_decoded[7:6]]<=1;
                    case(default_decoded[7:6])
                      2'd0:default_aspect<={1'b0,default_decoded[0]};
                      2'd1:default_crt_adjust<=default_decoded[0];
                      2'd2:default_h<=default_decoded[5:0];
                      2'd3:default_v<=default_decoded[5:0];
                    endcase
                  end
                  default_token<=0;default_token_len<=0;
                  if(packet_rd_data==8'h22) begin
                    capturing<=0;
                    defaults_found<=!default_bad && default_decoded[8] &&
                      !default_seen[default_decoded[7:6]] &&
                      (default_seen | (4'b0001 << default_decoded[7:6]))==4'hf;
                  end
                end else if(packet_rd_data>=8'h20 && packet_rd_data<=8'h7e && default_token_len<6'd31) begin
                  default_token<={default_token[247:0],packet_rd_data};
                  default_token_len<=default_token_len+1'b1;
                end else default_bad<=1;
              end else if(field_id==5'd18) begin
                // MRA runtime menu visibility: only three existing fixed
                // CONF_STR page H0/H1/H2 masks. Reset and DIP remain visible.
                if(packet_rd_data==8'h22)begin
                  capturing<=0;
                  menu_hide_mask<={~visible_credits,~visible_game,~visible_video};
                  visibility_found<=1;
                end else begin
                  visibility_tail<={visibility_tail[111:0],packet_rd_data};
                  if({visibility_tail[103:0],packet_rd_data}=="Video Settings") visible_video<=1;
                  if({visibility_tail[95:0],packet_rd_data}=="Game Settings") visible_game<=1;
                  if({visibility_tail[47:0],packet_rd_data}=="Credits") visible_credits<=1;
                end
              end else if(field_id==5'd17) begin
                if(packet_rd_data>=8'h30 && packet_rd_data<=8'h39) begin
                  marquee_frames <= marquee_frames*8'd10+(packet_rd_data-8'h30);
                end else begin
                  capturing<=1'b0;
                  if(marquee_frames==0) marquee_frames<=8'd12;
                end
              end else if(skip_hex!=0) begin skip_hex<=skip_hex-3'd1;end
              else if(escape) begin
                escape<=0;
                if(packet_rd_data==8'h75) begin
                  skip_hex<=3'd4;
                  case(field_id)
            5'd1: if (field_count < 8'd32) title_line[255-(field_count*8)-:8] <= 8'h3f;
            5'd2: if (field_count < 8'd32) build_line[255-(field_count*8)-:8] <= 8'h3f;
            5'd3: if (field_count < 8'd32) core_line[255-(field_count*8)-:8] <= 8'h3f;
            5'd4: if (field_count < 8'd32) patreon_link_line[255-(field_count*8)-:8] <= 8'h3f;
            5'd5: if (field_count < 8'd32) x_line[255-(field_count*8)-:8] <= 8'h3f;
            5'd6: if (field_count < 8'd64) beta_ram[field_count] <= 8'h3f;
            5'd7: if (field_count < 8'd192) supporters_ram[field_count] <= 8'h3f;
            5'd8: if (field_count < 8'd32) thanks_line[255-(field_count*8)-:8] <= 8'h3f;
            5'd9: if (field_count < 8'd32) bug_line[255-(field_count*8)-:8] <= 8'h3f;
            5'd10: if (field_count < 8'd32) style_accent_line[255-(field_count*8)-:8] <= 8'h3f;
            5'd11: if (field_count < 8'd32) style_background_line[255-(field_count*8)-:8] <= 8'h3f;
            5'd12: if (field_count < 8'd32) style_border_line[255-(field_count*8)-:8] <= 8'h3f;
            5'd13: if (field_count < 8'd32) style_card_line[255-(field_count*8)-:8] <= 8'h3f;
            5'd14: if (field_count < 8'd32) style_dim_line[255-(field_count*8)-:8] <= 8'h3f;
            5'd15: if (field_count < 8'd32) style_text_line[255-(field_count*8)-:8] <= 8'h3f;
            5'd16: if (field_count < 8'd32) style_layout_line[255-(field_count*8)-:8] <= 8'h3f;
                  endcase
                  if(field_count<8'd192) field_count<=field_count+8'd1;
                end else begin
                  case(field_id)
            5'd1: if (field_count < 8'd32) title_line[255-(field_count*8)-:8] <= sane_ch;
            5'd2: if (field_count < 8'd32) build_line[255-(field_count*8)-:8] <= sane_ch;
            5'd3: if (field_count < 8'd32) core_line[255-(field_count*8)-:8] <= sane_ch;
            5'd4: if (field_count < 8'd32) patreon_link_line[255-(field_count*8)-:8] <= sane_ch;
            5'd5: if (field_count < 8'd32) x_line[255-(field_count*8)-:8] <= sane_ch;
            5'd6: if (field_count < 8'd64) beta_ram[field_count] <= sane_ch;
            5'd7: if (field_count < 8'd192) supporters_ram[field_count] <= sane_ch;
            5'd8: if (field_count < 8'd32) thanks_line[255-(field_count*8)-:8] <= sane_ch;
            5'd9: if (field_count < 8'd32) bug_line[255-(field_count*8)-:8] <= sane_ch;
            5'd10: if (field_count < 8'd32) style_accent_line[255-(field_count*8)-:8] <= sane_ch;
            5'd11: if (field_count < 8'd32) style_background_line[255-(field_count*8)-:8] <= sane_ch;
            5'd12: if (field_count < 8'd32) style_border_line[255-(field_count*8)-:8] <= sane_ch;
            5'd13: if (field_count < 8'd32) style_card_line[255-(field_count*8)-:8] <= sane_ch;
            5'd14: if (field_count < 8'd32) style_dim_line[255-(field_count*8)-:8] <= sane_ch;
            5'd15: if (field_count < 8'd32) style_text_line[255-(field_count*8)-:8] <= sane_ch;
            5'd16: if (field_count < 8'd32) style_layout_line[255-(field_count*8)-:8] <= sane_ch;
                  endcase
                  if(field_count<8'd192)field_count<=field_count+8'd1;
                end
              end else if(packet_rd_data==8'h5c) escape<=1;
              else if(packet_rd_data==8'h22) begin
                capturing<=0;
                if(field_id<=5'd16)seen_fields[field_id-1]<=1'b1;
                case(field_id)
            5'd6: beta_len <= field_count;
            5'd7: supporters_len <= field_count;
                endcase
              end else begin
                case(field_id)
            5'd1: if (field_count < 8'd32) title_line[255-(field_count*8)-:8] <= sane_ch;
            5'd2: if (field_count < 8'd32) build_line[255-(field_count*8)-:8] <= sane_ch;
            5'd3: if (field_count < 8'd32) core_line[255-(field_count*8)-:8] <= sane_ch;
            5'd4: if (field_count < 8'd32) patreon_link_line[255-(field_count*8)-:8] <= sane_ch;
            5'd5: if (field_count < 8'd32) x_line[255-(field_count*8)-:8] <= sane_ch;
            5'd6: if (field_count < 8'd64) beta_ram[field_count] <= sane_ch;
            5'd7: if (field_count < 8'd192) supporters_ram[field_count] <= sane_ch;
            5'd8: if (field_count < 8'd32) thanks_line[255-(field_count*8)-:8] <= sane_ch;
            5'd9: if (field_count < 8'd32) bug_line[255-(field_count*8)-:8] <= sane_ch;
            5'd10: if (field_count < 8'd32) style_accent_line[255-(field_count*8)-:8] <= sane_ch;
            5'd11: if (field_count < 8'd32) style_background_line[255-(field_count*8)-:8] <= sane_ch;
            5'd12: if (field_count < 8'd32) style_border_line[255-(field_count*8)-:8] <= sane_ch;
            5'd13: if (field_count < 8'd32) style_card_line[255-(field_count*8)-:8] <= sane_ch;
            5'd14: if (field_count < 8'd32) style_dim_line[255-(field_count*8)-:8] <= sane_ch;
            5'd15: if (field_count < 8'd32) style_text_line[255-(field_count*8)-:8] <= sane_ch;
            5'd16: if (field_count < 8'd32) style_layout_line[255-(field_count*8)-:8] <= sane_ch;
                endcase
                if(field_count<8'd192) field_count<=field_count+8'd1;
              end
            end else begin
              if (({history[71:0],packet_rd_data} == 80'h2c227061757365223a7b) ||
                ({history[71:0],packet_rd_data} == 80'h7b227061757365223a7b)) begin
                pause_scope_active<=1'b1;
                pause_seen<=1'b1;
              end else if(pause_scope_active && packet_rd_data==8'h7d) begin
                pause_scope_active<=1'b0;
              end
            // Four validated runtime OSD defaults; zero status_set overwrites.
            if ({history[87:0],packet_rd_data} == 96'h2264656661756c7473223a22) begin
              capturing<=1;field_id<=5'd19;
              default_token<=0;default_token_len<=0;default_seen<=0;default_bad<=0;
              defaults_found<=0;
            end
            // Canonical packed JSON key "visibility":"; custom XML alone does
            // not reach this parser. Never hide reset/DIP.
            if ({history[103:0],packet_rd_data} == 112'h227669736962696c697479223a22) begin
              capturing<=1;field_id<=5'd18;visibility_tail<=0;
              visible_video<=0;visible_game<=0;visible_credits<=0;
            end
            if (pause_scope_active && {history[63:0],packet_rd_data} == 72'h227469746c65223a22) begin
              capturing<=1'b1;field_id<=5'd1;field_count<=8'd0;escape<=1'b0;
              title_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
            end
            if (pause_scope_active && {history[63:0],packet_rd_data} == 72'h226275696c64223a22) begin
              capturing<=1'b1;field_id<=5'd2;field_count<=8'd0;escape<=1'b0;
              build_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
            end
            if (pause_scope_active && {history[79:0],packet_rd_data} == 88'h22636f72655f6279223a22) begin
              capturing<=1'b1;field_id<=5'd3;field_count<=8'd0;escape<=1'b0;
              core_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
            end
            if (pause_scope_active && {history[79:0],packet_rd_data} == 88'h2270617472656f6e223a22) begin
              capturing<=1'b1;field_id<=5'd4;field_count<=8'd0;escape<=1'b0;
              patreon_link_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
            end
            if (pause_scope_active && {history[31:0],packet_rd_data} == 40'h2278223a22) begin
              capturing<=1'b1;field_id<=5'd5;field_count<=8'd0;escape<=1'b0;
              x_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
            end
            if (pause_scope_active && {history[119:0],packet_rd_data} == 128'h22626574615f74657374657273223a22) begin
              capturing<=1'b1;field_id<=5'd6;field_count<=8'd0;escape<=1'b0;
              beta_len<=0;
            end
            if (pause_scope_active && {history[167:0],packet_rd_data} == 176'h2270617472656f6e5f737570706f7274657273223a22) begin
              capturing<=1'b1;field_id<=5'd7;field_count<=8'd0;escape<=1'b0;
              supporters_len<=0;
            end
            if (pause_scope_active && {history[135:0],packet_rd_data} == 144'h227370656369616c5f7468616e6b73223a22) begin
              capturing<=1'b1;field_id<=5'd8;field_count<=8'd0;escape<=1'b0;
              thanks_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
            end
            if (pause_scope_active && {history[103:0],packet_rd_data} == 112'h226275675f70726f6d7074223a22) begin
              capturing<=1'b1;field_id<=5'd9;field_count<=8'd0;escape<=1'b0;
              bug_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
            end
            if ({history[71:0],packet_rd_data} == 80'h22616363656e74223a22) begin
              capturing<=1'b1;field_id<=5'd10;field_count<=8'd0;escape<=1'b0;
              style_accent_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
            end
            if ({history[103:0],packet_rd_data} == 112'h226261636b67726f756e64223a22) begin
              capturing<=1'b1;field_id<=5'd11;field_count<=8'd0;escape<=1'b0;
              style_background_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
            end
            if ({history[71:0],packet_rd_data} == 80'h22626f72646572223a22) begin
              capturing<=1'b1;field_id<=5'd12;field_count<=8'd0;escape<=1'b0;
              style_border_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
            end
            if ({history[55:0],packet_rd_data} == 64'h2263617264223a22) begin
              capturing<=1'b1;field_id<=5'd13;field_count<=8'd0;escape<=1'b0;
              style_card_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
            end
            if ({history[47:0],packet_rd_data} == 56'h2264696d223a22) begin
              capturing<=1'b1;field_id<=5'd14;field_count<=8'd0;escape<=1'b0;
              style_dim_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
            end
            if ({history[55:0],packet_rd_data} == 64'h2274657874223a22) begin
              capturing<=1'b1;field_id<=5'd15;field_count<=8'd0;escape<=1'b0;
              style_text_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
            end
            if ({history[71:0],packet_rd_data} == 80'h226c61796f7574223a22) begin
              capturing<=1'b1;field_id<=5'd16;field_count<=8'd0;escape<=1'b0;
              style_layout_line<=256'h2020202020202020202020202020202020202020202020202020202020202020;
            end
            if ({history[127:0],packet_rd_data} == 136'h226d6172717565655f6672616d6573223a) begin
              capturing<=1'b1;field_id<=5'd17;field_count<=0;marquee_frames<=0;
            end
            end
            scan_addr<=scan_addr+11'd1;state<=S_SET;
          end
        end
        default:state<=S_IDLE;
      endcase
    end
  end
endmodule
