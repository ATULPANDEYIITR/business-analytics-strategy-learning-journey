#include <algorithm>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <limits>
#include <map>
#include <numeric>
#include <random>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

class CustomerSegmentation {
private:
    int k;
    int maxIterations;
    mt19937 generator;

    vector<double> means;
    vector<double> scales;
    vector<vector<double>> centroids;
    vector<int> labels;

    static double distance(
        const vector<double>& a,
        const vector<double>& b
    ) {
        double result = 0.0;

        for (size_t i = 0; i < a.size(); ++i) {
            double difference = a[i] - b[i];
            result += difference * difference;
        }

        return sqrt(result);
    }

    vector<vector<double>> normalize(
        const vector<vector<double>>& data
    ) {
        if (data.empty()) {
            throw invalid_argument("Dataset cannot be empty.");
        }

        size_t dimensions = data[0].size();

        if (dimensions == 0) {
            throw invalid_argument("At least one feature is required.");
        }

        for (const auto& row : data) {
            if (row.size() != dimensions) {
                throw invalid_argument("Inconsistent feature dimensions.");
            }

            for (double value : row) {
                if (!isfinite(value)) {
                    throw invalid_argument("Non-finite input value.");
                }
            }
        }

        means.assign(dimensions, 0.0);
        scales.assign(dimensions, 0.0);

        for (size_t j = 0; j < dimensions; ++j) {
            for (const auto& row : data) {
                means[j] += row[j];
            }

            means[j] /= data.size();

            for (const auto& row : data) {
                double difference = row[j] - means[j];
                scales[j] += difference * difference;
            }

            scales[j] = sqrt(scales[j] / data.size());

            if (scales[j] == 0.0) {
                scales[j] = 1.0;
            }
        }

        vector<vector<double>> result = data;

        for (auto& row : result) {
            for (size_t j = 0; j < dimensions; ++j) {
                row[j] = (row[j] - means[j]) / scales[j];
            }
        }

        return result;
    }

    vector<vector<double>> initialize(
        const vector<vector<double>>& data
    ) {
        vector<vector<double>> centers;

        uniform_int_distribution<size_t> first(0, data.size() - 1);
        centers.push_back(data[first(generator)]);

        while (static_cast<int>(centers.size()) < k) {
            vector<double> distances(data.size());
            double total = 0.0;

            for (size_t i = 0; i < data.size(); ++i) {
                double minimum = numeric_limits<double>::max();

                for (const auto& center : centers) {
                    double d = distance(data[i], center);
                    minimum = min(minimum, d * d);
                }

                distances[i] = minimum;
                total += minimum;
            }

            if (total == 0.0) {
                vector<vector<double>> candidates;

                for (const auto& row : data) {
                    bool duplicate = false;

                    for (const auto& center : centers) {
                        if (distance(row, center) == 0.0) {
                            duplicate = true;
                            break;
                        }
                    }

                    if (!duplicate) {
                        candidates.push_back(row);
                    }
                }

                if (candidates.empty()) {
                    throw invalid_argument(
                        "Insufficient distinct customer profiles."
                    );
                }

                uniform_int_distribution<size_t> choice(
                    0, candidates.size() - 1
                );

                centers.push_back(candidates[choice(generator)]);
                continue;
            }

            uniform_real_distribution<double> distribution(0.0, total);
            double threshold = distribution(generator);
            size_t selected = data.size() - 1;

            for (size_t i = 0; i < distances.size(); ++i) {
                threshold -= distances[i];

                if (threshold <= 0.0) {
                    selected = i;
                    break;
                }
            }

            centers.push_back(data[selected]);
        }

        return centers;
    }

public:
    explicit CustomerSegmentation(
        int clusters = 3,
        int iterations = 200,
        unsigned int seed = 42
    ) : k(clusters), maxIterations(iterations), generator(seed) {

        if (k < 2) {
            throw invalid_argument("k must be at least 2.");
        }

        if (maxIterations < 1) {
            throw invalid_argument("Iterations must be positive.");
        }
    }

