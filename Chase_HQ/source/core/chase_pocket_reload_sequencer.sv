// Isolated reload sequencer. Memory controller cold reset and APF ordinary
// host_run commands are separate. Cold reset is coordinated by parent shell.
// All game/loader/memory ports except host_run_async/host_fault_async are
// synchronous to sys_clk. Host outputs synchronize independent stable levels.
module chase_pocket_reload_sequencer(
 input wire sys_clk,host_clk,cold_reset_sys,cold_reset_host,
 input wire mem_initialized,mem_fault,runtime_drained,runtime_quiesced,
 input wire p0_idle,
 input wire host_run_async,host_fault_async,
 input wire loader_game_ready,loader_session_fault,
 input wire loader_download,loader_wr,
 input wire game_ioctl_wait,
 output wire game_release,runtime_quiesce,runtime_clients_reset,
 output wire safe_ioctl_download,safe_ioctl_wr,loader_ioctl_wait,
 output wire boot_ready_host,load_admit_host,
 output wire load_path_open_sys
);
 // The game remains released while draining controller's already accepted
 // runtime transfer. Unscheduled requests are canceled only by game reset.
 // Actual runtime reset assertion precedes permit to rephase ACKs by two
 // sys clocks, preserving the last real response and no false ACK to live client.
 localparam [2:0] COLD_GUARD=0,HOLD=1,RUN=2,DRAIN=3,RESET_GUARD=4;
 reg [2:0] state;
 reg [1:0] guard;
 reg load_path_open;
 (* async_reg="true" *) reg [1:0] host_run_sync,host_fault_sync;
 (* async_reg="true" *) reg [1:0] boot_sync,admit_sync;
 wire stop= !host_run_sync[1] || host_fault_sync[1] || loader_session_fault ||
            mem_fault || !mem_initialized || loader_download;
 wire held=state==HOLD;
 assign game_release=!cold_reset_sys&&(state==RUN||state==DRAIN);
 assign runtime_quiesce=cold_reset_sys||state!=RUN;
 assign runtime_clients_reset=!cold_reset_sys&&held;
 // Latch loading access only after reset phases reconcile. Hold through
 // individual p0 write waits (never gate download based on current p0_idle).
 assign load_path_open_sys=!cold_reset_sys&&held&&load_path_open&&mem_initialized&&!mem_fault;
 assign safe_ioctl_download=load_path_open_sys&&loader_download;
 assign safe_ioctl_wr=load_path_open_sys&&loader_download&&loader_wr;
 // Do not acknowledge byte ingress before both game reset and memory
 // admission; once open, preserve actual game port0 backpressure.
 assign loader_ioctl_wait=!load_path_open_sys||game_ioctl_wait;
 // APF boot-ready is physical-init status, not runtime admission or reset.
 assign boot_ready_host=boot_sync[1]&&!cold_reset_host;
 assign load_admit_host=admit_sync[1]&&!cold_reset_host;
 // Source-domain registers: no combinational logic feeds a synchronizer.
 reg load_admit_sys=0,host_fault_src=0;
 always @(posedge sys_clk)load_admit_sys<=load_path_open_sys&&!host_run_sync[1];
 always @(posedge host_clk)host_fault_src<=!cold_reset_host&&host_fault_async;
 always @(posedge host_clk)begin
  if(cold_reset_host)begin boot_sync<=0;admit_sync<=0;end
  else begin boot_sync<={boot_sync[0],mem_initialized};admit_sync<={admit_sync[0],load_admit_sys};end
 end
 always @(posedge sys_clk)begin
  if(cold_reset_sys)begin state<=COLD_GUARD;guard<=0;load_path_open<=0;host_run_sync<=0;host_fault_sync<=0;end
  else begin
   host_run_sync<={host_run_sync[0],host_run_async};
   host_fault_sync<={host_fault_sync[0],host_fault_src};
   case(state)
    COLD_GUARD,RESET_GUARD:begin
     load_path_open<=0;
     if(guard==2)begin state<=HOLD;guard<=0;end
     else guard<=guard+1'b1;
    end
    HOLD:begin
     if(mem_fault||!mem_initialized)load_path_open<=0;
     else if(runtime_quiesced&&p0_idle)load_path_open<=1;
     // Host/session fault is a reason not to run; it must not deadlock
     // authorized reload (the next rearm clears P004 session faults).
     if(load_path_open_sys&&host_run_sync[1]&&loader_game_ready&&
        !loader_download&&!loader_session_fault&&!host_fault_sync[1]&&
        !game_ioctl_wait&&p0_idle&&runtime_quiesced)begin
       state<=RUN;load_path_open<=0;
     end
    end
    RUN:if(stop)begin state<=DRAIN;load_path_open<=0;end
    DRAIN:if(runtime_drained)begin state<=RESET_GUARD;guard<=0;end
    default:begin state<=COLD_GUARD;guard<=0;load_path_open<=0;end
   endcase
  end
 end
endmodule
