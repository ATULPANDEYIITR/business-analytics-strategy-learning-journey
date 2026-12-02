#!/usr/bin/env python3
"""
SWOT Analysis: Strategic Assessment and TOWS Decision Engine

Implements:
- Strengths, Weaknesses, Opportunities, Threats classification
- Evidence-based SWOT factors
- Impact, confidence, and priority scoring
- Internal and external factor validation
- TOWS strategic alternative generation
- Strategy ranking and resource allocation
- JSON persistence and reporting
- Unit-style assertions and failure handling

Runtime: Python 3.10+
Dependencies: Python standard library only
"""

from __future__ import annotations

import json
import logging
from dataclasses import dataclass, asdict
from enum import Enum
from pathlib import Path
from typing import Optional


logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s"
)

LOGGER = logging.getLogger("swot_analysis")


class FactorCategory(Enum):
    STRENGTH = "strength"
    WEAKNESS = "weakness"
    OPPORTUNITY = "opportunity"
    THREAT = "threat"


class FactorOrigin(Enum):
    INTERNAL = "internal"
    EXTERNAL = "external"


class StrategyType(Enum):
    SO = "SO"
    WO = "WO"
    ST = "ST"
    WT = "WT"


EXPECTED_ORIGIN = {
    FactorCategory.STRENGTH: FactorOrigin.INTERNAL,
    FactorCategory.WEAKNESS: FactorOrigin.INTERNAL,
    FactorCategory.OPPORTUNITY: FactorOrigin.EXTERNAL,
    FactorCategory.THREAT: FactorOrigin.EXTERNAL,
}


@dataclass(frozen=True)
class SWOTFactor:
    factor_id: str
    category: FactorCategory
    description: str
    impact: int
    confidence: float
    evidence: str
    owner: str

    def __post_init__(self):
        if not self.factor_id.strip():
            raise ValueError("Factor ID cannot be empty.")

        if not self.description.strip():
            raise ValueError("Factor description cannot be empty.")

        if not self.evidence.strip():
            raise ValueError("Evidence is required.")

        if not self.owner.strip():
            raise ValueError("An accountable owner is required.")

        if not 1 <= self.impact <= 5:
            raise ValueError("Impact must be between 1 and 5.")

        if not 0.0 <= self.confidence <= 1.0:
            raise ValueError("Confidence must be between 0 and 1.")

    @property
    def origin(self) -> FactorOrigin:
        return EXPECTED_ORIGIN[self.category]

    @property
    def priority(self) -> float:
        return round(self.impact * self.confidence, 2)


@dataclass(frozen=True)
class Strategy:
    strategy_id: str
    strategy_type: StrategyType
    title: str
    description: str
    factor_ids: tuple[str, ...]
    expected_benefit: int
    implementation_cost: int
    feasibility: float

    @property
    def score(self) -> float:
        return round(
            self.expected_benefit
            * self.feasibility
            / self.implementation_cost,
            2
        )

    def __post_init__(self):
        if self.expected_benefit < 1 or self.expected_benefit > 10:
            raise ValueError("Expected benefit must be between 1 and 10.")

        if self.implementation_cost < 1:
            raise ValueError("Implementation cost must be positive.")

        if not 0 <= self.feasibility <= 1:
            raise ValueError("Feasibility must be between 0 and 1.")


