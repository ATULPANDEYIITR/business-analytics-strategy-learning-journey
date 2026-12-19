import java.util.Arrays;

/**
 * Day 109: Prescriptive Analytics
 *
 * Turn analytical estimates into an action recommendation by finding the most profitable feasible product mix under labor, material, and demand constraints.
 *
 * Compile: javac Day109PrescriptiveAnalytics.java
 * Run: java Day109PrescriptiveAnalytics
 */
public class Day109PrescriptiveAnalytics {
    public static void main(String[] args) {
                int laborCapacity = 100, materialCapacity = 140;
                int bestA = 0, bestB = 0, bestLabor = 0, bestMaterial = 0, bestProfit = -1;
                for (int a = 0; a <= 50; a++) {
                    for (int b = 0; b <= 70; b++) {
                        int labor = 2 * a + b;
                        int material = 3 * a + 2 * b;
                        if (labor <= laborCapacity && material <= materialCapacity) {
                            int contribution = 40 * a + 30 * b;
                            if (contribution > bestProfit) {
                                bestProfit = contribution; bestA = a; bestB = b;
                                bestLabor = labor; bestMaterial = material;
                            }
                        }
                    }
                }
                if (bestProfit < 0) throw new IllegalStateException("No feasible production plan.");
                System.out.println("PRESCRIPTIVE ANALYTICS | Optimal product mix");
                System.out.printf("Product A: %d | Product B: %d%n", bestA, bestB);
                System.out.printf("Contribution: %d%n", bestProfit);
                System.out.printf("Labor: %d/%d | Material: %d/%d%n", bestLabor, laborCapacity, bestMaterial, materialCapacity);
                System.out.printf("Unused labor: %d | Unused material: %d%n",
                        laborCapacity - bestLabor, materialCapacity - bestMaterial);
    }
}
