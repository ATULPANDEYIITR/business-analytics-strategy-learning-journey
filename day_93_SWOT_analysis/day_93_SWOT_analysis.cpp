#include <algorithm>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <map>
#include <set>
#include <stdexcept>
#include <string>
#include <vector>

/*
 * SWOT Analysis and Repository-Independent Governance Engine
 *
 * C++17
 *
 * Implements:
 * - Internal and external factor classification
 * - Evidence and factor validation
 * - Weighted strategic prioritization
 * - TOWS strategy generation
 * - Resource feasibility
 * - Risk exposure evaluation
 * - Structured reporting
 *
 * Complexity:
 * - Factor insertion: O(log n)
 * - Factor ranking: O(n log n)
 * - TOWS generation: O(S*O + W*O + S*T + W*T)
 * - Strategy ranking: O(k log k)
 */

enum class Category {
    Strength,
    Weakness,
    Opportunity,
    Threat
};

enum class StrategyType {
    SO,
    WO,
    ST,
    WT
};

std::string categoryName(Category category) {
    switch (category) {
        case Category::Strength: return "Strength";
        case Category::Weakness: return "Weakness";
        case Category::Opportunity: return "Opportunity";
        case Category::Threat: return "Threat";
    }

    throw std::logic_error("Unknown category.");
}

std::string strategyName(StrategyType type) {
    switch (type) {
        case StrategyType::SO: return "SO";
        case StrategyType::WO: return "WO";
        case StrategyType::ST: return "ST";
        case StrategyType::WT: return "WT";
    }

    throw std::logic_error("Unknown strategy.");
}

struct Factor {
    std::string id;
    Category category;
    std::string description;
    int impact;
    double confidence;
    std::string evidence;
    std::string owner;

    double priority() const {
        return impact * confidence;
    }
};

struct Strategy {
    std::string id;
    StrategyType type;
    std::vector<std::string> factorIds;
    int benefit;
    int cost;
    double feasibility;

    double score() const {
        return benefit * feasibility / cost;
    }
};

class SWOTEngine {
private:
    std::string organization;
    std::map<std::string, Factor> factors;
    std::vector<Strategy> strategies;

    static void validateFactor(const Factor& factor) {
        if (factor.id.empty() ||
            factor.description.empty() ||
            factor.evidence.empty() ||
            factor.owner.empty()) {
            throw std::invalid_argument(
                "Factor fields cannot be empty."
            );
        }

        if (factor.impact < 1 || factor.impact > 5) {
            throw std::invalid_argument(
                "Impact must be between 1 and 5."
            );
        }

        if (!std::isfinite(factor.confidence) ||
            factor.confidence < 0 ||
            factor.confidence > 1) {
            throw std::invalid_argument(
                "Confidence must be between 0 and 1."
            );
        }
    }

    std::vector<Factor> select(Category category) const {
        std::vector<Factor> result;

        for (const auto& entry : factors) {
            if (entry.second.category == category) {
                result.push_back(entry.second);
            }
        }

        std::sort(
            result.begin(),
            result.end(),
            [](const Factor& a, const Factor& b) {
                if (a.priority() != b.priority()) {
                    return a.priority() > b.priority();
                }

                return a.id < b.id;
            }
        );

        return result;
    }

    void combine(
        StrategyType type,
        const std::vector<Factor>& first,
        const std::vector<Factor>& second
    ) {
        for (const Factor& a : first) {
            for (const Factor& b : second) {
                int benefit = std::clamp(
                    static_cast<int>(
                        std::round(
                            (a.priority() + b.priority()) * 2
                        )
                    ),
                    1,
                    10
                );

                int cost = std::max(1, 11 - benefit);

                double feasibility =
                    (a.confidence + b.confidence) / 2.0;

                Strategy strategy{
                    strategyName(type) + "-" + a.id + "-" + b.id,
                    type,
                    {a.id, b.id},
                    benefit,
                    cost,
                    feasibility
                };

                strategies.push_back(strategy);
            }
        }
    }

public:
    explicit SWOTEngine(std::string organizationName)
        : organization(std::move(organizationName)) {

        if (organization.empty()) {
            throw std::invalid_argument(
                "Organization name is required."
            );
        }
    }

    void addFactor(const Factor& factor) {
        validateFactor(factor);

        if (factors.count(factor.id)) {
            throw std::invalid_argument(
                "Duplicate factor ID: " + factor.id
            );
        }

        factors.emplace(factor.id, factor);
    }

    void generateStrategies() {
        strategies.clear();

        const auto strengths = select(Category::Strength);
        const auto weaknesses = select(Category::Weakness);
        const auto opportunities = select(Category::Opportunity);
        const auto threats = select(Category::Threat);

        combine(StrategyType::SO, strengths, opportunities);
        combine(StrategyType::WO, weaknesses, opportunities);
        combine(StrategyType::ST, strengths, threats);
        combine(StrategyType::WT, weaknesses, threats);

        std::sort(
            strategies.begin(),
            strategies.end(),
            [](const Strategy& a, const Strategy& b) {
                if (a.score() != b.score()) {
                    return a.score() > b.score();
                }

                return a.id < b.id;
            }
        );
    }

