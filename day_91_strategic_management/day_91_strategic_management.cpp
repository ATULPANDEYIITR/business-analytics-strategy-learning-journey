#include <algorithm>
#include <array>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <map>
#include <numeric>
#include <optional>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

/*
 * Strategic Management and Competitive Advantage Engine
 *
 * C++17 implementation of an enterprise strategic decision system.
 *
 * Capabilities:
 * - Strategic organization modeling
 * - Environmental analysis
 * - SWOT assessment
 * - Five Forces analysis
 * - VRIO resource evaluation
 * - Competitive positioning
 * - Strategy ranking and selection
 * - Risk evaluation
 * - Strategy execution
 * - KPI monitoring
 * - Merge-free, deterministic strategic decision processing
 */

namespace strategy {

// ============================================================
// DOMAIN ENUMERATIONS
// ============================================================

enum class CompetitivePosition {
    CostLeadership,
    Differentiation,
    Focus,
    Hybrid
};

enum class InitiativeStatus {
    Proposed,
    Approved,
    Implementing,
    Completed,
    Suspended
};

enum class SWOTCategory {
    Strength,
    Weakness,
    Opportunity,
    Threat
};

enum class RiskSeverity {
    Low,
    Medium,
    High,
    Critical
};

// ============================================================
// EXCEPTIONS
// ============================================================

class StrategyException : public std::runtime_error {
public:
    explicit StrategyException(const std::string& message)
        : std::runtime_error(message) {}
};

class ValidationException : public StrategyException {
public:
    explicit ValidationException(const std::string& message)
        : StrategyException(message) {}
};

class PolicyException : public StrategyException {
public:
    explicit PolicyException(const std::string& message)
        : StrategyException(message) {}
};

// ============================================================
// VALIDATION UTILITIES
// ============================================================

void validateText(const std::string& value, const std::string& field) {
    if (value.empty() ||
        value.find_first_not_of(" \t\n\r") == std::string::npos) {
        throw ValidationException(field + " cannot be empty.");
    }
}

void validateScore(double value, const std::string& field) {
    if (!std::isfinite(value) || value < 0.0 || value > 10.0) {
        throw ValidationException(
            field + " must be between 0 and 10."
        );
    }
}

void validatePositive(double value, const std::string& field) {
    if (!std::isfinite(value) || value <= 0.0) {
        throw ValidationException(field + " must be positive.");
    }
}

// ============================================================
// ORGANIZATION
// ============================================================

struct Organization {
    std::string name;
    std::string industry;
    std::string vision;
    std::string mission;
    std::vector<std::string> objectives;

    Organization(
        std::string organizationName,
        std::string industryName,
        std::string organizationVision,
        std::string organizationMission
    )
        : name(std::move(organizationName)),
          industry(std::move(industryName)),
          vision(std::move(organizationVision)),
          mission(std::move(organizationMission)) {

        validateText(name, "Organization");
        validateText(industry, "Industry");
        validateText(vision, "Vision");
        validateText(mission, "Mission");
    }

    void addObjective(const std::string& objective) {
        validateText(objective, "Objective");

        if (std::find(
            objectives.begin(),
            objectives.end(),
            objective
        ) != objectives.end()) {
            throw PolicyException("Duplicate strategic objective.");
        }

        objectives.push_back(objective);
    }
};

// ============================================================
// PESTEL ENVIRONMENTAL ANALYSIS
// ============================================================

enum class PESTELCategory {
    Political,
    Economic,
    Social,
    Technological,
    Environmental,
    Legal
};

std::string toString(PESTELCategory category) {
    switch (category) {
        case PESTELCategory::Political: return "Political";
        case PESTELCategory::Economic: return "Economic";
        case PESTELCategory::Social: return "Social";
        case PESTELCategory::Technological: return "Technological";
        case PESTELCategory::Environmental: return "Environmental";
        case PESTELCategory::Legal: return "Legal";
    }

    throw ValidationException("Invalid PESTEL category.");
}

struct EnvironmentalFactor {
    std::string name;
    PESTELCategory category;
    double impact;
    double probability;
    std::string description;

    double exposure() const {
        return impact * probability / 10.0;
    }
};

class PESTELAnalysis {
private:
    std::vector<EnvironmentalFactor> factors;

public:
    void add(EnvironmentalFactor factor) {
        validateText(factor.name, "Environmental factor");
        validateText(factor.description, "Description");
        validateScore(factor.impact, "Impact");
        validateScore(factor.probability, "Probability");

        factors.push_back(std::move(factor));
    }

