# Kyugo Arcade Collection P001 — provenance
- Original arcade implementation: RodimusFVC / MiSTer-devel Arcade-KyuGo_MiSTer, commit b8616b9fb4bb2644db667774afdfc8bd4dcacf55, separately cloned in upstream/. No changes to its working tree.
- Private Pocket adaptation by BAZSET: proven Nintendo P008 APF shell, checked CRC ingress, per-ROM MRA recipe, native board interfaces, internal RAM reset on reload, per-game video rotations, remappable controls, audio mute and ramp, RGB444 resistor ladder.
- Original arcade ROMs assembled locally using checksum-verified MRA recipes; not in source. Private device-owner test only; public publication must not include ROM bytes.
- Original component notices: T80SV and AY8910SV retain their respective upstream BSD licences. Dispatcher retains its MIT notice; MAME driver is BSD-3-Clause. RodimusFVC granted blanket redistribution permission for the board and his components; terms in NOTICE.txt. APF source retains its Analogue terms. Public release authorized by BAZSET on 2026-12-15.
- Current validation documents and receipts live in verification/. Owner tested P001 successfully; full PCB parity and Dock/multiplayer separately unverified.
