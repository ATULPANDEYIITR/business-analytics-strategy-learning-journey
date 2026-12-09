#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <map>
#include <set>
#include <stdexcept>
#include <string>
#include <vector>

enum class DecisionStatus {
    Draft,
    Evaluating,
    Review,
    Approved,
    Rejected,
    Deferred,
    Implemented
};

enum class RiskSeverity {
    Low,
    Medium,
    High,
    Critical
};

struct Criterion {
    std::string name;
    double weight;
    bool maximize = true;
};

struct Risk {
    std::string description;
    double probability;
    double financialImpact;
    RiskSeverity severity;

    double expectedLoss() const {
        return probability * financialImpact;
    }
};

struct Alternative {
    std::string id;
    std::string name;
    std::map<std::string, double> scores;
    double cost;
    double benefit;
    std::vector<Risk> risks;
    bool constraintsSatisfied = true;
};

struct ProtectionPolicy {
    double maximumBudget;
    double minimumWeightedScore;
    double minimumNetValue;
    bool requireCompliance;
    bool prohibitCriticalRisk;
    std::size_t requiredApprovals;
};

struct Evaluation {
    std::string alternativeId;
    std::string name;
    double weightedScore;
    double expectedLoss;
    double netValue;
    bool eligible;
    std::vector<std::string> violations;
};

class GovernanceEngine {
private:
    std::vector<Criterion> criteria;
    std::vector<Alternative> alternatives;
    ProtectionPolicy policy;

    DecisionStatus status = DecisionStatus::Draft;
    std::string selectedId;
    std::set<std::string> approvals;
    std::vector<std::string> auditLog;

    static bool finite(double value) {
        return std::isfinite(value);
    }

    void validate() const {
        if (criteria.empty() || alternatives.empty()) {
            throw std::invalid_argument(
                "Criteria and alternatives cannot be empty."
            );
        }

        if (!finite(policy.maximumBudget) ||
            !finite(policy.minimumWeightedScore) ||
            !finite(policy.minimumNetValue) ||
            policy.maximumBudget < 0 ||
            policy.minimumWeightedScore < 0 ||
            policy.minimumWeightedScore > 100) {
            throw std::invalid_argument("Invalid governance policy.");
        }

        std::set<std::string> criterionNames;
        double totalWeight = 0;

        for (const auto& criterion : criteria) {
            if (criterion.name.empty() ||
                !finite(criterion.weight) ||
                criterion.weight < 0 ||
                !criterionNames.insert(criterion.name).second) {
                throw std::invalid_argument("Invalid criterion.");
            }
            totalWeight += criterion.weight;
        }

        if (totalWeight <= 0) {
            throw std::invalid_argument("Total weight must be positive.");
        }

        std::set<std::string> alternativeIds;

        for (const auto& alternative : alternatives) {
            if (alternative.id.empty() || alternative.name.empty() ||
                !alternativeIds.insert(alternative.id).second ||
                !finite(alternative.cost) ||
                !finite(alternative.benefit) ||
                alternative.cost < 0 ||
                alternative.benefit < 0) {
                throw std::invalid_argument("Invalid alternative.");
            }

            for (const auto& criterion : criteria) {
                auto score = alternative.scores.find(criterion.name);

                if (score == alternative.scores.end() ||
                    !finite(score->second) ||
                    score->second < 0 ||
                    score->second > 100) {
                    throw std::invalid_argument(
                        "Missing or invalid alternative score."
                    );
                }
            }

            for (const auto& risk : alternative.risks) {
                if (!finite(risk.probability) ||
                    !finite(risk.financialImpact) ||
                    risk.probability < 0 ||
                    risk.probability > 1 ||
                    risk.financialImpact < 0) {
                    throw std::invalid_argument("Invalid risk.");
                }
            }
        }
    }

    double expectedLoss(const Alternative& alternative) const {
        double loss = 0;

        for (const auto& risk : alternative.risks) {
            loss += risk.expectedLoss();
        }

        return loss;
    }

    bool hasCriticalRisk(const Alternative& alternative) const {
        return std::any_of(
            alternative.risks.begin(),
            alternative.risks.end(),
            [](const Risk& risk) {
                return risk.severity == RiskSeverity::Critical;
            }
        );
    }

    double calculateScore(const Alternative& alternative) const {
        double totalWeight = 0;
        double result = 0;

        for (const auto& criterion : criteria) {
            double minimum = 100;
            double maximum = 0;

            for (const auto& other : alternatives) {
                double value = other.scores.at(criterion.name);
                minimum = std::min(minimum, value);
                maximum = std::max(maximum, value);
            }

            double value = alternative.scores.at(criterion.name);
            double normalized = 100;

            if (maximum != minimum) {
                normalized = criterion.maximize
                    ? (value - minimum) / (maximum - minimum) * 100
                    : (maximum - value) / (maximum - minimum) * 100;
            }

            result += normalized * criterion.weight;
            totalWeight += criterion.weight;
        }

        return result / totalWeight;
    }

    void log(const std::string& event) {
        auditLog.push_back(event);
    }