    std::map<std::string, double> evaluate() const {
        std::map<std::string, std::vector<double>> grouped;

        for (const auto& factor : factors) {
            grouped[toString(factor.category)].push_back(
                factor.exposure()
            );
        }

        std::map<std::string, double> result;

        for (const auto& [category, values] : grouped) {
            const double total = std::accumulate(
                values.begin(), values.end(), 0.0
            );

            result[category] = total / values.size();
        }

        return result;
    }

    std::vector<EnvironmentalFactor> highExposure(
        double threshold
    ) const {
        validateScore(threshold, "Exposure threshold");

        std::vector<EnvironmentalFactor> result;

        std::copy_if(
            factors.begin(),
            factors.end(),
            std::back_inserter(result),
            [threshold](const auto& factor) {
                return factor.exposure() >= threshold;
            }
        );

        std::sort(
            result.begin(),
            result.end(),
            [](const auto& a, const auto& b) {
                return a.exposure() > b.exposure();
            }
        );

        return result;
    }
};

// ============================================================
// SWOT ANALYSIS
// ============================================================

struct SWOTFactor {
    std::string description;
    SWOTCategory category;
    double importance;
};

class SWOTAnalysis {
private:
    std::vector<SWOTFactor> factors;

public:
    void add(SWOTFactor factor) {
        validateText(factor.description, "SWOT description");
        validateScore(factor.importance, "Importance");

        factors.push_back(std::move(factor));
    }

    double strategicBalance() const {
        double balance = 0.0;

        for (const auto& factor : factors) {
            switch (factor.category) {
                case SWOTCategory::Strength:
                case SWOTCategory::Opportunity:
                    balance += factor.importance;
                    break;

                case SWOTCategory::Weakness:
                case SWOTCategory::Threat:
                    balance -= factor.importance;
                    break;
            }
        }

        return balance;
    }

    std::map<std::string, std::vector<std::string>> report() const {
        std::map<std::string, std::vector<std::string>> result{
            {"Strengths", {}},
            {"Weaknesses", {}},
            {"Opportunities", {}},
            {"Threats", {}}
        };

        for (const auto& factor : factors) {
            switch (factor.category) {
                case SWOTCategory::Strength:
                    result["Strengths"].push_back(factor.description);
                    break;

                case SWOTCategory::Weakness:
                    result["Weaknesses"].push_back(factor.description);
                    break;

                case SWOTCategory::Opportunity:
                    result["Opportunities"].push_back(factor.description);
                    break;

                case SWOTCategory::Threat:
                    result["Threats"].push_back(factor.description);
                    break;
            }
        }

        return result;
    }
};

// ============================================================
// PORTER'S FIVE FORCES
// ============================================================

class FiveForces {
private:
    static constexpr std::array<const char*, 5> REQUIRED{
        "Competitive Rivalry",
        "Threat of New Entrants",
        "Threat of Substitutes",
        "Buyer Bargaining Power",
        "Supplier Bargaining Power"
    };

    std::map<std::string, double> forces;

public:
    void assess(
        const std::string& name,
        double intensity
    ) {
        validateScore(intensity, "Competitive intensity");

        const bool valid = std::any_of(
            REQUIRED.begin(),
            REQUIRED.end(),
            [&name](const char* required) {
                return name == required;
            }
        );

        if (!valid) {
            throw ValidationException("Unknown competitive force.");
        }

        forces[name] = intensity;
    }

    double averageIntensity() const {
        if (forces.size() != REQUIRED.size()) {
            throw PolicyException(
                "All five competitive forces must be assessed."
            );
        }

        double total = 0.0;

        for (const auto& [name, value] : forces) {
            total += value;
        }

        return total / REQUIRED.size();
    }

    double industryAttractiveness() const {
        return 10.0 - averageIntensity();
    }

    const auto& getForces() const {
        return forces;
    }
};

// ============================================================
// VRIO ANALYSIS
// ============================================================

struct Resource {
    std::string name;
    bool valuable;
    bool rare;
    bool inimitable;
    bool organized;

