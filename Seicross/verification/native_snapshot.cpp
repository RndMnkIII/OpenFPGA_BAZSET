#include "Vnative_hardware_binding.h"
#include "Vnative_hardware_binding___024root.h"
#include "verilated.h"
#include <fstream>
#include <iostream>
#include <vector>
#include <set>
#include <cstdint>
int main(int argc,char**argv){
 if(argc!=4)return 1;
 std::ifstream f(argv[1],std::ios::binary);std::vector<unsigned char>b((std::istreambuf_iterator<char>(f)),{});if(b.size()!=47428)return 2;
 uint64_t ticks=std::stoull(argv[2]); Vnative_hardware_binding d;
 auto tick=[&](){d.clk_20m=0;d.eval();d.clk_20m=1;d.eval();};
 d.config_reset=1;d.run_allowed=0;d.byte_write=0;d.p1_pressed=d.p2_pressed=d.p1_actions=d.p2_actions=d.coin_pressed=d.start_pressed=d.service_pressed=d.axis_x=d.axis_y=d.pause=0;
 for(int i=0;i<32;i++)tick();d.config_reset=0;for(int i=0;i<8;i++)tick();
 for(unsigned i=0;i<b.size();i++){d.byte_addr=i;d.byte_data=b[i];d.byte_write=1;tick();}
 d.byte_write=0;d.run_allowed=1;bool pv=0;std::vector<unsigned char> pixels,previous;std::set<unsigned> mcu_addresses;uint64_t mcu_steps=0,mcu_run=0;
 auto* r=d.rootp;
 for(uint64_t n=0;n<ticks;n++){
 d.coin_pressed=n>=ticks/2&&n<ticks/2+2000000;d.start_pressed=n>=ticks*3/4&&n<ticks*3/4+2000000;
 tick();
 mcu_run+=r->native_hardware_binding__DOT__u_game__DOT__mcu_run;
 if(r->native_hardware_binding__DOT__u_game__DOT__u_mcu__DOT__step){mcu_steps++;mcu_addresses.insert(r->native_hardware_binding__DOT__u_game__DOT__u_mcu__DOT__addr);}
 if(d.pixel_ce){
 if(d.vs&&!pv){if(pixels.size()==256*224*3)previous=pixels;pixels.clear();}
 if(d.de){pixels.push_back(d.rgb>>16);pixels.push_back(d.rgb>>8);pixels.push_back(d.rgb);}
 pv=d.vs;
 }
 }
 std::ofstream o(argv[3],std::ios::binary);o<<"P6\n256 224\n255\n";o.write((char*)previous.data(),previous.size());
 std::cout<<"mcu_run_cycles "<<mcu_run<<" mcu_steps "<<mcu_steps<<" mcu_unique_addresses "<<mcu_addresses.size()<<" pixels "<<previous.size()/3<<"\n";
 for(auto a:mcu_addresses){std::cout<<std::hex<<a<<" ";}std::cout<<"\n";
 return previous.size()==256*224*3?0:3;
}double sc_time_stamp(){return 0.0;}
