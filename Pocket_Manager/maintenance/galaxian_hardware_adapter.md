# Galaxian Hardware 1.0.0

Common-mode adapter for existing live-catalogue clients. Compile adapter_wrappers/galaxian_hardware.cs using .NET Framework csc.exe with /target:exe /platform:x64 /optimize+ /resource:BAZSET_Galaxian_Hardware_ROM_Builder.exe,builder.exe. Embedded builder is the exact released Windows GUI executable. Adapter selects set ID and writes the canonical title to Assets/galaxianhw/common. All 23 conversions compared to owner-tested P117 payload hashes; empty archive folder rejected. No ROMs are bundled.
