#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <map>
#include <numeric>
#include <optional>
#include <set>
#include <stdexcept>
#include <string>
#include <vector>

/*
 * Competitive Strategy and Repository-Independent Governance Engine
 *
 * C++17
 *
 * Models:
 * - Competitive organizations
 * - Market positioning
 * - Competitor benchmarking
 * - Relative market share
 * - Porter's Five Forces
 * - Strategic group analysis
 * - Market segmentation
 * - Strategic advantage
 * - Threat assessment
 * - Resource allocation
 * - Strategic decision eligibility
 */

using namespace std;

enum class Positioning {
    CostLeadership,
    Differentiation,
    Focus,
    Integrated
};

enum class Threat {
    Low,
    Moderate,
    High
};

enum class StrategicDecision {
    Expand,
    Differentiate,
    ReduceCost,
    Defend,
    Reposition
};

string toString(Positioning position) {
    switch (position) {
        case Positioning::CostLeadership:
            return "Cost Leadership";
        case Positioning::Differentiation:
            return "Differentiation";
        case Positioning::Focus:
            return "Focus";
        case Positioning::Integrated:
            return "Integrated";
    }

    throw invalid_argument("Unknown positioning.");
}

string toString(Threat threat) {
    switch (threat) {
        case Threat::Low:
            return "Low";
        case Threat::Moderate:
            return "Moderate";
        case Threat::High:
            return "High";
    }

    throw invalid_argument("Unknown threat.");
}

struct Company {
    string name;
    double marketShare;
    double priceIndex;
    double productQuality;
    double innovation;
    double customerSatisfaction;
    double distributionStrength;
    double brandStrength;
    double operationalEfficiency;
    Positioning positioning;
};

struct MarketSegment {
    string name;
    double size;
    double growth;
    double profitability;
    double accessibility;
    double strategicFit;
};

struct FiveForces {
    int supplierPower;
    int buyerPower;
    int competitiveRivalry;
    int substitutes;
    int newEntrants;

    void validate() const {
        vector<int> values = {
            supplierPower,
            buyerPower,
            competitiveRivalry,
            substitutes,
            newEntrants
        };

        for (int value : values) {
            if (value < 1 || value > 5) {
                throw invalid_argument(
                    "Five Forces ratings must be between 1 and 5."
                );
            }
        }
    }

    double pressure() const {
        validate();

        return accumulate(
            vector<int>{
                supplierPower,
                buyerPower,
                competitiveRivalry,
                substitutes,
                newEntrants
            }.begin(),
            vector<int>{
                supplierPower,
                buyerPower,
                competitiveRivalry,
                substitutes,
                newEntrants
            }.end(),
            0.0
        );
    }

    double normalizedPressure() const {
        validate();

        double average = (
            supplierPower +
            buyerPower +
            competitiveRivalry +
            substitutes +
            newEntrants
        ) / 5.0;

        return (average - 1.0) * 25.0;
    }
};

struct BenchmarkResult {
    string name;
    double score;
    double marketShare;
    Positioning positioning;
};

struct StrategicGroup {
    string name;
    double averagePrice;
    double averageDifferentiation;
    vector<string> members;
};

struct DecisionResult {
    bool eligible;
    StrategicDecision decision;
    vector<string> reasons;
};

class CompetitiveGovernanceEngine {
private:
    Company ownCompany;
    vector<Company> competitors;
    vector<MarketSegment> segments;
    FiveForces forces;

    const map<string, double> weights = {
        {"marketShare", 0.15},
        {"priceCompetitiveness", 0.15},
        {"productQuality", 0.15},
        {"innovation", 0.15},
        {"customerSatisfaction", 0.15},
        {"distributionStrength", 0.10},
        {"brandStrength", 0.10},
        {"operationalEfficiency", 0.05}
    };

    static void validateScore(double value, const string& field) {
        if (!isfinite(value) || value < 0 || value > 100) {
            throw invalid_argument(
                field + " must be between 0 and 100."
            );
        }
    }

    static void validateCompany(const Company& company) {
        if (company.name.empty() || company.name.size() > 100) {
            throw invalid_argument("Invalid company name.");
        }

        validateScore(company.marketShare, "Market share");
        validateScore(company.priceIndex, "Price index");
        validateScore(company.productQuality, "Product quality");
        validateScore(company.innovation, "Innovation");
        validateScore(
            company.customerSatisfaction,
            "Customer satisfaction"
        );
        validateScore(
            company.distributionStrength,
            "Distribution strength"
        );
        validateScore(company.brandStrength, "Brand strength");
        validateScore(
            company.operationalEfficiency,
            "Operational efficiency"
        );
    }

