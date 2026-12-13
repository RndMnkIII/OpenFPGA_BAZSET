# SPDX-License-Identifier: BSD-3-Clause
# Hardware decode algorithm by Nicola Salmoria and David Widel (MAME).
# Generate a ROM-independent MC8123 translation table from the pinned reference.
from pathlib import Path
import re
root=Path(__file__).resolve().parent.parent
src=(root/"reference/mc8123.cpp").read_text()
start=src.index("u8 mc8123_device::decrypt_type0")
end=src.index("u8 mc8123_device::decrypt(offs_t")
body=src[start:end].replace("mc8123_device::","")
head=r'''
// SPDX-License-Identifier: BSD-3-Clause
// Copyright Nicola Salmoria, David Widel.
// Extracted from MAME mc8123.cpp; no game ROM data.
#include <cstdint>
#include <cstdio>
using u8=uint8_t;
template<typename T> constexpr unsigned BIT(T x,unsigned n){return (x>>n)&1;}
template <typename T> constexpr u8 BITS(T b) { return u8(1) << b; }
template <typename T, typename... U> constexpr u8 BITS(T b, U... c) { return (u8(1) << b) | BITS(c...); }
template<unsigned N,typename T,typename... U> constexpr unsigned bitswap(T val,U... args){
 unsigned result=0; ((result=(result<<1)|BIT(val,args)),...);return result;
}
'''
tail=r'''
int main(int argc,char **argv){
 if(argc!=2)return 2;
 FILE *f=fopen(argv[1],"wb");if(!f)return 3;
 for(unsigned op=0;op<2;++op)for(unsigned key=0;key<256;++key)
 for(unsigned byte=0;byte<256;++byte) fputc(decrypt_internal(byte,key,op!=0),f);
 return fclose(f)!=0;
}
'''
(root/"tools/mc8123_tablegen.cpp").write_text(head+body+tail)
