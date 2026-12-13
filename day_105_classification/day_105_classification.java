import java.util.Locale;

/**
 * Customer Churn and Business Outcome Prediction
 *
 * Java 17
 * Logistic regression-based customer churn prediction.
 */

public class CustomerChurnPredictor {

    private static final String MODEL_VERSION = "1.0.0";
    private static final double THRESHOLD = 0.50;

    private static final double INTERCEPT = -2.4;
    private static final double TENURE_COEF = -0.035;
    private static final double CHARGE_COEF = 0.045;
    private static final double TICKETS_COEF = 0.42;
    private static final double LATE_PAYMENTS_COEF = 0.65;
    private static final double USAGE_DECLINE_COEF = 1.10;
    private static final double CONTRACT_COEF = 0.90;

    public record Customer(
        int tenureMonths,
        double monthlyCharge,
        int supportTickets,
        int latePayments,
        double usageDecline,
        int monthToMonth
    ) {}

    public record Prediction(
        double churnProbability,
        int prediction,
        String predictionLabel,
        String riskLevel,
        String recommendation
    ) {}

    private static void validateInteger(
        int value,
        int minimum,
        int maximum,
        String field
    ) {
        if (value < minimum || value > maximum) {
            throw new IllegalArgumentException(
                field + " must be between " +
                minimum + " and " + maximum + "."
            );
        }
    }

    private static void validateDouble(
        double value,
        double minimum,
        double maximum,
        String field
    ) {
        if (
            !Double.isFinite(value) ||
            value < minimum ||
            value > maximum
        ) {
            throw new IllegalArgumentException(
                field + " must be finite and between " +
                minimum + " and " + maximum + "."
            );
        }
    }

    private static double sigmoid(double value) {
        if (value >= 0.0) {
            return 1.0 / (1.0 + Math.exp(-value));
        }

        double exponential = Math.exp(value);
        return exponential / (1.0 + exponential);
    }

    private static void validateCustomer(Customer customer) {
        if (customer == null) {
            throw new IllegalArgumentException(
                "Customer cannot be null."
            );
        }

        validateInteger(
            customer.tenureMonths(), 0, 600, "tenureMonths"
        );

        validateDouble(
            customer.monthlyCharge(), 0, 1000000, "monthlyCharge"
        );

        validateInteger(
            customer.supportTickets(), 0, 10000, "supportTickets"
        );

        validateInteger(
            customer.latePayments(), 0, 10000, "latePayments"
        );

        validateDouble(
            customer.usageDecline(), 0, 1, "usageDecline"
        );

        validateInteger(
            customer.monthToMonth(), 0, 1, "monthToMonth"
        );
    }

    public Prediction predict(Customer customer) {
        validateCustomer(customer);

        double logit =
            INTERCEPT
            + TENURE_COEF * customer.tenureMonths()
            + CHARGE_COEF * customer.monthlyCharge()
            + TICKETS_COEF * customer.supportTickets()
            + LATE_PAYMENTS_COEF * customer.latePayments()
            + USAGE_DECLINE_COEF * customer.usageDecline()
            + CONTRACT_COEF * customer.monthToMonth();

        double probability = sigmoid(logit);

        int prediction = probability >= THRESHOLD ? 1 : 0;

        String label = prediction == 1 ? "CHURN" : "RETAIN";

        String riskLevel;
        String recommendation;

        if (probability >= 0.75) {
            riskLevel = "HIGH";

            recommendation =
                "Immediate retention intervention. " +
                "Contact customer and investigate service issues.";

        } else if (probability >= THRESHOLD) {
            riskLevel = "MEDIUM";

            recommendation =
                "Launch a proactive retention campaign and " +
                "review pricing and customer experience.";

        } else {
            riskLevel = "LOW";

            recommendation =
                "Maintain engagement and monitor customer activity.";
        }

        return new Prediction(
            probability,
            prediction,
            label,
            riskLevel,
            recommendation
        );
    }

    private static void printPrediction(Prediction result) {
        System.out.println("{");

        System.out.printf(
            Locale.ROOT,
            "  \"model_version\": \"%s\",%n",
            MODEL_VERSION
        );

        System.out.printf(
            Locale.ROOT,
            "  \"churn_probability\": %.6f,%n",
            result.churnProbability()
        );

        System.out.printf(
            Locale.ROOT,
            "  \"churn_probability_percentage\": %.2f,%n",
            result.churnProbability() * 100
        );

        System.out.printf(
            Locale.ROOT,
            "  \"prediction\": %d,%n",
            result.prediction()
        );

        System.out.printf(
            "  \"prediction_label\": \"%s\",%n",
            result.predictionLabel()
        );

        System.out.printf(
            "  \"risk_level\": \"%s\",%n",
            result.riskLevel()
        );

        System.out.printf(
            "  \"business_recommendation\": \"%s\"%n",
            result.recommendation()
        );

        System.out.println("}");
    }

    public static void main(String[] args) {
        try {
            Customer customer = new Customer(
                8,
                85.0,
                4,
                2,
                0.8,
                1
            );

            CustomerChurnPredictor predictor =
                new CustomerChurnPredictor();

            Prediction result = predictor.predict(customer);

            printPrediction(result);

        } catch (IllegalArgumentException error) {
            System.err.println(
                "Prediction error: " + error.getMessage()
            );

            System.exit(1);
        }
    }
}
