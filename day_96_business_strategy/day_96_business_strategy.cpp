#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <map>
#include <numeric>
#include <set>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

/*
 * C++17 Business Strategy and Competitive Positioning Engine.
 *
 * The engine evaluates:
 * - Cost leadership
 * - Differentiation
 * - Focus
 *
 * It also calculates portfolio feasibility under a fixed
 * investment budget and evaluates repository-independent
 * strategic governance conditions.
 */

enum class StrategyType {
    CostLeadership,
    Differentiation,
    Focus
};

enum class RiskLevel {
    Low,
    Medium,
    High
};

string toString(StrategyType type) {
    switch (type) {
        case StrategyType::CostLeadership:
            return "Cost Leadership";
        case StrategyType::Differentiation:
            return "Differentiation";
        case StrategyType::Focus:
            return "Focus";
    }
    throw invalid_argument("Unknown strategy type.");
}

string toString(RiskLevel risk) {
    switch (risk) {
        case RiskLevel::Low:
            return "Low";
        case RiskLevel::Medium:
            return "Medium";
        case RiskLevel::High:
            return "High";
    }
    throw invalid_argument("Unknown risk level.");
}

void validateRange(
    const string& name,
    double value,
    double minimum = 0.0,
    double maximum = 100.0
) {
    if (
        !isfinite(value) ||
        value < minimum ||
        value > maximum
    ) {
        throw invalid_argument(
            name + " is outside the permitted range."
        );
    }
}

double normalize(double value) {
    return max(0.0, min(100.0, value));
}

struct MarketSegment {
    string name;
    double size;
    double growth;
    double priceSensitivity;
    double differentiationDemand;
    double competitiveIntensity;
    double profitability;

    void validate() const {
        if (name.empty()) {
            throw invalid_argument("Segment name is required.");
        }

        validateRange("Market size", size, 0.000001, 1e15);
        validateRange("Growth", growth);
        validateRange("Price sensitivity", priceSensitivity);
        validateRange("Differentiation demand", differentiationDemand);
        validateRange("Competitive intensity", competitiveIntensity);
        validateRange("Profitability", profitability);
    }
};

struct Capabilities {
    double operationalEfficiency;
    double innovation;
    double brandStrength;
    double customerRelationships;
    double financialCapacity;
    double specialization;

    void validate() const {
        validateRange("Operational efficiency", operationalEfficiency);
        validateRange("Innovation", innovation);
        validateRange("Brand strength", brandStrength);
        validateRange("Customer relationships", customerRelationships);
        validateRange("Financial capacity", financialCapacity);
        validateRange("Specialization", specialization);
    }
};

struct Strategy {
    int id;
    StrategyType type;
    string name;
    double investment;
    double expectedMargin;
    double executionRisk;
    double marketCoverage;
    double competitiveAdvantage;
    vector<int> dependencies;

    void validate() const {
        if (id <= 0 || name.empty()) {
            throw invalid_argument("Invalid strategy identity.");
        }

        validateRange("Investment", investment, 0, 1e15);
        validateRange("Expected margin", expectedMargin);
        validateRange("Execution risk", executionRisk);
        validateRange("Market coverage", marketCoverage);
        validateRange("Competitive advantage", competitiveAdvantage);

        set<int> uniqueDependencies;

        for (int dependency : dependencies) {
            if (dependency <= 0 || dependency == id) {
                throw invalid_argument("Invalid strategy dependency.");
            }

            if (!uniqueDependencies.insert(dependency).second) {
                throw invalid_argument("Duplicate strategy dependency.");
            }
        }
    }
};

struct Evaluation {
    int strategyId;
    string strategyName;
    string segment;
    double capabilityFit;
    double marketFit;
    double advantage;
    double riskPenalty;
    double score;
    double investment;
    bool feasible;
    RiskLevel risk;
};

class StrategyEngine {
private:
    double budget;
    double minimumCapabilityFit;

    double capabilityFit(
        const Strategy& strategy,
        const Capabilities& capabilities
    ) const {
        switch (strategy.type) {
            case StrategyType::CostLeadership:
                return (
                    capabilities.operationalEfficiency +
                    capabilities.financialCapacity
                ) / 2.0;

            case StrategyType::Differentiation:
                return (
                    capabilities.innovation +
                    capabilities.brandStrength +
                    capabilities.customerRelationships
                ) / 3.0;

            case StrategyType::Focus:
                return (
                    capabilities.specialization +
                    capabilities.customerRelationships
                ) / 2.0;
        }

        throw invalid_argument("Unsupported strategy.");
    }

