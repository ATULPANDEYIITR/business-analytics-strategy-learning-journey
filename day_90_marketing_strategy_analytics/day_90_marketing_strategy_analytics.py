from __future__ import annotations

import csv
import json
import logging
import math
import statistics
from dataclasses import asdict, dataclass
from datetime import date
from enum import Enum
from pathlib import Path
from typing import Iterable

logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s"
)
logger = logging.getLogger("marketing_analytics")


class Channel(str, Enum):
    SEARCH = "search"
    SOCIAL = "social"
    EMAIL = "email"
    DISPLAY = "display"
    AFFILIATE = "affiliate"


class CampaignStatus(str, Enum):
    ACTIVE = "active"
    PAUSED = "paused"
    COMPLETED = "completed"


@dataclass(frozen=True)
class Campaign:
    campaign_id: str
    name: str
    channel: Channel
    budget: float
    spend: float
    impressions: int
    clicks: int
    conversions: int
    revenue: float
    status: CampaignStatus = CampaignStatus.ACTIVE

    def __post_init__(self):
        if not self.campaign_id.strip():
            raise ValueError("Campaign ID cannot be empty")
        if not self.name.strip():
            raise ValueError("Campaign name cannot be empty")
        if not all(math.isfinite(x) for x in (
            self.budget, self.spend, self.revenue
        )):
            raise ValueError("Financial values must be finite")
        if self.budget <= 0:
            raise ValueError("Budget must be positive")
        if self.spend < 0 or self.spend > self.budget:
            raise ValueError("Spend must be between zero and budget")
        if min(self.impressions, self.clicks, self.conversions) < 0:
            raise ValueError("Marketing counts cannot be negative")
        if self.clicks > self.impressions:
            raise ValueError("Clicks cannot exceed impressions")
        if self.conversions > self.clicks:
            raise ValueError("Conversions cannot exceed clicks")
        if self.revenue < 0:
            raise ValueError("Revenue cannot be negative")

    @property
    def ctr(self) -> float:
        return self.clicks / self.impressions if self.impressions else 0.0

    @property
    def conversion_rate(self) -> float:
        return self.conversions / self.clicks if self.clicks else 0.0

    @property
    def cpc(self) -> float:
        return self.spend / self.clicks if self.clicks else 0.0

    @property
    def cpa(self) -> float:
        return self.spend / self.conversions if self.conversions else 0.0

    @property
    def roas(self) -> float:
        return self.revenue / self.spend if self.spend else 0.0

    @property
    def roi(self) -> float:
        return (
            (self.revenue - self.spend) / self.spend
            if self.spend else 0.0
        )

    @property
    def budget_utilization(self) -> float:
        return self.spend / self.budget


@dataclass
class MarketingThresholds:
    minimum_roas: float = 2.0
    maximum_cpa: float = 500.0
    minimum_conversion_rate: float = 0.02
    minimum_impressions: int = 1000

    def __post_init__(self):
        if self.minimum_roas < 0 or self.maximum_cpa <= 0:
            raise ValueError("Invalid financial thresholds")
        if not 0 <= self.minimum_conversion_rate <= 1:
            raise ValueError("Conversion threshold must be between 0 and 1")


