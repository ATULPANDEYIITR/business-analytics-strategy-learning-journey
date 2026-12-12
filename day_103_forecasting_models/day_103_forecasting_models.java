import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

public class ForecastingModels {

    private final double[] observations;

    public ForecastingModels(double[] observations) {
        if (observations == null || observations.length < 3) {
            throw new IllegalArgumentException(
                "At least three observations are required."
            );
        }

        this.observations = observations.clone();

        for (double value : this.observations) {
            if (!Double.isFinite(value)) {
                throw new IllegalArgumentException(
                    "Observations must be finite."
                );
            }
        }
    }

    private static void validatePeriods(int periods) {
        if (periods < 1 || periods > 10000) {
            throw new IllegalArgumentException(
                "Periods must be between 1 and 10000."
            );
        }
    }

    private static void validateAlpha(double alpha) {
        if (!Double.isFinite(alpha) || alpha <= 0 || alpha > 1) {
            throw new IllegalArgumentException(
                "Alpha must be between 0 and 1."
            );
        }
    }

    private static void validateBeta(double beta) {
        if (!Double.isFinite(beta) || beta < 0 || beta > 1) {
            throw new IllegalArgumentException(
                "Beta must be between 0 and 1."
            );
        }
    }

    public double movingAverage(int window) {
        if (window < 1 || window > observations.length) {
            throw new IllegalArgumentException(
                "Invalid moving average window."
            );
        }

        double sum = 0.0;

        for (
            int i = observations.length - window;
            i < observations.length;
            i++
        ) {
            sum += observations[i];
        }

        return sum / window;
    }

    public double weightedMovingAverage(int window) {
        if (window < 1 || window > observations.length) {
            throw new IllegalArgumentException(
                "Invalid weighted moving average window."
            );
        }

        double weightedSum = 0.0;
        double totalWeight = 0.0;

        for (int i = 0; i < window; i++) {
            double weight = i + 1;

            weightedSum +=
                observations[observations.length - window + i]
                * weight;

            totalWeight += weight;
        }

        return weightedSum / totalWeight;
    }

    public double[] exponentialSmoothing(
        double alpha,
        int periods
    ) {
        validateAlpha(alpha);
        validatePeriods(periods);

        double level = observations[0];

        for (int i = 1; i < observations.length; i++) {
            level =
                alpha * observations[i]
                + (1.0 - alpha) * level;
        }

        double[] forecasts = new double[periods];

        Arrays.fill(forecasts, level);

        return forecasts;
    }

    public double[] holtForecast(
        double alpha,
        double beta,
        int periods
    ) {
        validateAlpha(alpha);
        validateBeta(beta);
        validatePeriods(periods);

        double level = observations[0];
        double trend = observations[1] - observations[0];

        for (int i = 2; i < observations.length; i++) {
            double previousLevel = level;

            level =
                alpha * observations[i]
                + (1.0 - alpha) * (level + trend);

            trend =
                beta * (level - previousLevel)
                + (1.0 - beta) * trend;
        }

        double[] forecasts = new double[periods];

        for (int step = 1; step <= periods; step++) {
            forecasts[step - 1] = level + step * trend;

            if (!Double.isFinite(forecasts[step - 1])) {
                throw new ArithmeticException(
                    "Forecast overflow."
                );
            }
        }

        return forecasts;
    }

    public static double[] evaluate(
        double[] actual,
        double[] predicted
    ) {
        if (
            actual == null ||
            predicted == null ||
            actual.length == 0 ||
            actual.length != predicted.length
        ) {
            throw new IllegalArgumentException(
                "Actual and predicted arrays must have equal nonzero lengths."
            );
        }

        double absoluteError = 0.0;
        double squaredError = 0.0;
        double percentageError = 0.0;
        int percentageCount = 0;

        for (int i = 0; i < actual.length; i++) {
            if (
                !Double.isFinite(actual[i]) ||
                !Double.isFinite(predicted[i])
            ) {
                throw new IllegalArgumentException(
                    "Evaluation values must be finite."
                );
            }

            double error = actual[i] - predicted[i];

            absoluteError += Math.abs(error);
            squaredError += error * error;

            if (actual[i] != 0.0) {
                percentageError +=
                    Math.abs(error / actual[i]) * 100.0;

                percentageCount++;
            }
        }

        double n = actual.length;
        double mse = squaredError / n;

        double mape = percentageCount == 0
            ? Double.NaN
            : percentageError / percentageCount;

        return new double[] {
            absoluteError / n,
            mse,
            Math.sqrt(mse),
            mape
        };
    }

    public void run(
        int window,
        double alpha,
        double beta,
        int periods
    ) {
        double sma = movingAverage(window);
        double wma = weightedMovingAverage(window);

        double[] ses = exponentialSmoothing(alpha, periods);
        double[] holt = holtForecast(alpha, beta, periods);

        System.out.println(
            "Historical observations: "
            + Arrays.toString(observations)
        );

        System.out.println(
            "Simple Moving Average: "
            + Arrays.toString(fill(periods, sma))
        );

        System.out.println(
            "Weighted Moving Average: "
            + Arrays.toString(fill(periods, wma))
        );

        System.out.println(
            "Simple Exponential Smoothing: "
            + Arrays.toString(ses)
        );

        System.out.println(
            "Holt Linear Forecast: "
            + Arrays.toString(holt)
        );
    }

    private static double[] fill(int size, double value) {
        double[] result = new double[size];
        Arrays.fill(result, value);
        return result;
    }

    public static void main(String[] args) {
        try {
            double[] data = {
                120, 125, 130, 128, 135,
                140, 145, 150, 148, 155
            };

            ForecastingModels model =
                new ForecastingModels(data);

            model.run(3, 0.3, 0.2, 3);

            double[] metrics = evaluate(
                new double[]{140, 145, 150},
                new double[]{138, 143, 147}
            );

            System.out.println("\nForecast Accuracy");

            System.out.printf("MAE: %.4f%n", metrics[0]);
            System.out.printf("MSE: %.4f%n", metrics[1]);
            System.out.printf("RMSE: %.4f%n", metrics[2]);

            if (Double.isNaN(metrics[3])) {
                System.out.println("MAPE: Undefined");
            } else {
                System.out.printf("MAPE: %.4f%%%n", metrics[3]);
            }

        } catch (IllegalArgumentException | ArithmeticException e) {
            System.err.println("Error: " + e.getMessage());
            System.exit(1);
        }
    }
}
