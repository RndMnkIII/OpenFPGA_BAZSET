# P013 compile-phase-aware engineering timing proposal.
# APF defines the unchanged host/SPI reference clocks and PLL clocks first.
# MAP MUST be generic only; root's separately guarded fresh BASE diagnostic
# compares actual endpoint/clock/graph identities before ACTIVE native SDC.
# Missing selector must never cause a generic fallback under FIT/STA.
if {![info exists ::quartus(nameofexecutable)]} {error "P013 unknown timing tool context"}
switch -- $::quartus(nameofexecutable) {
    quartus_map {
        puts {P013_MAP_GENERIC_ONLY exact mapped binding deferred until fresh post-MAP review}
        derive_clock_uncertainty
    }
    quartus_fit -
    quartus_sta {
        source docs/SDRAM_p002_candidate.sdc
        source docs/PSRAM_bound.sdc.candidate
        source verification/p009_cdc_candidate.tcl
        source verification/p013_cdc_prospective.tcl
        source verification/MAPPED_CLOCK_NAMES_AND_CDC.tcl
        source verification/P019_RESET_SYNC.tcl
        derive_clock_uncertainty
    }
    default {error "P013 unsupported timing tool context $::quartus(nameofexecutable)"}
}
