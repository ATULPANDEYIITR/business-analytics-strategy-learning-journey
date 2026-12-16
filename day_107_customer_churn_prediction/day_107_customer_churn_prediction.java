import java.util.ArrayList;
import java.util.List;

/**
 * Customer Churn Prediction using Logistic Regression.
 *
 * Java 17 implementation using batch gradient descent.
 * No external dependencies required.
 */
public class CustomerChurnPrediction {

    private static final int FEATURES = 5;

    private static final String[] FEATURE_NAMES = {
        "tenure_months",
        "monthly_charges",
        "support_tickets",
        "late_payments",
        "usage_drop_pct"
    };

    private static final double[] SCALES = {
        60.0, 200.0, 10.0, 6.0, 100.0
    };

    private static final double[] MAXIMUMS = {
        600, 100000, 10000, 10000, 100
    };

    private record TrainingRecord(double[] features, int label) {}

    private record Prediction(
        double probability,
        int churn,
        String risk,
        String action
    ) {}

    private static final List<TrainingRecord> TRAINING_DATA =
        List.of(
            new TrainingRecord(new double[]{48, 65, 0, 0, 5}, 0),
            new TrainingRecord(new double[]{36, 80, 1, 0, 10}, 0),
            new TrainingRecord(new double[]{60, 55, 0, 0, 5}, 0),
            new TrainingRecord(new double[]{24, 95, 2, 1, 15}, 0),
            new TrainingRecord(new double[]{12, 110, 3, 1, 30}, 0),
            new TrainingRecord(new double[]{6, 150, 5, 3, 65}, 1),
            new TrainingRecord(new double[]{3, 180, 8, 5, 90}, 1),
            new TrainingRecord(new double[]{8, 140, 6, 4, 75}, 1),
            new TrainingRecord(new double[]{4, 160, 7, 4, 85}, 1),
            new TrainingRecord(new double[]{18, 120, 4, 2, 45}, 1),
            new TrainingRecord(new double[]{50, 75, 1, 0, 10}, 0),
            new TrainingRecord(new double[]{30, 90, 2, 1, 20}, 0),
            new TrainingRecord(new double[]{2, 190, 9, 6, 95}, 1),
            new TrainingRecord(new double[]{42, 70, 1, 0, 8}, 0),
            new TrainingRecord(new double[]{10, 130, 5, 3, 60}, 1),
            new TrainingRecord(new double[]{54, 60, 0, 0, 3}, 0)
        );

    static class ChurnPredictor {

        private final double learningRate;
        private final int iterations;
        private final double l2;

        private final double[] weights = new double[FEATURES];

        private double bias = 0.0;
        private boolean trained = false;

        ChurnPredictor(
            double learningRate,
            int iterations,
            double l2
        ) {
            if (
                !Double.isFinite(learningRate) ||
                learningRate <= 0 ||
                iterations <= 0 ||
                !Double.isFinite(l2) ||
                l2 < 0
            ) {
                throw new IllegalArgumentException(
                    "Invalid training parameters."
                );
            }

            this.learningRate = learningRate;
            this.iterations = iterations;
            this.l2 = l2;
        }

        private static void validateCustomer(double[] features) {
            if (
                features == null ||
                features.length != FEATURES
            ) {
                throw new IllegalArgumentException(
                    "Exactly five customer features are required."
                );
            }

            for (int i = 0; i < FEATURES; i++) {
                if (!Double.isFinite(features[i])) {
                    throw new IllegalArgumentException(
                        FEATURE_NAMES[i] + " must be finite."
                    );
                }

                if (features[i] < 0 ||
                    features[i] > MAXIMUMS[i]) {

                    throw new IllegalArgumentException(
                        FEATURE_NAMES[i] +
                        " is outside the allowed range."
                    );
                }
            }
        }

        private static double[] transform(double[] features) {
            validateCustomer(features);

            double[] normalized = new double[FEATURES];

            for (int i = 0; i < FEATURES; i++) {
                normalized[i] = features[i] / SCALES[i];
            }

            return normalized;
        }

        private static double sigmoid(double value) {
            if (value >= 0) {
                return 1.0 / (
                    1.0 + Math.exp(-Math.min(value, 700))
                );
            }

            double expValue = Math.exp(
                Math.max(value, -700)
            );

            return expValue / (1.0 + expValue);
        }