    static double costCompetitiveness(double priceIndex) {
        return max(0.0, min(100.0, 200.0 - priceIndex));
    }

public:
    CompetitiveGovernanceEngine(
        Company company,
        vector<Company> rivalCompanies,
        vector<MarketSegment> marketSegments,
        FiveForces marketForces
    )
        : ownCompany(move(company)),
          competitors(move(rivalCompanies)),
          segments(move(marketSegments)),
          forces(marketForces) {

        validateCompany(ownCompany);
        forces.validate();

        if (competitors.empty()) {
            throw invalid_argument(
                "At least one competitor is required."
            );
        }

        set<string> names;
        names.insert(ownCompany.name);

        for (const auto& competitor : competitors) {
            validateCompany(competitor);

            if (!names.insert(competitor.name).second) {
                throw invalid_argument(
                    "Duplicate company or competitor name."
                );
            }
        }

        for (const auto& segment : segments) {
            if (segment.name.empty() || segment.size <= 0) {
                throw invalid_argument("Invalid market segment.");
            }

            validateScore(segment.growth, "Segment growth");
            validateScore(
                segment.profitability,
                "Segment profitability"
            );
            validateScore(
                segment.accessibility,
                "Segment accessibility"
            );
            validateScore(
                segment.strategicFit,
                "Segment strategic fit"
            );
        }
    }

    double score(const Company& company) const {
        validateCompany(company);

        const map<string, double> metrics = {
            {"marketShare", company.marketShare},
            {
                "priceCompetitiveness",
                costCompetitiveness(company.priceIndex)
            },
            {"productQuality", company.productQuality},
            {"innovation", company.innovation},
            {"customerSatisfaction", company.customerSatisfaction},
            {"distributionStrength", company.distributionStrength},
            {"brandStrength", company.brandStrength},
            {
                "operationalEfficiency",
                company.operationalEfficiency
            }
        };

        double result = 0.0;

        for (const auto& [metric, weight] : weights) {
            result += metrics.at(metric) * weight;
        }

        return result;
    }

    vector<BenchmarkResult> benchmark() const {
        vector<BenchmarkResult> results;

        auto add = [&](const Company& company) {
            results.push_back({
                company.name,
                score(company),
                company.marketShare,
                company.positioning
            });
        };

        add(ownCompany);

        for (const auto& competitor : competitors) {
            add(competitor);
        }

        sort(
            results.begin(),
            results.end(),
            [](const auto& first, const auto& second) {
                if (first.score != second.score) {
                    return first.score > second.score;
                }

                return first.name < second.name;
            }
        );

        return results;
    }

    double relativeMarketShare() const {
        double leaderShare = 0.0;

        for (const auto& competitor : competitors) {
            leaderShare = max(
                leaderShare,
                competitor.marketShare
            );
        }

        if (leaderShare == 0) {
            return 0.0;
        }

        return ownCompany.marketShare / leaderShare;
    }

    double segmentAttractiveness(
        const MarketSegment& segment
    ) const {
        return
            segment.growth * 0.20 +
            segment.profitability * 0.30 +
            segment.accessibility * 0.20 +
            segment.strategicFit * 0.30;
    }

    vector<pair<string, double>> rankSegments() const {
        vector<pair<string, double>> ranking;

        for (const auto& segment : segments) {
            ranking.push_back({
                segment.name,
                segmentAttractiveness(segment)
            });
        }

        sort(
            ranking.begin(),
            ranking.end(),
            [](const auto& first, const auto& second) {
                return first.second > second.second;
            }
        );

        return ranking;
    }

    string weakestDimension() const {
        map<string, double> metrics = {
            {"productQuality", ownCompany.productQuality},
            {"innovation", ownCompany.innovation},
            {
                "customerSatisfaction",
                ownCompany.customerSatisfaction
            },
            {
                "distributionStrength",
                ownCompany.distributionStrength
            },
            {"brandStrength", ownCompany.brandStrength},
            {
                "operationalEfficiency",
                ownCompany.operationalEfficiency
            },
            {
                "priceCompetitiveness",
                costCompetitiveness(ownCompany.priceIndex)
            }
        };

        return min_element(
            metrics.begin(),
            metrics.end(),
            [](const auto& first, const auto& second) {
                return first.second < second.second;
            }
        )->first;
    }

    Threat classifyThreat(int rating) const {
        if (rating < 1 || rating > 5) {
            throw invalid_argument("Threat rating out of range.");
        }

        if (rating >= 4) return Threat::High;
        if (rating == 3) return Threat::Moderate;

        return Threat::Low;
    }

    vector<StrategicGroup> analyzeStrategicGroups() const {
        map<Positioning, vector<Company>> groups;

        groups[ownCompany.positioning].push_back(ownCompany);

        for (const auto& competitor : competitors) {
            groups[competitor.positioning].push_back(competitor);
        }

        vector<StrategicGroup> results;

        for (const auto& [position, members] : groups) {
            double price = 0;
            double differentiation = 0;

            vector<string> names;

            for (const auto& member : members) {
                price += member.priceIndex;

                differentiation += (
                    member.productQuality +
                    member.innovation +
                    member.brandStrength
                ) / 3.0;

                names.push_back(member.name);
            }

            results.push_back({
                toString(position),
                price / members.size(),
                differentiation / members.size(),
                move(names)
            });
        }

        return results;
    }

