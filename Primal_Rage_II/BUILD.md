# Build

Quartus Prime Lite 17.0.2, device Cyclone V 5CEBA4F23C8.

Open `source/P083/build-project/ap_core.qpf` and compile. Keep the folder layout inside `source/`; the
project uses relative paths. Reverse the bit order of each byte of the compressed `.rbf` to make `bitstream.rbf_r`.

The shipped bitstream is build P083, seed 7: all timing checks met, worst slack +0.049 ns,
18,030 of 18,480 ALMs, 308 of 308 M10K. A rebuild from this published folder layout has not been tried.

ROM Builder: run `tools/build.ps1` on Windows (.NET Framework C# compiler).
