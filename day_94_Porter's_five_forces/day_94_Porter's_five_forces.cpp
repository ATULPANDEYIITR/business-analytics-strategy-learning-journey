#include <algorithm>
#include <array>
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
 * Porter's Five Forces Governance Engine
 *
 * C++17
 *
 * Implements:
 * - Five-force domain model
 * - Industry and competitive environment
 * - Evidence-backed force assessments
 * - Repository-independent governance of analysis
 * - Weighted pressure calculation
 * - Merge-like strategic eligibility evaluation
 * - Scenario simulation
 * - Industry attractiveness reporting
 */

enum class Force {
    Rivalry,
    NewEntrants,
    SupplierPower,
    BuyerPower,
    Substitutes
};

enum class EvidenceQuality {
    Low,
    Medium,
    High
};

enum class Attractiveness {
    HighlyAttractive,
    ModeratelyAttractive,
    Challenging,
    HighlyChallenging
};

string forceName(Force force) {
    switch (force) {
        case Force::Rivalry:
            return "Competitive Rivalry";
        case Force::NewEntrants:
            return "Threat of New Entrants";
        case Force::SupplierPower:
            return "Bargaining Power of Suppliers";
        case Force::BuyerPower:
            return "Bargaining Power of Buyers";
        case Force::Substitutes:
            return "Threat of Substitutes";
    }

    throw invalid_argument("Unknown competitive force.");
}

string attractivenessName(Attractiveness value) {
    switch (value) {
        case Attractiveness::HighlyAttractive:
            return "Highly Attractive";
        case Attractiveness::ModeratelyAttractive:
            return "Moderately Attractive";
        case Attractiveness::Challenging:
            return "Challenging";
        case Attractiveness::HighlyChallenging:
            return "Highly Challenging";
    }

    throw invalid_argument("Unknown attractiveness classification.");
}

struct Evidence {
    string id;
    string source;
    string observation;
    EvidenceQuality quality;

    void validate() const {
        if (id.empty() || source.empty() || observation.empty()) {
            throw invalid_argument("Evidence fields cannot be empty.");
        }
    }
};

struct ForceAssessment {
    Force force;
    double score;
    double weight;
    vector<string> indicators;
    vector<Evidence> evidence;
    string strategicResponse;

    void validate() const {
        if (!isfinite(score) || score < 0 || score > 10) {
            throw invalid_argument("Force score must be between 0 and 10.");
        }

        if (!isfinite(weight) || weight <= 0 || weight > 1) {
            throw invalid_argument("Invalid force weight.");
        }

        if (indicators.empty()) {
            throw invalid_argument("At least one indicator is required.");
        }

        for (const auto& item : evidence) {
            item.validate();
        }
    }

    double contribution() const {
        return score * weight;
    }

    string pressureLevel() const {
        if (score < 2.5) return "LOW";
        if (score < 5.0) return "MODERATE";
        if (score < 7.5) return "HIGH";
        return "VERY HIGH";
    }
};

class Industry {
private:
    string name;
    string geography;
    string period;
    double marketSize;
    double growthRate;
    map<Force, ForceAssessment> assessments;

public:
    Industry(
        string industryName,
        string geographicScope,
        string analysisPeriod,
        double size,
        double growth,
        vector<ForceAssessment> input
    ) :
        name(move(industryName)),
        geography(move(geographicScope)),
        period(move(analysisPeriod)),
        marketSize(size),
        growthRate(growth)
    {
        if (name.empty() || geography.empty() || period.empty()) {
            throw invalid_argument("Industry metadata is incomplete.");
        }

        if (!isfinite(marketSize) || marketSize < 0) {
            throw invalid_argument("Invalid market size.");
        }

        if (!isfinite(growthRate) ||
            growthRate < -100 ||
            growthRate > 1000) {
            throw invalid_argument("Invalid growth rate.");
        }

        if (input.size() != 5) {
            throw invalid_argument("Exactly five assessments are required.");
        }

        for (const auto& assessment : input) {
            assessment.validate();

            if (assessments.count(assessment.force)) {
                throw invalid_argument("Duplicate force assessment.");
            }

            assessments.emplace(assessment.force, assessment);
        }

        const array<Force, 5> required = {
            Force::Rivalry,
            Force::NewEntrants,
            Force::SupplierPower,
            Force::BuyerPower,
            Force::Substitutes
        };

        double totalWeight = 0;

        for (Force force : required) {
            if (!assessments.count(force)) {
                throw invalid_argument("A required force is missing.");
            }

            totalWeight += assessments.at(force).weight;
        }

        if (abs(totalWeight - 1.0) > 0.000001) {
            throw invalid_argument("Force weights must sum to 1.");
        }
    }

