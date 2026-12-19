// Day 113: risk register ranking by residual expected loss.
#include <algorithm>
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>
struct Risk{std::string name;int likelihood;double impact,control;};
struct Result{std::string name;double inherent,residual,control;};
int main(){
 const std::vector<Risk> risks{{"Cyber incident",4,500000,.40},{"Supplier disruption",3,300000,.50},
 {"Demand shock",2,250000,.20},{"Compliance failure",2,600000,.30}};
 std::vector<Result> out;
 for(const auto&r:risks){
  if(r.likelihood<1||r.likelihood>5||r.impact<0||r.control<0||r.control>1)return 1;
  double inherent=(r.likelihood/5.0)*r.impact;
  out.push_back({r.name,inherent,inherent*(1-r.control),r.control});
 }
 std::sort(out.begin(),out.end(),[](const auto&a,const auto&b){return a.residual>b.residual;});
 std::cout<<std::fixed<<std::setprecision(0)<<"RISK ANALYTICS | Prioritize residual exposure\n";
 for(const auto&r:out)std::cout<<r.name<<" inherent="<<r.inherent<<" residual="<<r.residual<<" control="<<r.control*100<<"%\n";
}
