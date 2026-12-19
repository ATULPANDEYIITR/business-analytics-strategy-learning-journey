/*
 * Day 109: Prescriptive Analytics
 * Turn analytical estimates into an action recommendation by finding the most profitable feasible product mix under labor, material, and demand constraints.
 * Compile: g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_109_prescriptive_analytics.cpp -o day_109_prescriptive_analytics
 * Run: ./day_109_prescriptive_analytics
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
        const int laborCapacity = 100, materialCapacity = 140;
        const int profitA = 40, profitB = 30, laborA = 2, laborB = 1, materialA = 3, materialB = 2;
        int bestA = 0, bestB = 0, bestLabor = 0, bestMaterial = 0, bestProfit = -1;
        for (int a = 0; a <= 50; ++a) {
            for (int b = 0; b <= 70; ++b) {
                int labor = a * laborA + b * laborB;
                int material = a * materialA + b * materialB;
                if (labor <= laborCapacity && material <= materialCapacity) {
                    int contribution = a * profitA + b * profitB;
                    if (contribution > bestProfit) {
                        bestProfit = contribution; bestA = a; bestB = b;
                        bestLabor = labor; bestMaterial = material;
                    }
                }
            }
        }
        if (bestProfit < 0) { std::cerr << "No feasible plan.\n"; return 1; }
        std::cout << "PRESCRIPTIVE ANALYTICS | Optimal product mix\n"
                  << "Product A: " << bestA << " | Product B: " << bestB << "\n"
                  << "Contribution: " << bestProfit << "\n"
                  << "Labor used: " << bestLabor << "/" << laborCapacity
                  << " | Material used: " << bestMaterial << "/" << materialCapacity << "\n"
                  << "Unused labor: " << laborCapacity - bestLabor
                  << " | Unused material: " << materialCapacity - bestMaterial << "\n";
    return 0;
}
