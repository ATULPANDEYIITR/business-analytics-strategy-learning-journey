/** Day 119: executive initiative ranking with approval gates. */
import java.util.Arrays;
public class Day119ExecutiveDecisionMaking{
 public static void main(String[]args){
  String[] names={"Regional distribution expansion","Procurement workflow automation","New product tier","Customer retention program"};
  int[][] s={{5,5,3,3,4},{4,4,4,5,4},{4,5,3,2,3},{5,4,4,4,5}};
  double[] budget={70,35,55,25},score=new double[names.length};
  Integer[] order={0,1,2,3};
  for(int i=0;i<s.length;i++){
   for(int v:s[i])if(v<1||v>5)throw new IllegalArgumentException("Ratings must be 1-5.");
   score[i]=.30*s[i][0]+.25*s[i][1]+.20*s[i][2]+.15*s[i][3]+.10*s[i][4];
  }
  Arrays.sort(order,(a,b)->Double.compare(score[b],score[a]));
  System.out.println("EXECUTIVE DECISION-MAKING | Initiative portfolio");
  for(int i:order){
   String action=s[i][3]<3||budget[i]>50?"GATED: resolve readiness or funding":
    score[i]>=4?"APPROVE FOR EXECUTION PLAN":score[i]>=3.5?"PILOT / VALIDATE":"DEFER / REWORK";
   System.out.printf("%s: score=%.2f budget=%.1f lakh | %s%n",names[i],score[i],budget[i],action);
  }
 }
}