class SWOTAnalysis:
    def __init__(self, organization: str):
        if not organization.strip():
            raise ValueError("Organization name is required.")

        self.organization = organization
        self.factors: dict[str, SWOTFactor] = {}
        self.strategies: list[Strategy] = []

    def add_factor(self, factor: SWOTFactor) -> None:
        if factor.factor_id in self.factors:
            raise ValueError(
                f"Duplicate factor ID: {factor.factor_id}"
            )

        self.factors[factor.factor_id] = factor
        LOGGER.info("Added factor %s", factor.factor_id)

    def get_factors(
        self,
        category: Optional[FactorCategory] = None
    ) -> list[SWOTFactor]:
        factors = list(self.factors.values())

        if category is not None:
            factors = [
                factor for factor in factors
                if factor.category == category
            ]

        return sorted(
            factors,
            key=lambda item: item.priority,
            reverse=True
        )

    def generate_tows_strategies(self) -> list[Strategy]:
        """
        SO: Apply strengths to exploit opportunities.
        WO: Use opportunities to address weaknesses.
        ST: Apply strengths to reduce threats.
        WT: Minimize weaknesses and avoid threats.
        """
        strengths = self.get_factors(FactorCategory.STRENGTH)
        weaknesses = self.get_factors(FactorCategory.WEAKNESS)
        opportunities = self.get_factors(FactorCategory.OPPORTUNITY)
        threats = self.get_factors(FactorCategory.THREAT)

        combinations = [
            (StrategyType.SO, strengths, opportunities),
            (StrategyType.WO, weaknesses, opportunities),
            (StrategyType.ST, strengths, threats),
            (StrategyType.WT, weaknesses, threats),
        ]

        generated = []

        descriptions = {
            StrategyType.SO: (
                "Use organizational strengths to capture "
                "external opportunities."
            ),
            StrategyType.WO: (
                "Use external opportunities to overcome "
                "internal weaknesses."
            ),
            StrategyType.ST: (
                "Use internal strengths to reduce external threats."
            ),
            StrategyType.WT: (
                "Reduce internal weaknesses and limit exposure "
                "to external threats."
            ),
        }

        for strategy_type, left, right in combinations:
            if not left or not right:
                LOGGER.warning(
                    "Cannot generate %s strategies: "
                    "one or both factor groups are empty.",
                    strategy_type.value
                )
                continue

            for first in left:
                for second in right:
                    benefit = max(
                        1,
                        min(
                            10,
                            round(
                                (first.priority + second.priority) / 2
                                * 2
                            )
                        )
                    )

                    feasibility = round(
                        (first.confidence + second.confidence) / 2,
                        2
                    )

                    cost = max(
                        1,
                        11 - benefit
                    )

                    strategy = Strategy(
                        strategy_id=(
                            f"{strategy_type.value}-"
                            f"{first.factor_id}-"
                            f"{second.factor_id}"
                        ),
                        strategy_type=strategy_type,
                        title=(
                            f"{strategy_type.value}: "
                            f"{first.factor_id} + {second.factor_id}"
                        ),
                        description=descriptions[strategy_type],
                        factor_ids=(
                            first.factor_id,
                            second.factor_id
                        ),
                        expected_benefit=benefit,
                        implementation_cost=cost,
                        feasibility=feasibility
                    )

                    generated.append(strategy)

        self.strategies = sorted(
            generated,
            key=lambda item: item.score,
            reverse=True
        )

        return self.strategies

    def allocate_budget(
        self,
        total_budget: float
    ) -> dict[str, float]:
        if total_budget <= 0:
            raise ValueError("Budget must be positive.")

        if not self.strategies:
            raise ValueError("Generate strategies before allocation.")

        ranked = sorted(
            self.strategies,
            key=lambda strategy: strategy.score,
            reverse=True
        )

        total_cost = sum(
            strategy.implementation_cost
            for strategy in ranked
        )

        return {
            strategy.strategy_id: round(
                total_budget
                * strategy.implementation_cost
                / total_cost,
                2
            )
            for strategy in ranked
        }

    def report(self) -> dict:
        categories = {}

        for category in FactorCategory:
            factors = self.get_factors(category)

            categories[category.value] = {
                "count": len(factors),
                "factors": [
                    {
                        **asdict(factor),
                        "category": factor.category.value,
                        "origin": factor.origin.value,
                        "priority": factor.priority
                    }
                    for factor in factors
                ]
            }

        return {
            "organization": self.organization,
            "factor_count": len(self.factors),
            "categories": categories,
            "strategies": [
                {
                    **asdict(strategy),
                    "strategy_type": strategy.strategy_type.value,
                    "score": strategy.score
                }
                for strategy in self.strategies
            ]
        }

    def save(self, filename: str) -> None:
        path = Path(filename)

        if path.suffix.lower() != ".json":
            raise ValueError("Only JSON output is supported.")

        report = self.report()

        try:
            path.parent.mkdir(parents=True, exist_ok=True)

            temporary = path.with_suffix(".tmp")

            temporary.write_text(
                json.dumps(report, indent=4),
                encoding="utf-8"
            )

            temporary.replace(path)

        except OSError as error:
            LOGGER.exception("Unable to save SWOT report.")
            raise RuntimeError("Report persistence failed.") from error


