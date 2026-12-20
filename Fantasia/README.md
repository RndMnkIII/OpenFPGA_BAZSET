# Fantasia / EXPRO-02 — Analogue Pocket

**Project status: awaiting release-clearance review.**

Barry has identified the local P037 PSRAM row-map build as the intended V1 candidate. This page is a status notice only; it is not a downloadable release and does not claim hardware qualification.

## Release status

- P037 is retained locally as the owner-designated candidate.
- No game ROMs are included in any public artifact.
- The current owner-local archive contains game ROM payloads and is not distributable.
- The public source/bitstream permission audit is not yet complete. The retained-source record identifies the Analogue APF shell/EULA and Intel-generated IP as requiring explicit terms review before redistribution.
- The Pocket asset builder emits a custom EXP2 container (16-byte header plus a fixed 0xB00000-byte payload). A conventional MRA recipe has not been qualified as a byte-identical replacement; users must not treat the reference B96 MRA files as ready-to-install Pocket recipes.
- The ROM Builder and install metadata still require final public-package qualification.

## Intended V1 contents

Subject to release clearance and validation, the package is intended to include the Pocket core files, ROM-free metadata, a local-only ROM Builder, MRA guidance (including an explicit unsupported-format notice where direct MRA assembly cannot be proven), installation documentation, and checksums.

Users must provide their own lawfully obtained ROM archives. No ROM downloads or ROM-bearing packages will be provided.

## Important

**There is no public download yet. Do not install or use this status page as a release announcement.** A release will be published only after retained-source licensing, package integrity, MRA/builder parity, and the applicable Pocket validation gates are completed.

BAZSET — Happy Gaming!
