#include <algorithm>
#include <array>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

/*
 * Customer Churn Prediction using Logistic Regression.
 * C++17 implementation with batch gradient descent.
 */

constexpr int FEATURES = 5;

const array<string, FEATURES> FEATURE_NAMES = {
    "tenure_months",
    "monthly_charges",
    "support_tickets",
    "late_payments",
    "usage_drop_pct"
};

const array<double, FEATURES> SCALES = {
    60.0, 200.0, 10.0, 6.0, 100.0
};

const array<double, FEATURES> MINIMUMS = {
    0, 0, 0, 0, 0
};

const array<double, FEATURES> MAXIMUMS = {
    600, 100000, 10000, 10000, 100
};

using Customer = array<double, FEATURES>;

struct TrainingRecord {
    Customer features;
    int label;
};

const vector<TrainingRecord> TRAINING_DATA = {
    {{48, 65, 0, 0, 5}, 0},
    {{36, 80, 1, 0, 10}, 0},
    {{60, 55, 0, 0, 5}, 0},
    {{24, 95, 2, 1, 15}, 0},
    {{12, 110, 3, 1, 30}, 0},
    {{6, 150, 5, 3, 65}, 1},
    {{3, 180, 8, 5, 90}, 1},
    {{8, 140, 6, 4, 75}, 1},
    {{4, 160, 7, 4, 85}, 1},
    {{18, 120, 4, 2, 45}, 1},
    {{50, 75, 1, 0, 10}, 0},
    {{30, 90, 2, 1, 20}, 0},
    {{2, 190, 9, 6, 95}, 1},
    {{42, 70, 1, 0, 8}, 0},
    {{10, 130, 5, 3, 60}, 1},
    {{54, 60, 0, 0, 3}, 0}
};

void validateCustomer(const Customer& features) {
    for (int i = 0; i < FEATURES; ++i) {
        if (!isfinite(features[i])) {
            throw invalid_argument(
                FEATURE_NAMES[i] + " must be finite."
            );
        }

        if (
            features[i] < MINIMUMS[i] ||
            features[i] > MAXIMUMS[i]
        ) {
            throw invalid_argument(
                FEATURE_NAMES[i] + " is outside the allowed range."
            );
        }
    }
}

double sigmoid(double value) {
    if (value >= 0) {
        return 1.0 / (1.0 + exp(-min(value, 700.0)));
    }

    double expValue = exp(max(value, -700.0));

    return expValue / (1.0 + expValue);
}

struct Prediction {
    double probability;
    int churn;
    string risk;
    string action;
};

class ChurnPredictor {
private:
    array<double, FEATURES> weights{};
    double bias = 0.0;
    double learningRate;
    int iterations;
    double l2;
    bool trained = false;

    Customer transform(const Customer& features) const {
        validateCustomer(features);

        Customer normalized{};

        for (int i = 0; i < FEATURES; ++i) {
            normalized[i] = features[i] / SCALES[i];
        }

        return normalized;
    }

public:
    ChurnPredictor(
        double learningRate = 0.15,
        int iterations = 3000,
        double l2 = 0.01
    ) : learningRate(learningRate),
        iterations(iterations),
        l2(l2) {

        if (
            !isfinite(learningRate) ||
            learningRate <= 0 ||
            iterations <= 0 ||
            !isfinite(l2) ||
            l2 < 0
        ) {
            throw invalid_argument("Invalid training parameters.");
        }

        weights.fill(0.0);
    }

    void train(const vector<TrainingRecord>& dataset) {
        if (dataset.size() < 2) {
            throw invalid_argument(
                "At least two training records are required."
            );
        }

        vector<pair<Customer, int>> normalizedData;

        bool hasPositive = false;
        bool hasNegative = false;

        for (const auto& record : dataset) {
            if (record.label != 0 && record.label != 1) {
                throw invalid_argument("Labels must be binary.");
            }

            normalizedData.push_back({
                transform(record.features),
                record.label
            });

            hasPositive |= record.label == 1;
            hasNegative |= record.label == 0;
        }

        if (!hasPositive || !hasNegative) {
            throw invalid_argument(
                "Training requires both churn classes."
            );
        }

        const double count = dataset.size();

        for (int iteration = 0;
             iteration < iterations;
             ++iteration) {

            array<double, FEATURES> gradients{};
            double biasGradient = 0.0;

            for (const auto& record : normalizedData) {
                const Customer& features = record.first;
                int label = record.second;

                double score = bias;

                for (int i = 0; i < FEATURES; ++i) {
                    score += weights[i] * features[i];
                }

                double error = sigmoid(score) - label;

                biasGradient += error;

                for (int i = 0; i < FEATURES; ++i) {
                    gradients[i] += error * features[i];
                }
            }

            bias -= learningRate * biasGradient / count;

            for (int i = 0; i < FEATURES; ++i) {
                double gradient =
                    gradients[i] / count + l2 * weights[i];

                weights[i] -= learningRate * gradient;
            }
        }

        trained = true;
    }

    double predictProbability(const Customer& features) const {
        if (!trained) {
            throw runtime_error("Model has not been trained.");
        }

        Customer normalized = transform(features);

        double score = bias;

        for (int i = 0; i < FEATURES; ++i) {
            score += weights[i] * normalized[i];
        }

        return sigmoid(score);
    }

    Prediction predict(
        const Customer& features,
        double threshold = 0.5
    ) const {
        if (
            !isfinite(threshold) ||
            threshold <= 0 ||
            threshold >= 1
        ) {
            throw invalid_argument(
                "Threshold must be between 0 and 1."
            );
        }

        double probability = predictProbability(features);

        string risk;
        string action;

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

        return {
            probability,
            probability >= threshold ? 1 : 0,
            risk,
            action
        };
    }

    void displayWeights() const {
        cout << "\nMODEL COEFFICIENTS\n";
        cout << "Bias: " << bias << '\n';

        for (int i = 0; i < FEATURES; ++i) {
            cout << FEATURE_NAMES[i]
                 << ": " << weights[i] << '\n';
        }
    }
};

int main() {
    try {
        ChurnPredictor model;

        model.train(TRAINING_DATA);

        vector<Customer> customers = {
            {5, 175, 8, 5, 90},
            {36, 85, 1, 0, 10},
            {15, 125, 4, 2, 50}
        };

        cout << fixed << setprecision(4);

        cout << "\nCUSTOMER CHURN PREDICTION\n";
        cout << string(55, '=') << '\n';

        for (size_t i = 0; i < customers.size(); ++i) {
            Prediction result = model.predict(customers[i]);

            cout << "\nCustomer " << i + 1 << '\n';

            cout << "Features: ";

            for (double value : customers[i]) {
                cout << value << " ";
            }

            cout << "\nChurn probability: "
                 << result.probability * 100 << "%\n";

            cout << "Prediction: " << result.churn << '\n';
            cout << "Risk: " << result.risk << '\n';
            cout << "Action: " << result.action << '\n';
        }

        model.displayWeights();

    } catch (const exception& error) {
        cerr << "Error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