    bool isEligible(
        const std::string& strategyId,
        int availableCapacity,
        double minimumFeasibility = 0.5
    ) const {
        if (availableCapacity < 0 ||
            minimumFeasibility < 0 ||
            minimumFeasibility > 1) {
            throw std::invalid_argument(
                "Invalid eligibility parameters."
            );
        }

        auto iterator = std::find_if(
            strategies.begin(),
            strategies.end(),
            [&](const Strategy& strategy) {
                return strategy.id == strategyId;
            }
        );

        if (iterator == strategies.end()) {
            throw std::out_of_range("Unknown strategy ID.");
        }

        return iterator->cost <= availableCapacity &&
               iterator->feasibility >= minimumFeasibility;
    }

    std::map<std::string, double> allocateBudget(
        double budget
    ) const {
        if (!std::isfinite(budget) || budget <= 0) {
            throw std::invalid_argument(
                "Budget must be positive."
            );
        }

        if (strategies.empty()) {
            throw std::logic_error(
                "Strategies have not been generated."
            );
        }

        int totalCost = 0;

        for (const auto& strategy : strategies) {
            totalCost += strategy.cost;
        }

        std::map<std::string, double> result;

        for (const auto& strategy : strategies) {
            result[strategy.id] =
                budget * strategy.cost / totalCost;
        }

        return result;
    }

    void printReport() const {
        std::cout << "\nSWOT ANALYSIS\n";
        std::cout << "Organization: " << organization << "\n";

        for (Category category : {
            Category::Strength,
            Category::Weakness,
            Category::Opportunity,
            Category::Threat
        }) {
            std::cout << "\n" << categoryName(category) << "\n";

            for (const auto& factor : select(category)) {
                std::cout
                    << factor.id << " | "
                    << factor.description
                    << " | Impact: " << factor.impact
                    << " | Confidence: " << factor.confidence
                    << " | Priority: " << factor.priority()
                    << "\n";
            }
        }

        std::cout << "\nTOWS STRATEGIES\n";

        for (const auto& strategy : strategies) {
            std::cout
                << strategy.id
                << " | Benefit: " << strategy.benefit
                << " | Cost: " << strategy.cost
                << " | Feasibility: " << strategy.feasibility
                << " | Score: " << strategy.score()
                << "\n";
        }
    }

    const std::vector<Strategy>& getStrategies() const {
        return strategies;
    }
};

int main() {
    try {
        SWOTEngine engine(
            "Enterprise Technology Services"
        );

        const std::vector<Factor> sampleFactors = {
            {"S1", Category::Strength,
             "Experienced technical workforce",
             5, 0.95, "Workforce audit", "HR"},

            {"S2", Category::Strength,
             "Established customer relationships",
             4, 0.90, "Retention report", "Sales"},

            {"W1", Category::Weakness,
             "Legacy technology infrastructure",
             5, 0.95, "Infrastructure audit", "IT"},

            {"W2", Category::Weakness,
             "Limited research budget",
             4, 0.85, "Financial assessment", "Finance"},

            {"O1", Category::Opportunity,
             "Enterprise cloud adoption",
             5, 0.90, "Market analysis", "Strategy"},

            {"O2", Category::Opportunity,
             "Cybersecurity service demand",
             4, 0.95, "Industry report", "Sales"},

            {"T1", Category::Threat,
             "Increasing cyberattack frequency",
             5, 0.95, "Threat assessment", "Security"},

            {"T2", Category::Threat,
             "Aggressive market competition",
             4, 0.90, "Competitor analysis", "Strategy"}
        };

        for (const auto& factor : sampleFactors) {
            engine.addFactor(factor);
        }

        engine.generateStrategies();
        engine.printReport();

        std::cout << "\nRESOURCE ALLOCATION\n";

        const auto allocations =
            engine.allocateBudget(100000.0);

        for (const auto& allocation : allocations) {
            std::cout
                << allocation.first << ": "
                << std::fixed << std::setprecision(2)
                << allocation.second << "\n";
        }

        const auto& strategies = engine.getStrategies();

        if (!strategies.empty()) {
            std::cout << "\nTOP STRATEGY ELIGIBILITY: "
                      << std::boolalpha
                      << engine.isEligible(
                          strategies.front().id,
                          10
                      )
                      << "\n";
        }

        // Invalid input must be rejected.
        bool rejected = false;

        try {
            engine.addFactor({
                "BAD",
                Category::Strength,
                "Invalid impact",
                8,
                0.5,
                "Test evidence",
                "Testing"
            });
        } catch (const std::invalid_argument&) {
            rejected = true;
        }

        if (!rejected) {
            throw std::runtime_error(
                "Factor validation failed."
            );
        }

        std::cout << "\nValidation tests passed.\n";

    } catch (const std::exception& error) {
        std::cerr
            << "SWOT engine failure: "
            << error.what() << "\n";

        return 1;
    }

    return 0;
}
