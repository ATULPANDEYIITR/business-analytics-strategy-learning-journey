import java.util.Arrays;
/** Day 110: expected monetary value and risk-adjusted decision comparison. */
public class Day110DecisionAnalytics {
    public static void main(String[] args) {
        double[] p={0.25,0.50,0.25};
        String[] names={"Conservative","Balanced","Aggressive"};
        double[][] payoff={{80,100,110},{20,110,170},{-80,120,260}};
        if (Math.abs(Arrays.stream(p).sum()-1.0)>1e-9) throw new IllegalArgumentException("Probabilities must sum to one.");
        double riskAversion=0.25, best=Double.NEGATIVE_INFINITY; int bestIndex=-1;
        System.out.println("DECISION ANALYTICS | Expected payoff comparison");
        for (int j=0;j<payoff.length;j++) {
            if (payoff[j].length!=p.length) throw new IllegalArgumentException("Payoff/state count mismatch.");
            double emv=0, variance=0;
            for (int i=0;i<p.length;i++) emv+=p[i]*payoff[j][i];
            for (int i=0;i<p.length;i++) variance+=p[i]*Math.pow(payoff[j][i]-emv,2);
            double sd=Math.sqrt(variance), adjusted=emv-riskAversion*sd;
            System.out.printf("%s: EMV=%.2f | SD=%.2f | adjusted=%.2f%n",names[j],emv,sd,adjusted);
            if (adjusted>best) {best=adjusted;bestIndex=j;}
        }
        System.out.println("Preferred under the stated risk preference: "+names[bestIndex]);
    }
}