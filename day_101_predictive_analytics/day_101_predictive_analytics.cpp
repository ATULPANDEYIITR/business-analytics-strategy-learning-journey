#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <limits>
#include <numeric>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

enum class ModelState {
    Untrained,
    Trained,
    Evaluated,
    Approved,
    Rejected
};

enum class CheckStatus {
    Passed,
    Failed
};

struct Observation {
    int period;
    double actual;
};

struct Forecast {
    int period;
    double predicted;
    double lower;
    double upper;
};

struct Metrics {
    double mae;
    double rmse;
    double mape;
};

struct ReviewPolicy {
    double maximumMAPE = 15.0;
    double maximumRMSE = 15.0;
    size_t minimumTrainingSize = 5;
};

class Dataset {
private:
    vector<Observation> observations;

public:
    explicit Dataset(vector<Observation> data)
        : observations(move(data)) {
        validate();
    }

    void validate() const {
        if (observations.size() < 6) {
            throw invalid_argument("At least six observations are required.");
        }

        for (size_t i = 0; i < observations.size(); ++i) {
            const auto& item = observations[i];

            if (item.period < 0 ||
                !isfinite(item.actual) ||
                item.actual < 0) {
                throw invalid_argument("Invalid observation.");
            }

            if (i > 0 &&
                observations[i - 1].period >= item.period) {
                throw invalid_argument(
                    "Periods must be strictly increasing."
                );
            }
        }
    }

    const vector<Observation>& get() const {
        return observations;
    }

    pair<vector<Observation>, vector<Observation>>
    chronologicalSplit(size_t testSize) const {
        if (testSize == 0 || testSize >= observations.size()) {
            throw invalid_argument("Invalid test size.");
        }

        vector<Observation> training(
            observations.begin(),
            observations.end() - testSize
        );

        vector<Observation> testing(
            observations.end() - testSize,
            observations.end()
        );

        return {training, testing};
    }
};

class RegressionModel {
private:
    double intercept = 0.0;
    double slope = 0.0;
    double residualStd = 0.0;
    size_t trainingSize = 0;
    ModelState state = ModelState::Untrained;

public:
    void train(const vector<Observation>& data) {
        if (data.size() < 3) {
            throw invalid_argument("Insufficient training data.");
        }

        double meanX = 0.0;
        double meanY = 0.0;

        for (const auto& item : data) {
            meanX += item.period;
            meanY += item.actual;
        }

        meanX /= data.size();
        meanY /= data.size();

        double numerator = 0.0;
        double denominator = 0.0;

        for (const auto& item : data) {
            double dx = item.period - meanX;

            numerator += dx * (item.actual - meanY);
            denominator += dx * dx;
        }

        if (denominator <= numeric_limits<double>::epsilon()) {
            throw runtime_error("Zero independent-variable variance.");
        }

        slope = numerator / denominator;
        intercept = meanY - slope * meanX;

        double squaredError = 0.0;

        for (const auto& item : data) {
            double residual = item.actual - rawPredict(item.period);
            squaredError += residual * residual;
        }

        residualStd = sqrt(
            squaredError / max<size_t>(1, data.size() - 2)
        );

        trainingSize = data.size();
        state = ModelState::Trained;
    }

    double rawPredict(int period) const {
        return intercept + slope * period;
    }

    double predict(int period) const {
        if (state == ModelState::Untrained) {
            throw logic_error("Model has not been trained.");
        }

        if (period < 0) {
            throw invalid_argument("Invalid prediction period.");
        }

        return max(0.0, rawPredict(period));
    }

    Forecast forecast(int period) const {
        double predicted = predict(period);
        double margin = 1.96 * residualStd;

        return {
            period,
            predicted,
            max(0.0, predicted - margin),
            predicted + margin
        };
    }

    double getIntercept() const {
        return intercept;
    }

    double getSlope() const {
        return slope;
    }

    size_t getTrainingSize() const {
        return trainingSize;
    }

    ModelState getState() const {
        return state;
    }

    void setState(ModelState newState) {
        state = newState;
    }
};

