"use strict";

const fs = require("node:fs/promises");

const Channel = Object.freeze({
    SEARCH: "search",
    SOCIAL: "social",
    EMAIL: "email",
    DISPLAY: "display",
    AFFILIATE: "affiliate"
});

const CampaignStatus = Object.freeze({
    ACTIVE: "active",
    PAUSED: "paused",
    COMPLETED: "completed"
});

class ValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = "ValidationError";
    }
}

class Campaign {
    constructor(data) {
        this.id = data.id;
        this.name = data.name;
        this.channel = data.channel;
        this.budget = data.budget;
        this.spend = data.spend;
        this.impressions = data.impressions;
        this.clicks = data.clicks;
        this.conversions = data.conversions;
        this.revenue = data.revenue;
        this.status = data.status ?? CampaignStatus.ACTIVE;

        this.validate();
        Object.freeze(this);
    }

    validate() {
        if (typeof this.id !== "string" || !this.id.trim()) {
            throw new ValidationError("Invalid campaign ID");
        }

        if (typeof this.name !== "string" || !this.name.trim()) {
            throw new ValidationError("Invalid campaign name");
        }

        if (!Object.values(Channel).includes(this.channel)) {
            throw new ValidationError("Unknown marketing channel");
        }

        if (!Object.values(CampaignStatus).includes(this.status)) {
            throw new ValidationError("Unknown campaign status");
        }

        for (const field of ["budget", "spend", "revenue"]) {
            if (!Number.isFinite(this[field])) {
                throw new ValidationError(`${field} must be finite`);
            }
        }

        for (const field of ["impressions", "clicks", "conversions"]) {
            if (!Number.isSafeInteger(this[field]) || this[field] < 0) {
                throw new ValidationError(`Invalid ${field}`);
            }
        }

        if (this.budget <= 0) {
            throw new ValidationError("Budget must be positive");
        }

        if (this.spend < 0 || this.spend > this.budget) {
            throw new ValidationError("Spend exceeds budget");
        }

        if (this.revenue < 0) {
            throw new ValidationError("Revenue cannot be negative");
        }

        if (this.clicks > this.impressions) {
            throw new ValidationError("Clicks exceed impressions");
        }

        if (this.conversions > this.clicks) {
            throw new ValidationError("Conversions exceed clicks");
        }
    }

    get ctr() {
        return this.impressions
            ? this.clicks / this.impressions : 0;
    }

    get conversionRate() {
        return this.clicks
            ? this.conversions / this.clicks : 0;
    }

    get cpc() {
        return this.clicks
            ? this.spend / this.clicks : 0;
    }

    get cpa() {
        return this.conversions
            ? this.spend / this.conversions : 0;
    }

    get roas() {
        return this.spend
            ? this.revenue / this.spend : 0;
    }

    get roi() {
        return this.spend
            ? (this.revenue - this.spend) / this.spend : 0;
    }
}

class CampaignRepository {
    #campaigns = new Map();

    add(campaign) {
        if (!(campaign instanceof Campaign)) {
            throw new ValidationError("Expected a Campaign instance");
        }

        if (this.#campaigns.has(campaign.id)) {
            throw new ValidationError("Duplicate campaign ID");
        }

        this.#campaigns.set(campaign.id, campaign);
    }

    get(id) {
        const campaign = this.#campaigns.get(id);

        if (!campaign) {
            throw new ValidationError(`Campaign ${id} not found`);
        }

        return campaign;
    }

    list() {
        return [...this.#campaigns.values()];
    }
}

class MarketingEventBus {
    #listeners = new Map();

    subscribe(eventName, listener) {
        if (typeof listener !== "function") {
            throw new TypeError("Listener must be a function");
        }

        if (!this.#listeners.has(eventName)) {
            this.#listeners.set(eventName, new Set());
        }

        this.#listeners.get(eventName).add(listener);

        return () => this.#listeners.get(eventName)?.delete(listener);
    }

    async publish(eventName, payload) {
        const listeners = [
            ...(this.#listeners.get(eventName) ?? [])
        ];

        // Execute listeners independently so one failure does not
        // prevent other subscribers from receiving the event.
        const results = await Promise.allSettled(
            listeners.map(listener => listener(payload))
        );

        for (const result of results) {
            if (result.status === "rejected") {
                console.error("Event subscriber failed:", result.reason);
            }
        }

        return results;
    }
}

class MarketingAnalytics {
    constructor(repository, policy) {
        this.repository = repository;
        this.policy = Object.freeze({ ...policy });
        this.validatePolicy();
    }

    validatePolicy() {
        const { minimumRoas, maximumCpa, minimumConversionRate } =
            this.policy;

        if (
            !Number.isFinite(minimumRoas) ||
            minimumRoas < 0 ||
            !Number.isFinite(maximumCpa) ||
            maximumCpa <= 0 ||
            !Number.isFinite(minimumConversionRate) ||
            minimumConversionRate < 0 ||
            minimumConversionRate > 1
        ) {
            throw new ValidationError("Invalid marketing policy");
        }
    }

    analyzeChannels() {
        const groups = new Map();

        for (const campaign of this.repository.list()) {
            if (!groups.has(campaign.channel)) {
                groups.set(campaign.channel, {
                    channel: campaign.channel,
                    campaigns: 0,
                    spend: 0,
                    revenue: 0,
                    impressions: 0,
                    clicks: 0,
                    conversions: 0
                });
            }

            const group = groups.get(campaign.channel);

            group.campaigns++;
            group.spend += campaign.spend;
            group.revenue += campaign.revenue;
            group.impressions += campaign.impressions;
            group.clicks += campaign.clicks;
            group.conversions += campaign.conversions;
        }

        return [...groups.values()]
            .map(group => ({
                ...group,
                ctr: group.impressions
                    ? group.clicks / group.impressions : 0,
                conversionRate: group.clicks
                    ? group.conversions / group.clicks : 0,
                cpa: group.conversions
                    ? group.spend / group.conversions : 0,
                roas: group.spend
                    ? group.revenue / group.spend : 0
            }))
            .sort((a, b) => b.roas - a.roas);
    }

