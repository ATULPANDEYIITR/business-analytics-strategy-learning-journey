/** Day 116: product adoption funnel, retention, feature usage, and stickiness. */
public class Day116ProductAnalytics{
 static double rate(double n,double d){return d==0?0:n/d*100;}
 public static void main(String[]args){
  double visitors=10000,signups=2200,activated=1600,retained30=980;
  double featureUsers=700,dau=750,mau=3000;
  if(!(retained30<=activated&&activated<=signups&&signups<=visitors&&featureUsers<=mau&&dau<=mau))
   throw new IllegalArgumentException("Inconsistent funnel or active-user counts.");
  System.out.println("PRODUCT ANALYTICS | Adoption and engagement");
  System.out.printf("Visitor to signup: %.2f%%%n",rate(signups,visitors));
  System.out.printf("Signup to activation: %.2f%%%n",rate(activated,signups));
  System.out.printf("Activation to 30-day retention: %.2f%%%n",rate(retained30,activated));
  System.out.printf("Visitor to retained user: %.2f%%%n",rate(retained30,visitors));
  System.out.printf("Feature adoption among MAU: %.2f%%%n",rate(featureUsers,mau));
  System.out.printf("DAU/MAU stickiness: %.2f%%%n",rate(dau,mau));
 }
}