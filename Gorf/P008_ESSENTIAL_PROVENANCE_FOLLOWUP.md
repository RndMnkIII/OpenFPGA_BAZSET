# P008 follow-up: essential hardware provenance and development hold

Date: 2026-12-10

## Upstream clarification

- [Astrocade hardware licence scope — #32](https://github.com/MiSTer-devel/Arcade-Astrocade_MiSTer/issues/32)
- [Votrax speech hardware licence scope — #4](https://github.com/shufps/votrax-sc01a-vhdl/issues/4)

Both enquiries were open and unanswered when checked on 2026-12-10. Michael Coates's [2023 article](https://macros-arcade.com/2023/03/18/bally-astrocade-interface-for-mister/) describes extending the earlier console implementation with additional arcade hardware. This corroborates attribution and the choice of upstream contact, but is not a specific redistribution grant.

## Essential pattern processor history

The source `rtl/bally_pattern.vhd` was reviewed at the following public revisions:

| Revision | Blob SHA | Observation |
| --- | --- | --- |
| `34b8daa062968cd9d879e76faa8fce933c3970c6` (2020-03-30) | `7bf129c3845c625a393f480cc26666a18f7b4492` | No explicit licence notice located |
| `f7040229f513b62ffff346edadb091339cfed137` (2020-04-06) | `bf6e4e1f446f5e2cae5218afc68a3da365026d83` | No explicit licence notice located |
| `cf6ae647ddef184a5fddfa41268b184ff688cca5` (2020-10-09) | Same as April revision | No explicit licence notice located |
| `c56e5bd3b592ddcaf8283b3d7443f66f900881cc` (current pinned arcade source) | Same as April revision | No explicit licence notice located |

The absence of an explicit header does not establish that permission is withheld. Older source revisions do not resolve the licence ambiguity, and no independently licensed alternative was established in this review. Removing optional cabinet lamps and speech audio would not eliminate the essential pattern processor dependency. Speech status is also CPU-visible, so a speech-free configuration requires verification rather than an arbitrary stub.

## Verified checkpoint and next milestone

P008 remains the latest preserved platform qualification: **138/138 Python tests, 30/30 HDL simulations, 61/61 compile/test checks**. These are synthetic platform tests, not game boot or gameplay qualification.

Development is paused while the upstream licensing enquiries are pending. The next milestone is lawful integration of the essential existing hardware, followed by simulation, fitting/timing closure, on-device testing, and packaging. Original game and speech ROM data will remain external and user-supplied. No upstream arcade RTL, donor framework, original ROM data, usable RBF or installable ZIP is included in this snapshot.
