// Day 115: EOQ and reorder point calculator.
#include <cmath>
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>
struct Item{std::string sku;double demand,dailyMean,dailySd,lead,orderCost,holdingCost,stock;};
int main(){
 const std::vector<Item> items{{"A",12000,40,12,7,500,20,350},{"B",6000,20,8,14,500,25,200}};
 const double z=1.65;
 std::cout<<std::fixed<<std::setprecision(1)<<"SUPPLY CHAIN ANALYTICS | Replenishment parameters\n";
 for(const auto&x:items){
  if(x.demand<0||x.dailyMean<0||x.dailySd<0||x.lead<=0||x.orderCost<0||x.holdingCost<=0||x.stock<0)return 1;
  double eoq=std::sqrt(2*x.demand*x.orderCost/x.holdingCost);
  double safety=z*x.dailySd*std::sqrt(x.lead),rop=x.dailyMean*x.lead+safety;
  double cover=x.dailyMean==0?0:x.stock/x.dailyMean;
  std::cout<<"SKU "<<x.sku<<": EOQ="<<eoq<<" safety_stock="<<safety<<" ROP="<<rop<<" cover="<<cover
           <<" days | "<<(x.stock<=rop?"ORDER / REVIEW":"STOCK ABOVE REORDER POINT")<<"\n";
 }
}
