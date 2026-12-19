/** Day 113: residual expected-loss ranking for a simple risk register. */
import java.util.Arrays;
public class Day113RiskAnalytics{
 public static void main(String[]args){
  String[] names={"Cyber incident","Supplier disruption","Demand shock","Compliance failure"};
  int[] likelihood={4,3,2,2};double[] impact={500000,300000,250000,600000};
  double[] control={.40,.50,.20,.30};double[][] loss=new double[names.length][2];
  Integer[] order={0,1,2,3};
  for(int i=0;i<names.length;i++){
   if(likelihood[i]<1||likelihood[i]>5||impact[i]<0||control[i]<0||control[i]>1)throw new IllegalArgumentException("Invalid risk data.");
   loss[i][0]=likelihood[i]/5.0*impact[i];loss[i][1]=loss[i][0]*(1-control[i]);
  }
  Arrays.sort(order,(a,b)->Double.compare(loss[b][1],loss[a][1]));
  System.out.println("RISK ANALYTICS | Prioritize residual exposure");
  for(int i:order)System.out.printf("%s inherent=%.0f residual=%.0f control=%.0f%%%n",names[i],loss[i][0],loss[i][1],control[i]*100);
 }
}