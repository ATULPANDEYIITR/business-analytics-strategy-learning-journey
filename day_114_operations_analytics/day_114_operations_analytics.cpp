// Day 114: capacity utilization, first-pass yield, and labor productivity.
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>
struct Process{std::string name;double capacity,output,defects,hours;};
int main(){
 std::vector<Process> p{{"Receiving",500,420,4,28},{"Assembly",400,380,19,40},{"Packaging",450,360,7,24}};
 std::string bottleneck;double maxUtil=-1;
 std::cout<<std::fixed<<std::setprecision(2)<<"OPERATIONS ANALYTICS | Shift performance\n";
 for(const auto&x:p){
  if(x.capacity<=0||x.output<0||x.output>x.capacity||x.defects<0||x.defects>x.output||x.hours<=0)return 1;
  double good=x.output-x.defects,util=x.output/x.capacity*100,yield=x.output==0?0:good/x.output*100,prod=good/x.hours;
  std::cout<<x.name<<": utilization="<<util<<"% yield="<<yield<<"% good_units/labor_hour="<<prod<<"\n";
  if(util>maxUtil){maxUtil=util;bottleneck=x.name;}
 }
 std::cout<<"Investigate highest utilization: "<<bottleneck<<"\n";
}
