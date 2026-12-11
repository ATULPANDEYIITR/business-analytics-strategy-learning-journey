#include <algorithm>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <map>
#include <numeric>
#include <optional>
#include <set>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

/*
 * Time-Series Analysis and Forecasting Engine
 * Standard: C++17
 *
 * Implements:
 * - Repository-style immutable observation ingestion
 * - Linear regression
 * - Additive seasonal decomposition
 * - Moving averages
 * - Forecast generation
 * - Forecast accuracy metrics
 * - CSV ingestion and JSON-compatible reporting
 */

namespace ts {

class TimeSeriesError : public std::runtime_error {
public:
    using std::runtime_error::runtime_error;
};

class ValidationError : public TimeSeriesError {
public:
    using TimeSeriesError::TimeSeriesError;
};

class InsufficientDataError : public TimeSeriesError {
public:
    using TimeSeriesError::TimeSeriesError;
};

enum class Frequency {
    Monthly = 12,
    Quarterly = 4,
    Weekly = 52
};

struct Observation {
    std::string period;
    double value;

    Observation(std::string p, double v)
        : period(std::move(p)), value(v) {
        if (period.size() != 10 ||
            period[4] != '-' ||
            period[7] != '-') {
            throw ValidationError("Period must use YYYY-MM-DD format.");
        }

        if (!std::isfinite(value)) {
            throw ValidationError("Observation must be finite.");
        }
    }
};

struct Trend {
    double slope;
    double intercept;
    double rSquared;

    double predict(std::size_t index) const {
        return intercept + slope * static_cast<double>(index);
    }
};

struct Forecast {
    std::size_t index;
    double predicted;
    double lower;
    double upper;
};

struct Metrics {
    double mae;
    double rmse;
    std::optional<double> mape;
};

class ObservationStore {
private:
    std::map<std::string, Observation> observations;

public:
    void add(const Observation& observation) {
        auto result = observations.emplace(
            observation.period,
            observation
        );

        if (!result.second) {
            throw ValidationError("Duplicate observation period.");
        }
    }

    std::vector<double> values() const {
        std::vector<double> result;
        result.reserve(observations.size());

        for (const auto& item : observations) {
            result.push_back(item.second.value);
        }

        return result;
    }

    const std::map<std::string, Observation>& all() const {
        return observations;
    }

