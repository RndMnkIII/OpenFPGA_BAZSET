# TV80 IR writes under ClkEn (tv80_core.v:410); register-bank writes use
# that same ClkEn through CEN (tv80_core.v:1019, tv80_reg.v:53).
# Target oscillator is 96MHz * 105/2816, minimum CE gap 26 clocks.
# Use only TWO clocks here; do not relax bus/mailbox, IRQ inputs or other
# fabric-clock sound paths. Both register-bank lanes share this write enable.
set zt_z80_ir_regs [get_registers -nowarn {*|tv80_core:i_tv80_core|IR[*]*}]
set zt_z80_bank_regs [get_registers -nowarn {*|tv80_core:i_tv80_core|tv80_reg:i_reg|RegsH* *|tv80_core:i_tv80_core|tv80_reg:i_reg|RegsL*}]
if {[get_collection_size $zt_z80_ir_regs] < 8 || [get_collection_size $zt_z80_bank_regs] < 64} {
    error "ZeroTeam TV80 IR/register-bank timing scope is missing."
}
post_message "ZeroTeam TV80 IR/bank scopes: [get_collection_size $zt_z80_ir_regs]/[get_collection_size $zt_z80_bank_regs] registers"
set_multicycle_path -setup 2 -from $zt_z80_ir_regs -to $zt_z80_bank_regs
set_multicycle_path -hold 1 -from $zt_z80_ir_regs -to $zt_z80_bank_regs

# Additional TV80 core state writes in explicit ClkEn/cen commit branches.
# All normal clocked writes were enumerated from those branches; the core has
# no falling-clock processes. Keep fast external interfaces outside this scope.
set zt_z80_ce_names {
    A
    ACC
    ALU_Op_r
    Alternate
    Ap
    Arith16_r
    Auto_Wait_t1
    Auto_Wait_t2
    BTR_r
    BusA
    BusAck
    BusB
    BusReq_s
    F
    Fp
    Halt_FF
    I
    INT_s
    IR
    ISet
    IStatus
    IncDecZ
    IntCycle
    IntE_FF1
    IntE_FF2
    NMICycle
    NMI_s
    No_BTR
    Oldnmi_n
    PC
    Pre_XY_F_M
    PreserveC_r
    R
    Read_To_Reg_r
    RegAddrA_r
    RegAddrB_r
    RegAddrC
    RegBusA_r
    SP
    Save_ALU_r
    TmpAddr
    XY_Ind
    XY_State
    Z16_r
    dout
    m1_n
    mcycle
    mcycles
    rfsh_n
    tstate
}
set zt_z80_ce_patterns {}
foreach zt_reg $zt_z80_ce_names {
    lappend zt_z80_ce_patterns [format {*|tv80_core:i_tv80_core|%s} $zt_reg]
    lappend zt_z80_ce_patterns [format {*|tv80_core:i_tv80_core|%s[*]*} $zt_reg]
    lappend zt_z80_ce_patterns [format {*|tv80_core:i_tv80_core|%s~*} $zt_reg]
}
set zt_z80_ce_regs [get_registers -nowarn $zt_z80_ce_patterns]
if {[get_collection_size $zt_z80_ce_regs] < 64} {
    error "ZeroTeam TV80 shared-enable state scope is missing."
}
post_message "ZeroTeam TV80 shared-CE scope: [get_collection_size $zt_z80_ce_regs] registers"
foreach zt_z80_group [list $zt_z80_ce_regs $zt_z80_bank_regs] {
    foreach zt_z80_other [list $zt_z80_ce_regs $zt_z80_bank_regs] {
        set_multicycle_path -setup 2 -from $zt_z80_group -to $zt_z80_other
        set_multicycle_path -hold 1 -from $zt_z80_group -to $zt_z80_other
    }
}

