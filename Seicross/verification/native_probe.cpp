#include "Vnative_hardware_binding.h"
#include "verilated.h"
#include <fstream>
#include <iostream>
#include <vector>
#include <map>
#include <cstdint>
double sc_time_stamp(){return 0.0;}
int main(int argc,char**argv){
 if(argc<2)return 1;std::ifstream f(argv[1],std::ios::binary);std::vector<unsigned char>b((std::istreambuf_iterator<char>(f)),{});if(b.size()!=47428)return 2;
 uint64_t ticks=argc>2?std::stoull(argv[2]):80000000ULL;
 Vnative_hardware_binding d;auto tick=[&](){d.clk_20m=0;d.eval();d.clk_20m=1;d.eval();};
 d.config_reset=1;d.run_allowed=0;d.board_select=0;d.byte_index=0;d.byte_write=0;d.p1_pressed=d.p2_pressed=d.p1_actions=d.p2_actions=d.coin_pressed=d.start_pressed=d.service_pressed=d.axis_x=d.axis_y=d.pause=0;
 for(int i=0;i<32;i++)tick();d.config_reset=0;for(int i=0;i<8;i++)tick();
 for(unsigned i=0;i<b.size();i++){d.byte_addr=i;d.byte_data=b[i];d.byte_write=1;tick();}
 d.byte_write=0;for(int i=0;i<32;i++)tick();d.run_allowed=1;
 bool ph=0,pv=0;int px=0,lines=0,frames=0;uint64_t color=0,aud=0,prev_a=0,last_v=0,hash=0;std::map<int,int>widths,heights;std::map<uint64_t,int>hashes;
 for(uint64_t n=0;n<ticks;n++){
 d.coin_pressed=n>=40000000&&n<42000000;d.start_pressed=n>=48000000&&n<50000000;d.p1_pressed=(n>=56000000&&n<65000000)?8:0;d.p1_actions=(n>=58000000&&n<62000000)?1:0;d.pause=n>=68000000&&n<70000000;
 tick();
 if(d.pause&&(d.audio_l||d.audio_r))return 4;
 if(d.pixel_ce){if(d.hs&&!ph){if(px){widths[px]++;lines++;}px=0;}if(d.vs&&!pv){if(lines){heights[lines]++;hashes[hash]++;}if(frames<5||frames%30==0)std::cout<<"frame "<<frames<<" cycles "<<n-last_v<<" lines "<<lines<<" color "<<color<<" audio_changes "<<aud<<" hash "<<hash<<std::endl;last_v=n;frames++;lines=0;hash=0;}if(d.de){px++;color+=d.rgb!=0;hash=(hash*1099511628211ULL)^d.rgb;}ph=d.hs;pv=d.vs;}
 uint32_t a=(uint32_t(d.audio_l)<<16)|d.audio_r;if(a!=prev_a){aud++;prev_a=a;}
 }
 std::cout<<"frames "<<frames<<" colored "<<color<<" distinct_hashes "<<hashes.size()<<" audio_changes "<<aud<<std::endl;for(auto x:widths)std::cout<<"width "<<x.first<<" lines "<<x.second<<std::endl;for(auto x:heights)std::cout<<"height "<<x.first<<" frames "<<x.second<<std::endl;
 if(frames<5||color==0||!widths.count(256)||!heights.count(224))return 3;std::cout<<"PASS original native RTL startup/raster and pause mute (not gameplay parity)"<<std::endl;return 0;
}