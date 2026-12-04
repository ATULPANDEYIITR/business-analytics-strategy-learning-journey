#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <map>
#include <numeric>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <vector>

using namespace std;

/*
 * Value Chain Analysis and Competitive Advantage Engine.
 * C++17 implementation using domain modeling and STL algorithms.
 */

enum class Category {
    Primary,
    Support
};

enum class CompetitivePosition {
    Strength,
    Parity,
    Weakness,
    Unbenchmarked
};

struct Activity {
    string id;
    string name;
    Category category;
    double cost;
    double performance;
    double importance;
    double benchmark;
    string driver;
};

struct Initiative {
    string id;
    string activityId;
    string description;
    double investment;
    double annualSavings;
    double performanceGain;
    int years;
};

struct ActivityAssessment {
    string name;
    double costShare;
    double performance;
    double benchmarkGap;
    double priority;
    CompetitivePosition position;
};

struct FinancialResult {
    double revenue;
    double cost;
    double surplus;
    double margin;
};

class ValueChainEngine {
private:
    string companyName;
    string industry;
    double revenue;

    vector<Activity> activities;
    vector<Initiative> initiatives;

    unordered_map<string, size_t> activityIndex;

    static bool finiteNonNegative(double value) {
        return isfinite(value) && value >= 0;
    }

    static string categoryName(Category category) {
        return category == Category::Primary
            ? "Primary"
            : "Support";
    }

    static string positionName(CompetitivePosition position) {
        switch (position) {
            case CompetitivePosition::Strength:
                return "Competitive Strength";
            case CompetitivePosition::Parity:
                return "Industry Parity";
            case CompetitivePosition::Weakness:
                return "Competitive Weakness";
            default:
                return "Unbenchmarked";
        }
    }

public:
    ValueChainEngine(
        string company,
        string sector,
        double annualRevenue
    ) : companyName(move(company)),
        industry(move(sector)),
        revenue(annualRevenue) {

        if (companyName.empty() || industry.empty()) {
            throw invalid_argument("Company and industry are required.");
        }

        if (!isfinite(revenue) || revenue <= 0) {
            throw invalid_argument("Revenue must be positive.");
        }
    }

    void addActivity(const Activity& activity) {
        if (activity.id.empty() || activity.name.empty()) {
            throw invalid_argument("Activity identification is required.");
        }

        if (activityIndex.count(activity.id)) {
            throw invalid_argument("Duplicate activity identifier.");
        }

        if (!finiteNonNegative(activity.cost)) {
            throw invalid_argument("Invalid activity cost.");
        }

        if (!isfinite(activity.performance) ||
            activity.performance < 0 ||
            activity.performance > 100) {
            throw invalid_argument("Performance must be between 0 and 100.");
        }

        if (!isfinite(activity.importance) ||
            activity.importance < 0 ||
            activity.importance > 100) {
            throw invalid_argument("Importance must be between 0 and 100.");
        }

        if (!isfinite(activity.benchmark) ||
            activity.benchmark < 0 ||
            activity.benchmark > 100) {
            throw invalid_argument("Invalid benchmark.");
        }

        if (activity.driver.empty()) {
            throw invalid_argument("Competitive driver is required.");
        }

        activityIndex[activity.id] = activities.size();
        activities.push_back(activity);
    }

    void addInitiative(const Initiative& initiative) {
        if (initiative.id.empty() || initiative.description.empty()) {
            throw invalid_argument("Initiative identification is required.");
        }

        if (activityIndex.find(initiative.activityId) ==
            activityIndex.end()) {
            throw invalid_argument("Unknown target activity.");
        }

        auto duplicate = find_if(
            initiatives.begin(),
            initiatives.end(),
            [&](const Initiative& item) {
                return item.id == initiative.id;
            }
        );

        if (duplicate != initiatives.end()) {
            throw invalid_argument("Duplicate initiative.");
        }

        if (!finiteNonNegative(initiative.investment) ||
            !finiteNonNegative(initiative.annualSavings)) {
            throw invalid_argument("Invalid financial assumptions.");
        }

        if (!isfinite(initiative.performanceGain) ||
            initiative.performanceGain < 0 ||
            initiative.performanceGain > 100 ||
            initiative.years < 1 ||
            initiative.years > 50) {
            throw invalid_argument("Invalid initiative parameters.");
        }

        initiatives.push_back(initiative);
    }