        public void train(List<TrainingRecord> dataset) {
            if (dataset == null || dataset.size() < 2) {
                throw new IllegalArgumentException(
                    "At least two training records are required."
                );
            }

            List<TrainingRecord> normalizedData =
                new ArrayList<>();

            boolean hasPositive = false;
            boolean hasNegative = false;

            for (TrainingRecord record : dataset) {
                if (record == null) {
                    throw new IllegalArgumentException(
                        "Training record cannot be null."
                    );
                }

                if (record.label() != 0 && record.label() != 1) {
                    throw new IllegalArgumentException(
                        "Labels must be binary."
                    );
                }

                normalizedData.add(
                    new TrainingRecord(
                        transform(record.features()),
                        record.label()
                    )
                );

                hasPositive |= record.label() == 1;
                hasNegative |= record.label() == 0;
            }

            if (!hasPositive || !hasNegative) {
                throw new IllegalArgumentException(
                    "Training requires both churn classes."
                );
            }

            int count = normalizedData.size();

            for (int iteration = 0;
                 iteration < iterations;
                 iteration++) {

                double[] gradients = new double[FEATURES];
                double biasGradient = 0.0;

                for (TrainingRecord record : normalizedData) {
                    double[] features = record.features();

                    double score = bias;

                    for (int i = 0; i < FEATURES; i++) {
                        score += weights[i] * features[i];
                    }

                    double error =
                        sigmoid(score) - record.label();

                    biasGradient += error;

                    for (int i = 0; i < FEATURES; i++) {
                        gradients[i] += error * features[i];
                    }
                }

                bias -= learningRate * biasGradient / count;

                for (int i = 0; i < FEATURES; i++) {
                    double gradient =
                        gradients[i] / count +
                        l2 * weights[i];

                    weights[i] -= learningRate * gradient;
                }
            }

            trained = true;
        }

        public double predictProbability(double[] features) {
            if (!trained) {
                throw new IllegalStateException(
                    "Model must be trained first."
                );
            }

            double[] normalized = transform(features);

            double score = bias;

            for (int i = 0; i < FEATURES; i++) {
                score += weights[i] * normalized[i];
            }

            return sigmoid(score);
        }

        public Prediction predict(
            double[] features,
            double threshold
        ) {
            if (
                !Double.isFinite(threshold) ||
                threshold <= 0 ||
                threshold >= 1
            ) {
                throw new IllegalArgumentException(
                    "Threshold must be between 0 and 1."
                );
            }

            double probability =
                predictProbability(features);

            String risk;
            String action;

            if (probability >= 0.70) {
                risk = "High";
                action = "Immediate retention intervention";
            } else if (probability >= 0.40) {
                risk = "Medium";
                action = "Targeted retention campaign";
            } else {
                risk = "Low";
                action = "Continue regular engagement";
            }

            return new Prediction(
                probability,
                probability >= threshold ? 1 : 0,
                risk,
                action
            );
        }

        public void displayWeights() {
            System.out.println("\nMODEL COEFFICIENTS");

            System.out.printf("Bias: %.6f%n", bias);

            for (int i = 0; i < FEATURES; i++) {
                System.out.printf(
                    "%s: %.6f%n",
                    FEATURE_NAMES[i],
                    weights[i]
                );
            }
        }
    }

    public static void main(String[] args) {
        try {
            ChurnPredictor model =
                new ChurnPredictor(0.15, 3000, 0.01);

            model.train(TRAINING_DATA);

            double[][] customers = {
                {5, 175, 8, 5, 90},
                {36, 85, 1, 0, 10},
                {15, 125, 4, 2, 50}
            };

            System.out.println(
                "\nCUSTOMER CHURN PREDICTION"
            );

            System.out.println("=".repeat(55));

            for (int i = 0; i < customers.length; i++) {
                Prediction result =
                    model.predict(customers[i], 0.5);

                System.out.printf(
                    "%nCustomer %d%n",
                    i + 1
                );

                System.out.print("Features: ");

                for (double value : customers[i]) {
                    System.out.print(value + " ");
                }

                System.out.printf(
                    "%nChurn probability: %.2f%%%n",
                    result.probability() * 100
                );

                System.out.println(
                    "Prediction: " + result.churn()
                );

                System.out.println(
                    "Risk: " + result.risk()
                );

                System.out.println(
                    "Action: " + result.action()
                );
            }

            model.displayWeights();

        } catch (IllegalArgumentException |
                 IllegalStateException error) {

            System.err.println(
                "Error: " + error.getMessage()
            );

            System.exit(1);
        }
    }
}
