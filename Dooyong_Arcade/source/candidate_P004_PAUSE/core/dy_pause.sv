// Edge-toggle and automatic menu pause. Reset/reload clears user pause.
module dy_pause(input wire clk,running,menu,button,output wire paused);
reg manual=0,old_button=0;
always @(posedge clk)begin
 if(!running)begin manual<=0;old_button<=button;end
 else begin old_button<=button;if(button&&!old_button&&!menu)manual<=~manual;end
end
assign paused=running&&(manual||menu);
endmodule
