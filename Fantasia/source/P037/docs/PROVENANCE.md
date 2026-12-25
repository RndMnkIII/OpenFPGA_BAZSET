# Provenance and scope

Owner requested the Pocket port Dec 16, 2026 and authorized GPLv3 for BAZSET core modifications in B96. B96 seed17 exact public-ready archive source is preserved read-only by convention, verified against its archive SHA-256 and exact source lock. The owner tested earlier seed13 placement; seed17 passed native and independent timing closure, not yet hardware tested. Game ROMs are not copied.

Core gameplay HDL is BAZSET-owned source and fx68k (Jorge Cwik, GPLv3); retain original file notices. Official Analogue APF physical shell reference is copied from the local Qix P036 owner test framework; preserve its original APF/EULA notices and applicable MIT/GPL terms; no Qix game code is copied. Intel-generated IP retains its original conditions. Reference-only MiSTer platform files, HPS/HDMI/scaler, and unused overlay font are not intended to enter the Pocket compiled design. The historical overlay font generator is unavailable; exclude it from the candidate. A retained-source attribution and license audit must precede any final build/package; no third-party contact or public upload authorized.

Only new BAZSET platform-neutral adapters are implemented in P001/rtl. No game ROM bytes, new artwork, or third-party donor game cores are included.