    double marketFit(
        const Strategy& strategy,
        const MarketSegment& segment
    ) const {
        switch (strategy.type) {
            case StrategyType::CostLeadership:
                return (
                    segment.priceSensitivity * 0.40 +
                    segment.profitability * 0.20 +
                    strategy.marketCoverage * 0.20 +
                    20.0
                );

            case StrategyType::Differentiation:
                return (
                    segment.differentiationDemand * 0.45 +
                    segment.profitability * 0.25 +
                    segment.growth * 0.15 +
                    strategy.marketCoverage * 0.15
                );

            case StrategyType::Focus:
                return (
                    segment.differentiationDemand * 0.25 +
                    segment.priceSensitivity * 0.15 +
                    segment.profitability * 0.30 +
                    strategy.competitiveAdvantage * 0.30
                );
        }

        throw invalid_argument("Unsupported strategy.");
    }

public:
    explicit StrategyEngine(
        double investmentBudget,
        double minimumFit = 30.0
    ) : budget(investmentBudget),
        minimumCapabilityFit(minimumFit) {

        validateRange("Budget", budget, 0.000001, 1e15);
        validateRange("Minimum capability fit", minimumCapabilityFit);
    }

    Evaluation evaluate(
        const Strategy& strategy,
        const MarketSegment& segment,
        const Capabilities& capabilities
    ) const {

        strategy.validate();
        segment.validate();
        capabilities.validate();

        double fit = capabilityFit(strategy, capabilities);
        double market = marketFit(strategy, segment);

        double advantage =
            strategy.competitiveAdvantage * 0.60 +
            market * 0.40;

        double riskPenalty =
            strategy.executionRisk * 0.35 +
            segment.competitiveIntensity * 0.20;

        double score = normalize(
            fit * 0.30 +
            market * 0.30 +
            advantage * 0.40 -
            riskPenalty * 0.25
        );

        bool feasible =
            strategy.investment <= budget &&
            fit >= minimumCapabilityFit;

        RiskLevel risk = RiskLevel::Low;

        if (strategy.executionRisk >= 70) {
            risk = RiskLevel::High;
        } else if (strategy.executionRisk >= 35) {
            risk = RiskLevel::Medium;
        }

        return {
            strategy.id,
            strategy.name,
            segment.name,
            fit,
            market,
            advantage,
            riskPenalty,
            score,
            strategy.investment,
            feasible,
            risk
        };
    }

    vector<Evaluation> rank(
        const vector<Strategy>& strategies,
        const MarketSegment& segment,
        const Capabilities& capabilities
    ) const {

        vector<Evaluation> results;

        for (const auto& strategy : strategies) {
            results.push_back(
                evaluate(strategy, segment, capabilities)
            );
        }

        sort(
            results.begin(),
            results.end(),
            [](const Evaluation& a, const Evaluation& b) {
                if (a.feasible != b.feasible) {
                    return a.feasible > b.feasible;
                }
                return a.score > b.score;
            }
        );

        return results;
    }

    struct Portfolio {
        vector<Evaluation> selections;
        double investment = 0;
        double score = 0;
        double unusedBudget = 0;
    };

    Portfolio optimize(
        const vector<Strategy>& strategies,
        const MarketSegment& segment,
        const Capabilities& capabilities
    ) const {

        if (strategies.size() > 20) {
            throw invalid_argument(
                "Exact portfolio search supports at most 20 strategies."
            );
        }

        map<int, Evaluation> evaluated;
        map<int, Strategy> strategyById;

        for (const auto& strategy : strategies) {
            if (strategyById.count(strategy.id)) {
                throw invalid_argument("Duplicate strategy ID.");
            }

            strategyById[strategy.id] = strategy;

            Evaluation result = evaluate(
                strategy,
                segment,
                capabilities
            );

            if (result.feasible) {
                evaluated.emplace(strategy.id, result);
            }
        }

        vector<int> ids;

        for (const auto& item : evaluated) {
            ids.push_back(item.first);
        }

        Portfolio best;
        best.unusedBudget = budget;

        const unsigned long long total =
            1ULL << ids.size();

        for (unsigned long long mask = 1; mask < total; ++mask) {
            double cost = 0;
            double score = 0;
            vector<Evaluation> selected;
            set<int> selectedIds;
            set<StrategyType> selectedTypes;
            bool valid = true;

            for (size_t i = 0; i < ids.size(); ++i) {
                if (!(mask & (1ULL << i))) {
                    continue;
                }

                int id = ids[i];
                const Strategy& strategy = strategyById.at(id);

                for (int dependency : strategy.dependencies) {
                    if (!evaluated.count(dependency)) {
                        valid = false;
                        break;
                    }
                }

                if (!valid) break;

                cost += strategy.investment;
                score += evaluated.at(id).score;
                selected.push_back(evaluated.at(id));
                selectedIds.insert(id);
                selectedTypes.insert(strategy.type);
            }

            if (!valid || cost > budget) continue;

            // Every selected strategy dependency must also be selected.
            for (int id : selectedIds) {
                for (int dependency : strategyById.at(id).dependencies) {
                    if (!selectedIds.count(dependency)) {
                        valid = false;
                        break;
                    }
                }
                if (!valid) break;
            }

            if (!valid) continue;

            score -= (
                selected.size() - selectedTypes.size()
            ) * 12.0;

            if (score > best.score) {
                best.selections = selected;
                best.investment = cost;
                best.score = score;
                best.unusedBudget = budget - cost;
            }
        }

        return best;
    }
};

