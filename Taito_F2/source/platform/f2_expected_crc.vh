// CRC32 of exact MRA stream; metadata only, no game payload.
function valid_stream_crc(input [7:0] mode,input [31:0] crc);
begin case({mode,crc})
40'h0debf2370d: valid_stream_crc=1;
40'h04de1c7688: valid_stream_crc=1;
40'h1a239ce161: valid_stream_crc=1;
40'h1658985cb9: valid_stream_crc=1;
40'h17eda084b7: valid_stream_crc=1;
40'h01de111ae4: valid_stream_crc=1;
40'h1bcf538a6b: valid_stream_crc=1;
40'h0c0986766e: valid_stream_crc=1;
40'h006e7b6f61: valid_stream_crc=1;
40'h0cb2c580b7: valid_stream_crc=1;
40'h0affab3bb2: valid_stream_crc=1;
40'h09643e7cd6: valid_stream_crc=1;
40'h068802b054: valid_stream_crc=1;
40'h02927e0ac8: valid_stream_crc=1;
40'h13351ae182: valid_stream_crc=1;
40'h1246d292dc: valid_stream_crc=1;
40'h144084b62d: valid_stream_crc=1;
40'h1902592927: valid_stream_crc=1;
40'h0771855ee5: valid_stream_crc=1;
40'h18375a6f5d: valid_stream_crc=1;
40'h11e80eaaac: valid_stream_crc=1;
40'h05976ca017: valid_stream_crc=1;
40'h1017c70d96: valid_stream_crc=1;
40'h0805f98d77: valid_stream_crc=1;
40'h0f268f5038: valid_stream_crc=1;
40'h03981086e1: valid_stream_crc=1;
default: valid_stream_crc=0; endcase end endfunction
