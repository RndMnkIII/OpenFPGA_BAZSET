# Build

Quartus Prime 17.0 or later. Open `source/pocket/nintendovs.qpf` and compile. Reverse the bit order of each byte of the `.rbf` to make `bitstream.rbf_r`.
`source/upstream` is the MiSTer core at commit e8c48d7; the Pocket project uses the copy in `source/pocket/vendor/nintendovs`.
