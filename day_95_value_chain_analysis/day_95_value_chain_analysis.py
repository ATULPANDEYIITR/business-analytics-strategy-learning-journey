#!/usr/bin/env python3
"""
Value Chain Analysis: Identifying Value Creation and Competitive Advantage

A self-contained implementation of Porter's Value Chain Analysis.
Models primary and support activities, activity costs, value creation,
competitive advantage, performance drivers, and strategic initiatives.

Runtime: Python 3.10+
Dependencies: Python standard library only.
"""

from __future__ import annotations

import json
import logging
from dataclasses import asdict, dataclass, field
from enum import Enum
from pathlib import Path
from typing import Optional


logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s"
)
logger = logging.getLogger("value_chain")


class ActivityCategory(Enum):
    PRIMARY = "primary"
    SUPPORT = "support"


class PerformanceLevel(Enum):
    WEAK = "weak"
    MODERATE = "moderate"
    STRONG = "strong"


@dataclass
class ValueChainActivity:
    activity_id: str
    name: str
    category: ActivityCategory
    cost: float
    value_contribution: float
    performance_score: float
    strategic_importance: float
    competitive_driver: str

    def __post_init__(self):
        if not self.activity_id.strip() or not self.name.strip():
            raise ValueError("Activity ID and name are required.")

        for field_name in (
            "cost",
            "value_contribution",
            "performance_score",
            "strategic_importance"
        ):
            value = getattr(self, field_name)
            if value < 0:
                raise ValueError(f"{field_name} cannot be negative.")

        if self.cost > 1_000_000_000_000:
            raise ValueError("Activity cost exceeds supported limits.")

        if not 0 <= self.performance_score <= 100:
            raise ValueError("Performance score must be between 0 and 100.")

        if not 0 <= self.strategic_importance <= 100:
            raise ValueError("Strategic importance must be between 0 and 100.")

        if not self.competitive_driver.strip():
            raise ValueError("A competitive driver is required.")


@dataclass
class IndustryBenchmark:
    activity_name: str
    benchmark_score: float

    def __post_init__(self):
        if not 0 <= self.benchmark_score <= 100:
            raise ValueError("Benchmark must be between 0 and 100.")


@dataclass
class StrategicInitiative:
    initiative_id: str
    activity_id: str
    description: str
    investment: float
    expected_annual_savings: float
    expected_performance_gain: float
    implementation_years: int = 1

    def __post_init__(self):
        if not self.initiative_id.strip():
            raise ValueError("Initiative ID is required.")
        if self.investment < 0 or self.expected_annual_savings < 0:
            raise ValueError("Financial values cannot be negative.")
        if not 0 <= self.expected_performance_gain <= 100:
            raise ValueError("Performance gain must be between 0 and 100.")
        if self.implementation_years < 1:
            raise ValueError("Implementation period must be positive.")


@dataclass
class Company:
    name: str
    industry: str
    annual_revenue: float
    activities: list[ValueChainActivity] = field(default_factory=list)
    benchmarks: dict[str, IndustryBenchmark] = field(default_factory=dict)
    initiatives: list[StrategicInitiative] = field(default_factory=list)

    def __post_init__(self):
        if not self.name.strip() or not self.industry.strip():
            raise ValueError("Company name and industry are required.")
        if self.annual_revenue <= 0:
            raise ValueError("Annual revenue must be positive.")

    def add_activity(self, activity: ValueChainActivity) -> None:
        if any(a.activity_id == activity.activity_id for a in self.activities):
            raise ValueError(f"Duplicate activity ID: {activity.activity_id}")
        self.activities.append(activity)

    def add_benchmark(self, benchmark: IndustryBenchmark) -> None:
        if benchmark.activity_name in self.benchmarks:
            raise ValueError("Benchmark already exists.")
        self.benchmarks[benchmark.activity_name] = benchmark

    def add_initiative(self, initiative: StrategicInitiative) -> None:
        if any(i.initiative_id == initiative.initiative_id
               for i in self.initiatives):
            raise ValueError("Duplicate initiative ID.")

        if not any(a.activity_id == initiative.activity_id
                   for a in self.activities):
            raise ValueError("Initiative references an unknown activity.")

        self.initiatives.append(initiative)


