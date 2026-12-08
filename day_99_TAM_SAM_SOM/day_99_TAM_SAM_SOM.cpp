#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <limits>
#include <map>
#include <numeric>
#include <stdexcept>
#include <string>
#include <vector>

/*
 * TAM, SAM & SOM
 * Repository-independent market sizing and opportunity engine.
 *
 * C++17
 *
 * Engineering features:
 * - Typed customer segments
 * - Top-down estimation
 * - Bottom-up estimation
 * - Hybrid reconciliation
 * - Market qualification
 * - Customer adoption modeling
 * - Competitive capture
 * - Scenario evaluation
 * - Sensitivity analysis
 * - Growth projections
 * - Input validation
 */

enum class SegmentType {
    Enterprise,
    MidMarket,
    SmallBusiness,
    Consumer
};

enum class ScenarioType {
    Conservative,
    Base,
    Optimistic
};

std::string toString(SegmentType type) {
    switch (type) {
        case SegmentType::Enterprise:
            return "Enterprise";
        case SegmentType::MidMarket:
            return "Mid-Market";
        case SegmentType::SmallBusiness:
            return "Small Business";
        case SegmentType::Consumer:
            return "Consumer";
    }

    throw std::invalid_argument("Unknown segment type");
}

struct Segment {
    std::string id;
    std::string name;
    SegmentType type;
    std::string geography;
    long long customerCount;
    double annualRevenue;
    bool productEligible;
    double adoptionRate;
    double competitiveCapture;

    void validate() const {
        if (id.empty() || name.empty() || geography.empty()) {
            throw std::invalid_argument(
                "Segment identity and geography are required"
            );
        }

        if (customerCount < 0) {
            throw std::invalid_argument(
                "Customer count cannot be negative"
            );
        }

        if (!std::isfinite(annualRevenue) || annualRevenue < 0) {
            throw std::invalid_argument("Invalid annual revenue");
        }

        validateRate(adoptionRate, "Adoption rate");
        validateRate(competitiveCapture, "Competitive capture");
    }

    static void validateRate(
        double value,
        const std::string& name
    ) {
        if (!std::isfinite(value) || value < 0 || value > 1) {
            throw std::invalid_argument(
                name + " must be between 0 and 1"
            );
        }
    }

    double tam() const {
        return static_cast<double>(customerCount) * annualRevenue;
    }
};

struct Assumptions {
    double geographicShare;
    double eligibilityShare;
    double penetrationRate;
    double competitiveCapture;
    double growthRate;

    void validate() const {
        Segment::validateRate(geographicShare, "Geographic share");
        Segment::validateRate(eligibilityShare, "Eligibility share");
        Segment::validateRate(penetrationRate, "Penetration rate");
        Segment::validateRate(
            competitiveCapture,
            "Competitive capture"
        );

        if (!std::isfinite(growthRate) || growthRate < -1 ||
            growthRate > 10) {
            throw std::invalid_argument("Invalid annual growth rate");
        }
    }
};

struct MarketEstimate {
    double tam = 0;
    double sam = 0;
    double som = 0;
    long long eligibleCustomers = 0;
    double obtainableCustomers = 0;
    std::string method;

    void validate() const {
        const double tolerance = 1e-7;

        if (tam < -tolerance ||
            sam < -tolerance ||
            som < -tolerance ||
            sam > tam + tolerance ||
            som > sam + tolerance) {
            throw std::logic_error(
                "Invalid TAM, SAM and SOM relationship"
            );
        }
    }
};

class MarketModel {
private:
    std::string name_;
    std::string currency_;
    Assumptions assumptions_;
    std::vector<Segment> segments_;
    std::map<std::string, std::size_t> segmentIndex_;

public:
    MarketModel(
        std::string name,
        std::string currency,
        Assumptions assumptions
    )
        : name_(std::move(name)),
          currency_(std::move(currency)),
          assumptions_(assumptions) {

        if (name_.empty() || currency_.empty()) {
            throw std::invalid_argument(
                "Market name and currency are required"
            );
        }

        assumptions_.validate();
    }

    void addSegment(const Segment& segment) {
        segment.validate();

        if (segmentIndex_.count(segment.id)) {
            throw std::invalid_argument(
                "Duplicate segment identifier: " + segment.id
            );
        }

        segmentIndex_[segment.id] = segments_.size();
        segments_.push_back(segment);
    }

    const std::vector<Segment>& segments() const {
        return segments_;
    }

    const Assumptions& assumptions() const {
        return assumptions_;
    }

    void updateAssumptions(const Assumptions& updated) {
        updated.validate();
        assumptions_ = updated;
    }