    DecisionResult evaluateDecision(
        StrategicDecision decision,
        double investmentBudget,
        double availableBudget,
        bool regulatoryApproval,
        bool riskAssessmentCompleted
    ) const {
        if (!isfinite(investmentBudget) ||
            !isfinite(availableBudget) ||
            investmentBudget < 0 ||
            availableBudget < 0) {
            throw invalid_argument("Invalid investment budget.");
        }

        vector<string> reasons;

        if (investmentBudget > availableBudget) {
            reasons.push_back("Insufficient financial resources.");
        }

        if (!regulatoryApproval) {
            reasons.push_back("Required regulatory approval is absent.");
        }

        if (!riskAssessmentCompleted) {
            reasons.push_back("Risk assessment is incomplete.");
        }

        if (forces.normalizedPressure() >= 75 &&
            decision == StrategicDecision::Expand) {
            reasons.push_back(
                "High competitive pressure requires an expansion review."
            );
        }

        return {
            reasons.empty(),
            decision,
            reasons
        };
    }

    void printReport() const {
        cout << fixed << setprecision(2);

        cout << "\nCOMPETITIVE STRATEGY ENGINE\n";
        cout << "====================================\n";

        cout << "Company: " << ownCompany.name << '\n';
        cout << "Positioning: "
             << toString(ownCompany.positioning) << '\n';

        cout << "Competitive Score: "
             << score(ownCompany) << '\n';

        cout << "Relative Market Share: "
             << relativeMarketShare() << '\n';

        cout << "Market Pressure: "
             << forces.normalizedPressure() << "%\n";

        cout << "Weakest Dimension: "
             << weakestDimension() << '\n';

        cout << "\nCOMPETITOR BENCHMARK\n";

        for (const auto& item : benchmark()) {
            cout << left << setw(24) << item.name
                 << " Score: " << setw(7) << item.score
                 << " Share: " << item.marketShare << "%\n";
        }

        cout << "\nSTRATEGIC GROUPS\n";

        for (const auto& group : analyzeStrategicGroups()) {
            cout << group.name
                 << " | Average price: " << group.averagePrice
                 << " | Differentiation: "
                 << group.averageDifferentiation << '\n';

            for (const auto& member : group.members) {
                cout << "  - " << member << '\n';
            }
        }

        cout << "\nMARKET SEGMENTS\n";

        for (const auto& segment : rankSegments()) {
            cout << left << setw(24) << segment.first
                 << " Attractiveness: "
                 << segment.second << '\n';
        }
    }
};

int main() {
    try {
        Company ownCompany{
            "Apex Technologies",
            22,
            105,
            84,
            78,
            82,
            75,
            80,
            76,
            Positioning::Differentiation
        };

        vector<Company> competitors = {
            {
                "Vertex Systems",
                35, 95, 82, 85, 79, 90, 88, 84,
                Positioning::Integrated
            },
            {
                "Nova Digital",
                18, 80, 73, 70, 76, 68, 72, 90,
                Positioning::CostLeadership
            },
            {
                "Orion Innovations",
                12, 120, 94, 95, 88, 65, 85, 70,
                Positioning::Differentiation
            }
        };

        vector<MarketSegment> segments = {
            {
                "Enterprise Solutions",
                5000, 18, 85, 70, 90
            },
            {
                "Small Business",
                8000, 25, 65, 90, 75
            },
            {
                "Public Sector",
                3000, 12, 78, 60, 88
            }
        };

        FiveForces forces{
            3, 4, 5, 3, 2
        };

        CompetitiveGovernanceEngine engine(
            ownCompany,
            competitors,
            segments,
            forces
        );

        engine.printReport();

        cout << "\nSTRATEGIC DECISION EVALUATION\n";

        DecisionResult decision = engine.evaluateDecision(
            StrategicDecision::Expand,
            500000,
            750000,
            true,
            true
        );

        cout << "Decision eligible: "
             << (decision.eligible ? "YES" : "NO") << '\n';

        for (const auto& reason : decision.reasons) {
            cout << "Restriction: " << reason << '\n';
        }

        // Demonstrate rejection of invalid input.
        try {
            Company invalid = ownCompany;
            invalid.marketShare = 150;

            CompetitiveGovernanceEngine invalidEngine(
                invalid,
                competitors,
                segments,
                forces
            );
        } catch (const invalid_argument& error) {
            cout << "\nValidation correctly rejected invalid data: "
                 << error.what() << '\n';
        }

        cout << "\nAnalysis completed successfully.\n";

    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