def build_example() -> SWOTAnalysis:
    analysis = SWOTAnalysis(
        "Enterprise Technology Services"
    )

    factors = [
        SWOTFactor(
            "S1",
            FactorCategory.STRENGTH,
            "Experienced technical workforce",
            5, 0.95,
            "Internal workforce assessment",
            "Human Resources"
        ),
        SWOTFactor(
            "S2",
            FactorCategory.STRENGTH,
            "Established enterprise customer relationships",
            4, 0.90,
            "Customer retention records",
            "Business Development"
        ),
        SWOTFactor(
            "W1",
            FactorCategory.WEAKNESS,
            "Legacy infrastructure",
            5, 0.95,
            "Infrastructure audit",
            "IT Operations"
        ),
        SWOTFactor(
            "W2",
            FactorCategory.WEAKNESS,
            "Limited research and development budget",
            4, 0.85,
            "Annual financial report",
            "Finance"
        ),
        SWOTFactor(
            "O1",
            FactorCategory.OPPORTUNITY,
            "Growing enterprise cloud adoption",
            5, 0.90,
            "Market demand assessment",
            "Strategy"
        ),
        SWOTFactor(
            "O2",
            FactorCategory.OPPORTUNITY,
            "Demand for cybersecurity services",
            4, 0.95,
            "Industry market analysis",
            "Sales"
        ),
        SWOTFactor(
            "T1",
            FactorCategory.THREAT,
            "Increasing cyberattack frequency",
            5, 0.95,
            "Threat intelligence assessment",
            "Security"
        ),
        SWOTFactor(
            "T2",
            FactorCategory.THREAT,
            "Aggressive market competition",
            4, 0.90,
            "Competitor analysis",
            "Strategy"
        ),
    ]

    for factor in factors:
        analysis.add_factor(factor)

    return analysis


def run_tests() -> None:
    analysis = build_example()

    assert len(analysis.factors) == 8
    assert len(analysis.get_factors(FactorCategory.STRENGTH)) == 2

    strategies = analysis.generate_tows_strategies()

    assert len(strategies) == 16
    assert all(strategy.score > 0 for strategy in strategies)

    assert strategies[0].score >= strategies[-1].score

    try:
        SWOTFactor(
            "INVALID",
            FactorCategory.STRENGTH,
            "Invalid factor",
            8,
            0.5,
            "Test evidence",
            "Testing"
        )
    except ValueError:
        pass
    else:
        raise AssertionError("Invalid impact was accepted.")

    try:
        analysis.allocate_budget(0)
    except ValueError:
        pass
    else:
        raise AssertionError("Invalid budget was accepted.")

    LOGGER.info("All assertions passed.")


def main() -> None:
    run_tests()

    analysis = build_example()
    strategies = analysis.generate_tows_strategies()

    print("\nSWOT ANALYSIS")
    print("=" * 65)
    print("Organization:", analysis.organization)

    for category in FactorCategory:
        print(f"\n{category.value.upper()}")

        for factor in analysis.get_factors(category):
            print(
                f"{factor.factor_id}: {factor.description} "
                f"| Impact={factor.impact} "
                f"| Confidence={factor.confidence} "
                f"| Priority={factor.priority}"
            )

    print("\nRANKED TOWS STRATEGIES")
    print("=" * 65)

    for strategy in strategies:
        print(
            f"{strategy.strategy_id} | "
            f"Score={strategy.score} | "
            f"Benefit={strategy.expected_benefit} | "
            f"Cost={strategy.implementation_cost}"
        )

    allocations = analysis.allocate_budget(100000)

    print("\nBUDGET ALLOCATION")
    for strategy_id, amount in allocations.items():
        print(f"{strategy_id}: {amount:,.2f}")

    analysis.save("swot_analysis_report.json")

    print("\nReport saved to swot_analysis_report.json")


if __name__ == "__main__":
    main()
