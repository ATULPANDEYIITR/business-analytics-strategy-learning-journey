/*
 * Day 108: Demand Forecasting
 * Estimate future product demand from historical observations using a transparent linear-trend forecast, then quantify in-sample forecast error.
 * Compile: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_108_demand_forecasting.cpp -o day_108_demand_forecasting
 * Run: ./day_108_demand_forecasting
 */

#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <numeric>
#include <string>
#include <vector>

int main() {
    std::cout << std::fixed << std::setprecision(2);
        const std::vector<double> demand{120, 125, 130, 128, 136, 142, 145, 151, 149, 158, 164, 170};
        if (demand.size() < 3) {
            std::cerr << "At least three demand observations are required.\n";
            return 1;
        }
        double meanY = std::accumulate(demand.begin(), demand.end(), 0.0) / demand.size();
        double meanT = (demand.size() + 1.0) / 2.0;
        double numerator = 0.0, denominator = 0.0;
        for (std::size_t i = 0; i < demand.size(); ++i) {
            if (!std::isfinite(demand[i]) || demand[i] < 0) {
                std::cerr << "Demand values must be finite and non-negative.\n";
                return 1;
            }
            double t = i + 1.0;
            numerator += (t - meanT) * (demand[i] - meanY);
            denominator += (t - meanT) * (t - meanT);
        }
        if (denominator == 0.0) return 1;
        double slope = numerator / denominator;
        double intercept = meanY - slope * meanT;
        double mae = 0.0, mape = 0.0;
        std::size_t nonZero = 0;
        for (std::size_t i = 0; i < demand.size(); ++i) {
            double fitted = intercept + slope * (i + 1.0);
            mae += std::abs(demand[i] - fitted);
            if (demand[i] > 0) { mape += std::abs(demand[i] - fitted) / demand[i]; ++nonZero; }
        }
        mae /= demand.size();
        mape = nonZero ? 100.0 * mape / nonZero : 0.0;
        std::cout << "DEMAND FORECASTING | Linear trend\n"
                  << "Trend: demand = " << intercept << " + " << slope << " * period\n"
                  << "MAE: " << mae << " units | MAPE: " << mape << "%\n";
        for (int t = static_cast<int>(demand.size()) + 1; t <= static_cast<int>(demand.size()) + 3; ++t)
            std::cout << "Month " << t << ": " << std::max(0.0, intercept + slope * t) << " units\n";
    return 0;
}
