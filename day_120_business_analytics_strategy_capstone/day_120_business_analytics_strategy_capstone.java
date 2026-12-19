/**
 * Day 120 Capstone: integrated product, inventory, demand, and retention analysis.
 * Uses Java 17 only; inputs are illustrative and embedded for reproducibility.
 */
public class Day120BusinessAnalyticsStrategyCapstone{
 public static void main(String[]args){
  String[] sku={"Alpha","Beta","Gamma"};
  double[][] p={
   {100,110,120,50,30,260,10,800,40},
   {80,75,90,80,52,130,14,500,30},
   {40,45,44,120,90,10,8,300,18}
  };
  double totalDemand=0,totalRevenue=0,totalGross=0,totalActive=0,totalChurn=0;
  System.out.println("BUSINESS ANALYTICS & STRATEGY CAPSTONE");
  for(int i=0;i<p.length;i++){
   double m1=p[i][0],m2=p[i][1],m3=p[i][2],price=p[i][3],cost=p[i][4];
   double stock=p[i][5],lead=p[i][6],active=p[i][7],churned=p[i][8];
   if(m1<0||m2<0||m3<0||price<=0||cost<0||stock<0||lead<=0||active<0||churned<0||active+churned==0)
    throw new IllegalArgumentException("Invalid capstone data.");
   double forecast=(m1+m2+m3)/3.0,revenue=forecast*price,gross=forecast*(price-cost);
   double margin=gross/revenue*100,daily=forecast/30.0,rop=daily*lead*1.2;
   double cover=daily==0?0:stock/daily,churn=churned/(active+churned)*100;
   String action=stock<=rop?"REORDER REVIEW":(margin<25?"MARGIN REVIEW":(churn>5?"RETENTION REVIEW":"MONITOR"));
   totalDemand+=forecast;totalRevenue+=revenue;totalGross+=gross;totalActive+=active;totalChurn+=churned;
   System.out.printf("%s: forecast=%.1f revenue=%.0f gross_profit=%.0f margin=%.1f%% stock_cover=%.1fd churn=%.1f%% | %s%n",
    sku[i],forecast,revenue,gross,margin,cover,churn,action);
  }
  System.out.println("PORTFOLIO SUMMARY");
  System.out.printf("Forecast demand=%.1f revenue=%.0f gross_profit=%.0f weighted_margin=%.2f%% churn=%.2f%%%n",
    totalDemand,totalRevenue,totalGross,totalGross/totalRevenue*100,totalChurn/(totalActive+totalChurn)*100);
  System.out.println("Management focus: review Gamma replenishment, investigate Beta/Gamma retention, and monitor Alpha.");
 }
}