    std::size_t size() const {
        return observations.size();
    }
};

double average(const std::vector<double>& values) {
    if (values.empty()) {
        throw InsufficientDataError("Cannot average empty data.");
    }

    return std::accumulate(
        values.begin(), values.end(), 0.0
    ) / static_cast<double>(values.size());
}

Trend fitTrend(const std::vector<double>& values) {
    const std::size_t n = values.size();

    if (n < 3) {
        throw InsufficientDataError(
            "At least three observations are required."
        );
    }

    const double xMean = (static_cast<double>(n) - 1.0) / 2.0;
    const double yMean = average(values);

    double numerator = 0.0;
    double denominator = 0.0;

    for (std::size_t i = 0; i < n; ++i) {
        const double x = static_cast<double>(i);

        numerator += (x - xMean) * (values[i] - yMean);
        denominator += (x - xMean) * (x - xMean);
    }

    if (denominator == 0.0) {
        throw ValidationError("Regression denominator is zero.");
    }

    const double slope = numerator / denominator;
    const double intercept = yMean - slope * xMean;

    double residualSS = 0.0;
    double totalSS = 0.0;

    for (std::size_t i = 0; i < n; ++i) {
        const double prediction =
            intercept + slope * static_cast<double>(i);

        residualSS += std::pow(values[i] - prediction, 2);
        totalSS += std::pow(values[i] - yMean, 2);
    }

    const double rSquared = totalSS == 0.0
        ? 1.0
        : 1.0 - residualSS / totalSS;

    return {slope, intercept, rSquared};
}

std::vector<double> movingAverage(
    const std::vector<double>& values,
    std::size_t window
) {
    if (window == 0 || window > values.size()) {
        throw ValidationError("Invalid moving-average window.");
    }

    std::vector<double> result(
        values.size(),
        std::numeric_limits<double>::quiet_NaN()
    );

    double sum = std::accumulate(
        values.begin(),
        values.begin() + static_cast<std::ptrdiff_t>(window),
        0.0
    );

    result[window - 1] = sum / static_cast<double>(window);

    for (std::size_t i = window; i < values.size(); ++i) {
        sum += values[i] - values[i - window];
        result[i] = sum / static_cast<double>(window);
    }

    return result;
}

std::vector<double> estimateSeasonality(
    const std::vector<double>& values,
    std::size_t period
) {
    if (period < 2 || values.size() < period * 2) {
        throw InsufficientDataError(
            "At least two seasonal cycles are required."
        );
    }

    const Trend trend = fitTrend(values);

    std::vector<std::vector<double>> groups(period);

    for (std::size_t i = 0; i < values.size(); ++i) {
        groups[i % period].push_back(
            values[i] - trend.predict(i)
        );
    }

    std::vector<double> seasonal(period);

    for (std::size_t i = 0; i < period; ++i) {
        seasonal[i] = average(groups[i]);
    }

    const double center = average(seasonal);

    for (double& value : seasonal) {
        value -= center;
    }

    return seasonal;
}

Metrics evaluate(
    const std::vector<double>& actual,
    const std::vector<double>& predicted
) {
    if (actual.empty() || actual.size() != predicted.size()) {
        throw ValidationError(
            "Actual and predicted arrays must have equal nonzero length."
        );
    }

    double absoluteError = 0.0;
    double squaredError = 0.0;
    double percentageError = 0.0;
    std::size_t percentageCount = 0;

    for (std::size_t i = 0; i < actual.size(); ++i) {
        if (!std::isfinite(actual[i]) ||
            !std::isfinite(predicted[i])) {
            throw ValidationError("Evaluation contains non-finite values.");
        }

        const double error = actual[i] - predicted[i];

        absoluteError += std::abs(error);
        squaredError += error * error;

        if (actual[i] != 0.0) {
            percentageError += std::abs(error / actual[i]);
            ++percentageCount;
        }
    }

    std::optional<double> mape;

    if (percentageCount > 0) {
        mape = percentageError /
            static_cast<double>(percentageCount) * 100.0;
    }

    const double count = static_cast<double>(actual.size());

    return {
        absoluteError / count,
        std::sqrt(squaredError / count),
        mape
    };
}

std::vector<Forecast> generateForecast(
    const std::vector<double>& values,
    const std::vector<double>& seasonal,
    std::size_t horizon,
    double confidenceMultiplier = 1.96
) {
    if (horizon == 0 || horizon > 120) {
        throw ValidationError("Forecast horizon must be 1 through 120.");
    }

    if (seasonal.empty() ||
        !std::isfinite(confidenceMultiplier) ||
        confidenceMultiplier <= 0.0) {
        throw ValidationError("Invalid forecasting configuration.");
    }

    const Trend trend = fitTrend(values);

    double residualSquares = 0.0;

    for (std::size_t i = 0; i < values.size(); ++i) {
        const double fitted =
            trend.predict(i) + seasonal[i % seasonal.size()];

        residualSquares += std::pow(values[i] - fitted, 2);
    }

    const double residualStd = std::sqrt(
        residualSquares /
        static_cast<double>(std::max<std::size_t>(1, values.size() - 2))
    );

    std::vector<Forecast> forecasts;
    forecasts.reserve(horizon);

    for (std::size_t step = 0; step < horizon; ++step) {
        const std::size_t index = values.size() + step;

        const double prediction =
            trend.predict(index) + seasonal[index % seasonal.size()];

        const double uncertainty =
            confidenceMultiplier *
            residualStd *
            std::sqrt(
                1.0 + static_cast<double>(step) /
                static_cast<double>(values.size())
            );

        forecasts.push_back({
            index,
            prediction,
            prediction - uncertainty,
            prediction + uncertainty
        });
    }

    return forecasts;
}

ObservationStore generateData(std::size_t years = 5) {
    if (years < 2 || years > 50) {
        throw ValidationError("Years must be between 2 and 50.");
    }

    const std::vector<double> seasonal = {
        -100, -60, -20, 20, 60, 100,
        130, 110, 70, 20, -40, -90
    };

    ObservationStore store;

    for (std::size_t i = 0; i < years * 12; ++i) {
        const int year = 2022 + static_cast<int>(i / 12);
        const int month = static_cast<int>(i % 12) + 1;

        const int noise = (static_cast<int>(i * 17) % 19 - 9) * 2;

        const double value =
            1000.0 +
            12.0 * static_cast<double>(i) +
            seasonal[i % 12] +
            noise;

        std::ostringstream period;
        period << year << "-"
               << std::setw(2) << std::setfill('0') << month
               << "-01";

        store.add(Observation(period.str(), value));
    }

    return store;
}

ObservationStore readCSV(const std::string& filename) {
    std::ifstream file(filename);

    if (!file) {
        throw TimeSeriesError("Unable to open input CSV.");
    }

    ObservationStore store;
    std::string line;
    std::size_t lineNumber = 0;

    while (std::getline(file, line)) {
        ++lineNumber;

        if (line.empty()) continue;

        if (lineNumber == 1) {
            if (line != "period,value") {
                throw ValidationError(
                    "Expected CSV header period,value."
                );
            }
            continue;
        }

        std::stringstream stream(line);
        std::string period;
        std::string valueText;

        if (!std::getline(stream, period, ',') ||
            !std::getline(stream, valueText, ',')) {
            throw ValidationError("Malformed CSV row.");
        }

        std::size_t consumed = 0;
        double value;

        try {
            value = std::stod(valueText, &consumed);

            if (consumed != valueText.size()) {
                throw ValidationError("Invalid numeric CSV value.");
            }

            store.add(Observation(period, value));

        } catch (const std::exception& error) {
            throw ValidationError(
                "Invalid CSV row " + std::to_string(lineNumber) +
                ": " + error.what()
            );
        }
    }

    return store;
}

void runTests() {
    const Trend trend = fitTrend({10, 12, 14, 16, 18});

    if (std::abs(trend.slope - 2.0) > 1e-9) {
        throw TimeSeriesError("Regression test failed.");
    }

    const auto averages = movingAverage({1, 2, 3, 4}, 2);

    if (std::abs(averages.back() - 3.5) > 1e-9) {
        throw TimeSeriesError("Moving-average test failed.");
    }

    const Metrics metrics = evaluate({10, 20}, {10, 18});

    if (std::abs(metrics.mae - 1.0) > 1e-9) {
        throw TimeSeriesError("Evaluation test failed.");
    }

    try {
        ObservationStore store;
        store.add(Observation("2025-01-01", 10));
        store.add(Observation("2025-01-01", 20));
        throw TimeSeriesError("Duplicate test failed.");
    } catch (const ValidationError&) {
    }

    std::cout << "All C++17 tests passed.\n";
}

void printReport(
    const std::vector<double>& values,
    const Trend& trend,
    const std::vector<double>& seasonal,
    const Metrics& metrics,
    const std::vector<Forecast>& forecasts
) {
    std::cout << std::fixed << std::setprecision(3);

    std::cout << "\nTIME-SERIES ANALYSIS REPORT\n";
    std::cout << "===========================\n";
    std::cout << "Observations: " << values.size() << "\n";
    std::cout << "Trend slope: " << trend.slope << "\n";
    std::cout << "Trend intercept: " << trend.intercept << "\n";
    std::cout << "R-squared: " << trend.rSquared << "\n";
    std::cout << "MAE: " << metrics.mae << "\n";
    std::cout << "RMSE: " << metrics.rmse << "\n";

    if (metrics.mape.has_value()) {
        std::cout << "MAPE: " << *metrics.mape << "%\n";
    } else {
        std::cout << "MAPE: undefined\n";
    }

    std::cout << "\nSEASONAL INDICES\n";

    for (std::size_t i = 0; i < seasonal.size(); ++i) {
        std::cout << "Period " << i + 1
                  << ": " << seasonal[i] << "\n";
    }

    std::cout << "\nFORECAST\n";
    std::cout << "Index\tPrediction\tLower\tUpper\n";

    for (const auto& item : forecasts) {
        std::cout << item.index << "\t"
                  << item.predicted << "\t"
                  << item.lower << "\t"
                  << item.upper << "\n";
    }
}

} // namespace ts

