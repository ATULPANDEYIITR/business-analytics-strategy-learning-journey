/** Day 117: direction-aware KPI reporting for a small BI scorecard. */
public class Day117BusinessIntelligence{
 public static void main(String[]args){
  String[] dept={"Sales","Operations","Service","Finance"};
  String[] name={"Revenue","On-time delivery","Customer satisfaction","Operating cost"};
  String[] unit={"INR lakh","%","score","INR lakh"};
  double[][] data={{540,500,470},{92,95,90},{4.3,4.5,4.1},{390,400,410}};
  boolean[] higher={true,true,true,false};
  System.out.println("BUSINESS INTELLIGENCE | KPI scorecard");
  for(int i=0;i<data.length;i++){
   double actual=data[i][0],target=data[i][1],prior=data[i][2];
   if(actual<0||target<=0||prior<=0)throw new IllegalArgumentException("Invalid KPI values.");
   double gap=higher[i]?actual-target:target-actual;
   double attainment=higher[i]?actual/target*100:(actual==0?0:target/actual*100);
   double trend=(actual/prior-1)*100;
   String status=attainment>=100?"ON TARGET":(attainment>=95?"WATCH":"GAP");
   System.out.printf("%s | %s: actual=%.2f %s | attainment=%.1f%% | favorable_gap=%.2f | trend=%.1f%% | %s%n",
     dept[i],name[i],actual,unit[i],attainment,gap,trend,status);
  }
 }
}