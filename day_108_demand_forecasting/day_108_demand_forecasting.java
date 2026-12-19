import java.util.Arrays;

/**
 * Day 108: Demand Forecasting
 *
 * Estimate future product demand from historical observations using a transparent linear-trend forecast, then quantify in-sample forecast error.
 *
 * Compile: javac Day108DemandForecasting.java
 * Run: java Day108DemandForecasting
 */
public class Day108DemandForecasting {
    public static void main(String[] args) {
                double[] demand = {120, 125, 130, 128, 136, 142, 145, 151, 149, 158, 164, 170};
                if (demand.length < 3) throw new IllegalArgumentException("At least three observations are required.");
                double meanY = 0.0;
                for (double value : demand) {
                    if (!Double.isFinite(value) || value < 0) throw new IllegalArgumentException("Demand must be finite and non-negative.");
                    meanY += value;
                }
                meanY /= demand.length;
                double meanT = (demand.length + 1.0) / 2.0;
                double numerator = 0.0, denominator = 0.0;
                for (int i = 0; i < demand.length; i++) {
                    double t = i + 1.0;
                    numerator += (t - meanT) * (demand[i] - meanY);
                    denominator += (t - meanT) * (t - meanT);
                }
                if (denominator == 0.0) throw new IllegalStateException("Period values do not vary.");
                double slope = numerator / denominator;
                double intercept = meanY - slope * meanT;
                double mae = 0.0, mape = 0.0;
                int nonZero = 0;
                for (int i = 0; i < demand.length; i++) {
                    double fitted = intercept + slope * (i + 1.0);
                    mae += Math.abs(demand[i] - fitted);
                    if (demand[i] > 0) { mape += Math.abs(demand[i] - fitted) / demand[i]; nonZero++; }
                }
                mae /= demand.length;
                mape = nonZero == 0 ? 0.0 : 100.0 * mape / nonZero;
                System.out.printf("DEMAND FORECASTING | Linear trend%nTrend: demand = %.2f + %.2f * period%n", intercept, slope);
                System.out.printf("MAE: %.2f units | MAPE: %.2f%%%n", mae, mape);
                for (int t = demand.length + 1; t <= demand.length + 3; t++)
                    System.out.printf("Month %d: %.2f units%n", t, Math.max(0.0, intercept + slope * t));
    }
}
