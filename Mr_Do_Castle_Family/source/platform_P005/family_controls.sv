// Logical arcade pad mapping. Active-high input, active-low board pins.
// Direction order and coin/start wiring match the pinned board interface.
module family_controls(
 input wire soccer, input wire [3:0] p1_dir,p2_dir,p1_second,p2_second,
 input wire [1:0] p1_action,p2_action,
 input wire start1,start2,coin1,coin2,service,test_mode,
 output wire [7:0] joys,joys2,buttons,system
);
 // nibble bit order: right, up, left, down (bit 0 first).
 assign joys=~(soccer ? {p2_second,p1_second} : {p2_dir,p1_dir});
 assign joys2=soccer ? ~{p2_dir,p1_dir} : 8'hff;
 assign buttons=~{start2,1'b0,p2_action,start1,1'b0,p1_action};
 assign system=~{2'b00,coin1,coin2,1'b0,service,test_mode,1'b0};
endmodule
