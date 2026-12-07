#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <map>
#include <numeric>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

/*
 * Market Analysis and Commercial Attractiveness Engine
 *
 * C++17 implementation of:
 * - Market sizing
 * - TAM, SAM and SOM
 * - Historical CAGR
 * - Weighted growth forecasting
 * - Segment comparison
 * - Competitive intensity
 * - Attractiveness scoring
 * - Scenario analysis
 * - Trend classification
 *
 * All sample data is synthetic.
 */

enum class MarketStage {
    Emerging,
    Growing,
    Mature,
    Declining
};

enum class AttractivenessRating {
    HighlyAttractive,
    Attractive,
    Moderate,
    Low
};

struct Observation {
    int year;
    double revenue;
};

struct MarketSegment {
    string name;
    long long customers;
    double annualSpend;
    double addressableRate;
    double serviceableRate;
    double obtainableRate;
    double growthRate;
    double competitionIntensity;

    void validate() const {
        if (name.empty()) {
            throw invalid_argument("Segment name cannot be empty.");
        }

        if (customers < 0 || annualSpend < 0) {
            throw invalid_argument("Negative market inputs are invalid.");
        }

        auto validateRate = [](double value, const string& field) {
            if (!isfinite(value) || value < 0 || value > 1) {
                throw invalid_argument(field + " must be between 0 and 1.");
            }
        };

        validateRate(addressableRate, "Addressable rate");
        validateRate(serviceableRate, "Serviceable rate");
        validateRate(obtainableRate, "Obtainable rate");
        validateRate(competitionIntensity, "Competition intensity");

        if (!isfinite(growthRate) || growthRate <= -1) {
            throw invalid_argument("Invalid growth rate.");
        }
    }

    double tam() const {
        return static_cast<double>(customers) * annualSpend;
    }

    double sam() const {
        return tam() * addressableRate;
    }

    double serviceableMarket() const {
        return sam() * serviceableRate;
    }

    double som() const {
        return serviceableMarket() * obtainableRate;
    }
};

struct MarketSize {
    double tam = 0;
    double sam = 0;
    double som = 0;
};

struct AttractivenessResult {
    double score;
    AttractivenessRating rating;
    map<string, double> components;
};

struct Scenario {
    string name;
    double annualGrowth;
    double projectedRevenue;
};

class MarketDataset {
private:
    vector<Observation> observations;

public:
    explicit MarketDataset(vector<Observation> data)
        : observations(move(data)) {

        if (observations.size() < 2) {
            throw invalid_argument(
                "At least two historical observations are required."
            );
        }

        sort(
            observations.begin(),
            observations.end(),
            [](const Observation& a, const Observation& b) {
                return a.year < b.year;
            }
        );

        for (size_t i = 0; i < observations.size(); ++i) {
            const auto& item = observations[i];

            if (item.year < 1900 || item.year > 2200 ||
                !isfinite(item.revenue) || item.revenue < 0) {
                throw invalid_argument("Invalid market observation.");
            }

            if (i > 0 &&
                observations[i - 1].year == item.year) {
                throw invalid_argument("Duplicate observation year.");
            }
        }
    }

    double historicalCAGR() const {
        const auto& first = observations.front();
        const auto& last = observations.back();

        if (first.revenue <= 0) {
            throw invalid_argument(
                "CAGR requires positive initial revenue."
            );
        }

        if (last.revenue == 0) {
            return -1.0;
        }

        const int periods = last.year - first.year;

        return pow(
            last.revenue / first.revenue,
            1.0 / periods
        ) - 1.0;
    }

    double latestRevenue() const {
        return observations.back().revenue;
    }

    int latestYear() const {
        return observations.back().year;
    }
};

class MarketGovernanceEngine {
private:
    vector<MarketSegment> segments;
    MarketDataset dataset;
    int forecastYears;

    static double clampScore(double value) {
        return max(0.0, min(100.0, value));
    }

public:
    MarketGovernanceEngine(
        vector<MarketSegment> inputSegments,
        MarketDataset inputDataset,
        int years
    )
        : segments(move(inputSegments)),
          dataset(move(inputDataset)),
          forecastYears(years) {

        if (segments.empty()) {
            throw invalid_argument("At least one segment is required.");
        }

        if (years < 1 || years > 50) {
            throw invalid_argument("Invalid forecast horizon.");
        }

        map<string, bool> names;

        for (const auto& segment : segments) {
            segment.validate();

            if (names[segment.name]) {
                throw invalid_argument("Duplicate segment name.");
            }

            names[segment.name] = true;
        }
    }