class ModelEvaluator {
public:
    static Metrics evaluate(
        const vector<Observation>& testing,
        const vector<double>& predictions
    ) {
        if (testing.empty() ||
            testing.size() != predictions.size()) {
            throw invalid_argument("Invalid evaluation dimensions.");
        }

        double absoluteError = 0.0;
        double squaredError = 0.0;
        double percentageError = 0.0;
        size_t percentageCount = 0;

        for (size_t i = 0; i < testing.size(); ++i) {
            if (!isfinite(predictions[i])) {
                throw invalid_argument("Non-finite prediction.");
            }

            double actual = testing[i].actual;
            double error = actual - predictions[i];

            absoluteError += abs(error);
            squaredError += error * error;

            if (actual != 0.0) {
                percentageError += abs(error / actual);
                percentageCount++;
            }
        }

        double count = static_cast<double>(testing.size());

        return {
            absoluteError / count,
            sqrt(squaredError / count),
            percentageCount
                ? percentageError / percentageCount * 100.0
                : numeric_limits<double>::quiet_NaN()
        };
    }
};

class GovernanceEngine {
private:
    ReviewPolicy policy;

public:
    explicit GovernanceEngine(ReviewPolicy p) : policy(p) {}

    ModelState evaluate(
        const Metrics& metrics,
        size_t trainingSize
    ) const {
        if (trainingSize < policy.minimumTrainingSize) {
            return ModelState::Rejected;
        }

        if (!isfinite(metrics.mae) ||
            !isfinite(metrics.rmse) ||
            !isfinite(metrics.mape)) {
            return ModelState::Rejected;
        }

        if (metrics.mape > policy.maximumMAPE ||
            metrics.rmse > policy.maximumRMSE) {
            return ModelState::Rejected;
        }

        return ModelState::Approved;
    }
};

class ForecastService {
private:
    Dataset dataset;
    RegressionModel model;
    GovernanceEngine governance;

public:
    ForecastService(Dataset data, ReviewPolicy policy)
        : dataset(move(data)), governance(policy) {}

    void execute() {
        auto [training, testing] =
            dataset.chronologicalSplit(4);

        model.train(training);

        vector<double> predictions;

        for (const auto& item : testing) {
            predictions.push_back(model.predict(item.period));
        }

        Metrics metrics =
            ModelEvaluator::evaluate(testing, predictions);

        model.setState(ModelState::Evaluated);

        ModelState decision = governance.evaluate(
            metrics,
            model.getTrainingSize()
        );

        model.setState(decision);

        cout << "\nMODEL PARAMETERS\n";
        cout << "Intercept: " << model.getIntercept() << '\n';
        cout << "Slope: " << model.getSlope() << '\n';

        cout << "\nMODEL EVALUATION\n";
        cout << "MAE: " << metrics.mae << '\n';
        cout << "RMSE: " << metrics.rmse << '\n';
        cout << "MAPE: " << metrics.mape << "%\n";

        cout << "\nGOVERNANCE DECISION: "
             << (decision == ModelState::Approved
                    ? "APPROVED"
                    : "REJECTED")
             << '\n';

        if (decision != ModelState::Approved) {
            cout << "Forecast generation blocked.\n";
            return;
        }

        cout << "\nFUTURE FORECASTS\n";

        int nextPeriod = dataset.get().back().period + 1;

        for (int i = 0; i < 6; ++i) {
            Forecast item = model.forecast(nextPeriod + i);

            cout << "Period " << item.period
                 << " | Prediction: " << item.predicted
                 << " | Lower: " << item.lower
                 << " | Upper: " << item.upper
                 << '\n';
        }
    }
};

vector<Observation> createHistoricalData() {
    vector<double> values = {
        120, 126, 131, 135, 143, 148,
        154, 159, 165, 171, 176, 184,
        188, 195, 202, 208, 215, 221,
        227, 234, 241, 247, 254, 262
    };

    vector<Observation> data;

    for (size_t i = 0; i < values.size(); ++i) {
        data.push_back({
            static_cast<int>(i),
            values[i]
        });
    }

    return data;
}

int main() {
    cout << fixed << setprecision(4);

    try {
        Dataset dataset(createHistoricalData());

        ReviewPolicy policy;
        policy.maximumMAPE = 15.0;
        policy.maximumRMSE = 15.0;
        policy.minimumTrainingSize = 5;

        ForecastService service(
            move(dataset),
            policy
        );

        service.execute();

        // Verify duplicate-period rejection.
        try {
            Dataset invalid({
                {0, 10},
                {0, 20},
                {1, 30},
                {2, 40},
                {3, 50},
                {4, 60}
            });
        } catch (const invalid_argument& error) {
            cout << "\nVALIDATION TEST: "
                 << error.what() << '\n';
        }

    } catch (const exception& error) {
        cerr << "Application error: "
             << error.what() << '\n';

        return 1;
    }

    return 0;
}