    const string& getName() const {
        return name;
    }

    const map<Force, ForceAssessment>& getAssessments() const {
        return assessments;
    }

    double competitivePressure() const {
        double total = 0;

        for (const auto& [force, assessment] : assessments) {
            total += assessment.contribution();
        }

        return total;
    }

    double attractivenessScore() const {
        return 10.0 - competitivePressure();
    }

    Attractiveness attractiveness() const {
        double score = attractivenessScore();

        if (score >= 7.5) {
            return Attractiveness::HighlyAttractive;
        }

        if (score >= 5.0) {
            return Attractiveness::ModeratelyAttractive;
        }

        if (score >= 2.5) {
            return Attractiveness::Challenging;
        }

        return Attractiveness::HighlyChallenging;
    }

    const ForceAssessment& strongestForce() const {
        return max_element(
            assessments.begin(),
            assessments.end(),
            [](const auto& left, const auto& right) {
                return left.second.score < right.second.score;
            }
        )->second;
    }

    const ForceAssessment& weakestForce() const {
        return min_element(
            assessments.begin(),
            assessments.end(),
            [](const auto& left, const auto& right) {
                return left.second.score < right.second.score;
            }
        )->second;
    }

    void printReport() const {
        cout << "\n============================================\n";
        cout << "PORTER'S FIVE FORCES ANALYSIS\n";
        cout << "============================================\n";

        cout << "Industry: " << name << '\n';
        cout << "Geography: " << geography << '\n';
        cout << "Period: " << period << '\n';

        cout << fixed << setprecision(2);

        cout << "\nCompetitive pressure: "
             << competitivePressure() << "/10\n";

        cout << "Attractiveness score: "
             << attractivenessScore() << "/10\n";

        cout << "Classification: "
             << attractivenessName(attractiveness()) << '\n';

        cout << "\nFORCE ASSESSMENTS\n";

        for (const auto& [force, assessment] : assessments) {
            cout << "\n" << forceName(force) << '\n';
            cout << "Score: " << assessment.score << "/10\n";
            cout << "Weight: " << assessment.weight << '\n';
            cout << "Pressure: " << assessment.pressureLevel() << '\n';
            cout << "Contribution: "
                 << assessment.contribution() << '\n';

            for (const auto& indicator : assessment.indicators) {
                cout << "  - " << indicator << '\n';
            }

            cout << "Response: "
                 << assessment.strategicResponse << '\n';

            cout << "Evidence records: "
                 << assessment.evidence.size() << '\n';
        }

        cout << "\nStrongest force: "
             << forceName(strongestForce().force) << '\n';

        cout << "Weakest force: "
             << forceName(weakestForce().force) << '\n';
    }
};

class ScenarioEngine {
public:
    static double simulate(
        const Industry& industry,
        const map<Force, double>& adjustments
    ) {
        double scenarioPressure = 0;

        for (const auto& [force, assessment] :
             industry.getAssessments()) {

            double adjustment = 0;

            auto found = adjustments.find(force);

            if (found != adjustments.end()) {
                adjustment = found->second;
            }

            if (!isfinite(adjustment) ||
                adjustment < -10 ||
                adjustment > 10) {
                throw invalid_argument("Invalid scenario adjustment.");
            }

            double newScore = clamp(
                assessment.score + adjustment,
                0.0,
                10.0
            );

            scenarioPressure += newScore * assessment.weight;
        }

        return scenarioPressure;
    }
};

