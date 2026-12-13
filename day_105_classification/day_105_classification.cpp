#include <cmath>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string>

using namespace std;

/*
 * Customer Churn and Business Outcome Prediction
 * C++17
 *
 * Logistic regression-based churn probability estimation.
 */

class CustomerChurnPredictor {
private:
    static constexpr double INTERCEPT = -2.4;
    static constexpr double TENURE_COEF = -0.035;
    static constexpr double CHARGE_COEF = 0.045;
    static constexpr double TICKETS_COEF = 0.42;
    static constexpr double LATE_PAYMENTS_COEF = 0.65;
    static constexpr double USAGE_DECLINE_COEF = 1.10;
    static constexpr double CONTRACT_COEF = 0.90;

    static constexpr double THRESHOLD = 0.50;

    static void validateInteger(
        int value,
        int minimum,
        int maximum,
        const string& field
    ) {
        if (value < minimum || value > maximum) {
            throw invalid_argument(
                field + " must be between " +
                to_string(minimum) + " and " +
                to_string(maximum) + "."
            );
        }
    }

    static void validateDouble(
        double value,
        double minimum,
        double maximum,
        const string& field
    ) {
        if (!isfinite(value) || value < minimum || value > maximum) {
            throw invalid_argument(
                field + " must be finite and between " +
                to_string(minimum) + " and " +
                to_string(maximum) + "."
            );
        }
    }

    static double sigmoid(double value) {
        if (value >= 0.0) {
            return 1.0 / (1.0 + exp(-value));
        }

        double exponential = exp(value);
        return exponential / (1.0 + exponential);
    }

public:
    struct Customer {
        int tenure_months;
        double monthly_charge;
        int support_tickets;
        int late_payments;
        double usage_decline;
        int month_to_month;
    };

    struct Prediction {
        double probability;
        int prediction;
        string label;
        string risk_level;
        string recommendation;
    };

    Prediction predict(const Customer& customer) const {
        validateInteger(
            customer.tenure_months, 0, 600, "tenure_months"
        );

        validateDouble(
            customer.monthly_charge, 0, 1000000, "monthly_charge"
        );

        validateInteger(
            customer.support_tickets, 0, 10000, "support_tickets"
        );

        validateInteger(
            customer.late_payments, 0, 10000, "late_payments"
        );

        validateDouble(
            customer.usage_decline, 0, 1, "usage_decline"
        );

        validateInteger(
            customer.month_to_month, 0, 1, "month_to_month"
        );

        double logit =
            INTERCEPT +
            TENURE_COEF * customer.tenure_months +
            CHARGE_COEF * customer.monthly_charge +
            TICKETS_COEF * customer.support_tickets +
            LATE_PAYMENTS_COEF * customer.late_payments +
            USAGE_DECLINE_COEF * customer.usage_decline +
            CONTRACT_COEF * customer.month_to_month;

        double probability = sigmoid(logit);

        int prediction = probability >= THRESHOLD ? 1 : 0;

        Prediction result;
        result.probability = probability;
        result.prediction = prediction;
        result.label = prediction ? "CHURN" : "RETAIN";

        if (probability >= 0.75) {
            result.risk_level = "HIGH";
            result.recommendation =
                "Immediate retention intervention. "
                "Contact customer and investigate service issues.";
        } else if (probability >= THRESHOLD) {
            result.risk_level = "MEDIUM";
            result.recommendation =
                "Launch a proactive retention campaign and "
                "review pricing and customer experience.";
        } else {
            result.risk_level = "LOW";
            result.recommendation =
                "Maintain engagement and monitor customer activity.";
        }

        return result;
    }
};

int main() {
    try {
        CustomerChurnPredictor predictor;

        CustomerChurnPredictor::Customer customer{
            8,
            85.0,
            4,
            2,
            0.8,
            1
        };

        auto result = predictor.predict(customer);

        cout << fixed << setprecision(6);

        cout << "{\n";
        cout << "  \"model_version\": \"1.0.0\",\n";
        cout << "  \"churn_probability\": "
             << result.probability << ",\n";

        cout << "  \"churn_probability_percentage\": "
             << setprecision(2)
             << result.probability * 100 << ",\n";

        cout << "  \"prediction\": "
             << result.prediction << ",\n";

        cout << "  \"prediction_label\": \""
             << result.label << "\",\n";

        cout << "  \"risk_level\": \""
             << result.risk_level << "\",\n";

        cout << "  \"business_recommendation\": \""
             << result.recommendation << "\"\n";

        cout << "}\n";

    } catch (const exception& error) {
        cerr << "Prediction error: "
             << error.what() << '\n';

        return 1;
    }

    return 0;
}
