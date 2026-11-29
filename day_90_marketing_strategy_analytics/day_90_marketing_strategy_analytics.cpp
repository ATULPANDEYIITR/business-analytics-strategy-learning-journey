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

enum class Channel {
    Search,
    Social,
    Email,
    Display,
    Affiliate
};

enum class CampaignStatus {
    Active,
    Paused,
    Completed
};

string channelName(Channel channel) {
    switch (channel) {
        case Channel::Search: return "Search";
        case Channel::Social: return "Social";
        case Channel::Email: return "Email";
        case Channel::Display: return "Display";
        case Channel::Affiliate: return "Affiliate";
    }
    throw invalid_argument("Unknown channel");
}

string statusName(CampaignStatus status) {
    switch (status) {
        case CampaignStatus::Active: return "Active";
        case CampaignStatus::Paused: return "Paused";
        case CampaignStatus::Completed: return "Completed";
    }
    throw invalid_argument("Unknown status");
}

struct Campaign {
    string id;
    string name;
    Channel channel;
    double budget;
    double spend;
    long long impressions;
    long long clicks;
    long long conversions;
    double revenue;
    CampaignStatus status = CampaignStatus::Active;

    void validate() const {
        if (id.empty() || name.empty()) {
            throw invalid_argument("Campaign identity is required");
        }

        if (!isfinite(budget) || !isfinite(spend) ||
            !isfinite(revenue)) {
            throw invalid_argument("Financial values must be finite");
        }

        if (budget <= 0 || spend < 0 || spend > budget ||
            revenue < 0) {
            throw invalid_argument("Invalid financial values");
        }

        if (impressions < 0 || clicks < 0 || conversions < 0) {
            throw invalid_argument("Negative campaign counts");
        }

        if (clicks > impressions || conversions > clicks) {
            throw invalid_argument("Invalid marketing funnel counts");
        }
    }

    double ctr() const {
        return impressions
            ? static_cast<double>(clicks) / impressions : 0.0;
    }

    double conversionRate() const {
        return clicks
            ? static_cast<double>(conversions) / clicks : 0.0;
    }

    double cpc() const {
        return clicks ? spend / clicks : 0.0;
    }

    double cpa() const {
        return conversions ? spend / conversions : 0.0;
    }

    double roas() const {
        return spend ? revenue / spend : 0.0;
    }

    double roi() const {
        return spend ? (revenue - spend) / spend : 0.0;
    }
};

struct ChannelMetrics {
    Channel channel;
    int campaignCount = 0;
    double spend = 0;
    double revenue = 0;
    long long impressions = 0;
    long long clicks = 0;
    long long conversions = 0;

    double roas() const {
        return spend ? revenue / spend : 0;
    }

    double ctr() const {
        return impressions
            ? static_cast<double>(clicks) / impressions : 0;
    }

    double conversionRate() const {
        return clicks
            ? static_cast<double>(conversions) / clicks : 0;
    }

    double cpa() const {
        return conversions
            ? spend / conversions : 0;
    }
};

struct MarketingPolicy {
    double minimumROAS = 2.0;
    double maximumCPA = 500.0;
    double minimumConversionRate = 0.02;
    long long minimumImpressions = 1000;

    void validate() const {
        if (!isfinite(minimumROAS) || minimumROAS < 0 ||
            !isfinite(maximumCPA) || maximumCPA <= 0 ||
            minimumConversionRate < 0 ||
            minimumConversionRate > 1 ||
            minimumImpressions < 0) {
            throw invalid_argument("Invalid marketing policy");
        }
    }
};

struct Evaluation {
    string campaignId;
    string decision;
    vector<string> reasons;
};

class MarketingGovernanceEngine {
private:
    vector<Campaign> campaigns;
    MarketingPolicy policy;

public:
    MarketingGovernanceEngine(
        vector<Campaign> input,
        MarketingPolicy configuration
    ) : campaigns(move(input)), policy(configuration) {
        policy.validate();

        map<string, bool> uniqueIds;

        for (const auto& campaign : campaigns) {
            campaign.validate();

            if (uniqueIds[campaign.id]) {
                throw invalid_argument("Duplicate campaign ID");
            }

            uniqueIds[campaign.id] = true;
        }
    }

    vector<ChannelMetrics> analyzeChannels() const {
        map<Channel, ChannelMetrics> groups;

        for (const auto& campaign : campaigns) {
            auto& metrics = groups[campaign.channel];

            metrics.channel = campaign.channel;
            metrics.campaignCount++;
            metrics.spend += campaign.spend;
            metrics.revenue += campaign.revenue;
            metrics.impressions += campaign.impressions;
            metrics.clicks += campaign.clicks;
            metrics.conversions += campaign.conversions;
        }

        vector<ChannelMetrics> results;

        for (const auto& entry : groups) {
            results.push_back(entry.second);
        }

        sort(
            results.begin(),
            results.end(),
            [](const ChannelMetrics& a, const ChannelMetrics& b) {
                return a.roas() > b.roas();
            }
        );

        return results;
    }

