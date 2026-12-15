# BAZSET Pocket arcade marquee artwork standard

**Owner-approved reference: marquee preview version 2 (December 2026).**

## Visual direction

- Use authentic arcade cabinet marquee imagery and original game lettering. A source scan or archived original artwork is preferred to new design. Do not invent or AI-redraw game logos, characters, or artwork.
- Full-width clean marquee composition wherever a suitable horizontal original exists. B.Rap Boys, Gorf and Turtle Ship are the visual benchmarks.
- No BAZSET logo, branding overlay, border, flyer collage, or generic split flyer/title-screen layout in a platform marquee. This does not remove the separate core author icon or About branding.
- Where a good wide cabinet marquee is unavailable or the owner prefers the logo only, use a high-resolution genuine game logo centred on a clean black background (Pack 'n Bang Bang and Bonze Adventure are approved examples). Keep lettering legible and preserve the source design; no extraneous words.
- Arcade Multi platforms should use their genuine manufacturer or system marks and concise platform wording, not the marquee of only one supported game as a substitute for the system.
- Convert to well-balanced, high-contrast grayscale. Preserve the complete title and key imagery; allow only modest resizing to fit, with no awkward clipping or padding. Verify native-size appearance; collection-matching authentic grayscale title artwork has standing owner approval (2026-12-12), so request separate approval only for deviations or unclear source permission.
- Document original artwork source URL and preserve the rights holders' attribution.

## Technical format and release gate

- Approved PNG source: **521 x 165**, single-channel 8-bit grayscale. Canonical approved PNG and corresponding binary are in `docs/assets/marquees/`, keyed by the exact APF platform ID. See `manifest.json` for the source and release hashes.
- Include the corresponding **171,930-byte** platform art in each ROM-free installation archive at `Platforms/_images/<platform_id>.bin`, exactly matching the first platform ID in the core's `core.json`. This is separate from `Cores/<core_id>/icon.bin` (author icon).
- Encoding: rotate the approved PNG 90 degrees counterclockwise, invert each 8-bit brightness value (255 - pixel), and serialize as a little-endian signed 16-bit integer per pixel. The inverse (unpack, invert, rotate clockwise) must match the PNG pixel-for-pixel.
- Every release pack must contain this binary, its corresponding platform JSON, and core JSON with the matching platform ID. Missing platform artwork must fail packaging qualification.
- For artwork-only updates preserve existing FPGA bitstream, loader, assets, ROM builder, menu metadata and every other ZIP member byte-for-byte. Verify ZIP CRCs and all non-art entry SHA-256 hashes; refresh the release ZIP checksum and keep prior engineering/hardware qualification distinct from the art-only verification.
- Commit the updated package at its existing path: the openFPGA Library importer follows repository-file commit URLs and generates its own platform PNG from the binary. No FPGA recompilation is needed.

## Owner refinement (December 12, 2026)

Default to the collection-matching clean monochrome genuine title-logo layout on black for new Pocket releases. Do not use a full original arcade marquee when it conflicts with this style. Preserve the authentic lettering; use source scans rather than redrawing or inventing game logos. Require the same native-size visual and encoding checks; matching artwork has standing owner approval.