    Alternative& findAlternative(const std::string& id) {
        auto iterator = std::find_if(
            alternatives.begin(),
            alternatives.end(),
            [&](const Alternative& alternative) {
                return alternative.id == id;
            }
        );

        if (iterator == alternatives.end()) {
            throw std::invalid_argument("Alternative not found.");
        }

        return *iterator;
    }

    const Alternative& findAlternative(const std::string& id) const {
        auto iterator = std::find_if(
            alternatives.begin(),
            alternatives.end(),
            [&](const Alternative& alternative) {
                return alternative.id == id;
            }
        );

        if (iterator == alternatives.end()) {
            throw std::invalid_argument("Alternative not found.");
        }

        return *iterator;
    }

public:
    GovernanceEngine(
        std::vector<Criterion> criteriaInput,
        std::vector<Alternative> alternativesInput,
        ProtectionPolicy policyInput
    )
        : criteria(std::move(criteriaInput)),
          alternatives(std::move(alternativesInput)),
          policy(policyInput) {
        validate();
        log("Decision initialized.");
    }

    std::vector<Evaluation> evaluate() const {
        std::vector<Evaluation> results;

        for (const auto& alternative : alternatives) {
            Evaluation evaluation{
                alternative.id,
                alternative.name,
                calculateScore(alternative),
                expectedLoss(alternative),
                alternative.benefit -
                    alternative.cost -
                    expectedLoss(alternative),
                true,
                {}
            };

            auto fail = [&](const std::string& reason) {
                evaluation.eligible = false;
                evaluation.violations.push_back(reason);
            };

            if (alternative.cost > policy.maximumBudget) {
                fail("Budget exceeded");
            }

            if (evaluation.weightedScore <
                policy.minimumWeightedScore) {
                fail("Minimum strategic score not satisfied");
            }

            if (evaluation.netValue < policy.minimumNetValue) {
                fail("Minimum risk-adjusted value not satisfied");
            }

            if (!alternative.constraintsSatisfied &&
                policy.requireCompliance) {
                fail("Mandatory compliance requirement failed");
            }

            if (policy.prohibitCriticalRisk &&
                hasCriticalRisk(alternative)) {
                fail("Critical risk prohibited");
            }

            results.push_back(std::move(evaluation));
        }

        std::sort(
            results.begin(),
            results.end(),
            [](const Evaluation& a, const Evaluation& b) {
                if (a.eligible != b.eligible) {
                    return a.eligible > b.eligible;
                }
                if (a.weightedScore != b.weightedScore) {
                    return a.weightedScore > b.weightedScore;
                }
                return a.netValue > b.netValue;
            }
        );

        return results;
    }

    void transition(DecisionStatus next, const std::string& actor) {
        if (actor.empty()) {
            throw std::invalid_argument("Actor is required.");
        }

        bool allowed = false;

        switch (status) {
            case DecisionStatus::Draft:
                allowed = next == DecisionStatus::Evaluating ||
                          next == DecisionStatus::Rejected;
                break;

            case DecisionStatus::Evaluating:
                allowed = next == DecisionStatus::Review ||
                          next == DecisionStatus::Rejected ||
                          next == DecisionStatus::Deferred;
                break;

            case DecisionStatus::Review:
                allowed = next == DecisionStatus::Approved ||
                          next == DecisionStatus::Rejected ||
                          next == DecisionStatus::Deferred;
                break;

            case DecisionStatus::Approved:
                allowed = next == DecisionStatus::Implemented ||
                          next == DecisionStatus::Deferred;
                break;

            case DecisionStatus::Rejected:
                allowed = next == DecisionStatus::Draft;
                break;

            case DecisionStatus::Deferred:
                allowed = next == DecisionStatus::Evaluating ||
                          next == DecisionStatus::Review ||
                          next == DecisionStatus::Rejected;
                break;

            case DecisionStatus::Implemented:
                allowed = false;
                break;
        }

        if (!allowed) {
            throw std::logic_error("Invalid decision state transition.");
        }

        if (next == DecisionStatus::Approved) {
            if (selectedId.empty()) {
                throw std::logic_error("No alternative selected.");
            }

            if (approvals.size() < policy.requiredApprovals) {
                throw std::logic_error("Required approvals are missing.");
            }

            auto results = evaluate();

            auto selected = std::find_if(
                results.begin(),
                results.end(),
                [&](const Evaluation& evaluation) {
                    return evaluation.alternativeId == selectedId &&
                           evaluation.eligible;
                }
            );

            if (selected == results.end()) {
                throw std::logic_error("Selected alternative is ineligible.");
            }
        }

        status = next;
        log("Transition performed by " + actor);
    }

    void selectAlternative(
        const std::string& id,
        const std::string& rationale
    ) {
        if (status != DecisionStatus::Review) {
            throw std::logic_error("Selection requires review status.");
        }

        if (rationale.empty()) {
            throw std::invalid_argument("Selection rationale is required.");
        }

        const auto& alternative = findAlternative(id);
        auto results = evaluate();

        auto result = std::find_if(
            results.begin(),
            results.end(),
            [&](const Evaluation& evaluation) {
                return evaluation.alternativeId == id;
            }
        );

        if (result == results.end() || !result->eligible) {
            throw std::logic_error("Alternative is not eligible.");
        }

        selectedId = alternative.id;
        log("Alternative selected: " + id + ". " + rationale);
    }