    std::string implication() const {
        if (!valuable) {
            return "Competitive Disadvantage";
        }

        if (!rare) {
            return "Competitive Parity";
        }

        if (!inimitable) {
            return "Temporary Competitive Advantage";
        }

        if (!organized) {
            return "Unused Competitive Potential";
        }

        return "Sustained Competitive Advantage";
    }
};

class VRIOAnalysis {
private:
    std::vector<Resource> resources;

public:
    void add(Resource resource) {
        validateText(resource.name, "Resource name");
        resources.push_back(std::move(resource));
    }

    std::vector<Resource> sustainedAdvantages() const {
        std::vector<Resource> result;

        std::copy_if(
            resources.begin(),
            resources.end(),
            std::back_inserter(result),
            [](const Resource& resource) {
                return resource.implication()
                    == "Sustained Competitive Advantage";
            }
        );

        return result;
    }

    const std::vector<Resource>& all() const {
        return resources;
    }
};

// ============================================================
// STRATEGIC ALTERNATIVES
// ============================================================

struct StrategicAlternative {
    std::string name;
    CompetitivePosition position;

    double marketFit;
    double financialReturn;
    double implementationFeasibility;
    double competitiveStrength;
    double risk;

    void validate() const {
        validateText(name, "Alternative name");
        validateScore(marketFit, "Market fit");
        validateScore(financialReturn, "Financial return");
        validateScore(
            implementationFeasibility,
            "Implementation feasibility"
        );
        validateScore(competitiveStrength, "Competitive strength");
        validateScore(risk, "Risk");
    }

    double score() const {
        return (
            marketFit * 0.25
            + financialReturn * 0.25
            + implementationFeasibility * 0.20
            + competitiveStrength * 0.30
            - risk * 0.15
        );
    }
};

// ============================================================
// STRATEGIC DECISION ENGINE
// ============================================================

class DecisionEngine {
private:
    double minimumScore;
    double maximumRisk;
    double minimumFeasibility;

public:
    DecisionEngine(
        double minimum = 3.0,
        double maximumAllowedRisk = 8.0,
        double minimumExecution = 4.0
    )
        : minimumScore(minimum),
          maximumRisk(maximumAllowedRisk),
          minimumFeasibility(minimumExecution) {

        validateScore(minimumScore, "Minimum score");
        validateScore(maximumRisk, "Maximum risk");
        validateScore(minimumFeasibility, "Minimum feasibility");
    }

    bool eligible(const StrategicAlternative& alternative) const {
        return (
            alternative.score() >= minimumScore
            && alternative.risk <= maximumRisk
            && alternative.implementationFeasibility
                >= minimumFeasibility
        );
    }

    std::vector<StrategicAlternative> rank(
        const std::vector<StrategicAlternative>& alternatives
    ) const {
        if (alternatives.empty()) {
            throw PolicyException("No strategic alternatives available.");
        }

        auto ranked = alternatives;

        for (const auto& alternative : ranked) {
            alternative.validate();
        }

        std::sort(
            ranked.begin(),
            ranked.end(),
            [](const auto& a, const auto& b) {
                return a.score() > b.score();
            }
        );

        return ranked;
    }

    StrategicAlternative select(
        const std::vector<StrategicAlternative>& alternatives
    ) const {
        const auto ranked = rank(alternatives);

        const auto selected = std::find_if(
            ranked.begin(),
            ranked.end(),
            [this](const auto& alternative) {
                return eligible(alternative);
            }
        );

        if (selected == ranked.end()) {
            throw PolicyException(
                "No strategic alternative meets policy requirements."
            );
        }

        return *selected;
    }
};

// ============================================================
// STRATEGIC INITIATIVE
// ============================================================

struct StrategicInitiative {
    std::string id;
    std::string name;
    std::string owner;
    double budget;
    double spending = 0.0;
    InitiativeStatus status = InitiativeStatus::Proposed;

    void transition(InitiativeStatus next) {
        bool allowed = false;

        switch (status) {
            case InitiativeStatus::Proposed:
                allowed = (
                    next == InitiativeStatus::Approved
                    || next == InitiativeStatus::Suspended
                );
                break;

            case InitiativeStatus::Approved:
                allowed = (
                    next == InitiativeStatus::Implementing
                    || next == InitiativeStatus::Suspended
                );
                break;

            case InitiativeStatus::Implementing:
                allowed = (
                    next == InitiativeStatus::Completed
                    || next == InitiativeStatus::Suspended
                );
                break;

            case InitiativeStatus::Suspended:
                allowed = (
                    next == InitiativeStatus::Approved
                    || next == InitiativeStatus::Implementing
                );
                break;

            case InitiativeStatus::Completed:
                allowed = false;
                break;
        }

        if (!allowed) {
            throw PolicyException("Invalid initiative state transition.");
        }

        status = next;
    }