class ValueChainAnalyzer:
    """Calculates financial and strategic performance across activities."""

    def __init__(self, company: Company):
        self.company = company

    def validate(self) -> None:
        if not self.company.activities:
            raise ValueError("At least one activity is required.")

        total_cost = sum(a.cost for a in self.company.activities)

        if total_cost > self.company.annual_revenue * 100:
            raise ValueError("Activity costs exceed the validation limit.")

        if len({a.activity_id for a in self.company.activities}) != len(
            self.company.activities
        ):
            raise ValueError("Activity identifiers must be unique.")

    def total_cost(self) -> float:
        return sum(a.cost for a in self.company.activities)

    def category_cost(self, category: ActivityCategory) -> float:
        return sum(
            a.cost for a in self.company.activities
            if a.category == category
        )

    def operating_surplus(self) -> float:
        return self.company.annual_revenue - self.total_cost()

    def operating_margin(self) -> float:
        return self.operating_surplus() / self.company.annual_revenue * 100

    def cost_distribution(self) -> dict[str, float]:
        total = self.total_cost()
        if total == 0:
            return {a.activity_id: 0.0 for a in self.company.activities}

        return {
            a.activity_id: round(a.cost / total * 100, 2)
            for a in self.company.activities
        }

    def activity_performance(self) -> list[dict]:
        results = []

        for activity in self.company.activities:
            benchmark = self.company.benchmarks.get(activity.name)

            difference = (
                activity.performance_score - benchmark.benchmark_score
                if benchmark else None
            )

            level = (
                PerformanceLevel.STRONG
                if activity.performance_score >= 80
                else PerformanceLevel.MODERATE
                if activity.performance_score >= 60
                else PerformanceLevel.WEAK
            )

            results.append({
                "activity": activity.name,
                "category": activity.category.value,
                "cost": round(activity.cost, 2),
                "performance": activity.performance_score,
                "performance_level": level.value,
                "strategic_importance": activity.strategic_importance,
                "competitive_driver": activity.competitive_driver,
                "benchmark": benchmark.benchmark_score if benchmark else None,
                "benchmark_gap": round(difference, 2)
                if difference is not None else None
            })

        return results

    def value_creation_score(self) -> float:
        """
        Weighted activity performance score.

        Strategic importance determines each activity's weight.
        This is a management indicator, not an accounting valuation.
        """
        total_weight = sum(
            a.strategic_importance for a in self.company.activities
        )

        if total_weight == 0:
            return 0.0

        weighted_score = sum(
            a.performance_score * a.strategic_importance
            for a in self.company.activities
        )

        return round(weighted_score / total_weight, 2)

    def competitive_advantage_assessment(self) -> list[dict]:
        results = []

        for activity in self.company.activities:
            benchmark = self.company.benchmarks.get(activity.name)

            if benchmark is None:
                status = "benchmark_unavailable"
                gap = None
            else:
                gap = activity.performance_score - benchmark.benchmark_score

                if gap >= 10:
                    status = "competitive_strength"
                elif gap > 0:
                    status = "above_industry_average"
                elif gap == 0:
                    status = "industry_parity"
                else:
                    status = "competitive_weakness"

            priority = (
                activity.strategic_importance
                * (100 - activity.performance_score)
                / 100
            )

            results.append({
                "activity": activity.name,
                "competitive_status": status,
                "benchmark_gap": round(gap, 2) if gap is not None else None,
                "improvement_priority": round(priority, 2)
            })

        return sorted(
            results,
            key=lambda x: x["improvement_priority"],
            reverse=True
        )

    def cost_advantage_opportunities(self) -> list[dict]:
        """Identify expensive activities with relatively weak performance."""
        opportunities = []

        total = self.total_cost()

        for activity in self.company.activities:
            cost_share = activity.cost / total * 100 if total else 0

            if cost_share >= 10 and activity.performance_score < 80:
                opportunities.append({
                    "activity": activity.name,
                    "cost_share": round(cost_share, 2),
                    "performance": activity.performance_score,
                    "reason": "High cost share and improvement potential"
                })

        return opportunities

    def evaluate_initiatives(self) -> list[dict]:
        results = []

        for initiative in self.company.initiatives:
            annual_savings = initiative.expected_annual_savings
            investment = initiative.investment
            years = initiative.implementation_years

            payback_years = (
                investment / annual_savings
                if annual_savings > 0 else None
            )

            net_benefit = annual_savings * years - investment

            results.append({
                "initiative": initiative.description,
                "investment": investment,
                "annual_savings": annual_savings,
                "implementation_years": years,
                "payback_years": round(payback_years, 2)
                if payback_years is not None else None,
                "net_benefit": round(net_benefit, 2),
                "performance_gain": initiative.expected_performance_gain,
                "financially_positive": net_benefit > 0
            })

        return results

    def scenario_analysis(
        self,
        cost_reduction_percentage: float,
        revenue_growth_percentage: float
    ) -> dict:
        if not 0 <= cost_reduction_percentage <= 100:
            raise ValueError("Cost reduction must be between 0 and 100.")

        if revenue_growth_percentage < -100:
            raise ValueError("Revenue growth cannot be below -100%.")

        projected_cost = self.total_cost() * (
            1 - cost_reduction_percentage / 100
        )

        projected_revenue = self.company.annual_revenue * (
            1 + revenue_growth_percentage / 100
        )

        projected_surplus = projected_revenue - projected_cost

        return {
            "projected_revenue": round(projected_revenue, 2),
            "projected_cost": round(projected_cost, 2),
            "projected_surplus": round(projected_surplus, 2),
            "projected_margin": round(
                projected_surplus / projected_revenue * 100, 2
            ) if projected_revenue else None
        }

    def report(self) -> dict:
        self.validate()

        return {
            "company": self.company.name,
            "industry": self.company.industry,
            "annual_revenue": self.company.annual_revenue,
            "primary_activity_cost": round(
                self.category_cost(ActivityCategory.PRIMARY), 2
            ),
            "support_activity_cost": round(
                self.category_cost(ActivityCategory.SUPPORT), 2
            ),
            "total_activity_cost": round(self.total_cost(), 2),
            "operating_surplus": round(self.operating_surplus(), 2),
            "operating_margin_percentage": round(
                self.operating_margin(), 2
            ),
            "value_creation_score": self.value_creation_score(),
            "cost_distribution": self.cost_distribution(),
            "activity_performance": self.activity_performance(),
            "competitive_assessment": self.competitive_advantage_assessment(),
            "cost_opportunities": self.cost_advantage_opportunities(),
            "strategic_initiatives": self.evaluate_initiatives()
        }

    def export_json(self, filename: str) -> None:
        path = Path(filename)

        if path.suffix.lower() != ".json":
            raise ValueError("Output file must have a JSON extension.")

        report = self.report()

        # Prevent accidental overwrite of unrelated files through a fixed
        # output name chosen by the caller.
        path.write_text(
            json.dumps(report, indent=4),
            encoding="utf-8"
        )