    double totalCost() const {
        return accumulate(
            activities.begin(),
            activities.end(),
            0.0,
            [](double sum, const Activity& activity) {
                return sum + activity.cost;
            }
        );
    }

    double categoryCost(Category category) const {
        double total = 0;

        for (const auto& activity : activities) {
            if (activity.category == category) {
                total += activity.cost;
            }
        }

        return total;
    }

    FinancialResult financialResult() const {
        if (activities.empty()) {
            throw logic_error("No activities registered.");
        }

        double cost = totalCost();
        double surplus = revenue - cost;

        return {
            revenue,
            cost,
            surplus,
            surplus / revenue * 100
        };
    }

    double weightedValueCreationScore() const {
        double weightedTotal = 0;
        double totalWeight = 0;

        for (const auto& activity : activities) {
            weightedTotal +=
                activity.performance * activity.importance;

            totalWeight += activity.importance;
        }

        if (totalWeight == 0) {
            return 0;
        }

        return weightedTotal / totalWeight;
    }

    vector<ActivityAssessment> assessActivities() const {
        vector<ActivityAssessment> result;

        double total = totalCost();

        for (const auto& activity : activities) {
            double share = total > 0
                ? activity.cost / total * 100
                : 0;

            double gap = activity.performance - activity.benchmark;

            CompetitivePosition position;

            if (gap >= 10) {
                position = CompetitivePosition::Strength;
            } else if (gap <= -10) {
                position = CompetitivePosition::Weakness;
            } else {
                position = CompetitivePosition::Parity;
            }

            double priority =
                activity.importance *
                (100 - activity.performance) / 100;

            result.push_back({
                activity.name,
                share,
                activity.performance,
                gap,
                priority,
                position
            });
        }

        sort(
            result.begin(),
            result.end(),
            [](const ActivityAssessment& a,
               const ActivityAssessment& b) {
                return a.priority > b.priority;
            }
        );

        return result;
    }

    FinancialResult simulateScenario(
        double costReduction,
        double revenueGrowth
    ) const {
        if (!isfinite(costReduction) ||
            costReduction < 0 ||
            costReduction > 100) {
            throw invalid_argument("Invalid cost reduction.");
        }

        if (!isfinite(revenueGrowth) || revenueGrowth < -100) {
            throw invalid_argument("Invalid revenue growth.");
        }

        double projectedRevenue =
            revenue * (1 + revenueGrowth / 100);

        double projectedCost =
            totalCost() * (1 - costReduction / 100);

        double surplus = projectedRevenue - projectedCost;

        double margin = projectedRevenue > 0
            ? surplus / projectedRevenue * 100
            : 0;

        return {
            projectedRevenue,
            projectedCost,
            surplus,
            margin
        };
    }

    void evaluateInitiatives() const {
        cout << "\nSTRATEGIC INITIATIVE EVALUATION\n";

        for (const auto& initiative : initiatives) {
            double npv = -initiative.investment;

            // Savings are discounted at an illustrative 8% rate.
            constexpr double discountRate = 0.08;

            for (int year = 1; year <= initiative.years; ++year) {
                npv += initiative.annualSavings /
                    pow(1 + discountRate, year);
            }

            cout << initiative.description << "\n"
                 << "  Investment: " << initiative.investment << "\n"
                 << "  Annual savings: "
                 << initiative.annualSavings << "\n"
                 << "  Net present value: " << npv << "\n"
                 << "  Financially viable: "
                 << (npv > 0 ? "Yes" : "No") << "\n";
        }
    }

