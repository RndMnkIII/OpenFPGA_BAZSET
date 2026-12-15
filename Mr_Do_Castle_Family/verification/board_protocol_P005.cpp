#include "Vfamily_board_adapter.h"
#include "verilated.h"
#include <cstdint>
#include <cstdio>
#include <fstream>
#include <iterator>
#include <vector>
static void step(Vfamily_board_adapter& t){t.clk=0;t.eval();t.clk=1;t.eval();}
double sc_time_stamp(){return 0.0;}
int main(int argc,char**argv){
 if(argc!=3)return 10; int target=std::atoi(argv[2]);
 std::ifstream f(argv[1],std::ios::binary);
 std::vector<uint8_t> b((std::istreambuf_iterator<char>(f)),{});
 if(b.size()!=0x48408)return 11;
 Vfamily_board_adapter t;
 t.reset=1;t.run_enable=0;t.begin_load=0;t.finish_load=0;t.byte_valid=0;t.pause=0;
 t.p1_dir=t.p2_dir=t.p1_second=t.p2_second=t.p1_action=t.p2_action=0;
 t.start1=t.start2=t.coin1=t.coin2=t.service=t.test_mode=0;
 for(int i=0;i<16;i++)step(t);t.reset=0;
 t.begin_load=1;step(t);t.begin_load=0;
 for(auto v:b){t.byte_valid=1;t.byte_data=v;step(t);if(t.ready||t.fault||t.video_de)return 1;}
 t.byte_valid=0;t.finish_load=1;step(t);t.finish_load=0;
 for(int i=0;i<8;i++)step(t);
 if(!t.ready||t.fault||t.game_id!=b[0])return 2;
 t.run_enable=1;
 unsigned frames=0,lines=0,pixels=0,active_lines=0,row=0,minw=9999,maxw=0;uint64_t hash=1469598103934665603ull;bool measuring=false;bool prev_de=false;unsigned words=0;unsigned slot=(b[0]==0||b[0]==1||b[0]==4)?1:0;
 for(unsigned i=0;i<1000000u*(target+4);i++){
   step(t); if(t.fault)return 3; if(!measuring && t.video_de)return 12; if(t.video_skip&&!t.video_de)return 5; if(t.video_vs&&(t.video_rgb||t.video_de))return 6; if(!t.video_de&&prev_de){if(t.video_rgb!=(slot<<13))return 7;if(measuring)words++;}else if(!t.video_de&&t.video_rgb)return 8;prev_de=t.video_de;
   if(t.video_vs){if(measuring){if(words!=192||lines!=264||pixels!=46080)return 9;std::printf("frame=%d lines=%d active=%d active_lines=%d minwidth=%d maxwidth=%d hash=%016llx\n",frames,lines,pixels,active_lines,minw,maxw,(unsigned long long)hash);fflush(stdout);frames++;if(frames==target)break;}
     measuring=true;words=0;lines=pixels=active_lines=row=maxw=0;minw=9999;hash=1469598103934665603ull;}
   if(measuring){if(t.video_hs){lines++;if(row){active_lines++;if(row<minw)minw=row;if(row>maxw)maxw=row;}row=0;}if(t.video_de&&!t.video_skip){pixels++;row++;hash=(hash^t.video_rgb)*1099511628211ull;}}
 }
 std::printf("LOAD/RASTER %s profile=%d frames=%u\n",argv[1],t.game_id,frames);
 t.final();return frames==target?0:4;
}