class MarketingAnalytics:
    def __init__(
        self,
        campaigns: Iterable[Campaign],
        thresholds: MarketingThresholds | None = None
    ):
        self.campaigns = list(campaigns)
        self.thresholds = thresholds or MarketingThresholds()

        ids = [campaign.campaign_id for campaign in self.campaigns]
        if len(ids) != len(set(ids)):
            raise ValueError("Campaign IDs must be unique")

    def campaign_metrics(self, campaign: Campaign) -> dict:
        return {
            "campaign_id": campaign.campaign_id,
            "name": campaign.name,
            "channel": campaign.channel.value,
            "spend": round(campaign.spend, 2),
            "revenue": round(campaign.revenue, 2),
            "ctr_percent": round(campaign.ctr * 100, 2),
            "conversion_rate_percent": round(
                campaign.conversion_rate * 100, 2
            ),
            "cpc": round(campaign.cpc, 2),
            "cpa": round(campaign.cpa, 2),
            "roas": round(campaign.roas, 2),
            "roi_percent": round(campaign.roi * 100, 2),
            "budget_utilization_percent": round(
                campaign.budget_utilization * 100, 2
            )
        }

    def channel_analysis(self) -> list[dict]:
        groups: dict[Channel, list[Campaign]] = {}

        for campaign in self.campaigns:
            groups.setdefault(campaign.channel, []).append(campaign)

        results = []

        for channel, campaigns in groups.items():
            spend = sum(c.spend for c in campaigns)
            revenue = sum(c.revenue for c in campaigns)
            impressions = sum(c.impressions for c in campaigns)
            clicks = sum(c.clicks for c in campaigns)
            conversions = sum(c.conversions for c in campaigns)
            budget = sum(c.budget for c in campaigns)

            results.append({
                "channel": channel.value,
                "campaigns": len(campaigns),
                "budget": round(budget, 2),
                "spend": round(spend, 2),
                "revenue": round(revenue, 2),
                "impressions": impressions,
                "clicks": clicks,
                "conversions": conversions,
                "ctr_percent": round(
                    clicks / impressions * 100, 2
                ) if impressions else 0,
                "conversion_rate_percent": round(
                    conversions / clicks * 100, 2
                ) if clicks else 0,
                "cpa": round(
                    spend / conversions, 2
                ) if conversions else 0,
                "roas": round(
                    revenue / spend, 2
                ) if spend else 0,
                "budget_utilization_percent": round(
                    spend / budget * 100, 2
                ) if budget else 0
            })

        return sorted(
            results,
            key=lambda x: x["roas"],
            reverse=True
        )

    def evaluate_campaign(self, campaign: Campaign) -> dict:
        t = self.thresholds
        reasons = []

        if campaign.status != CampaignStatus.ACTIVE:
            reasons.append("Campaign is not active")

        if campaign.impressions < t.minimum_impressions:
            reasons.append("Insufficient impressions")

        if campaign.roas < t.minimum_roas:
            reasons.append("ROAS below target")

        if campaign.conversions and campaign.cpa > t.maximum_cpa:
            reasons.append("CPA exceeds maximum")

        if campaign.conversion_rate < t.minimum_conversion_rate:
            reasons.append("Conversion rate below target")

        if reasons:
            decision = "REVIEW_OR_OPTIMIZE"
        else:
            decision = "ELIGIBLE_FOR_SCALING"

        return {
            "campaign_id": campaign.campaign_id,
            "decision": decision,
            "reasons": reasons
        }

    def budget_reallocation(
        self,
        available_budget: float,
        minimum_roas: float | None = None
    ) -> dict[str, float]:
        if available_budget < 0 or not math.isfinite(available_budget):
            raise ValueError("Invalid available budget")

        threshold = (
            self.thresholds.minimum_roas
            if minimum_roas is None else minimum_roas
        )

        if threshold < 0:
            raise ValueError("ROAS threshold cannot be negative")

        eligible = [
            c for c in self.campaigns
            if c.status == CampaignStatus.ACTIVE
            and c.roas >= threshold
            and c.conversions > 0
        ]

        if not eligible or available_budget == 0:
            return {}

        # ROAS is used as a simple allocation weight, not a causal estimate.
        total_weight = sum(c.roas for c in eligible)

        if total_weight <= 0:
            return {}

        allocation = {
            c.campaign_id: round(
                available_budget * c.roas / total_weight, 2
            )
            for c in eligible
        }

        # Correct rounding drift so the allocations equal the available budget.
        difference = round(
            available_budget - sum(allocation.values()), 2
        )

        if difference:
            first_id = next(iter(allocation))
            allocation[first_id] = round(
                allocation[first_id] + difference, 2
            )

        return allocation

    def executive_report(self) -> dict:
        total_spend = sum(c.spend for c in self.campaigns)
        total_revenue = sum(c.revenue for c in self.campaigns)
        total_conversions = sum(c.conversions for c in self.campaigns)
        total_clicks = sum(c.clicks for c in self.campaigns)
        total_impressions = sum(c.impressions for c in self.campaigns)

        return {
            "generated_on": date.today().isoformat(),
            "campaign_count": len(self.campaigns),
            "total_spend": round(total_spend, 2),
            "total_revenue": round(total_revenue, 2),
            "total_conversions": total_conversions,
            "aggregate_ctr_percent": round(
                total_clicks / total_impressions * 100, 2
            ) if total_impressions else 0,
            "aggregate_conversion_rate_percent": round(
                total_conversions / total_clicks * 100, 2
            ) if total_clicks else 0,
            "aggregate_roas": round(
                total_revenue / total_spend, 2
            ) if total_spend else 0,
            "aggregate_roi_percent": round(
                (total_revenue - total_spend) / total_spend * 100, 2
            ) if total_spend else 0,
            "channel_performance": self.channel_analysis(),
            "campaign_decisions": [
                self.evaluate_campaign(c) for c in self.campaigns
            ]
        }

    def export_report(self, filename: str) -> None:
        path = Path(filename)

        # Prevent accidental export to an existing directory.
        if path.exists() and path.is_dir():
            raise ValueError("Output path must be a file")

        try:
            path.write_text(
                json.dumps(self.executive_report(), indent=2),
                encoding="utf-8"
            )
        except OSError:
            logger.exception("Unable to write report")
            raise


