/** Day 112: one-at-a-time sensitivity analysis for operating profit. */
import java.util.Arrays;
public class Day112SensitivityAnalysis{
 static double profit(double v,double p,double c,double f){return v*(p-c)-f;}
 public static void main(String[]args){
  String[] names={"volume","price","variable_cost","fixed_cost"};
  double[] base={1000,100,58,22000}; double[][] result=new double[4][4];
  for(int d=0;d<4;d++){
   double[] output=new double[3];
   for(int k=0;k<3;k++){
    double factor=k==0?0.9:(k==1?1.0:1.1);
    double[] x=Arrays.copyOf(base,4);x[d]*=factor;
    output[k]=profit(x[0],x[1],x[2],x[3]);
   }
   result[d]=new double[]{output[0],output[1],output[2],output[2]-output[0]};
  }
  Integer[] order={0,1,2,3};
  Arrays.sort(order,(a,b)->Double.compare(Math.abs(result[b][3]),Math.abs(result[a][3])));
  System.out.printf("SENSITIVITY ANALYSIS | Base profit: %.2f%n",profit(1000,100,58,22000));
  for(int i:order)System.out.printf("%s: low=%.2f base=%.2f high=%.2f range=%.2f%n",names[i],result[i][0],result[i][1],result[i][2],result[i][3]);
 }
}