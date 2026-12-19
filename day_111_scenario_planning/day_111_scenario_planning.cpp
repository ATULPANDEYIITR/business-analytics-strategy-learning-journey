// Day 111: Scenario planning with a consistent operating-profit definition.
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>
struct Scenario{std::string name;double units,price,variableCost,fixedCost;};
int main(){
 const std::vector<Scenario> cases{{"Downside",850,95,60,22000},{"Base",1000,100,58,22000},{"Upside",1150,103,57,22500}};
 std::cout<<std::fixed<<std::setprecision(2)<<"SCENARIO PLANNING | Revenue and EBITDA proxy\n";
 for(const auto&s:cases){
  if(s.units<0||s.price<0||s.variableCost<0||s.fixedCost<0)return 1;
  double revenue=s.units*s.price, ebitda=revenue-s.units*s.variableCost-s.fixedCost;
  double margin=revenue==0?0:ebitda/revenue*100;
  std::cout<<s.name<<": revenue="<<revenue<<" | EBITDA="<<ebitda<<" | margin="<<margin<<"%\n";
 }
 std::cout<<"Monitor order intake, realized price, supplier cost, and capacity.\n";
}
