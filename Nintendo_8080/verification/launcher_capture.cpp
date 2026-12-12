#include "Vn8080_adapter.h"
#include "verilated.h"
#include <fstream>
#include <iostream>
#include <vector>
#include <iterator>
#include <cstdint>
#include <string>
double sc_time_stamp(){return 0.0;}
int main(int argc,char**argv){
 if(argc!=4)return 6; int action=atoi(argv[3]);
 std::ifstream f(argv[1],std::ios::binary);std::vector<unsigned char> data((std::istreambuf_iterator<char>(f)),{});
 Vn8080_adapter d; auto tick=[&](){d.clk=0;d.eval();d.clk=1;d.eval();};
 d.reset=1;d.run_enable=0;d.pause=0;d.p1=0;d.p2=0;d.begin_load=0;d.finish_load=0;d.byte_valid=0;
 for(int i=0;i<256;i++)tick(); d.reset=0;for(int i=0;i<10;i++)tick();
 d.begin_load=1;tick();d.begin_load=0;
 for(auto b:data){d.byte_data=b;d.byte_valid=1;tick();}
 d.byte_valid=0;d.finish_load=1;tick();d.finish_load=0;
 for(int i=0;i<20000&&!d.ready&&!d.fault;i++)tick();
 if(!d.ready||d.fault)return 2;
 d.run_enable=1;
 int n=0;bool started=false;std::vector<unsigned char> pixels;unsigned audio_nonzero=0;
 for(uint64_t t=0;t<260000000;t++){
  if(n>=60&&n<68)d.p1=1u<<14;else if(n>=84&&n<94)d.p1=1u<<15;else if(n>=145&&n<275)d.p1=action==0?0:action==1?(1u<<4):action==2?((1u<<4)|(1u<<2)):action==3?((1u<<4)|(1u<<3)):((1u<<0)|(1u<<3));else d.p1=0;
  tick();
  if(d.video_vs){
   if(started){
    if(pixels.size()!=256*224*3)return 3;
    n++;
    if(n%20==0){std::ofstream o(std::string(argv[2])+"/fpga_"+std::to_string(n)+".ppm",std::ios::binary);o<<"P6\n256 224\n255\n";o.write((char*)pixels.data(),pixels.size());std::cout<<"capture "<<n<<" audio nonzero "<<audio_nonzero<<std::endl;}
    if(n==280)return 0;
   }
   started=true;pixels.clear();continue;
  }
  if(started&&d.video_de&&!d.video_skip){pixels.push_back(d.video_rgb>>16);pixels.push_back(d.video_rgb>>8);pixels.push_back(d.video_rgb);}
  if(d.audio)audio_nonzero++;
 }
 return 4;
}