    MarketEstimate bottomUp() const {
        if (segments_.empty()) {
            throw std::logic_error("No customer segments registered");
        }

        MarketEstimate result;
        result.method = "BOTTOM_UP";

        for (const auto& segment : segments_) {
            result.tam += segment.tam();

            if (!segment.productEligible) {
                continue;
            }

            result.eligibleCustomers += segment.customerCount;

            const double serviceability =
                assumptions_.geographicShare *
                assumptions_.eligibilityShare;

            const double sam =
                segment.tam() * serviceability;

            result.sam += sam;

            result.som +=
                sam *
                segment.adoptionRate *
                segment.competitiveCapture *
                assumptions_.penetrationRate *
                assumptions_.competitiveCapture;

            result.obtainableCustomers +=
                static_cast<double>(segment.customerCount) *
                segment.adoptionRate *
                segment.competitiveCapture *
                assumptions_.penetrationRate *
                assumptions_.competitiveCapture;
        }

        result.validate();
        return result;
    }

    MarketEstimate topDown(double externalTam) const {
        if (!std::isfinite(externalTam) || externalTam < 0) {
            throw std::invalid_argument("Invalid external TAM");
        }

        MarketEstimate result;
        result.method = "TOP_DOWN";
        result.tam = externalTam;

        result.sam =
            externalTam *
            assumptions_.geographicShare *
            assumptions_.eligibilityShare;

        result.som =
            result.sam *
            assumptions_.penetrationRate *
            assumptions_.competitiveCapture;

        for (const auto& segment : segments_) {
            if (segment.productEligible) {
                result.eligibleCustomers += segment.customerCount;
            }
        }

        result.obtainableCustomers =
            result.eligibleCustomers *
            assumptions_.penetrationRate *
            assumptions_.competitiveCapture;

        result.validate();
        return result;
    }

    MarketEstimate hybrid(
        double externalTam,
        double topDownWeight
    ) const {
        Segment::validateRate(topDownWeight, "Top-down weight");

        const auto top = topDown(externalTam);
        const auto bottom = bottomUp();

        const double bottomWeight = 1 - topDownWeight;

        MarketEstimate result;
        result.method = "HYBRID";

        result.tam =
            top.tam * topDownWeight +
            bottom.tam * bottomWeight;

        result.sam =
            top.sam * topDownWeight +
            bottom.sam * bottomWeight;

        result.som =
            top.som * topDownWeight +
            bottom.som * bottomWeight;

        result.eligibleCustomers = bottom.eligibleCustomers;
        result.obtainableCustomers = bottom.obtainableCustomers;

        result.validate();
        return result;
    }

    std::vector<MarketEstimate> sensitivity(
        double externalTam,
        const std::string& parameter,
        const std::vector<double>& values
    ) const {
        const std::vector<std::string> allowed = {
            "geographic",
            "eligibility",
            "penetration",
            "competition"
        };

        if (std::find(
            allowed.begin(),
            allowed.end(),
            parameter
        ) == allowed.end()) {
            throw std::invalid_argument(
                "Unsupported sensitivity parameter"
            );
        }

        std::vector<MarketEstimate> results;

        for (double value : values) {
            Segment::validateRate(value, "Sensitivity value");

            Assumptions modified = assumptions_;

            if (parameter == "geographic") {
                modified.geographicShare = value;
            } else if (parameter == "eligibility") {
                modified.eligibilityShare = value;
            } else if (parameter == "penetration") {
                modified.penetrationRate = value;
            } else {
                modified.competitiveCapture = value;
            }

            MarketModel temporary(
                name_,
                currency_,
                modified
            );

            for (const auto& segment : segments_) {
                temporary.addSegment(segment);
            }

            results.push_back(
                temporary.topDown(externalTam)
            );
        }

        return results;
    }

    std::vector<std::pair<int, double>> forecast(
        double initialTam,
        int years
    ) const {
        if (!std::isfinite(initialTam) || initialTam < 0) {
            throw std::invalid_argument("Invalid initial TAM");
        }

        if (years < 0 || years > 50) {
            throw std::invalid_argument("Forecast horizon must be 0-50");
        }

        std::vector<std::pair<int, double>> results;

        const int startYear = 2026;

        for (int year = 0; year <= years; ++year) {
            const double projected =
                initialTam *
                std::pow(1 + assumptions_.growthRate, year);

            results.emplace_back(
                startYear + year,
                projected
            );
        }

        return results;
    }

    void printSegments() const {
        std::cout
            << "\nSEGMENT BREAKDOWN\n"
            << std::string(105, '-') << "\n";

        std::cout
            << std::left
            << std::setw(24) << "Segment"
            << std::right
            << std::setw(15) << "Customers"
            << std::setw(20) << "TAM"
            << std::setw(20) << "SAM"
            << std::setw(20) << "SOM"
            << "\n";

        for (const auto& segment : segments_) {
            double sam = 0;
            double som = 0;

            if (segment.productEligible) {
                sam =
                    segment.tam() *
                    assumptions_.geographicShare *
                    assumptions_.eligibilityShare;

                som =
                    sam *
                    segment.adoptionRate *
                    segment.competitiveCapture *
                    assumptions_.penetrationRate *
                    assumptions_.competitiveCapture;
            }

            std::cout
                << std::left
                << std::setw(24) << segment.name
                << std::right
                << std::setw(15) << segment.customerCount
                << std::setw(20) << segment.tam()
                << std::setw(20) << sam
                << std::setw(20) << som
                << "\n";
        }
    }

