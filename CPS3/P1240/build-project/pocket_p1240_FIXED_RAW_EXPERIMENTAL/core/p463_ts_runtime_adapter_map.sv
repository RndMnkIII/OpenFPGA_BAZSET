// Isolated adapter-compatible profile3 runtime mux. Does not contain the cache admission gate.
module p463_ts_runtime_adapter_map(
 input logic [1:0] profile,input logic pp_enable,hot_upper,
 input logic runtime_active,backend_req,backend_ready,backend_wr,fault,
 input logic [2:0] backend_owner,input logic [26:0] backend_addr,
 input logic [5:0] nbytes,
 input logic shadow_slot_valid,input logic [10:0] shadow_slot,shadow_slot_page,
 output logic mapped,shadow_required,phys_req,pair_physical,map_fault,
 output logic [1:0] phys_bank,output logic [25:0] phys_addr,
 output logic [10:0] shadow_page,output logic [11:0] shadow_offset
);
 logic ts_valid,old_valid,ts_shadow;
 logic [1:0] ts_bank,old_bank;
 logic [25:0] ts_addr,old_addr,actual_addr;
 logic pp_access_ok;
 p463_ts_runtime_map ts(.active(runtime_active&&profile==3&&(nbytes==16||nbytes==32)),.is_write(backend_wr),.owner(backend_owner),.addr(backend_addr),.nbytes,
  .shadow_slot_valid,.shadow_page_tag(shadow_slot_page),.shadow_slot,.valid(ts_valid),.shadow_required(ts_shadow),.bank(ts_bank),.paddr(ts_addr),.shadow_page,.shadow_offset);
 p025_multi_remap_compact old(.profile,.hot_layout(pp_enable),.hot_upper,.vaddr(backend_addr),.nbytes(nbytes[4:0]),.valid(old_valid),.bank(old_bank),.paddr(old_addr));
 always_comb begin
  mapped=profile==3?ts_valid:old_valid;
  phys_bank=profile==3?ts_bank:old_bank;
  actual_addr=profile==3?ts_addr:old_addr;
  shadow_required=profile==3&&ts_shadow;
  pp_access_ok=(backend_addr[26:24]!=3'd6)||(pp_enable&&backend_owner==3'd2&&!backend_wr&&(profile!=3||backend_addr<27'h6100000));
  // Original P462 bridge passes physical pair flag in address bit0; pair-capable owners only.
  pair_physical=(backend_owner==0||backend_owner==4)&&phys_bank==0&&!backend_addr[4]&&mapped;
  phys_addr={actual_addr[25:1],pair_physical};
  // The external gate arbitrates lookup; pending is not a fault. No valid request while epoch clearing.
  phys_req=backend_req&&runtime_active&&backend_ready&&mapped&&pp_access_ok&&!fault;
  map_fault=backend_req&&runtime_active&&backend_ready&&(!mapped||!pp_access_ok)&&!fault;
 end
endmodule
