from pathlib import Path
p=Path.cwd()
f=p/'rtl/expro02_pocket_board.sv'
s=f.read_text(encoding='utf-8-sig')
s=s.replace('EXPRO02 Pocket P001 logical board boundary.','EXPRO02 Pocket P002 logical board boundary.')
s=s.replace('input logic clk,power_reset,memory_ready,run_enable,','input logic clk,power_reset,memory_ready,run_enable,external_fault,')
s=s.replace('output logic setup_ready,output logic fault,output logic [7:0] board_metadata,','output logic setup_ready,asset_start_ready,game_reset_out,output logic fault,output logic [7:0] board_metadata,')
s=s.replace(' logic session_started,protocol_fault,run_d,prime_started;\n wire safe_start=asset_start&&memory_ready&&!session_started&&!power_reset;',' wire session_reset,parser_start,parser_abort,clear_start,prime_valid,game_reset;')
a=s.index(' assign fault=protocol_fault')
b=s.index(' expro02_pocket_asset_parser parser',a)
s=s[:a]+''' wire [7:0] prime_y=(video_rotate180^video_flip)?8'd223:8'd0;
 assign game_reset_out=game_reset;
 assign spr_req=core_spr_req&&sprite_allow&&!game_reset;
 expro02_pocket_session #(.IMAGE_WORDS({9'd0,FAMILY_IMAGE_WORDS})) session(
  .clk(clk),.power_reset(power_reset),.memory_ready(memory_ready),.run_enable(run_enable),.asset_start(asset_start),
  .transport_idle(transport_idle),.fill_busy(fill_busy),.hist_busy(hist_busy),.spr_busy(spr_busy),
  .dl_busy(dl_busy),.clear_busy(clear_busy),.stream_done(stream_done),.dl_complete(dl_complete),
  .clear_done(clear_done),.prime_ready(prime_ready),.dl_written(dl_written),.dl_accepted(dl_accepted),
  .parser_fault(parser_fault),.dl_fault(dl_overflow),.transport_fault(transport_fault||external_fault),.deadline_fault(deadline_fault),
  .asset_start_ready(asset_start_ready),.session_reset(session_reset),.parser_start(parser_start),.parser_abort(parser_abort),
  .clear_start(clear_start),.prime_valid(prime_valid),.setup_ready(setup_ready),.game_reset(game_reset),.fault(fault));
''' + s[b:]
s=s.replace('parser(.clk(clk),.reset(power_reset),.start(safe_start),','parser(.clk(clk),.reset(session_reset||parser_abort),.start(parser_start),')
s=s.replace('downloader(.clk(clk),.reset(power_reset),','downloader(.clk(clk),.reset(session_reset),')
s=s.replace('clear(.clk(clk),.reset(power_reset||safe_start),','clear(.clk(clk),.reset(session_reset),')
s=s.replace('owner(.clk(clk),.power_reset(power_reset),','owner(.clk(clk),.power_reset(session_reset),')
s=s.replace('memory_fabric(.clk(clk),.reset(power_reset),','memory_fabric(.clk(clk),.reset(session_reset),')
assert 'safe_start' not in s and 'session_started' not in s
f.write_text(s,encoding='utf-8')
p2=p/'verification/logical_board_p002_files.f'
lst=(p/'verification/logical_board_files.f').read_text().splitlines()
lst.insert(len(lst)-1,'rtl/expro02_pocket_session.sv')
p2.write_text('\n'.join(lst)+'\n',encoding='utf-8')
print('P002 board session integrated',len(lst),'files')