    vector<int> fit(const vector<vector<double>>& rawData) {
        if (rawData.size() < static_cast<size_t>(k)) {
            throw invalid_argument("Number of records must be at least k.");
        }

        auto data = normalize(rawData);

        centroids = initialize(data);
        labels.assign(data.size(), -1);

        for (int iteration = 0; iteration < maxIterations; ++iteration) {
            vector<int> newLabels(data.size());

            for (size_t i = 0; i < data.size(); ++i) {
                double minimum = numeric_limits<double>::max();
                int best = 0;

                for (int cluster = 0; cluster < k; ++cluster) {
                    double d = distance(data[i], centroids[cluster]);

                    if (d < minimum) {
                        minimum = d;
                        best = cluster;
                    }
                }

                newLabels[i] = best;
            }

            vector<vector<vector<double>>> groups(k);

            for (size_t i = 0; i < data.size(); ++i) {
                groups[newLabels[i]].push_back(data[i]);
            }

            vector<vector<double>> nextCentroids(k);

            for (int cluster = 0; cluster < k; ++cluster) {
                if (groups[cluster].empty()) {
                    size_t farthest = 0;
                    double maximum = -1.0;

                    for (size_t i = 0; i < data.size(); ++i) {
                        double nearest = numeric_limits<double>::max();

                        for (const auto& center : centroids) {
                            nearest = min(
                                nearest,
                                distance(data[i], center)
                            );
                        }

                        if (nearest > maximum) {
                            maximum = nearest;
                            farthest = i;
                        }
                    }

                    nextCentroids[cluster] = data[farthest];
                    continue;
                }

                size_t dimensions = data[0].size();

                nextCentroids[cluster].assign(dimensions, 0.0);

                for (const auto& row : groups[cluster]) {
                    for (size_t j = 0; j < dimensions; ++j) {
                        nextCentroids[cluster][j] += row[j];
                    }
                }

                for (double& value : nextCentroids[cluster]) {
                    value /= groups[cluster].size();
                }
            }

            double movement = 0.0;

            for (int cluster = 0; cluster < k; ++cluster) {
                movement = max(
                    movement,
                    distance(centroids[cluster], nextCentroids[cluster])
                );
            }

            bool unchanged = (newLabels == labels);

            centroids = nextCentroids;
            labels = newLabels;

            if (unchanged && movement < 1e-6) {
                break;
            }
        }

        return labels;
    }

    int predict(const vector<double>& record) const {
        if (centroids.empty()) {
            throw logic_error("Model must be fitted first.");
        }

        if (record.size() != means.size()) {
            throw invalid_argument("Incorrect prediction dimensions.");
        }

        vector<double> normalized(record.size());

        for (size_t i = 0; i < record.size(); ++i) {
            if (!isfinite(record[i])) {
                throw invalid_argument("Invalid prediction value.");
            }

            normalized[i] = (record[i] - means[i]) / scales[i];
        }

        int best = 0;
        double minimum = numeric_limits<double>::max();

        for (int cluster = 0; cluster < k; ++cluster) {
            double d = distance(normalized, centroids[cluster]);

            if (d < minimum) {
                minimum = d;
                best = cluster;
            }
        }

        return best;
    }

    double inertia(const vector<vector<double>>& rawData) const {
        if (labels.size() != rawData.size()) {
            throw logic_error("Invalid evaluation dataset.");
        }

        double result = 0.0;

        for (size_t i = 0; i < rawData.size(); ++i) {
            vector<double> row(rawData[i].size());

            if (row.size() != means.size()) {
                throw invalid_argument("Incorrect feature dimensions.");
            }

            for (size_t j = 0; j < row.size(); ++j) {
                if (!isfinite(rawData[i][j])) {
                    throw invalid_argument("Invalid evaluation value.");
                }

                row[j] = (rawData[i][j] - means[j]) / scales[j];
            }

            double d = distance(row, centroids[labels[i]]);
            result += d * d;
        }

        return result;
    }

    void report(const vector<vector<double>>& data) const {
        map<int, vector<size_t>> groups;

        for (size_t i = 0; i < labels.size(); ++i) {
            groups[labels[i]].push_back(i);
        }

        cout << fixed << setprecision(2);

        cout << "\nCUSTOMER SEGMENTATION REPORT\n";
        cout << "Total customers: " << data.size() << "\n";
        cout << "Number of clusters: " << k << "\n";
        cout << "Inertia: " << inertia(data) << "\n\n";

        for (const auto& [cluster, indices] : groups) {
            cout << "Cluster " << cluster << "\n";
            cout << "Customer count: " << indices.size() << "\n";
            cout << "Percentage: "
                 << 100.0 * indices.size() / data.size()
                 << "%\n";

            for (size_t j = 0; j < means.size(); ++j) {
                double average = 0.0;

                for (size_t index : indices) {
                    average += data[index][j];
                }

                average /= indices.size();

                cout << "Feature " << j + 1
                     << " average: " << average << "\n";
            }

            cout << "\n";
        }
    }
};

vector<vector<double>> sampleData() {
    return {
        {25000, 20, 2},
        {28000, 25, 3},
        {32000, 30, 3},
        {90000, 90, 15},
        {95000, 85, 14},
        {85000, 95, 16},
        {55000, 50, 7},
        {60000, 55, 8},
        {58000, 45, 6}
    };
}

int main(int argc, char* argv[]) {
    try {
        int k = 3;

        if (argc == 3 && string(argv[1]) == "--clusters") {
            size_t consumed = 0;
            k = stoi(argv[2], &consumed);

            if (consumed != string(argv[2]).size()) {
                throw invalid_argument("Invalid cluster count.");
            }
        } else if (argc != 1) {
            throw invalid_argument(
                "Usage: ./segmentation [--clusters K]"
            );
        }

        auto data = sampleData();

        CustomerSegmentation model(k);
        model.fit(data);

        model.report(data);

        cout << "New customer prediction:\n";
        cout << "Cluster: "
             << model.predict({62000, 60, 9})
             << "\n";

    } catch (const exception& error) {
        cerr << "Error: " << error.what() << "\n";
        return 1;
    }

    return 0;
}