    void recordExpense(double amount) {
        validatePositive(amount, "Expense");

        if (status != InitiativeStatus::Implementing) {
            throw PolicyException(
                "Expenses require an implementing initiative."
            );
        }

        if (spending + amount > budget) {
            throw PolicyException("Initiative budget exceeded.");
        }

        spending += amount;
    }
};

// ============================================================
// INITIATIVE PORTFOLIO
// ============================================================

class InitiativePortfolio {
private:
    double totalBudget;
    double reservedBudget = 0.0;

    std::unordered_map<
        std::string,
        StrategicInitiative
    > initiatives;

public:
    explicit InitiativePortfolio(double budget)
        : totalBudget(budget) {
        validatePositive(totalBudget, "Portfolio budget");
    }

    void add(StrategicInitiative initiative) {
        validateText(initiative.id, "Initiative ID");
        validateText(initiative.name, "Initiative name");
        validateText(initiative.owner, "Initiative owner");
        validatePositive(initiative.budget, "Initiative budget");

        if (initiatives.count(initiative.id)) {
            throw PolicyException("Duplicate initiative ID.");
        }

        if (reservedBudget + initiative.budget > totalBudget) {
            throw PolicyException("Portfolio budget exceeded.");
        }

        reservedBudget += initiative.budget;

        initiatives.emplace(
            initiative.id,
            std::move(initiative)
        );
    }

    StrategicInitiative& get(const std::string& id) {
        auto iterator = initiatives.find(id);

        if (iterator == initiatives.end()) {
            throw StrategyException("Initiative not found.");
        }

        return iterator->second;
    }

    double remainingBudget() const {
        return totalBudget - reservedBudget;
    }

    std::vector<StrategicInitiative> report() const {
        std::vector<StrategicInitiative> result;

        for (const auto& [id, initiative] : initiatives) {
            result.push_back(initiative);
        }

        return result;
    }
};

// ============================================================
// KPI MONITORING
// ============================================================

struct StrategicKPI {
    std::string name;
    double target;
    double actual;
    bool higherIsBetter;

    bool achieved() const {
        return higherIsBetter
            ? actual >= target
            : actual <= target;
    }

    double achievementPercentage() const {
        return actual / target * 100.0;
    }
};

class PerformanceDashboard {
private:
    std::map<std::string, StrategicKPI> metrics;

public:
    void registerKPI(StrategicKPI kpi) {
        validateText(kpi.name, "KPI name");

        validatePositive(kpi.target, "KPI target");

        if (!std::isfinite(kpi.actual) || kpi.actual < 0) {
            throw ValidationException("Invalid KPI actual value.");
        }

        if (metrics.count(kpi.name)) {
            throw PolicyException("Duplicate KPI.");
        }

        metrics.emplace(kpi.name, std::move(kpi));
    }

    const auto& report() const {
        return metrics;
    }
};

// ============================================================
// STRATEGIC RISK REGISTER
// ============================================================

struct StrategicRisk {
    std::string name;
    double probability;
    double impact;
    std::string mitigation;

    double exposure() const {
        return probability * impact / 10.0;
    }

    RiskSeverity severity() const {
        const double value = exposure();

        if (value >= 8.0) return RiskSeverity::Critical;
        if (value >= 6.0) return RiskSeverity::High;
        if (value >= 3.0) return RiskSeverity::Medium;

        return RiskSeverity::Low;
    }
};

std::string toString(RiskSeverity severity) {
    switch (severity) {
        case RiskSeverity::Low: return "Low";
        case RiskSeverity::Medium: return "Medium";
        case RiskSeverity::High: return "High";
        case RiskSeverity::Critical: return "Critical";
    }

    return "Unknown";
}

// ============================================================
// INTEGRATED STRATEGIC MANAGEMENT ENGINE
// ============================================================

class StrategicManagementEngine {
private:
    Organization organization;
    PESTELAnalysis pestel;
    SWOTAnalysis swot;
    FiveForces forces;
    VRIOAnalysis vrio;
    DecisionEngine decisions;

    InitiativePortfolio portfolio;
    PerformanceDashboard dashboard;
    std::vector<StrategicRisk> risks;

