// Day 112: one-at-a-time sensitivity; all profit values use one formula.
#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>
double profit(double volume,double price,double unitCost,double fixedCost){
 return volume*(price-unitCost)-fixedCost;
}
struct Row{std::string name;double low,middle,high,range;};
int main(){
 const double v=1000,p=100,c=58,f=22000;
 struct Driver{std::string name;int index;};
 std::vector<Driver> drivers{{"volume",0},{"price",1},{"variable_cost",2},{"fixed_cost",3}};
 std::vector<Row> rows;
 for(const auto&d:drivers){
  double values[3]; const double factors[3]={0.9,1.0,1.1};
  for(int i=0;i<3;i++){
   double a=v,b=p,cost=c,fixed=f;
   if(d.index==0)a*=factors[i]; if(d.index==1)b*=factors[i];
   if(d.index==2)cost*=factors[i]; if(d.index==3)fixed*=factors[i];
   values[i]=profit(a,b,cost,fixed);
  }
  rows.push_back({d.name,values[0],values[1],values[2],values[2]-values[0]});
 }
 std::sort(rows.begin(),rows.end(),[](const Row&a,const Row&b){return std::abs(a.range)>std::abs(b.range);});
 std::cout<<std::fixed<<std::setprecision(2)<<"SENSITIVITY ANALYSIS | Base profit: "<<profit(v,p,c,f)<<"\n";
 for(const auto&r:rows)std::cout<<r.name<<": low="<<r.low<<" base="<<r.middle<<" high="<<r.high<<" range="<<r.range<<"\n";
}
