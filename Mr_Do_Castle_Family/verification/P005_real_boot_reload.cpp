#include "Vfamily_board_adapter.h"
#include "verilated.h"
#include <cstdio>
#include <cstdint>
#include <cstdlib>
#include <fstream>
#include <iterator>
#include <vector>
#include <algorithm>
static void step(Vfamily_board_adapter& t){t.clk=0;t.eval();t.clk=1;t.eval();}
double sc_time_stamp(){return 0.0;}
int main(int argc,char**argv){
 Vfamily_board_adapter t;t.reset=1;t.run_enable=0;t.begin_load=0;t.finish_load=0;t.byte_valid=0;t.pause=0;
 t.p1_dir=t.p2_dir=t.p1_second=t.p2_second=t.p1_action=t.p2_action=0;t.start1=t.start2=t.coin1=t.coin2=t.service=t.test_mode=0;
 for(int i=0;i<32;++i)step(t);t.reset=0;
 for(int a=1;a<argc;a++){
  std::ifstream f(argv[a],std::ios::binary);std::vector<uint8_t>b((std::istreambuf_iterator<char>(f)),{});if(b.size()!=0x48408)return 11;
  t.run_enable=0;for(int i=0;i<64;++i)step(t);t.begin_load=1;step(t);t.begin_load=0;
  for(auto x:b){t.byte_valid=1;t.byte_data=x;step(t);if(t.fault||t.ready||t.video_de||t.audio)return 1;}
  t.byte_valid=0;t.finish_load=1;step(t);t.finish_load=0;for(int i=0;i<16;++i)step(t);
  if(!t.ready||t.fault||t.game_id!=b[0])return 2;t.run_enable=1;
  int frame=0,pre_vs=0,first_vs=0,pixels=0,peak=0,full=0,nonzero=0;unsigned long long hash=1469598103934665603ull;
  for(unsigned i=0;i<35000000u;++i){
   step(t);if(t.fault)return 3;if(t.video_de&&!t.video_skip){if(!first_vs){pre_vs++;return 8;}else{pixels++;hash=(hash^t.video_rgb)*1099511628211ull;}}
   if((i&1023)==0){int sample=(int16_t)t.audio;if((b[0]<=1)&&frame<28&&sample!=0)return 9;peak=std::max(peak,std::abs(sample));full+=(std::abs(sample)>=32760);nonzero+=(sample!=0);}
   if(t.video_vs){if(t.video_rgb||t.video_de)return 10;if(first_vs){std::printf("id=%u frame=%d pixels=%d hash=%016llx peak=%d full=%d nonzero=%d\n",b[0],frame,pixels,hash,peak,full,nonzero);fflush(stdout);if(++frame==36)break;}else{first_vs=1;std::printf("id=%u samples_before_first_VS=%d startup_peak=%d full=%d\n",b[0],pre_vs,peak,full);fflush(stdout);}
    pixels=peak=full=nonzero=0;hash=1469598103934665603ull;
   }
  }
  if(frame!=36)return 4;
 }t.final();return 0;
}