    void printReport() const {
        FinancialResult financial = financialResult();

        cout << fixed << setprecision(2);

        cout << "\nVALUE CHAIN ANALYSIS REPORT\n";
        cout << string(65, '=') << "\n";

        cout << "Company: " << companyName << "\n";
        cout << "Industry: " << industry << "\n";

        cout << "\nFINANCIAL ANALYSIS\n";
        cout << "Revenue: " << financial.revenue << "\n";
        cout << "Total activity cost: " << financial.cost << "\n";
        cout << "Operating surplus: " << financial.surplus << "\n";
        cout << "Operating margin: " << financial.margin << "%\n";

        cout << "\nACTIVITY COST STRUCTURE\n";
        cout << "Primary: "
             << categoryCost(Category::Primary) << "\n";
        cout << "Support: "
             << categoryCost(Category::Support) << "\n";

        cout << "\nVALUE CREATION SCORE: "
             << weightedValueCreationScore() << "/100\n";

        cout << "\nCOMPETITIVE POSITION ASSESSMENT\n";

        for (const auto& assessment : assessActivities()) {
            cout << assessment.name << "\n"
                 << "  Cost share: " << assessment.costShare << "%\n"
                 << "  Performance: " << assessment.performance << "\n"
                 << "  Benchmark gap: " << assessment.benchmarkGap << "\n"
                 << "  Position: "
                 << positionName(assessment.position) << "\n"
                 << "  Improvement priority: "
                 << assessment.priority << "\n";
        }

        evaluateInitiatives();
    }
};

int main() {
    try {
        ValueChainEngine engine(
            "Apex Manufacturing",
            "Industrial Manufacturing",
            10'000'000
        );

        vector<Activity> activities = {
            {"A01", "Inbound Logistics", Category::Primary,
             700000, 78, 80, 80, "Supplier coordination"},

            {"A02", "Operations", Category::Primary,
             2400000, 88, 100, 82, "Production efficiency"},

            {"A03", "Outbound Logistics", Category::Primary,
             850000, 82, 75, 85, "Delivery reliability"},

            {"A04", "Marketing and Sales", Category::Primary,
             1000000, 74, 85, 78, "Brand differentiation"},

            {"A05", "Service", Category::Primary,
             450000, 91, 90, 80, "Customer retention"},

            {"A06", "Procurement", Category::Support,
             550000, 76, 85, 80, "Strategic sourcing"},

            {"A07", "Technology Development", Category::Support,
             800000, 86, 95, 80, "Process innovation"},

            {"A08", "Human Resource Management", Category::Support,
             650000, 79, 70, 82, "Workforce capability"},

            {"A09", "Firm Infrastructure", Category::Support,
             600000, 83, 80, 80, "Organizational governance"}
        };

        for (const auto& activity : activities) {
            engine.addActivity(activity);
        }

        engine.addInitiative({
            "I01", "A02",
            "Production automation",
            300000, 180000, 8, 3
        });

        engine.addInitiative({
            "I02", "A01",
            "Supplier integration",
            120000, 75000, 5, 3
        });

        engine.printReport();

        cout << "\nSCENARIO ANALYSIS\n";

        FinancialResult scenario =
            engine.simulateScenario(10, 5);

        cout << fixed << setprecision(2);
        cout << "Projected revenue: " << scenario.revenue << "\n";
        cout << "Projected cost: " << scenario.cost << "\n";
        cout << "Projected surplus: " << scenario.surplus << "\n";
        cout << "Projected margin: " << scenario.margin << "%\n";

        // Verify financial reconciliation.
        if (abs(engine.totalCost() - 8'000'000) > 0.01) {
            throw logic_error("Cost reconciliation failed.");
        }

        if (abs(engine.financialResult().margin - 20.0) > 0.001) {
            throw logic_error("Margin calculation failed.");
        }

        cout << "\nVALIDATION PASSED\n";

        // Verify that invalid scenarios are rejected.
        try {
            engine.simulateScenario(120, 5);
            throw logic_error("Invalid scenario was accepted.");
        } catch (const invalid_argument&) {
            cout << "Invalid scenario correctly rejected.\n";
        }

    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << "\n";
        return 1;
    }

    return 0;
}
