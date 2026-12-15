// Generated; slot size includes 2-byte mode and four bytes per region.
function valid_container_size(input [31:0] size);
begin case(size)
32'd983058: valid_container_size=1;
32'd1245206: valid_container_size=1;
32'd1507346: valid_container_size=1;
32'd1769490: valid_container_size=1;
32'd2686998: valid_container_size=1;
32'd2687002: valid_container_size=1;
32'd3211290: valid_container_size=1;
32'd3735578: valid_container_size=1;
32'd3735582: valid_container_size=1;
32'd3997718: valid_container_size=1;
32'd4259862: valid_container_size=1;
32'd4259866: valid_container_size=1;
32'd4587546: valid_container_size=1;
32'd4784150: valid_container_size=1;
32'd5308438: valid_container_size=1;
32'd5308442: valid_container_size=1;
32'd5636122: valid_container_size=1;
32'd5832726: valid_container_size=1;
32'd5832730: valid_container_size=1;
32'd12124186: valid_container_size=1;
default: valid_container_size=0; endcase end endfunction