def build_example_company() -> Company:
    company = Company(
        name="Apex Manufacturing",
        industry="Industrial Manufacturing",
        annual_revenue=10_000_000
    )

    activities = [
        ValueChainActivity(
            "A01", "Inbound Logistics", ActivityCategory.PRIMARY,
            700_000, 75, 78, 80, "Supplier coordination"
        ),
        ValueChainActivity(
            "A02", "Operations", ActivityCategory.PRIMARY,
            2_400_000, 90, 88, 100, "Production efficiency"
        ),
        ValueChainActivity(
            "A03", "Outbound Logistics", ActivityCategory.PRIMARY,
            850_000, 80, 82, 75, "Delivery reliability"
        ),
        ValueChainActivity(
            "A04", "Marketing and Sales", ActivityCategory.PRIMARY,
            1_000_000, 85, 74, 85, "Brand differentiation"
        ),
        ValueChainActivity(
            "A05", "Service", ActivityCategory.PRIMARY,
            450_000, 80, 91, 90, "Customer retention"
        ),
        ValueChainActivity(
            "A06", "Procurement", ActivityCategory.SUPPORT,
            550_000, 70, 76, 85, "Strategic sourcing"
        ),
        ValueChainActivity(
            "A07", "Technology Development", ActivityCategory.SUPPORT,
            800_000, 95, 86, 95, "Process innovation"
        ),
        ValueChainActivity(
            "A08", "Human Resource Management", ActivityCategory.SUPPORT,
            650_000, 75, 79, 70, "Workforce capability"
        ),
        ValueChainActivity(
            "A09", "Firm Infrastructure", ActivityCategory.SUPPORT,
            600_000, 75, 83, 80, "Organizational governance"
        )
    ]

    for activity in activities:
        company.add_activity(activity)

    benchmarks = [
        IndustryBenchmark("Inbound Logistics", 80),
        IndustryBenchmark("Operations", 82),
        IndustryBenchmark("Outbound Logistics", 85),
        IndustryBenchmark("Marketing and Sales", 78),
        IndustryBenchmark("Service", 80),
        IndustryBenchmark("Procurement", 80),
        IndustryBenchmark("Technology Development", 80),
        IndustryBenchmark("Human Resource Management", 82),
        IndustryBenchmark("Firm Infrastructure", 80)
    ]

    for benchmark in benchmarks:
        company.add_benchmark(benchmark)

    company.add_initiative(StrategicInitiative(
        "I01", "A02",
        "Production automation and predictive maintenance",
        300_000, 180_000, 8, 3
    ))

    company.add_initiative(StrategicInitiative(
        "I02", "A01",
        "Supplier integration and inventory optimization",
        120_000, 75_000, 5, 3
    ))

    return company


