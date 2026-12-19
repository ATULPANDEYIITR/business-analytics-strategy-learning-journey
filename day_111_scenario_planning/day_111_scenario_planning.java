/** Day 111: scenario planning using downside, base, and upside operating assumptions. */
public class Day111ScenarioPlanning{
 public static void main(String[]args){
  String[] names={"Downside","Base","Upside"};
  double[][] cases={{850,95,60,22000},{1000,100,58,22000},{1150,103,57,22500}};
  System.out.println("SCENARIO PLANNING | Revenue and EBITDA proxy");
  for(int i=0;i<cases.length;i++){
   double units=cases[i][0],price=cases[i][1],variableCost=cases[i][2],fixedCost=cases[i][3];
   if(units<0||price<0||variableCost<0||fixedCost<0)throw new IllegalArgumentException("Negative input.");
   double revenue=units*price,ebitda=revenue-units*variableCost-fixedCost;
   double margin=revenue==0?0:ebitda/revenue*100;
   System.out.printf("%s: revenue=%.0f | EBITDA=%.0f | margin=%.2f%%%n",names[i],revenue,ebitda,margin);
  }
  System.out.println("Monitor order intake, realized price, supplier cost, and capacity.");
 }
}