    const std::string& currency() const {
        return currency_;
    }
};

void printEstimate(
    const std::string& label,
    const MarketEstimate& estimate,
    const std::string& currency
) {
    std::cout << "\n" << label << "\n";

    std::cout << "Method: " << estimate.method << "\n";

    std::cout
        << "TAM: " << currency << " "
        << estimate.tam << "\n";

    std::cout
        << "SAM: " << currency << " "
        << estimate.sam << "\n";

    std::cout
        << "SOM: " << currency << " "
        << estimate.som << "\n";

    std::cout
        << "Eligible customers: "
        << estimate.eligibleCustomers << "\n";

    std::cout
        << "Obtainable customers: "
        << estimate.obtainableCustomers << "\n";
}

int main() {
    try {
        std::cout << std::fixed << std::setprecision(2);

        Assumptions assumptions{
            0.60,
            0.75,
            0.08,
            0.25,
            0.12
        };

        MarketModel market(
            "Enterprise Cybersecurity Software",
            "USD",
            assumptions
        );

        market.addSegment({
            "SEG-001",
            "Large Enterprises",
            SegmentType::Enterprise,
            "India",
            5000,
            24000,
            true,
            0.75,
            0.30
        });

        market.addSegment({
            "SEG-002",
            "Mid-Market",
            SegmentType::MidMarket,
            "India",
            25000,
            6000,
            true,
            0.55,
            0.25
        });

        market.addSegment({
            "SEG-003",
            "Small Businesses",
            SegmentType::SmallBusiness,
            "India",
            80000,
            1200,
            true,
            0.35,
            0.20
        });

        market.addSegment({
            "SEG-004",
            "Consumers",
            SegmentType::Consumer,
            "India",
            500000,
            60,
            false,
            0.10,
            0.10
        });

        const auto bottom = market.bottomUp();
        const auto top = market.topDown(2'000'000'000.0);
        const auto blended = market.hybrid(
            2'000'000'000.0,
            0.5
        );

        printEstimate(
            "BOTTOM-UP ESTIMATE",
            bottom,
            market.currency()
        );

        printEstimate(
            "TOP-DOWN ESTIMATE",
            top,
            market.currency()
        );

        printEstimate(
            "HYBRID ESTIMATE",
            blended,
            market.currency()
        );

        market.printSegments();

        std::cout << "\nSCENARIO ANALYSIS\n";

        const std::map<ScenarioType, double> scenarios = {
            {ScenarioType::Conservative, 0.70},
            {ScenarioType::Base, 1.00},
            {ScenarioType::Optimistic, 1.15}
        };

        for (const auto& [scenario, factor] : scenarios) {
            std::string label;

            switch (scenario) {
                case ScenarioType::Conservative:
                    label = "Conservative";
                    break;
                case ScenarioType::Base:
                    label = "Base";
                    break;
                case ScenarioType::Optimistic:
                    label = "Optimistic";
                    break;
            }

            std::cout
                << label
                << " SOM: "
                << top.som * factor
                << "\n";
        }

        std::cout << "\nSENSITIVITY ANALYSIS\n";

        const auto sensitivity = market.sensitivity(
            2'000'000'000.0,
            "penetration",
            {0.04, 0.06, 0.08, 0.10, 0.12}
        );

        for (const auto& estimate : sensitivity) {
            std::cout
                << "Penetration: "
                << estimate.som / estimate.sam
                << " | SOM: "
                << estimate.som
                << "\n";
        }

        std::cout << "\nFIVE-YEAR MARKET FORECAST\n";

        for (const auto& [year, size] :
             market.forecast(bottom.tam, 5)) {
            std::cout
                << year
                << " : "
                << market.currency()
                << " "
                << size
                << "\n";
        }

        std::cout << "\nVALIDATION TESTS\n";

        try {
            market.addSegment({
                "SEG-001",
                "Duplicate Segment",
                SegmentType::Enterprise,
                "India",
                100,
                1000,
                true,
                0.5,
                0.5
            });
        } catch (const std::invalid_argument& error) {
            std::cout
                << "Duplicate rejected: "
                << error.what()
                << "\n";
        }

        try {
            Segment invalid{
                "SEG-005",
                "Invalid Segment",
                SegmentType::Enterprise,
                "India",
                100,
                1000,
                true,
                1.5,
                0.5
            };

            market.addSegment(invalid);
        } catch (const std::invalid_argument& error) {
            std::cout
                << "Invalid adoption rejected: "
                << error.what()
                << "\n";
        }

        std::cout << "\nExecution completed successfully.\n";

        return 0;

    } catch (const std::exception& error) {
        std::cerr
            << "Market estimation failed: "
            << error.what()
            << "\n";

        return 1;
    }
}
