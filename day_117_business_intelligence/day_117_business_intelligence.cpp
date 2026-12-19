// Day 117: direction-aware business intelligence scorecard.
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>
struct KPI{std::string name,dept,unit;double actual,target,prior;bool higher;};
int main(){
 const std::vector<KPI> kpis{
  {"Revenue","Sales","INR lakh",540,500,470,true},
  {"On-time delivery","Operations","%",92,95,90,true},
  {"Customer satisfaction","Service","score",4.3,4.5,4.1,true},
  {"Operating cost","Finance","INR lakh",390,400,410,false}};
 std::cout<<std::fixed<<std::setprecision(1)<<"BUSINESS INTELLIGENCE | KPI scorecard\n";
 for(const auto&k:kpis){
  if(k.target<=0||k.prior<=0||k.actual<0)return 1;
  double gap=k.higher?k.actual-k.target:k.target-k.actual;
  double attainment=k.higher?k.actual/k.target*100:(k.actual==0?0:k.target/k.actual*100);
  double trend=(k.actual/k.prior-1)*100;
  std::string status=attainment>=100?"ON TARGET":(attainment>=95?"WATCH":"GAP");
  std::cout<<k.dept<<" | "<<k.name<<": actual="<<k.actual<<" "<<k.unit<<" | attainment="<<attainment
           <<"% | favorable_gap="<<gap<<" | trend="<<trend<<"% | "<<status<<"\n";
 }
}