    evaluate(campaign) {
        const reasons = [];

        if (campaign.status !== CampaignStatus.ACTIVE) {
            reasons.push("Campaign is not active");
        }

        if (campaign.impressions < 1000) {
            reasons.push("Insufficient impressions");
        }

        if (campaign.roas < this.policy.minimumRoas) {
            reasons.push("ROAS below target");
        }

        if (
            campaign.conversions > 0 &&
            campaign.cpa > this.policy.maximumCpa
        ) {
            reasons.push("CPA exceeds target");
        }

        if (
            campaign.conversionRate <
            this.policy.minimumConversionRate
        ) {
            reasons.push("Conversion rate below target");
        }

        return Object.freeze({
            campaignId: campaign.id,
            decision: reasons.length
                ? "REVIEW_OR_OPTIMIZE"
                : "ELIGIBLE_FOR_SCALING",
            reasons: Object.freeze(reasons)
        });
    }

    allocateBudget(totalBudget) {
        if (!Number.isFinite(totalBudget) || totalBudget < 0) {
            throw new ValidationError("Invalid allocation budget");
        }

        const eligible = this.repository.list().filter(c =>
            c.status === CampaignStatus.ACTIVE &&
            c.roas >= this.policy.minimumRoas &&
            c.conversions > 0
        );

        const totalWeight = eligible.reduce(
            (sum, c) => sum + c.roas, 0
        );

        if (!totalWeight || !totalBudget) {
            return {};
        }

        const allocations = {};

        for (const campaign of eligible) {
            allocations[campaign.id] =
                totalBudget * campaign.roas / totalWeight;
        }

        // Preserve the budget exactly despite floating-point rounding.
        const ids = Object.keys(allocations);
        const allocated = ids.reduce(
            (sum, id) => sum + allocations[id], 0
        );

        allocations[ids[0]] += totalBudget - allocated;

        return Object.fromEntries(
            Object.entries(allocations).map(([id, amount]) => [
                id,
                Number(amount.toFixed(2))
            ])
        );
    }

    report() {
        const campaigns = this.repository.list();

        const spend = campaigns.reduce((s, c) => s + c.spend, 0);
        const revenue = campaigns.reduce((s, c) => s + c.revenue, 0);
        const conversions = campaigns.reduce(
            (s, c) => s + c.conversions, 0
        );

        return {
            generatedAt: new Date().toISOString(),
            campaignCount: campaigns.length,
            spend,
            revenue,
            conversions,
            roas: spend ? revenue / spend : 0,
            roi: spend ? (revenue - spend) / spend : 0,
            channels: this.analyzeChannels(),
            decisions: campaigns.map(c => this.evaluate(c))
        };
    }
}

async function exportReport(report, filename) {
    // Use a controlled output path in production and restrict file permissions.
    await fs.writeFile(
        filename,
        JSON.stringify(report, null, 2),
        { encoding: "utf8", mode: 0o600 }
    );
}

async function main() {
    const repository = new CampaignRepository();

    const input = [
        {
            id: "C001",
            name: "Search Acquisition",
            channel: Channel.SEARCH,
            budget: 100000,
            spend: 75000,
            impressions: 500000,
            clicks: 25000,
            conversions: 1500,
            revenue: 300000
        },
        {
            id: "C002",
            name: "Social Awareness",
            channel: Channel.SOCIAL,
            budget: 80000,
            spend: 60000,
            impressions: 800000,
            clicks: 18000,
            conversions: 500,
            revenue: 120000
        },
        {
            id: "C003",
            name: "Email Retention",
            channel: Channel.EMAIL,
            budget: 40000,
            spend: 20000,
            impressions: 200000,
            clicks: 30000,
            conversions: 3000,
            revenue: 180000
        },
        {
            id: "C004",
            name: "Display Retargeting",
            channel: Channel.DISPLAY,
            budget: 60000,
            spend: 45000,
            impressions: 400000,
            clicks: 10000,
            conversions: 900,
            revenue: 135000
        },
        {
            id: "C005",
            name: "Affiliate Acquisition",
            channel: Channel.AFFILIATE,
            budget: 50000,
            spend: 30000,
            impressions: 150000,
            clicks: 12000,
            conversions: 1000,
            revenue: 150000
        }
    ];

    for (const data of input) {
        repository.add(new Campaign(data));
    }

    const bus = new MarketingEventBus();

    bus.subscribe("campaign.analyzed", async result => {
        console.log("Analysis event:", result.campaignId, result.decision);
    });

    const analytics = new MarketingAnalytics(repository, {
        minimumRoas: 2,
        maximumCpa: 500,
        minimumConversionRate: 0.02
    });

    for (const campaign of repository.list()) {
        await bus.publish(
            "campaign.analyzed",
            analytics.evaluate(campaign)
        );
    }

    console.log("\nCHANNEL ANALYSIS");
    console.table(analytics.analyzeChannels());

    console.log("\nBUDGET ALLOCATION");
    console.table(analytics.allocateBudget(100000));

    const report = analytics.report();

    console.log("\nEXECUTIVE REPORT");
    console.log(JSON.stringify(report, null, 2));

    await exportReport(report, "marketing_analytics_report.json");

    console.log("\nReport exported successfully.");
}

main().catch(error => {
    console.error("Marketing analytics execution failed:", error.message);
    process.exitCode = 1;
});
