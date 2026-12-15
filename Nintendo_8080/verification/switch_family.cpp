#include "Vn8080_adapter.h"
#include "Vn8080_adapter___024root.h"
#include "verilated.h"
#include <stdint.h>
#include <fstream>
#include <iostream>
#include <vector>
#include <cstdlib>
#include <iterator>
double sc_time_stamp(){return 0.0;}
struct Frame {unsigned pixels=0,lit=0,lines=0;uint64_t hash=1469598103934665603ULL;};
int main(int argc,char**argv){
 if(argc!=6)return 2;
 std::vector<std::vector<unsigned char>> roms;
 for(int k=1;k<6;k++){std::ifstream f(argv[k],std::ios::binary);roms.emplace_back(std::istreambuf_iterator<char>(f),std::istreambuf_iterator<char>());if(roms.back().size()!=0x4c08)return 3;}
 Vn8080_adapter d;
 auto tick=[&](){d.clk=0;d.eval();d.clk=1;d.eval();};
 auto cycles=[&](unsigned n){while(n--)tick();};
 auto load=[&](const std::vector<unsigned char>& bytes, bool expect){
   d.run_enable=0;d.begin_load=1;tick();d.begin_load=0;
   for(auto b:bytes){d.byte_data=b;d.byte_valid=1;tick();}
   d.byte_valid=0;d.finish_load=1;tick();d.finish_load=0;
   for(int i=0;i<20000&&!d.ready&&!d.fault;i++)tick();
   std::cout<<"load ready="<<int(d.ready)<<" fault="<<int(d.fault)<<std::endl;
   if(bool(d.ready)!=expect||bool(d.fault)==expect)std::exit(8);
 };
 d.reset=1;d.run_enable=0;d.pause=0;d.p1=0;d.p2=0;d.begin_load=0;d.finish_load=0;d.byte_valid=0;cycles(256);d.reset=0;cycles(10);
 auto frame=[&](){Frame q;unsigned ticks=0;bool started=false;
   while(ticks++<2000000){
     tick();
     if(d.video_vs){if(started)return q;started=true;continue;}
     if(started&&d.video_de&&!d.video_skip){q.pixels++;if(d.video_rgb)q.lit++;q.hash^=d.video_rgb;q.hash*=1099511628211ULL;}
     if(started&&d.video_hs)q.lines++;
   }
   std::cerr<<"frame timeout"<<std::endl;std::exit(9);
 };
 for(int k=0;k<6;k++){
  auto &data=roms[k%5];for(int j=0;j<64;j++)d.rootp->n8080_adapter__DOT__game__DOT__sound_processor__DOT__ram[j]=0xa5;load(data,true);for(int j=0;j<64;j++)if(d.rootp->n8080_adapter__DOT__game__DOT__sound_processor__DOT__ram[j])return 26;
  for(int j=0;j<16384;j++){if(d.rootp->n8080_adapter__DOT__game__DOT__main_rom[j]!=data[j+4])return 20;if(d.rootp->n8080_adapter__DOT__game__DOT__ram[j])return 22;}
  if(data[0]!=10)for(int j=0;j<1024;j++)if(d.rootp->n8080_adapter__DOT__game__DOT__color_prom[j]!=data[(data[0]==0?0x4404:0x4804)+j])return 21;
  for(int j=0;j<8192;j++)if(d.rootp->n8080_adapter__DOT__game__DOT__heli_cram[j])return 23;
  d.run_enable=1;cycles(10);
  Frame a{};for(int i=0;i<30;i++)a=frame();
  if(!a.lit||a.pixels!=57344||a.lines!=256)return 24;
  std::cout<<"PASS native hotload id="<<int(data[0])<<" 30 frames lit="<<a.lit<<" hash="<<std::hex<<a.hash<<std::dec<<std::endl;
  d.pause=1;cycles(1000);if(d.audio)return 25;d.pause=0;
 }
 std::cout<<"PASS six native sessions; all RAM cleared, exact ROM/PROM bytes, scanout and pause after each switch"<<std::endl;return 0;
}