def run_tests(analyzer: ValueChainAnalyzer) -> None:
    analyzer.validate()

    assert analyzer.total_cost() == 8_000_000
    assert analyzer.operating_surplus() == 2_000_000
    assert round(analyzer.operating_margin(), 2) == 20.00
    assert analyzer.value_creation_score() > 0

    scenario = analyzer.scenario_analysis(10, 5)
    assert scenario["projected_revenue"] == 10_500_000
    assert scenario["projected_cost"] == 7_200_000

    try:
        analyzer.scenario_analysis(110, 5)
        raise AssertionError("Invalid reduction was accepted.")
    except ValueError:
        pass

    try:
        ValueChainActivity(
            "INVALID", "Invalid Activity", ActivityCategory.PRIMARY,
            -100, 10, 50, 50, "Testing"
        )
        raise AssertionError("Negative cost was accepted.")
    except ValueError:
        pass

    logger.info("All validation and calculation tests passed.")


def main() -> None:
    company = build_example_company()
    analyzer = ValueChainAnalyzer(company)

    run_tests(analyzer)

    report = analyzer.report()

    print("\nVALUE CHAIN ANALYSIS")
    print("=" * 65)
    print(json.dumps(report, indent=4))

    print("\nSCENARIO: 10% COST REDUCTION AND 5% REVENUE GROWTH")
    print(json.dumps(analyzer.scenario_analysis(10, 5), indent=4))

    print("\nCOST DISTRIBUTION")
    for activity_id, percentage in analyzer.cost_distribution().items():
        print(f"{activity_id}: {percentage:.2f}%")

    print("\nSTRATEGIC INITIATIVES")
    for item in analyzer.evaluate_initiatives():
        print(item)

    print("\nAnalysis completed successfully.")


if __name__ == "__main__":
    main()