    std::optional<StrategicAlternative> selectedStrategy;

public:
    explicit StrategicManagementEngine(Organization org)
        : organization(std::move(org)),
          portfolio(1000000.0) {}

    Organization& getOrganization() {
        return organization;
    }

    PESTELAnalysis& getPESTEL() {
        return pestel;
    }

    SWOTAnalysis& getSWOT() {
        return swot;
    }

    FiveForces& getFiveForces() {
        return forces;
    }

    VRIOAnalysis& getVRIO() {
        return vrio;
    }

    InitiativePortfolio& getPortfolio() {
        return portfolio;
    }

    PerformanceDashboard& getDashboard() {
        return dashboard;
    }

    void addRisk(StrategicRisk risk) {
        validateText(risk.name, "Risk name");
        validateText(risk.mitigation, "Mitigation");
        validateScore(risk.probability, "Risk probability");
        validateScore(risk.impact, "Risk impact");

        risks.push_back(std::move(risk));
    }

    StrategicAlternative formulate(
        const std::vector<StrategicAlternative>& alternatives
    ) {
        selectedStrategy = decisions.select(alternatives);
        return *selectedStrategy;
    }

    void printReport() const {
        if (!selectedStrategy.has_value()) {
            throw PolicyException("Strategy has not been formulated.");
        }

        std::cout << "\nSTRATEGIC MANAGEMENT REPORT\n";
        std::cout << "========================================\n";

        std::cout << "Organization: "
                  << organization.name << '\n';

        std::cout << "Industry: "
                  << organization.industry << '\n';

        std::cout << "Vision: "
                  << organization.vision << '\n';

        std::cout << "Mission: "
                  << organization.mission << '\n';

        std::cout << "\nStrategic Objectives:\n";

        for (const auto& objective : organization.objectives) {
            std::cout << "- " << objective << '\n';
        }

        std::cout << "\nSelected Strategy: "
                  << selectedStrategy->name << '\n';

        std::cout << "Weighted Score: "
                  << selectedStrategy->score() << '\n';

        std::cout << "\nPESTEL Analysis:\n";

        for (const auto& [category, score] : pestel.evaluate()) {
            std::cout << category << ": " << score << '\n';
        }

        std::cout << "\nFive Forces Average Intensity: "
                  << forces.averageIntensity() << '\n';

        std::cout << "Industry Attractiveness: "
                  << forces.industryAttractiveness() << '\n';

        std::cout << "\nSWOT Strategic Balance: "
                  << swot.strategicBalance() << '\n';

        std::cout << "\nVRIO Resources:\n";

        for (const auto& resource : vrio.all()) {
            std::cout << resource.name << " -> "
                      << resource.implication() << '\n';
        }

        std::cout << "\nStrategic Initiatives:\n";

        for (const auto& initiative : portfolio.report()) {
            std::cout << initiative.name
                      << " | Budget: " << initiative.budget
                      << " | Spending: " << initiative.spending
                      << '\n';
        }

        std::cout << "\nStrategic KPIs:\n";

        for (const auto& [name, kpi] : dashboard.report()) {
            std::cout << name
                      << " | Target: " << kpi.target
                      << " | Actual: " << kpi.actual
                      << " | Status: "
                      << (kpi.achieved() ? "Achieved" : "Below Target")
                      << '\n';
        }

        std::cout << "\nStrategic Risks:\n";

        for (const auto& risk : risks) {
            std::cout << risk.name
                      << " | Exposure: " << risk.exposure()
                      << " | Severity: " << toString(risk.severity())
                      << '\n';
        }
    }
};

} // namespace strategy

// ============================================================
// APPLICATION
// ============================================================