    MarketSize calculateMarketSize() const {
        MarketSize result;

        for (const auto& segment : segments) {
            result.tam += segment.tam();
            result.sam += segment.sam();
            result.som += segment.som();
        }

        return result;
    }

    double forecastGrowth() const {
        double weightedGrowth = 0;
        double totalWeight = 0;

        for (const auto& segment : segments) {
            weightedGrowth +=
                segment.growthRate * segment.tam();

            totalWeight += segment.tam();
        }

        if (totalWeight == 0) {
            return 0;
        }

        return weightedGrowth / totalWeight;
    }

    double projectRevenue(
        double currentRevenue,
        double growthRate,
        int years
    ) const {
        if (!isfinite(currentRevenue) || currentRevenue < 0 ||
            growthRate <= -1 || years < 0) {
            throw invalid_argument("Invalid projection parameters.");
        }

        return currentRevenue * pow(1 + growthRate, years);
    }

    vector<map<string, double>> generateForecast() const {
        vector<map<string, double>> results;
        const double growth = forecastGrowth();

        for (int offset = 1; offset <= forecastYears; ++offset) {
            results.push_back({
                {"year", static_cast<double>(dataset.latestYear() + offset)},
                {
                    "revenue",
                    projectRevenue(
                        dataset.latestRevenue(),
                        growth,
                        offset
                    )
                }
            });
        }

        return results;
    }

    AttractivenessResult evaluateAttractiveness() const {
        const MarketSize size = calculateMarketSize();

        double access = 0;
        double competition = 0;
        double obtainability = 0;

        for (const auto& segment : segments) {
            access +=
                segment.addressableRate *
                segment.serviceableRate * 100;

            competition +=
                segment.competitionIntensity * 100;

            obtainability += segment.obtainableRate * 100;
        }

        const double count = static_cast<double>(segments.size());

        access /= count;
        competition /= count;
        obtainability /= count;

        const double growthScore = clampScore(
            forecastGrowth() * 1000
        );

        const double sizeScore = size.sam > 0
            ? clampScore(log10(1 + size.sam) * 10)
            : 0;

        const map<string, double> components = {
            {"growth", growthScore},
            {"size", sizeScore},
            {"access", access},
            {"competition", 100 - competition},
            {"obtainability", obtainability}
        };

        const map<string, double> weights = {
            {"growth", 0.25},
            {"size", 0.20},
            {"access", 0.20},
            {"competition", 0.20},
            {"obtainability", 0.15}
        };

        double score = 0;

        for (const auto& [key, weight] : weights) {
            score += components.at(key) * weight;
        }

        AttractivenessRating rating;

        if (score >= 75) {
            rating = AttractivenessRating::HighlyAttractive;
        } else if (score >= 60) {
            rating = AttractivenessRating::Attractive;
        } else if (score >= 40) {
            rating = AttractivenessRating::Moderate;
        } else {
            rating = AttractivenessRating::Low;
        }

        return {score, rating, components};
    }

    MarketStage classifyMarket() const {
        const double growth = forecastGrowth();

        if (growth >= 0.20) return MarketStage::Emerging;
        if (growth >= 0.05) return MarketStage::Growing;
        if (growth >= 0) return MarketStage::Mature;

        return MarketStage::Declining;
    }

    vector<Scenario> runScenarios() const {
        const double baseGrowth = forecastGrowth();
        const double revenue = dataset.latestRevenue();

        return {
            {
                "Pessimistic",
                baseGrowth - 0.05,
                projectRevenue(
                    revenue,
                    baseGrowth - 0.05,
                    forecastYears
                )
            },
            {
                "Base",
                baseGrowth,
                projectRevenue(
                    revenue,
                    baseGrowth,
                    forecastYears
                )
            },
            {
                "Optimistic",
                baseGrowth + 0.05,
                projectRevenue(
                    revenue,
                    baseGrowth + 0.05,
                    forecastYears
                )
            }
        };
    }

    void printSegmentAnalysis() const {
        vector<MarketSegment> ordered = segments;

        sort(
            ordered.begin(),
            ordered.end(),
            [](const MarketSegment& a, const MarketSegment& b) {
                return a.sam() > b.sam();
            }
        );

        cout << "\nSEGMENT ANALYSIS\n";

        cout << left << setw(20) << "Segment"
             << right << setw(16) << "TAM"
             << setw(16) << "SAM"
             << setw(16) << "SOM" << '\n';

        for (const auto& segment : ordered) {
            cout << left << setw(20) << segment.name
                 << right << setw(16) << fixed << setprecision(0)
                 << segment.tam()
                 << setw(16) << segment.sam()
                 << setw(16) << segment.som()
                 << '\n';
        }
    }