def sample_campaigns() -> list[Campaign]:
    return [
        Campaign(
            "C001", "Search Acquisition", Channel.SEARCH,
            100000, 75000, 500000, 25000, 1500, 300000
        ),
        Campaign(
            "C002", "Social Awareness", Channel.SOCIAL,
            80000, 60000, 800000, 18000, 500, 120000
        ),
        Campaign(
            "C003", "Email Retention", Channel.EMAIL,
            40000, 20000, 200000, 30000, 3000, 180000
        ),
        Campaign(
            "C004", "Display Retargeting", Channel.DISPLAY,
            60000, 45000, 400000, 10000, 900, 135000
        ),
        Campaign(
            "C005", "Affiliate Acquisition", Channel.AFFILIATE,
            50000, 30000, 150000, 12000, 1000, 150000
        ),
        Campaign(
            "C006", "Experimental Search", Channel.SEARCH,
            25000, 5000, 500, 0, 0, 0,
            CampaignStatus.ACTIVE
        )
    ]


def run_tests(analytics: MarketingAnalytics) -> None:
    campaigns = analytics.campaigns

    assert campaigns[0].ctr == 0.05
    assert campaigns[0].conversion_rate == 0.06
    assert campaigns[0].roas == 4.0
    assert campaigns[0].cpa == 50.0
    assert campaigns[2].roas == 9.0
    assert campaigns[5].cpc == 0.0

    channel_results = analytics.channel_analysis()
    assert len(channel_results) == 5

    allocation = analytics.budget_reallocation(100000)
    assert round(sum(allocation.values()), 2) == 100000.00

    try:
        Campaign(
            "INVALID", "Invalid Campaign", Channel.SEARCH,
            1000, 1200, 100, 20, 5, 500
        )
    except ValueError:
        pass
    else:
        raise AssertionError("Overspending campaign was accepted")

    logger.info("All validation tests passed")


def main() -> None:
    campaigns = sample_campaigns()

    analytics = MarketingAnalytics(
        campaigns,
        MarketingThresholds(
            minimum_roas=2.0,
            maximum_cpa=500,
            minimum_conversion_rate=0.02,
            minimum_impressions=1000
        )
    )

    run_tests(analytics)

    print("\nCAMPAIGN PERFORMANCE")
    for campaign in campaigns:
        print(json.dumps(
            analytics.campaign_metrics(campaign),
            indent=2
        ))

    print("\nCHANNEL PERFORMANCE")
    for result in analytics.channel_analysis():
        print(json.dumps(result, indent=2))

    print("\nBUDGET REALLOCATION")
    print(json.dumps(
        analytics.budget_reallocation(100000),
        indent=2
    ))

    print("\nEXECUTIVE REPORT")
    report = analytics.executive_report()
    print(json.dumps(report, indent=2))

    analytics.export_report("marketing_analytics_report.json")
    print("\nReport exported successfully.")


if __name__ == "__main__":
    main()
