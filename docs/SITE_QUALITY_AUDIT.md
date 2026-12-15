# BAZSET public catalogue quality audit

Audit date: December 13, 2026 (Winnipeg). This is a documentation and distribution audit, not a new FPGA gameplay qualification.

## Results

| Check | Result |
| --- | --- |
| Public Pocket projects / cards | 40 / 40 |
| Listed releases | 31 |
| Development, experimental or permission-pending projects | 9 |
| Released install ZIPs | 31/31 official openFPGA validator exit 0 |
| Existing experimental install ZIPs (CPS III, Gals Panic II) | 2/2 validator exit 0; still experimental |
| Pocket marquee bitmaps (released ZIPs) | 31/31 exact 521 x 165 grayscale preview parity |
| Archival image references moved to repository-hosted assets | 114 |
| Additional reference gameplay images for sparse pages | 8 |
| Game information dialogs with formerly hidden later additions | 14 repaired |
| Catalogue / guide local link and image validation | 0 errors |
| Native Windows ROM Builder included in released ZIPs | 31/31 after Gorf update |
| Game ROM payloads in released and preview ZIPs | None detected; MRA recipe metadata is not ROM data |

## Changes made

- Replaced fragile archival image hotlinks with verified local WebP copies, preserving original source URLs in the artwork source register. The dead Atomic Robo-Kid reference was replaced with a genuine MAME reference.
- Added locally served arcade gameplay references for Dyger, Wizard of Wor, Mysterious Stones, Galaxian Hardware, Kyugo and Qix. These are arcade reference images, not claims of Pocket capture.
- Repaired the game information dialog content for Asuka, Blood Warrior, Bonze Adventure, Dyger, Great 1000 Miles Rally 2, Irem M62, Nintendo 8080, Sega System 1/2, Sega System E, Seicross, Sunsoft, Taito F2, UPL and Seta 68K.
- Added a common release / setup or project reference section to every website card. Version strings derive from public package metadata; existing limitations remain explicit.
- Removed a private-repository link from the public Sega System 1/2 game guide and fixed duplicated Gals Panic II warning text.
- Gorf's new native Windows builder matches both original Python outputs byte-for-byte, passes GUI smoke and wrong-input rejection checks, with the same tested FPGA bitstream and original APF payloads. Program 1 remains builder-verified only. The ZIP has an Assets folder and no ROM data.
- Added an automated local link, artwork and game-dialog validation step in the existing GitHub Actions quality gate.

## External links

External sources are kept for credits, hardware history, community posts and original artwork provenance. Some platforms (including Patreon and arcade-history sites) reject automated access; a 403 is not evidence that a human-facing page is dead. All game artwork used inline is repository-hosted; static Shields badges are the only external images permitted by the audit script. The ownership of original artwork remains with the rights holders.

## Reproduce

Run from the repository root:

- python tools/sort_arcade_catalogue.py --check
- python tools/audit_public_site.py

These checks do not replace game-specific ROM conversion tests, private hardware validation or permission checks.

## Deployment verification

- GitHub Actions catalogue check and GitHub Pages deployment both succeeded for commit 5150ab3.
- Live website: 40 project cards, 40 common setup/project panels, 194 of 194 unique HTML image/style/script asset requests succeeded.
- Browser QA: desktop 1365 px and mobile 390 px have no horizontal overflow. Release filter returns 31 cards. Search finds Maze of Flott, Astro Flash, Spartan X, Oedo Fight, Kaiketsu Yanchamaru and Wizard of Wor in the correct cores. Asuka game-info dialog displays Maze of Flott and the new ROM Builder content.
- All 31 released core IDs have matching records in the public openFPGA Library. Wizard of Wor submission #2335 is closed and its platform/card is indexed.
- MiSTer distribution: 99 MRA definitions and 76 RBF files are present in the downloader index; all 99 MRA files now parse after removing a stray XML comment terminator in Pushman. Existing RBF files and ROM recipes were not changed. The MiSTer README links to the actual BAZSET downloader rather than the generic template. Qix and Kyugo placeholder pages have updated artwork and full guide links; permission holds remain intact.
