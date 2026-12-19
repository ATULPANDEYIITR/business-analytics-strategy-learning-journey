/** Day 114: operational performance measures for a three-step process. */
public class Day114OperationsAnalytics{
 public static void main(String[]args){
  String[] names={"Receiving","Assembly","Packaging"};
  double[][] p={{500,420,4,28},{400,380,19,40},{450,360,7,24}};
  String bottleneck="";double maxUtil=-1;
  System.out.println("OPERATIONS ANALYTICS | Shift performance");
  for(int i=0;i<p.length;i++){
   double capacity=p[i][0],output=p[i][1],defects=p[i][2],hours=p[i][3];
   if(capacity<=0||output<0||output>capacity||defects<0||defects>output||hours<=0)throw new IllegalArgumentException("Invalid process data.");
   double good=output-defects,util=output/capacity*100,yield=output==0?0:good/output*100,prod=good/hours;
   System.out.printf("%s: utilization=%.2f%% yield=%.2f%% good_units/labor_hour=%.2f%n",names[i],util,yield,prod);
   if(util>maxUtil){maxUtil=util;bottleneck=names[i];}
  }
  System.out.println("Investigate highest utilization: "+bottleneck);
 }
}