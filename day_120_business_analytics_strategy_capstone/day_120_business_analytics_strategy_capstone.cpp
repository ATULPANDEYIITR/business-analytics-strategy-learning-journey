// Day 120 Capstone: demand forecast, margin, inventory trigger, and customer churn.
#include <iomanip>
#include <iostream>
#include <numeric>
#include <string>
#include <vector>
struct Product{
 std::string sku;double m1,m2,m3,price,unitCost,stock,lead,active,churned;
};
int main(){
 const std::vector<Product> products{
  {"Alpha",100,110,120,50,30,260,10,800,40},
  {"Beta",80,75,90,80,52,130,14,500,30},
  {"Gamma",40,45,44,120,90,10,8,300,18}};
 double totalDemand=0,totalRevenue=0,totalGross=0,totalActive=0,totalChurn=0;
 std::cout<<std::fixed<<std::setprecision(1);
 std::cout<<"BUSINESS ANALYTICS & STRATEGY CAPSTONE\n";
 for(const auto&p:products){
  if(p.m1<0||p.m2<0||p.m3<0||p.price<=0||p.unitCost<0||p.stock<0||p.lead<=0||p.active<0||p.churned<0||p.active+p.churned==0)return 1;
  double forecast=(p.m1+p.m2+p.m3)/3.0;
  double revenue=forecast*p.price,gross=forecast*(p.price-p.unitCost),margin=gross/revenue*100;
  double daily=forecast/30.0,rop=daily*p.lead*1.2,cover=daily==0?0:p.stock/daily;
  double churn=p.churned/(p.active+p.churned)*100;
  std::string action=p.stock<=rop?"REORDER REVIEW":(margin<25?"MARGIN REVIEW":(churn>5?"RETENTION REVIEW":"MONITOR"));
  totalDemand+=forecast;totalRevenue+=revenue;totalGross+=gross;totalActive+=p.active;totalChurn+=p.churned;
  std::cout<<p.sku<<": forecast="<<forecast<<" revenue="<<revenue<<" gross_profit="<<gross
           <<" margin="<<margin<<"% stock_cover="<<cover<<"d churn="<<churn<<"% | "<<action<<"\n";
 }
 std::cout<<"PORTFOLIO SUMMARY\nforecast_demand="<<totalDemand<<" revenue="<<totalRevenue
          <<" gross_profit="<<totalGross<<" weighted_margin="<<totalGross/totalRevenue*100
          <<"% churn="<<totalChurn/(totalActive+totalChurn)*100<<"%\n";
 std::cout<<"Management focus: review Gamma replenishment, investigate Beta/Gamma retention, and monitor Alpha.\n";
}
