#include <algorithm>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

struct Observation {
    double marketingSpend;
    double revenue;
};

struct RegressionModel {
    double intercept;
    double slope;
    double rSquared;
    double rmse;
    double mae;
    size_t observations;

    double predict(double spend) const {
        if (!isfinite(spend)) {
            throw invalid_argument("Prediction input must be finite.");
        }

        return intercept + slope * spend;
    }
};

void validateDataset(const vector<Observation>& data) {
    if (data.size() < 3) {
        throw invalid_argument("At least three observations are required.");
    }

    double meanX = 0.0;

    for (const auto& item : data) {
        if (!isfinite(item.marketingSpend) ||
            !isfinite(item.revenue)) {
            throw invalid_argument("Dataset contains non-finite values.");
        }

        meanX += item.marketingSpend;
    }

    meanX /= static_cast<double>(data.size());

    double varianceX = 0.0;

    for (const auto& item : data) {
        varianceX += pow(item.marketingSpend - meanX, 2);
    }

    if (varianceX <= 1e-12) {
        throw invalid_argument("Marketing spend must have variation.");
    }
}

vector<Observation> loadCSV(const string& filename) {
    if (filename.empty() || filename.find("..") != string::npos ||
        filename.find('/') != string::npos ||
        filename.find('\\') != string::npos) {
        throw invalid_argument("Use a CSV filename in the current directory.");
    }

    ifstream file(filename);

    if (!file.is_open()) {
        throw runtime_error("Unable to open CSV file.");
    }

    string line;

    if (!getline(file, line)) {
        throw runtime_error("CSV file is empty.");
    }

    stringstream headerStream(line);
    string field;
    vector<string> headers;

    while (getline(headerStream, field, ',')) {
        headers.push_back(field);
    }

    auto xIt = find(headers.begin(), headers.end(), "marketing_spend");
    auto yIt = find(headers.begin(), headers.end(), "revenue");

    if (xIt == headers.end() || yIt == headers.end()) {
        throw invalid_argument("Required CSV columns are missing.");
    }

    size_t xIndex = distance(headers.begin(), xIt);
    size_t yIndex = distance(headers.begin(), yIt);

    vector<Observation> data;
    size_t row = 1;

    while (getline(file, line)) {
        ++row;

        if (line.empty()) {
            continue;
        }

        stringstream stream(line);
        vector<string> values;

        while (getline(stream, field, ',')) {
            values.push_back(field);
        }

        if (values.size() != headers.size()) {
            throw invalid_argument("Invalid CSV structure at row " +
                                   to_string(row));
        }

        try {
            size_t xPos = 0;
            size_t yPos = 0;

            double x = stod(values[xIndex], &xPos);
            double y = stod(values[yIndex], &yPos);

            if (xPos != values[xIndex].size() ||
                yPos != values[yIndex].size()) {
                throw invalid_argument("Invalid numeric value.");
            }

            data.push_back({x, y});
        } catch (const exception&) {
            throw invalid_argument("Invalid numeric data at row " +
                                   to_string(row));
        }
    }

    validateDataset(data);
    return data;
}

RegressionModel trainRegression(const vector<Observation>& data) {
    validateDataset(data);

    const size_t n = data.size();

    double meanX = 0.0;
    double meanY = 0.0;

    for (const auto& item : data) {
        meanX += item.marketingSpend;
        meanY += item.revenue;
    }

    meanX /= n;
    meanY /= n;

    double covariance = 0.0;
    double varianceX = 0.0;
    double totalVariance = 0.0;

    for (const auto& item : data) {
        double dx = item.marketingSpend - meanX;
        double dy = item.revenue - meanY;

        covariance += dx * dy;
        varianceX += dx * dx;
        totalVariance += dy * dy;
    }

    double slope = covariance / varianceX;
    double intercept = meanY - slope * meanX;

    double squaredError = 0.0;
    double absoluteError = 0.0;

    for (const auto& item : data) {
        double prediction = intercept + slope * item.marketingSpend;
        double residual = item.revenue - prediction;

        squaredError += residual * residual;
        absoluteError += abs(residual);
    }

    double rSquared = totalVariance > 0.0
        ? 1.0 - squaredError / totalVariance
        : 1.0;

    return {
        intercept,
        slope,
        rSquared,
        sqrt(squaredError / n),
        absoluteError / n,
        n
    };
}

int main(int argc, char* argv[]) {
    try {
        double spend = 15000.0;
        string csvFile;

        for (int i = 1; i < argc; ++i) {
            string argument = argv[i];

            if (argument == "--spend" && i + 1 < argc) {
                spend = stod(argv[++i]);
            } else if (argument == "--csv" && i + 1 < argc) {
                csvFile = argv[++i];
            } else {
                throw invalid_argument("Unknown or incomplete argument.");
            }
        }

        if (!isfinite(spend) || spend < 0.0) {
            throw invalid_argument(
                "Marketing spend must be finite and non-negative."
            );
        }

        vector<Observation> data;

        if (!csvFile.empty()) {
            data = loadCSV(csvFile);
        } else {
            data = {
                {1000, 12000}, {2000, 18000},
                {3000, 22000}, {4000, 28000},
                {5000, 31000}, {6000, 39000},
                {7000, 42000}, {8000, 48000},
                {9000, 52000}, {10000, 57000}
            };
        }

        RegressionModel model = trainRegression(data);
        double prediction = model.predict(spend);

        cout << fixed << setprecision(4);
        cout << "\nPREDICTIVE BUSINESS REGRESSION MODEL\n";
        cout << "---------------------------------------------\n";
        cout << "Observations      : " << model.observations << '\n';
        cout << "Intercept         : " << model.intercept << '\n';
        cout << "Slope             : " << model.slope << '\n';
        cout << "R-squared         : " << model.rSquared << '\n';
        cout << "RMSE              : " << model.rmse << '\n';
        cout << "MAE               : " << model.mae << '\n';
        cout << "Marketing spend   : " << spend << '\n';
        cout << "Predicted revenue : " << prediction << '\n';
        cout << "---------------------------------------------\n";

        if (model.rSquared < 0.5) {
            cout << "Warning: Low explanatory power.\n";
        }

    } catch (const exception& error) {
        cerr << "Error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
