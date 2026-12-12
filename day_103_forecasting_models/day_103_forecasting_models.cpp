#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <iomanip>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

class ForecastingModels {
private:
    vector<double> data;

    static void validateParameters(
        double alpha,
        double beta,
        int periods
    ) {
        if (!isfinite(alpha) || alpha <= 0.0 || alpha > 1.0) {
            throw invalid_argument("Alpha must be in (0, 1].");
        }

        if (!isfinite(beta) || beta < 0.0 || beta > 1.0) {
            throw invalid_argument("Beta must be in [0, 1].");
        }

        if (periods < 1 || periods > 10000) {
            throw invalid_argument("Invalid forecast horizon.");
        }
    }

public:
    explicit ForecastingModels(vector<double> observations)
        : data(move(observations)) {

        if (data.size() < 3) {
            throw invalid_argument(
                "At least three observations are required."
            );
        }

        for (double value : data) {
            if (!isfinite(value)) {
                throw invalid_argument(
                    "Observations must be finite."
                );
            }
        }
    }

    double movingAverage(int window) const {
        if (window < 1 || window > static_cast<int>(data.size())) {
            throw invalid_argument("Invalid moving average window.");
        }

        double sum = 0.0;

        for (
            size_t i = data.size() - window;
            i < data.size();
            ++i
        ) {
            sum += data[i];
        }

        return sum / window;
    }

    double weightedMovingAverage(int window) const {
        if (window < 1 || window > static_cast<int>(data.size())) {
            throw invalid_argument("Invalid WMA window.");
        }

        double weightedSum = 0.0;
        double totalWeight = 0.0;

        for (int i = 0; i < window; ++i) {
            double weight = i + 1;
            double value = data[data.size() - window + i];

            weightedSum += weight * value;
            totalWeight += weight;
        }

        return weightedSum / totalWeight;
    }

    vector<double> exponentialSmoothing(
        double alpha,
        int periods
    ) const {
        validateParameters(alpha, 0.0, periods);

        double level = data[0];

        for (size_t i = 1; i < data.size(); ++i) {
            level =
                alpha * data[i] +
                (1.0 - alpha) * level;
        }

        return vector<double>(periods, level);
    }

    vector<double> holtForecast(
        double alpha,
        double beta,
        int periods
    ) const {
        validateParameters(alpha, beta, periods);

        double level = data[0];
        double trend = data[1] - data[0];

        for (size_t i = 2; i < data.size(); ++i) {
            double previousLevel = level;

            level =
                alpha * data[i] +
                (1.0 - alpha) * (level + trend);

            trend =
                beta * (level - previousLevel) +
                (1.0 - beta) * trend;
        }

        vector<double> forecasts;

        for (int step = 1; step <= periods; ++step) {
            double forecast = level + step * trend;

            if (!isfinite(forecast)) {
                throw overflow_error("Forecast overflow.");
            }

            forecasts.push_back(forecast);
        }

        return forecasts;
    }

    static vector<double> evaluate(
        const vector<double>& actual,
        const vector<double>& predicted
    ) {
        if (
            actual.empty() ||
            actual.size() != predicted.size()
        ) {
            throw invalid_argument(
                "Actual and predicted sizes must match."
            );
        }

        double absoluteError = 0.0;
        double squaredError = 0.0;
        double percentageError = 0.0;
        int percentageCount = 0;

        for (size_t i = 0; i < actual.size(); ++i) {
            if (
                !isfinite(actual[i]) ||
                !isfinite(predicted[i])
            ) {
                throw invalid_argument(
                    "Evaluation values must be finite."
                );
            }

            double error = actual[i] - predicted[i];

            absoluteError += abs(error);
            squaredError += error * error;

            if (actual[i] != 0.0) {
                percentageError +=
                    abs(error / actual[i]) * 100.0;

                percentageCount++;
            }
        }

        double n = static_cast<double>(actual.size());
        double mse = squaredError / n;

        double mape = percentageCount > 0
            ? percentageError / percentageCount
            : -1.0;

        return {
            absoluteError / n,
            mse,
            sqrt(mse),
            mape
        };
    }

    void run(
        int window,
        double alpha,
        double beta,
        int periods
    ) const {
        validateParameters(alpha, beta, periods);

        double sma = movingAverage(window);
        double wma = weightedMovingAverage(window);

        vector<double> ses =
            exponentialSmoothing(alpha, periods);

        vector<double> holt =
            holtForecast(alpha, beta, periods);

        cout << fixed << setprecision(4);

        cout << "\nHISTORICAL OBSERVATIONS\n";

        for (double value : data) {
            cout << value << " ";
        }

        cout << "\n\nSIMPLE MOVING AVERAGE\n";

        for (double value : vector<double>(periods, sma)) {
            cout << value << " ";
        }

        cout << "\n\nWEIGHTED MOVING AVERAGE\n";

        for (int i = 0; i < periods; ++i) {
            cout << wma << " ";
        }

        cout << "\n\nSIMPLE EXPONENTIAL SMOOTHING\n";

        for (double value : ses) {
            cout << value << " ";
        }

        cout << "\n\nHOLT LINEAR FORECAST\n";

        for (double value : holt) {
            cout << value << " ";
        }

        cout << "\n";
    }
};

int main() {
    try {
        vector<double> observations = {
            120, 125, 130, 128, 135,
            140, 145, 150, 148, 155
        };

        ForecastingModels model(observations);

        int window = 3;
        double alpha = 0.3;
        double beta = 0.2;
        int periods = 3;

        model.run(window, alpha, beta, periods);

        vector<double> actual = {140, 145, 150};
        vector<double> predicted = {138, 143, 147};

        vector<double> metrics =
            ForecastingModels::evaluate(actual, predicted);

        cout << "\nFORECAST ACCURACY\n";

        cout << "MAE: " << metrics[0] << "\n";
        cout << "MSE: " << metrics[1] << "\n";
        cout << "RMSE: " << metrics[2] << "\n";

        if (metrics[3] < 0) {
            cout << "MAPE: Undefined\n";
        } else {
            cout << "MAPE: " << metrics[3] << "%\n";
        }

    } catch (const exception& error) {
        cerr << "Error: " << error.what() << "\n";
        return EXIT_FAILURE;
    }

    return EXIT_SUCCESS;
}