    Evaluation evaluate(const Campaign& campaign) const {
        Evaluation result;
        result.campaignId = campaign.id;

        if (campaign.status != CampaignStatus::Active) {
            result.reasons.push_back("Campaign is not active");
        }

        if (campaign.impressions < policy.minimumImpressions) {
            result.reasons.push_back("Insufficient impressions");
        }

        if (campaign.roas() < policy.minimumROAS) {
            result.reasons.push_back("ROAS below target");
        }

        if (campaign.conversions > 0 &&
            campaign.cpa() > policy.maximumCPA) {
            result.reasons.push_back("CPA exceeds target");
        }

        if (campaign.conversionRate() <
            policy.minimumConversionRate) {
            result.reasons.push_back("Conversion rate below target");
        }

        result.decision = result.reasons.empty()
            ? "ELIGIBLE_FOR_SCALING"
            : "REVIEW_OR_OPTIMIZE";

        return result;
    }

    map<string, double> allocateBudget(double availableBudget) const {
        if (!isfinite(availableBudget) || availableBudget < 0) {
            throw invalid_argument("Invalid available budget");
        }

        vector<const Campaign*> eligible;
        double totalWeight = 0;

        for (const auto& campaign : campaigns) {
            if (campaign.status == CampaignStatus::Active &&
                campaign.conversions > 0 &&
                campaign.roas() >= policy.minimumROAS) {
                eligible.push_back(&campaign);
                totalWeight += campaign.roas();
            }
        }

        map<string, double> allocation;

        if (eligible.empty() || totalWeight <= 0 ||
            availableBudget == 0) {
            return allocation;
        }

        for (const Campaign* campaign : eligible) {
            allocation[campaign->id] =
                availableBudget * campaign->roas() / totalWeight;
        }

        return allocation;
    }

    void printReport() const {
        double totalSpend = 0;
        double totalRevenue = 0;
        long long totalConversions = 0;
        long long totalClicks = 0;
        long long totalImpressions = 0;

        for (const auto& campaign : campaigns) {
            totalSpend += campaign.spend;
            totalRevenue += campaign.revenue;
            totalConversions += campaign.conversions;
            totalClicks += campaign.clicks;
            totalImpressions += campaign.impressions;
        }

        cout << fixed << setprecision(2);

        cout << "\nMARKETING EXECUTIVE REPORT\n";
        cout << "Campaigns: " << campaigns.size() << '\n';
        cout << "Total spend: " << totalSpend << '\n';
        cout << "Total revenue: " << totalRevenue << '\n';
        cout << "Conversions: " << totalConversions << '\n';
        cout << "Aggregate CTR: "
             << (totalImpressions
                ? 100.0 * totalClicks / totalImpressions : 0)
             << "%\n";
        cout << "Aggregate conversion rate: "
             << (totalClicks
                ? 100.0 * totalConversions / totalClicks : 0)
             << "%\n";
        cout << "Aggregate ROAS: "
             << (totalSpend ? totalRevenue / totalSpend : 0)
             << '\n';
        cout << "Aggregate ROI: "
             << (totalSpend
                ? 100.0 * (totalRevenue - totalSpend) / totalSpend : 0)
             << "%\n";

        cout << "\nCHANNEL PERFORMANCE\n";

        for (const auto& metrics : analyzeChannels()) {
            cout << channelName(metrics.channel)
                 << " | Campaigns: " << metrics.campaignCount
                 << " | Spend: " << metrics.spend
                 << " | Revenue: " << metrics.revenue
                 << " | CTR: " << metrics.ctr() * 100 << "%"
                 << " | Conversion rate: "
                 << metrics.conversionRate() * 100 << "%"
                 << " | CPA: " << metrics.cpa()
                 << " | ROAS: " << metrics.roas()
                 << '\n';
        }

        cout << "\nCAMPAIGN DECISIONS\n";

        for (const auto& campaign : campaigns) {
            Evaluation result = evaluate(campaign);

            cout << campaign.id << " | "
                 << result.decision << '\n';

            for (const string& reason : result.reasons) {
                cout << "  - " << reason << '\n';
            }
        }

        cout << "\nBUDGET REALLOCATION\n";

        for (const auto& entry : allocateBudget(100000)) {
            cout << entry.first << ": " << entry.second << '\n';
        }
    }

    const vector<Campaign>& getCampaigns() const {
        return campaigns;
    }
};

int main() {
    try {
        vector<Campaign> campaigns = {
            {
                "C001", "Search Acquisition", Channel::Search,
                100000, 75000, 500000, 25000, 1500, 300000
            },
            {
                "C002", "Social Awareness", Channel::Social,
                80000, 60000, 800000, 18000, 500, 120000
            },
            {
                "C003", "Email Retention", Channel::Email,
                40000, 20000, 200000, 30000, 3000, 180000
            },
            {
                "C004", "Display Retargeting", Channel::Display,
                60000, 45000, 400000, 10000, 900, 135000
            },
            {
                "C005", "Affiliate Acquisition", Channel::Affiliate,
                50000, 30000, 150000, 12000, 1000, 150000
            },
            {
                "C006", "Experimental Search", Channel::Search,
                25000, 5000, 500, 0, 0, 0
            }
        };

        MarketingPolicy policy;
        policy.minimumROAS = 2.0;
        policy.maximumCPA = 500;
        policy.minimumConversionRate = 0.02;
        policy.minimumImpressions = 1000;

        MarketingGovernanceEngine engine(campaigns, policy);

        const auto& first = engine.getCampaigns().front();

        if (abs(first.ctr() - 0.05) > 1e-9 ||
            abs(first.roas() - 4.0) > 1e-9) {
            throw runtime_error("Metric validation failed");
        }

        engine.printReport();

        cout << "\nAll validation checks passed.\n";

    } catch (const exception& error) {
        cerr << "Marketing analytics error: "
             << error.what() << '\n';

        return 1;
    }

    return 0;
}