    void approve(const std::string& role, const std::string& reviewer) {
        if (status != DecisionStatus::Review) {
            throw std::logic_error("Approvals require review status.");
        }

        if (role.empty() || reviewer.empty()) {
            throw std::invalid_argument("Role and reviewer are required.");
        }

        if (!approvals.insert(role).second) {
            throw std::logic_error("Duplicate role approval.");
        }

        log("Approval from " + role + ": " + reviewer);
    }

    void printReport() const {
        std::cout << "\nSTRATEGIC DECISION GOVERNANCE REPORT\n";
        std::cout << std::string(75, '=') << '\n';

        std::cout << std::left
                  << std::setw(24) << "Alternative"
                  << std::right
                  << std::setw(12) << "Score"
                  << std::setw(14) << "Expected Loss"
                  << std::setw(14) << "Net Value"
                  << std::setw(12) << "Eligible"
                  << '\n';

        for (const auto& result : evaluate()) {
            std::cout << std::left
                      << std::setw(24) << result.name
                      << std::right
                      << std::fixed << std::setprecision(2)
                      << std::setw(12) << result.weightedScore
                      << std::setw(14) << result.expectedLoss
                      << std::setw(14) << result.netValue
                      << std::setw(12)
                      << (result.eligible ? "YES" : "NO")
                      << '\n';

            for (const auto& violation : result.violations) {
                std::cout << "  - " << violation << '\n';
            }
        }

        std::cout << "\nAUDIT EVENTS\n";
        for (const auto& event : auditLog) {
            std::cout << "- " << event << '\n';
        }

        std::cout << "\nAPPROVAL ROLES: " << approvals.size()
                  << "/" << policy.requiredApprovals << '\n';
    }

    std::string selectedAlternative() const {
        return selectedId;
    }
};

int main() {
    try {
        std::vector<Criterion> criteria = {
            {"Strategic Alignment", 0.30, true},
            {"Financial Return", 0.25, true},
            {"Feasibility", 0.20, true},
            {"Resilience", 0.15, true},
            {"Compliance", 0.10, true}
        };

        std::vector<Alternative> alternatives = {
            {
                "A1",
                "Cloud Modernization",
                {
                    {"Strategic Alignment", 95},
                    {"Financial Return", 90},
                    {"Feasibility", 75},
                    {"Resilience", 85},
                    {"Compliance", 88}
                },
                500000,
                850000,
                {
                    {"Migration disruption", 0.20, 100000,
                     RiskSeverity::High}
                },
                true
            },
            {
                "A2",
                "Hybrid Infrastructure",
                {
                    {"Strategic Alignment", 90},
                    {"Financial Return", 85},
                    {"Feasibility", 85},
                    {"Resilience", 95},
                    {"Compliance", 96}
                },
                550000,
                900000,
                {
                    {"Integration complexity", 0.10, 70000,
                     RiskSeverity::Medium}
                },
                true
            },
            {
                "A3",
                "Legacy Expansion",
                {
                    {"Strategic Alignment", 65},
                    {"Financial Return", 70},
                    {"Feasibility", 95},
                    {"Resilience", 65},
                    {"Compliance", 80}
                },
                350000,
                500000,
                {
                    {"Security exposure", 0.40, 200000,
                     RiskSeverity::Critical}
                },
                false
            }
        };

        ProtectionPolicy policy{
            600000,
            50,
            0,
            true,
            true,
            3
        };

        GovernanceEngine engine(
            criteria,
            alternatives,
            policy
        );

        engine.printReport();

        engine.transition(
            DecisionStatus::Evaluating,
            "Strategy Analyst"
        );

        engine.transition(
            DecisionStatus::Review,
            "Strategy Committee"
        );

        auto ranking = engine.evaluate();

        auto winner = std::find_if(
            ranking.begin(),
            ranking.end(),
            [](const Evaluation& evaluation) {
                return evaluation.eligible;
            }
        );

        if (winner == ranking.end()) {
            std::cout << "\nNo eligible alternative. Decision deferred.\n";
            engine.transition(
                DecisionStatus::Deferred,
                "Executive Committee"
            );
        } else {
            engine.selectAlternative(
                winner->alternativeId,
                "Highest eligible weighted score with positive net value."
            );

            engine.approve("CFO", "Finance Director");
            engine.approve("CTO", "Technology Director");
            engine.approve("CISO", "Security Director");

            engine.transition(
                DecisionStatus::Approved,
                "Executive Committee"
            );

            engine.transition(
                DecisionStatus::Implemented,
                "Implementation Director"
            );

            std::cout << "\nSelected: "
                      << engine.selectedAlternative() << '\n';
        }

        engine.printReport();

    } catch (const std::exception& error) {
        std::cerr << "Decision engine error: "
                  << error.what() << '\n';
        return 1;
    }

    return 0;
}