class SensitivityEngine {
public:
    static void evaluate(const Industry& industry) {
        cout << "\nSENSITIVITY ANALYSIS\n";

        vector<pair<Force, double>> impacts;

        for (const auto& [force, assessment] :
             industry.getAssessments()) {

            impacts.push_back({
                force,
                assessment.weight
            });
        }

        sort(
            impacts.begin(),
            impacts.end(),
            [](const auto& left, const auto& right) {
                return left.second > right.second;
            }
        );

        for (const auto& [force, weight] : impacts) {
            cout << forceName(force)
                 << " | Weight: "
                 << weight
                 << " | Impact of one-point change: "
                 << weight << '\n';
        }
    }
};

vector<ForceAssessment> createAssessments() {
    return {
        {
            Force::Rivalry,
            8.5,
            0.25,
            {
                "Price competition",
                "Market concentration",
                "Innovation competition",
                "Customer acquisition costs"
            },
            {
                {
                    "EV-001",
                    "Market research",
                    "Strong competition among hyperscale providers",
                    EvidenceQuality::High
                }
            },
            "Differentiate services and improve customer retention."
        },
        {
            Force::NewEntrants,
            6.0,
            0.15,
            {
                "Capital requirements",
                "Economies of scale",
                "Technical expertise",
                "Specialized market opportunities"
            },
            {
                {
                    "EV-002",
                    "Capital expenditure research",
                    "Data center investment requires significant capital",
                    EvidenceQuality::High
                }
            },
            "Strengthen infrastructure scale advantages."
        },
        {
            Force::SupplierPower,
            7.0,
            0.20,
            {
                "Semiconductor concentration",
                "Hardware specialization",
                "Energy requirements",
                "Supplier switching costs"
            },
            {
                {
                    "EV-003",
                    "Supply chain analysis",
                    "Critical components have limited alternatives",
                    EvidenceQuality::Medium
                }
            },
            "Diversify suppliers and negotiate long-term contracts."
        },
        {
            Force::BuyerPower,
            6.5,
            0.20,
            {
                "Enterprise procurement",
                "Multi-cloud adoption",
                "Switching costs",
                "Volume discounts"
            },
            {
                {
                    "EV-004",
                    "Enterprise purchasing research",
                    "Large buyers can negotiate commercial terms",
                    EvidenceQuality::Medium
                }
            },
            "Increase switching costs through service integration."
        },
        {
            Force::Substitutes,
            5.0,
            0.20,
            {
                "On-premises infrastructure",
                "Private cloud",
                "Edge computing",
                "Hybrid computing"
            },
            {
                {
                    "EV-005",
                    "Infrastructure architecture study",
                    "Alternative deployment models remain viable",
                    EvidenceQuality::Medium
                }
            },
            "Offer flexible hybrid deployment architectures."
        }
    };
}

int main() {
    try {
        Industry cloudIndustry(
            "Cloud Computing Services",
            "Global",
            "2026",
            750000000000.0,
            15.0,
            createAssessments()
        );

        cloudIndustry.printReport();

        map<Force, double> scenarioAdjustments = {
            {Force::Rivalry, -1.0},
            {Force::NewEntrants, 1.0},
            {Force::SupplierPower, 0.5},
            {Force::BuyerPower, -0.5}
        };

        double scenarioPressure = ScenarioEngine::simulate(
            cloudIndustry,
            scenarioAdjustments
        );

        cout << "\nSCENARIO ANALYSIS\n";
        cout << "Baseline pressure: "
             << cloudIndustry.competitivePressure() << '\n';

        cout << "Scenario pressure: "
             << scenarioPressure << '\n';

        cout << "Scenario attractiveness: "
             << 10.0 - scenarioPressure << '\n';

        SensitivityEngine::evaluate(cloudIndustry);

        // Verify the weighting and pressure calculation.
        if (abs(cloudIndustry.competitivePressure() - 6.8) > 0.000001) {
            throw runtime_error("Competitive pressure test failed.");
        }

        if (abs(cloudIndustry.attractivenessScore() - 3.2) > 0.000001) {
            throw runtime_error("Attractiveness test failed.");
        }

        // Scenario boundary test.
        double boundary = ScenarioEngine::simulate(
            cloudIndustry,
            {{Force::Rivalry, 10.0}}
        );

        if (boundary > 10.0) {
            throw runtime_error("Scenario boundary test failed.");
        }

        cout << "\nAll validation tests passed.\n";

        return 0;
    }
    catch (const exception& error) {
        cerr << "Analysis error: " << error.what() << '\n';
        return 1;
    }
}
