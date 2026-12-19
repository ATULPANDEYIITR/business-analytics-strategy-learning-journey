/** Day 118: AI use-case prioritization with data-readiness and risk gates. */
import java.util.Arrays;
public class Day118AIForBusinessStrategy{
 public static void main(String[]args){
  String[] names={"Predictive churn prevention","Demand forecasting","GenAI service assistant","Automated pricing"};
  String[] types={"Predictive","Predictive","Generative","Predictive"};
  int[][] ratings={{5,4,4,2},{4,4,5,2},{4,5,3,4},{5,3,2,5}};
  double[] scores=new double[names.length];Integer[] order={0,1,2,3};
  for(int i=0;i<ratings.length;i++){
   for(int v:ratings[i])if(v<1||v>5)throw new IllegalArgumentException("Ratings must be 1 through 5.");
   scores[i]=.35*ratings[i][0]+.25*ratings[i][1]+.25*ratings[i][2]-.15*ratings[i][3];
  }
  Arrays.sort(order,(a,b)->Double.compare(scores[b],scores[a]));
  System.out.println("AI FOR BUSINESS STRATEGY | Use-case portfolio");
  for(int i:order){
   String gate=(ratings[i][2]<3||ratings[i][3]>=4)?"PILOT ONLY / CONTROL GAPS":(scores[i]>=3.5?"PRIORITIZE CONTROLLED PILOT":"REASSESS VALUE CASE");
   System.out.printf("%s (%s): score=%.2f | %s%n",names[i],types[i],scores[i],gate);
  }
 }
}