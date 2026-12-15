# P002 development qualification

This public source snapshot includes original generic platform verification modules, testbenches and branding staging only. No original arcade game or chip ROM data, donor framework implementation, compiled core or installable ZIP is included.

## Completed checks
- 59/59 synthetic Python regressions (video, audio, controller, asset and package validation).
- Icarus Verilog generic asset-load/reset fixture and dual-clock word-store: passed.
- Generic one-slot adapter: passed four bridge/core clock ratios.
- Generic two-slot barrier: passed four clock ratios, including unequal asset lengths.
- One- and two-slot host-command integration harness: passed both endian modes on the developer's local APF command-handler RTL, using a behavioral data-table stub.
- BAZSET icon and platform artwork match approved source byte-for-byte; About text verified.

## Reproduction
From the verification directory, run `python -B -m unittest discover -v`. For HDL fixture tests, use Icarus Verilog in SystemVerilog mode, selecting each testbench top. The host-command integration tests require a compatible, separately available Analogue APF command handler, common synchronization module and data-table simulation model; those donor files are not redistributed here.

## Release gates
Actual hardware integration, authorized data loading, clock/reset constraints, video/audio/input qualification, fitting, timing closure, on-device testing, exact package and official validator checks are outstanding. The first compiled RBF is a release candidate, not an automatic public release. No game ROMs or uncertain-provenance embedded data will be distributed. Full author and upstream credits are in the project README.

## P003 repeatable regression

The new verification/run_platform_verification.py runner completed 29/29 compile/test checks on the developer PC, including 59 Python unit tests and 14 separate HDL simulations. Actual APF host-command checks require the separately installed donor RTL; no game data or donor code is distributed.

## P004 offline asset-builder development

67/67 synthetic Python regressions, 14 HDL simulations and 29/29 compile/test checks passed. The generic offline backend accepts only local user-supplied data with a trusted manifest; hashes and sizes are validated and existing output is never overwritten. No game-specific data or manifest is included. See [source review and qualification](P004_QUALIFICATION.md). Actual arcade hardware integration and release checks remain outstanding.

## P005 provenance checkpoint

Pinned the source revision, traced the eight unmarked hardware modules to earliest observed commits, and matched 16 Votrax-related source blobs against their upstream equivalents. The mathematical coefficient tables are distinct from the original phoneme ROM data. The [provenance report](P005_PROVENANCE.md) records remaining licensing questions; no hardware integration or release qualification is claimed.

## P006 platform robustness

138/138 Python tests, 22/22 HDL simulations and 45/45 compile/test checks passed on the developer PC. A previously lost rapid-reset restart was reproduced and corrected in the generic adapter; further reset/reload, external-data, package, video/audio and controller tests passed. Ten distinct agents participated in concurrency-limited waves. See [P006 qualification](P006_QUALIFICATION.md). Source licensing enquiries, actual game hardware integration, fitting, timing closure and physical validation remain outstanding.

## P007 minimum configuration

Dependency audit and original generic byte-lane memory primitive: four added HDL simulations passed. 138/138 Python tests, 26/26 HDL simulations, 53/53 compile/test checks. See [P007 minimum configuration and memory verification](P007_MINIMUM_CONFIGURATION.md). No actual arcade RTL integration, block RAM mapping or physical gameplay qualification; licensing enquiries still pending.

## P008 actual APF host-command stress

A two-slot rapid reset/restart and cancellation stress test reproduced the pre-P006 failure using the actual locally installed host-command RTL. Current adapter passed all four deliberately slow core-clock/byte-order cases; 138 Python tests, 30 HDL simulations and 61/61 checks passed. See [P008 stress qualification](P008_HOST_COMMAND_STRESS.md). No integrated arcade hardware or playable core; permissions and physical timing remain outstanding.

## P008 hold checkpoint — 2026-12-10

138/138 synthetic Python tests, 30/30 HDL simulations and 61/61 compile/test checks remain the latest verified baseline. See [essential hardware provenance follow-up](P008_ESSENTIAL_PROVENANCE_FOLLOWUP.md). The required pattern processor has no explicit licence notice in the examined source history; no independently licensed replacement has been established. The [Astrocade enquiry #32](https://github.com/MiSTer-devel/Arcade-Astrocade_MiSTer/issues/32) and [Votrax enquiry #4](https://github.com/shufps/votrax-sc01a-vhdl/issues/4) remain open, awaiting clarification. Development is paused at this checkpoint rather than running further low-value generic tests or unqualified compilation. No playable core or installable package is available.


## 2026-12-11: B02 / version 1.1.0 release

P016 independent SC-01 speech implementation passed simulation, fit and timing checks, and the owner confirmed it working on Pocket. The public ZIP retains the tested FPGA image and omits all original ROM data. The new 33,280-byte asset must be rebuilt. See [P016 qualification](P016_QUALIFICATION.md) and [build instructions](BUILD.md). Historical B01 permission checkpoints remain as recorded; they do not block this independent implementation.
