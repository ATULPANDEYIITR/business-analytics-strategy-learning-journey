#include <algorithm>
#include <array>
#include <iomanip>
#include <iostream>
#include <map>
#include <numeric>
#include <stdexcept>
#include <string>
#include <vector>
#include <set>
#include <cmath>

using namespace std;

enum class Category {
    Political,
    Economic,
    Social,
    Technological,
    Legal,
    Environmental
};

enum class FactorType {
    Threat,
    Opportunity
};

enum class Priority {
    Low,
    Medium,
    High,
    Critical
};

string categoryName(Category category) {
    switch (category) {
        case Category::Political: return "Political";
        case Category::Economic: return "Economic";
        case Category::Social: return "Social";
        case Category::Technological: return "Technological";
        case Category::Legal: return "Legal";
        case Category::Environmental: return "Environmental";
    }

    throw invalid_argument("Unknown category");
}

string priorityName(Priority priority) {
    switch (priority) {
        case Priority::Low: return "Low";
        case Priority::Medium: return "Medium";
        case Priority::High: return "High";
        case Priority::Critical: return "Critical";
    }

    throw invalid_argument("Unknown priority");
}

struct PESTLEFactor {
    string id;
    Category category;
    string title;
    string description;
    int likelihood;
    int impact;
    FactorType type;
    string owner;
    string evidence;
    string mitigation;

    void validate() const {
        if (id.empty() || title.empty() || description.empty() ||
            owner.empty()) {
            throw invalid_argument("Required factor fields are missing");
        }

        if (likelihood < 1 || likelihood > 5 ||
            impact < 1 || impact > 5) {
            throw invalid_argument("Scores must be between 1 and 5");
        }
    }

    int score() const {
        return likelihood * impact;
    }

    Priority priority() const {
        int value = score();

        if (value >= 20) return Priority::Critical;
        if (value >= 15) return Priority::High;
        if (value >= 8) return Priority::Medium;

        return Priority::Low;
    }
};

class GovernanceEngine {
private:
    string organisation;
    string industry;
    string country;

    map<string, PESTLEFactor> factors;

    map<Category, double> weights = {
        {Category::Political, 1.0},
        {Category::Economic, 1.0},
        {Category::Social, 1.0},
        {Category::Technological, 1.0},
        {Category::Legal, 1.0},
        {Category::Environmental, 1.0}
    };

public:
    GovernanceEngine(
        string organisationName,
        string industryName,
        string countryName
    )
        : organisation(move(organisationName)),
          industry(move(industryName)),
          country(move(countryName)) {

        if (organisation.empty() || industry.empty() || country.empty()) {
            throw invalid_argument("Organisation details are required");
        }
    }

    void addFactor(const PESTLEFactor& factor) {
        factor.validate();

        if (factors.count(factor.id)) {
            throw runtime_error("Duplicate factor ID");
        }

        factors.emplace(factor.id, factor);
    }

    void updateFactor(
        const string& id,
        int likelihood,
        int impact
    ) {
        auto it = factors.find(id);

        if (it == factors.end()) {
            throw out_of_range("Factor does not exist");
        }

        if (likelihood < 1 || likelihood > 5 ||
            impact < 1 || impact > 5) {
            throw invalid_argument("Invalid replacement score");
        }

        it->second.likelihood = likelihood;
        it->second.impact = impact;
    }

    void removeFactor(const string& id) {
        if (factors.erase(id) == 0) {
            throw out_of_range("Factor does not exist");
        }
    }

    void setWeight(Category category, double weight) {
        if (!isfinite(weight) || weight <= 0 || weight > 10) {
            throw invalid_argument("Invalid category weight");
        }

        weights[category] = weight;
    }

    double weightedScore(const PESTLEFactor& factor) const {
        return factor.score() * weights.at(factor.category);
    }

    vector<PESTLEFactor> rankedFactors() const {
        vector<PESTLEFactor> result;

        for (const auto& entry : factors) {
            result.push_back(entry.second);
        }

        stable_sort(
            result.begin(),
            result.end(),
            [this](const auto& a, const auto& b) {
                double first = weightedScore(a);
                double second = weightedScore(b);

                if (first != second) {
                    return first > second;
                }

                return a.score() > b.score();
            }
        );

        return result;
    }

    void printCategoryStatistics() const {
        cout << "\nCATEGORY STATISTICS\n";

        for (const auto& [category, weight] : weights) {
            int count = 0;
            int total = 0;
            int threats = 0;
            int opportunities = 0;

            for (const auto& [id, factor] : factors) {
                if (factor.category != category) {
                    continue;
                }

                ++count;
                total += factor.score();

                if (factor.type == FactorType::Threat) {
                    ++threats;
                } else {
                    ++opportunities;
                }
            }

            double average = count
                ? static_cast<double>(total) / count
                : 0.0;

            cout << left << setw(17) << categoryName(category)
                 << " Count=" << count
                 << " Average=" << fixed << setprecision(2) << average
                 << " Threats=" << threats
                 << " Opportunities=" << opportunities
                 << " Weight=" << weight << '\n';
        }
    }

