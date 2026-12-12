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
 if(argc!=2)return 2;
 std::ifstream f(argv[1],std::ios::binary);std::vector<unsigned char> data((std::istreambuf_iterator<char>(f)),{});
 if(data.size()!=0x4c08)return 3;
 Vn8080_adapter d;
 unsigned audio_min=65535,audio_max=0,changes=0,nonzero=0,prev=0,commands=0,prevcommand=0,dacprev=0,dacchanges=0; auto tick=[&](){d.clk=0;d.eval();d.clk=1;d.eval(); unsigned a=d.audio; if(a< audio_min)audio_min=a;if(a>audio_max)audio_max=a;nonzero+=a!=0;changes+=a!=prev;prev=a;unsigned dac=d.rootp->n8080_adapter__DOT__game__DOT__sound_processor__DOT__kernel__DOT__use_p1_p1_b__DOT__n4693_q;dacchanges+=dac!=dacprev;dacprev=dac;unsigned cmd=d.rootp->n8080_adapter__DOT__game__DOT__sound1;commands+=cmd!=prevcommand;prevcommand=cmd;};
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
 load(data,true);
 for(int j=0;j<16384;j++)if(d.rootp->n8080_adapter__DOT__game__DOT__main_rom[j]!=data[j+4])return 20;
 if(data[0]!=10)for(int j=0;j<1024;j++)if(d.rootp->n8080_adapter__DOT__game__DOT__color_prom[j]!=data[(data[0]==0?0x4404:0x4804)+j])return 21;
 for(int j=0;j<16384;j++)if(d.rootp->n8080_adapter__DOT__game__DOT__ram[j])return 22;
 auto frame=[&](){Frame q;unsigned ticks=0;bool started=false;
   while(ticks++<2000000){
     tick();
     if(d.video_vs){if(started)return q;started=true;continue;}
     if(started&&d.video_de&&!d.video_skip){q.pixels++;if(d.video_rgb)q.lit++;q.hash^=d.video_rgb;q.hash*=1099511628211ULL;}
     if(started&&d.video_hs)q.lines++;
   }
   std::cerr<<"frame timeout"<<std::endl;std::exit(9);
 };
 d.run_enable=1;cycles(10);
 Frame a{};
 for(int i=0;i<120;i++){
  if(i>=30&&i<34)d.p1=1u<<14;
  else if(i>=42&&i<46)d.p1=(1u<<15)|(data[0]!=0&&data[0]!=10?1u<<5:0);
  else if(i>=60&&i<115)d.p1=(1u<<4)|(1u<<3);
  else d.p1=0;
  audio_min=65535;audio_max=0;changes=nonzero=commands=dacchanges=0;a=frame();if(a.pixels!=57344||a.lines!=256)return 30;
  if(i%10==9)std::cout<<"audio min="<<audio_min<<" max="<<audio_max<<" changes="<<changes<<" nonzero="<<nonzero<<" dacchanges="<<dacchanges<<" commands="<<commands<<" volume="<<d.rootp->n8080_adapter__DOT__game__DOT__h_dac__DOT__volume<<std::endl; if(i%10==9)std::cout<<"input frame "<<i<<" hash="<<std::hex<<a.hash<<std::dec<<" lit="<<a.lit<<std::endl;
 }
 std::cout<<"FINAL "<<std::hex<<a.hash<<std::dec<<std::endl;return 0;
}