    void printReport() const {
        const MarketSize size = calculateMarketSize();
        const AttractivenessResult attractiveness =
            evaluateAttractiveness();

        cout << fixed << setprecision(2);

        cout << "\nMARKET ANALYSIS REPORT\n";
        cout << "========================================\n";

        cout << "TAM: " << size.tam << '\n';
        cout << "SAM: " << size.sam << '\n';
        cout << "SOM: " << size.som << '\n';

        cout << "Historical CAGR: "
             << dataset.historicalCAGR() * 100 << "%\n";

        cout << "Forecast growth: "
             << forecastGrowth() * 100 << "%\n";

        cout << "Attractiveness score: "
             << attractiveness.score << "/100\n";

        cout << "Market stage: ";

        switch (classifyMarket()) {
            case MarketStage::Emerging:
                cout << "Emerging";
                break;
            case MarketStage::Growing:
                cout << "Growing";
                break;
            case MarketStage::Mature:
                cout << "Mature";
                break;
            case MarketStage::Declining:
                cout << "Declining";
                break;
        }

        cout << '\n';

        cout << "\nATTRACTIVENESS COMPONENTS\n";

        for (const auto& [name, value] : attractiveness.components) {
            cout << name << ": " << value << '\n';
        }

        printSegmentAnalysis();

        cout << "\nFORECAST\n";

        for (const auto& item : generateForecast()) {
            cout << static_cast<int>(item.at("year"))
                 << ": " << item.at("revenue") << '\n';
        }

        cout << "\nSCENARIOS\n";

        for (const auto& scenario : runScenarios()) {
            cout << scenario.name
                 << " (" << scenario.annualGrowth * 100
                 << "%): " << scenario.projectedRevenue
                 << '\n';
        }
    }
};

string toString(AttractivenessRating rating) {
    switch (rating) {
        case AttractivenessRating::HighlyAttractive:
            return "Highly attractive";
        case AttractivenessRating::Attractive:
            return "Attractive";
        case AttractivenessRating::Moderate:
            return "Moderately attractive";
        case AttractivenessRating::Low:
            return "Low attractiveness";
    }

    return "Unknown";
}

void runTests(const MarketGovernanceEngine& engine) {
    const auto size = engine.calculateMarketSize();

    if (!(size.tam >= size.sam && size.sam >= size.som)) {
        throw runtime_error("Market size hierarchy failed.");
    }

    if (engine.generateForecast().size() != 5) {
        throw runtime_error("Forecast validation failed.");
    }

    if (engine.evaluateAttractiveness().score < 0) {
        throw runtime_error("Invalid attractiveness score.");
    }

    bool rejected = false;

    try {
        MarketSegment invalid = {
            "Invalid", 100, 1000, 1.5, 0.5, 0.1, 0.1, 0.5
        };

        invalid.validate();
    } catch (const invalid_argument&) {
        rejected = true;
    }

    if (!rejected) {
        throw runtime_error("Invalid segment was accepted.");
    }

    cout << "All validation tests passed.\n";
}

int main() {
    try {
        vector<MarketSegment> segments = {
            {
                "Enterprise",
                10000,
                50000,
                0.75,
                0.60,
                0.10,
                0.16,
                0.70
            },
            {
                "Mid-market",
                40000,
                12000,
                0.80,
                0.65,
                0.08,
                0.21,
                0.55
            },
            {
                "Small business",
                150000,
                2500,
                0.55,
                0.50,
                0.04,
                0.12,
                0.85
            }
        };

        MarketDataset dataset({
            {2021, 250000000},
            {2022, 280000000},
            {2023, 320000000},
            {2024, 360000000},
            {2025, 410000000}
        });

        MarketGovernanceEngine engine(
            move(segments),
            move(dataset),
            5
        );

        runTests(engine);
        engine.printReport();

        cout << "\nMarket attractiveness classification: "
             << toString(engine.evaluateAttractiveness().rating)
             << '\n';

    } catch (const exception& error) {
        cerr << "Market analysis error: "
             << error.what() << '\n';

        return 1;
    }

    return 0;
}
