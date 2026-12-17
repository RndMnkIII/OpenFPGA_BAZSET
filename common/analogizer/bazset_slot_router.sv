// SPDX-License-Identifier: GPL-3.0-or-later
// Modified 2026-12-17 by Javier (RndMnkIII): new file. Analogizer support only; core logic unchanged. See Analogizer.md.
//
// BAZSET OpenFPGA collection - common Analogizer integration layer.
//
// Data slot write-request router, the same three lines that bazset_analogizer carries inside it, for the cores whose
// APF shell wires core_bridge_cmd to the game loader several modules below core_top (Qix, Seicross). There the
// generator (tools/analogizer_ci/apply_analogizer.py, "slot_router": "external") puts this module between
// core_bridge_cmd and the author's loader, and ties the router ports of bazset_analogizer off.
//
//   * A request for the configuration slot (analogizer.bin, data.json id 10) is answered here (ack and ok follow the
//     request) and is never forwarded: the BAZSET loaders accept only their own slot ids (slot_ok = 0 otherwise) and
//     would abort the boot. The configuration data itself arrives as bridge writes and is stored by bazset_analogizer.
//   * Every other slot goes through untouched.
//
`default_nettype none

module bazset_slot_router #(
    parameter [15:0] CONFIG_SLOT_ID = 16'd10          // data.json id of analogizer.bin (same as bazset_analogizer)
)(
    input  wire        slot_req,                      // dataslot_requestwrite from core_bridge_cmd
    input  wire [15:0] slot_id,                       // dataslot_requestwrite_id
    output wire        core_slot_req,                 // request forwarded to the game loader
    input  wire        core_slot_ack,                 // game loader answer
    input  wire        core_slot_ok,
    output wire        slot_ack,                      // answer to core_bridge_cmd
    output wire        slot_ok
);

wire cfg_slot = (slot_id == CONFIG_SLOT_ID);

assign core_slot_req = slot_req & ~cfg_slot;
assign slot_ack      = cfg_slot ? slot_req : core_slot_ack;
assign slot_ok       = cfg_slot ? slot_req : core_slot_ok;

endmodule

`default_nettype wire
