# EXPRO-02 ROM Builder

Run BAZSET_EXPRO02_ROM_Builder.exe on Windows 10/11. It is a standalone native WinForms application; no Python runtime is required.

1. Choose one of the game/revision entries.
2. Select the required MAME ZIP or a folder containing your local MAME ZIPs. The builder searches only the exact ZIP names declared for the selected variant.
3. Choose the Pocket SD root or a staging folder. The destination is always Assets/expro02/common/<game title>.bin.
4. Select Verify & Build ROM. Each chip is matched by CRC, then the EXP2 header and exact output SHA-256 are checked.
5. Existing output with different bytes is never overwritten. Choose another output folder or remove the old file yourself after backing it up.

No network, ROM download or bundled game data is used. The builder contains only the MRA source recipes, metadata, CRCs and expected output hashes.