int main(int argc, char* argv[]) {
    try {
        if (argc > 1 && std::string(argv[1]) == "--test") {
            ts::runTests();
            return 0;
        }

        ts::ObservationStore store =
            argc > 1
            ? ts::readCSV(argv[1])
            : ts::generateData();

        const std::vector<double> values = store.values();

        if (values.size() < 24) {
            throw ts::InsufficientDataError(
                "Monthly analysis requires at least 24 observations."
            );
        }

        // Reserve the last 12 observations for out-of-sample evaluation.
        std::vector<double> training(
            values.begin(), values.end() - 12
        );

        std::vector<double> testing(
            values.end() - 12, values.end()
        );

        const ts::Trend validationTrend = ts::fitTrend(training);
        const auto validationSeasonal =
            ts::estimateSeasonality(training, 12);

        std::vector<double> predictions;

        for (std::size_t i = 0; i < testing.size(); ++i) {
            const std::size_t index = training.size() + i;

            predictions.push_back(
                validationTrend.predict(index) +
                validationSeasonal[index % 12]
            );
        }

        const ts::Metrics metrics =
            ts::evaluate(testing, predictions);

        const ts::Trend trend = ts::fitTrend(values);
        const auto seasonal = ts::estimateSeasonality(values, 12);

        const auto forecasts = ts::generateForecast(
            values, seasonal, 12
        );

        ts::printReport(
            values, trend, seasonal, metrics, forecasts
        );

    } catch (const std::exception& error) {
        std::cerr << "ERROR: " << error.what() << "\n";
        return 1;
    }

    return 0;
}
