/** Day 115: inventory replenishment using EOQ, safety stock, and reorder point. */
public class Day115SupplyChainAnalytics{
 public static void main(String[]args){
  String[] sku={"A","B"};double[][] x={{12000,40,12,7,500,20,350},{6000,20,8,14,500,25,200}};
  double z=1.65;
  System.out.println("SUPPLY CHAIN ANALYTICS | Replenishment parameters");
  for(int i=0;i<x.length;i++){
   double D=x[i][0],mean=x[i][1],sd=x[i][2],lead=x[i][3],S=x[i][4],H=x[i][5],stock=x[i][6];
   if(D<0||mean<0||sd<0||lead<=0||S<0||H<=0||stock<0)throw new IllegalArgumentException("Invalid inventory input.");
   double eoq=Math.sqrt(2*D*S/H),safety=z*sd*Math.sqrt(lead),rop=mean*lead+safety;
   double cover=mean==0?Double.POSITIVE_INFINITY:stock/mean;
   System.out.printf("SKU %s: EOQ=%.1f safety_stock=%.1f ROP=%.1f cover=%.1f days | %s%n",
    sku[i],eoq,safety,rop,cover,stock<=rop?"ORDER / REVIEW":"STOCK ABOVE REORDER POINT");
  }
 }
}