    void printRankedFactors() const {
        cout << "\nPRIORITISED PESTLE FACTORS\n";

        for (const auto& factor : rankedFactors()) {
            cout << "\nID: " << factor.id
                 << "\nCategory: " << categoryName(factor.category)
                 << "\nTitle: " << factor.title
                 << "\nScore: " << factor.score()
                 << "\nWeighted score: "
                 << weightedScore(factor)
                 << "\nPriority: " << priorityName(factor.priority())
                 << "\nType: "
                 << (factor.type == FactorType::Threat
                    ? "Threat" : "Opportunity")
                 << "\nOwner: " << factor.owner
                 << "\nMitigation: " << factor.mitigation
                 << '\n';
        }
    }

    void simulateScenario(
        int likelihoodAdjustment,
        int impactAdjustment
    ) const {
        if (likelihoodAdjustment < -4 || likelihoodAdjustment > 4 ||
            impactAdjustment < -4 || impactAdjustment > 4) {
            throw invalid_argument("Scenario adjustment is invalid");
        }

        cout << "\nSCENARIO ANALYSIS\n";

        for (const auto& factor : rankedFactors()) {
            int likelihood = clamp(
                factor.likelihood + likelihoodAdjustment, 1, 5
            );

            int impact = clamp(
                factor.impact + impactAdjustment, 1, 5
            );

            cout << factor.id
                 << " Original=" << factor.score()
                 << " Scenario=" << likelihood * impact
                 << '\n';
        }
    }

    bool mergeStrategicDecision(
        const string& factorId,
        int requiredScore
    ) const {
        auto it = factors.find(factorId);

        if (it == factors.end()) {
            throw out_of_range("Factor not found");
        }

        return it->second.score() >= requiredScore;
    }

    void printExecutiveReport() const {
        cout << "\nEXECUTIVE PESTLE REPORT\n"
             << "Organisation: " << organisation << '\n'
             << "Industry: " << industry << '\n'
             << "Country: " << country << '\n'
             << "Total factors: " << factors.size() << '\n';

        printCategoryStatistics();
        printRankedFactors();
    }
};

int main() {
    try {
        GovernanceEngine engine(
            "National Digital Infrastructure Ltd",
            "Information Technology",
            "India"
        );

        vector<PESTLEFactor> examples = {
            {
                "P001", Category::Political,
                "Government digital infrastructure policy",
                "Public policy support for digital infrastructure.",
                4, 5, FactorType::Threat,
                "Policy Team", "Policy monitoring",
                "Monitor policy changes."
            },
            {
                "E001", Category::Economic,
                "Interest rate volatility",
                "Financing costs may affect investments.",
                3, 4, FactorType::Threat,
                "Finance Team", "Market analysis",
                "Apply scenario-based budgeting."
            },
            {
                "S001", Category::Social,
                "Digital literacy expansion",
                "Increasing adoption expands potential markets.",
                4, 4, FactorType::Opportunity,
                "Research Team", "Adoption assessment",
                "Expand accessible digital services."
            },
            {
                "T001", Category::Technological,
                "Cybersecurity threat escalation",
                "Cyberattacks can disrupt critical infrastructure.",
                5, 5, FactorType::Threat,
                "Security Team", "Threat intelligence",
                "Implement continuous monitoring."
            },
            {
                "L001", Category::Legal,
                "Data protection compliance",
                "Privacy obligations affect data processing.",
                4, 5, FactorType::Threat,
                "Legal Team", "Compliance assessment",
                "Maintain privacy controls."
            },
            {
                "ENV001", Category::Environmental,
                "Data centre energy consumption",
                "Energy demand affects costs and sustainability.",
                4, 4, FactorType::Threat,
                "Infrastructure Team", "Energy assessment",
                "Improve energy efficiency."
            },
            {
                "T002", Category::Technological,
                "Cloud automation",
                "Automation improves scalability.",
                4, 4, FactorType::Opportunity,
                "Engineering Team", "Technology assessment",
                "Evaluate automation investments."
            }
        };

        for (const auto& factor : examples) {
            engine.addFactor(factor);
        }

        engine.setWeight(Category::Technological, 1.3);
        engine.setWeight(Category::Legal, 1.2);

        engine.printExecutiveReport();

        engine.simulateScenario(1, 0);

        cout << "\nDECISION ELIGIBILITY\n";

        cout << "Cybersecurity escalation: "
             << (engine.mergeStrategicDecision("T001", 20)
                ? "High-priority intervention required"
                : "Standard monitoring")
             << '\n';

        engine.updateFactor("E001", 4, 4);

        cout << "\nUpdated economic factor score: "
             << engine.rankedFactors().back().score()
             << '\n';

        try {
            engine.addFactor(examples.front());
        } catch (const runtime_error& error) {
            cout << "\nDuplicate protection: "
                 << error.what() << '\n';
        }

    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
