# COP FSM commits at ce_cop, a reset-initialized divide-by-two toggle
# (Raiden2_cop3.sv:355..358,1623..1693). Only registers assigned in the
# ce_cop branch are listed: trigger latches/cache/DDR/CPU bus stay single-cycle.
# cop_status is deliberately excluded: bit 1 is written by the fast CPU bus.
set zt_cop_ce_names {
    abs_x_r
    abs_y_r
    ang62_l
    atan_src_r2
    coll_allow_swap
    coll_max
    coll_min
    cop_angle
    cop_bank_byte
    cop_bank_wr
    cop_dist
    cop_hit_status
    cop_hit_val
    cop_hit_val_stat
    cop_rom_addr
    cop_rom_req
    cordic_i
    cordic_x
    cordic_y
    cordic_z
    dde5_dir
    dde5_div
    dde5_neg
    dde5_offs
    div_den
    div_i
    div_num
    div_q
    div_r
    dma_cnt
    dma_copy80
    dma_copy_gen
    dma_dst
    dma_dst_abs
    dma_mode_lat
    dma_pal_addr
    dma_pal_stage_we
    dma_pal_wdata
    dma_pal_we
    dma_ram_addr
    dma_ram_be
    dma_ram_wdata
    dma_ram_we
    dma_spr_we
    dma_src
    dma_src_byte
    dma_vram_addr
    dma_vram_wdata
    dma_vram_we
    fade_fb_c
    fade_fb_t
    fade_fg_c
    fade_fg_t
    fade_fr_c
    fade_fr_t
    fade_nofade
    fade_out_val
    fade_paldata
    fade_pure
    fade_tgtdata
    fsm
    hb_adr2
    hb_axis3
    hb_dx
    hb_ptr_addr
    hb_size
    latch_dx
    latch_dy
    macro_offset
    math_dx
    math_dy
    mul_acc
    mul_dst_off
    mul_dst_reg
    mul_i
    mul_md
    mul_mr
    mul_off4
    mul_org
    mul_src_off
    mul_src_reg
    mul_sub_org
    sd
    sort_do_swap
    sort_i
    sort_j
    sort_key
    sort_key_a
    sort_key_b
    sort_pass
    sort_swapped
    sort_val
    sort_val_a
    sort_val_b
    sp_flag
    sp_h1
    sp_h2
    sp_px
    sp_py
    sp_src
    sp_visible
    sp_x
    sp_y
    spr_dma_rel_x
    spr_dma_rel_y
    spr_dst1
    spr_info_l
    spr_rom_lat
    spr_src_is_rom
    sqrt_acc
    sqrt_i
    sqrt_radsh
    sqrt_rem34
    tmp32_a
    tmp32_b
    tmp_hi
    tmp_lo
    x_clip_r

}
set zt_cop_ce_patterns {}
foreach zt_reg $zt_cop_ce_names {
    lappend zt_cop_ce_patterns [format {*|Raiden2_cop3:u_cop3|%s} $zt_reg]
    lappend zt_cop_ce_patterns [format {*|Raiden2_cop3:u_cop3|%s[*]*} $zt_reg]
    lappend zt_cop_ce_patterns [format {*|Raiden2_cop3:u_cop3|%s~*} $zt_reg]
}
set zt_cop_ce_regs [get_registers -nowarn $zt_cop_ce_patterns]
if {[get_collection_size $zt_cop_ce_regs] < 100} {
    error "ZeroTeam COP CE timing scope is missing; do not accept this netlist."
}
post_message "ZeroTeam COP CE timing scope: [get_collection_size $zt_cop_ce_regs] registers"
set_multicycle_path -setup 2 -from $zt_cop_ce_regs -to $zt_cop_ce_regs
set_multicycle_path -hold 1 -from $zt_cop_ce_regs -to $zt_cop_ce_regs