int main() {
    using namespace strategy;

    try {
        Organization organization(
            "Apex Digital Systems",
            "Enterprise Technology",
            "Become a trusted global technology provider.",
            "Deliver secure, innovative enterprise solutions."
        );

        organization.addObjective("Increase market share.");
        organization.addObjective("Improve operating profitability.");
        organization.addObjective("Develop differentiated technology.");

        StrategicManagementEngine engine(organization);

        // Environmental scanning.
        engine.getPESTEL().add({
            "Cloud adoption",
            PESTELCategory::Technological,
            9, 8,
            "Growing enterprise cloud adoption."
        });

        engine.getPESTEL().add({
            "Data protection regulation",
            PESTELCategory::Legal,
            8, 9,
            "Increasing regulatory compliance requirements."
        });

        engine.getPESTEL().add({
            "Economic uncertainty",
            PESTELCategory::Economic,
            7, 6,
            "Uncertainty in enterprise expenditure."
        });

        // SWOT.
        engine.getSWOT().add({
            "Experienced engineering workforce",
            SWOTCategory::Strength,
            9
        });

        engine.getSWOT().add({
            "Limited global distribution",
            SWOTCategory::Weakness,
            6
        });

        engine.getSWOT().add({
            "Growing demand for secure cloud services",
            SWOTCategory::Opportunity,
            9
        });

        engine.getSWOT().add({
            "Strong international competitors",
            SWOTCategory::Threat,
            8
        });

        // Five Forces.
        engine.getFiveForces().assess("Competitive Rivalry", 8);
        engine.getFiveForces().assess("Threat of New Entrants", 5);
        engine.getFiveForces().assess("Threat of Substitutes", 6);
        engine.getFiveForces().assess("Buyer Bargaining Power", 7);
        engine.getFiveForces().assess("Supplier Bargaining Power", 5);

        // VRIO.
        engine.getVRIO().add({
            "Proprietary cybersecurity platform",
            true, true, true, true
        });

        engine.getVRIO().add({
            "Standard office infrastructure",
            true, false, false, true
        });

        engine.getVRIO().add({
            "Specialized engineering knowledge",
            true, true, true, false
        });

        // Strategic alternatives.
        std::vector<StrategicAlternative> alternatives{
            {
                "Enterprise Differentiation",
                CompetitivePosition::Differentiation,
                9, 8, 8, 9, 3
            },
            {
                "Low-Cost Market Expansion",
                CompetitivePosition::CostLeadership,
                7, 9, 7, 6, 5
            },
            {
                "Specialized Cybersecurity Focus",
                CompetitivePosition::Focus,
                9, 8, 9, 9, 2
            },
            {
                "Hybrid Digital Strategy",
                CompetitivePosition::Hybrid,
                8, 8, 7, 8, 4
            }
        };

        DecisionEngine evaluator;

        std::cout << std::fixed << std::setprecision(2);

        std::cout << "STRATEGY RANKING\n";
        std::cout << "========================================\n";

        const auto ranked = evaluator.rank(alternatives);

        for (std::size_t i = 0; i < ranked.size(); ++i) {
            std::cout << i + 1 << ". "
                      << ranked[i].name
                      << " | Score: " << ranked[i].score()
                      << " | Eligible: "
                      << (evaluator.eligible(ranked[i]) ? "Yes" : "No")
                      << '\n';
        }

        const auto selected = engine.formulate(alternatives);

        // Initiative portfolio.
        StrategicInitiative initiative{
            "STR-001",
            "Cybersecurity Expansion",
            "Chief Strategy Officer",
            300000
        };

        engine.getPortfolio().add(initiative);

        auto& managed = engine.getPortfolio().get("STR-001");

        managed.transition(InitiativeStatus::Approved);
        managed.transition(InitiativeStatus::Implementing);
        managed.recordExpense(75000);

        // KPI monitoring.
        engine.getDashboard().registerKPI({
            "Market Share Growth",
            15, 11, true
        });

        engine.getDashboard().registerKPI({
            "Operating Cost",
            90, 95, false
        });

        engine.getDashboard().registerKPI({
            "Customer Retention",
            95, 97, true
        });

        // Risk management.
        engine.addRisk({
            "Regulatory compliance exposure",
            8, 9,
            "Strengthen governance and compliance monitoring."
        });

        engine.addRisk({
            "Competitive price pressure",
            7, 6,
            "Develop differentiated products and services."
        });

        engine.printReport();

        // Edge-case validation.
        try {
            validateScore(12, "Invalid strategic score");
        } catch (const ValidationException& exception) {
            std::cout << "\nExpected validation error: "
                      << exception.what() << '\n';
        }

        try {
            managed.recordExpense(300000);
        } catch (const PolicyException& exception) {
            std::cout << "Expected budget control: "
                      << exception.what() << '\n';
        }

        std::cout << "\nStrategic management processing completed.\n";

        return 0;

    } catch (const std::exception& exception) {
        std::cerr << "Application error: "
                  << exception.what() << '\n';

        return 1;
    }
}