void printEvaluation(const Evaluation& result) {
    cout << left
         << setw(23) << result.strategyName
         << setw(20) << result.segment
         << " Fit: " << setw(7) << result.capabilityFit
         << " Market: " << setw(7) << result.marketFit
         << " Score: " << setw(7) << result.score
         << " Risk: " << setw(7) << toString(result.risk)
         << " Feasible: "
         << (result.feasible ? "Yes" : "No")
         << '\n';
}

int main() {
    try {
        cout << fixed << setprecision(2);

        Capabilities capabilities{
            85, 90, 75, 80, 85, 95
        };

        MarketSegment segment{
            "Enterprise Technology",
            250000,
            22,
            30,
            90,
            55,
            85
        };

        vector<Strategy> strategies{
            {
                1,
                StrategyType::CostLeadership,
                "Operational Scale",
                400000,
                15,
                35,
                95,
                85,
                {}
            },
            {
                2,
                StrategyType::Differentiation,
                "Premium Innovation",
                600000,
                35,
                45,
                75,
                90,
                {}
            },
            {
                3,
                StrategyType::Focus,
                "Enterprise Niche",
                250000,
                30,
                25,
                35,
                88,
                {}
            },
            {
                4,
                StrategyType::Differentiation,
                "Advanced Analytics",
                200000,
                32,
                30,
                45,
                92,
                {3}
            }
        };

        StrategyEngine engine(1000000);

        cout << "BUSINESS STRATEGY EVALUATION\n\n";

        auto rankings = engine.rank(
            strategies,
            segment,
            capabilities
        );

        for (const auto& result : rankings) {
            printEvaluation(result);
        }

        cout << "\nOPTIMIZED STRATEGY PORTFOLIO\n\n";

        auto portfolio = engine.optimize(
            strategies,
            segment,
            capabilities
        );

        for (const auto& result : portfolio.selections) {
            printEvaluation(result);
        }

        cout << "\nTotal investment: "
             << portfolio.investment << '\n';

        cout << "Unused budget: "
             << portfolio.unusedBudget << '\n';

        cout << "Portfolio score: "
             << portfolio.score << '\n';

        // Failure handling: negative investments must be rejected.
        try {
            Strategy invalid{
                99,
                StrategyType::Focus,
                "Invalid Strategy",
                -500,
                20,
                30,
                20,
                70,
                {}
            };

            engine.evaluate(
                invalid,
                segment,
                capabilities
            );

            throw runtime_error(
                "Validation failed to reject negative investment."
            );
        } catch (const invalid_argument& error) {
            cout << "\nValidation test passed: "
                 << error.what() << '\n';
        }

        // Edge case: an unaffordable strategy cannot be selected.
        Strategy expensive{
            100,
            StrategyType::Differentiation,
            "Capital Intensive Expansion",
            2000000,
            40,
            60,
            80,
            90,
            {}
        };

        auto expensiveResult = engine.evaluate(
            expensive,
            segment,
            capabilities
        );

        if (expensiveResult.feasible) {
            throw runtime_error(
                "Budget constraint was not enforced."
            );
        }

        cout << "Budget constraint test passed.\n";

    } catch (const exception& error) {
        cerr << "Execution error: "
             << error.what() << '\n';
        return 1;
    }

    return 0;
}
