#!/usr/bin/env python3
"""
Porter's Five Forces: Industry Structure and Competitive Pressure

A self-contained industry analysis engine implementing:
1. Industry definition and market boundaries
2. Five competitive forces
3. Evidence-based force assessment
4. Weighted competitive-pressure calculations
5. Industry attractiveness evaluation
6. Scenario and sensitivity analysis
7. Strategic recommendations
8. JSON reporting and validation

Python 3.10+
Standard library only.
"""

from __future__ import annotations

import json
import logging
import statistics
from dataclasses import asdict, dataclass, field
from enum import Enum
from pathlib import Path
from typing import Optional


logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s"
)

logger = logging.getLogger("porters_five_forces")


class ForceType(Enum):
    COMPETITIVE_RIVALRY = "Competitive Rivalry"
    NEW_ENTRANTS = "Threat of New Entrants"
    SUPPLIER_POWER = "Bargaining Power of Suppliers"
    BUYER_POWER = "Bargaining Power of Buyers"
    SUBSTITUTES = "Threat of Substitutes"


class PressureLevel(Enum):
    LOW = "Low"
    MODERATE = "Moderate"
    HIGH = "High"
    VERY_HIGH = "Very High"


class EvidenceQuality(Enum):
    LOW = "Low"
    MEDIUM = "Medium"
    HIGH = "High"


@dataclass(frozen=True)
class Evidence:
    description: str
    source: str
    quality: EvidenceQuality
    observation: str

    def validate(self) -> None:
        if not self.description.strip():
            raise ValueError("Evidence description cannot be empty.")
        if not self.source.strip():
            raise ValueError("Evidence source cannot be empty.")


@dataclass
class ForceAssessment:
    force: ForceType
    score: float
    weight: float
    factors: list[str]
    evidence: list[Evidence] = field(default_factory=list)
    strategic_response: str = ""

    def validate(self) -> None:
        if not 0 <= self.score <= 10:
            raise ValueError("Force score must be between 0 and 10.")
        if not 0 < self.weight <= 1:
            raise ValueError("Force weight must be greater than 0 and at most 1.")
        if not self.factors:
            raise ValueError("At least one assessment factor is required.")

        for item in self.evidence:
            item.validate()

    @property
    def pressure_level(self) -> PressureLevel:
        if self.score < 2.5:
            return PressureLevel.LOW
        if self.score < 5:
            return PressureLevel.MODERATE
        if self.score < 7.5:
            return PressureLevel.HIGH
        return PressureLevel.VERY_HIGH


@dataclass
class IndustryProfile:
    name: str
    geographic_scope: str
    industry_definition: str
    analysis_period: str
    market_size_usd: float
    growth_rate_percent: float
    assessments: list[ForceAssessment]

    def validate(self) -> None:
        if not self.name.strip():
            raise ValueError("Industry name is required.")
        if not self.geographic_scope.strip():
            raise ValueError("Geographic scope is required.")
        if self.market_size_usd < 0:
            raise ValueError("Market size cannot be negative.")
        if not -100 <= self.growth_rate_percent <= 1000:
            raise ValueError("Invalid market growth rate.")

        if len(self.assessments) != 5:
            raise ValueError("Exactly five force assessments are required.")

        force_types = [a.force for a in self.assessments]

        if set(force_types) != set(ForceType):
            raise ValueError("Each of the five forces must appear exactly once.")

        if len(set(force_types)) != 5:
            raise ValueError("Duplicate force assessments detected.")

        for assessment in self.assessments:
            assessment.validate()

        total_weight = sum(a.weight for a in self.assessments)

        if abs(total_weight - 1.0) > 0.000001:
            raise ValueError(
                f"Force weights must sum to 1.0. Current total: {total_weight}"
            )


@dataclass
class IndustryAnalysis:
    profile: IndustryProfile

    @property
    def competitive_pressure(self) -> float:
        return sum(
            assessment.score * assessment.weight
            for assessment in self.profile.assessments
        )

    @property
    def attractiveness_score(self) -> float:
        return 10 - self.competitive_pressure

    @property
    def attractiveness(self) -> str:
        score = self.attractiveness_score

        if score >= 7.5:
            return "Highly Attractive"
        if score >= 5:
            return "Moderately Attractive"
        if score >= 2.5:
            return "Challenging"
        return "Highly Challenging"

    @property
    def strongest_force(self) -> ForceAssessment:
        return max(
            self.profile.assessments,
            key=lambda assessment: assessment.score
        )

    @property
    def weakest_force(self) -> ForceAssessment:
        return min(
            self.profile.assessments,
            key=lambda assessment: assessment.score
        )

    def strategic_priorities(self) -> list[ForceAssessment]:
        return sorted(
            self.profile.assessments,
            key=lambda assessment: assessment.score,
            reverse=True
        )

    def calculate_dispersion(self) -> float:
        scores = [a.score for a in self.profile.assessments]
        return statistics.pstdev(scores)

    def report(self) -> dict:
        return {
            "industry": self.profile.name,
            "geographic_scope": self.profile.geographic_scope,
            "analysis_period": self.profile.analysis_period,
            "market_size_usd": self.profile.market_size_usd,
            "growth_rate_percent": self.profile.growth_rate_percent,
            "competitive_pressure": round(
                self.competitive_pressure, 2
            ),
            "industry_attractiveness_score": round(
                self.attractiveness_score, 2
            ),
            "industry_attractiveness": self.attractiveness,
            "strongest_force": self.strongest_force.force.value,
            "weakest_force": self.weakest_force.force.value,
            "force_dispersion": round(self.calculate_dispersion(), 2),
            "forces": [
                {
                    "name": a.force.value,
                    "score": a.score,
                    "weight": a.weight,
                    "weighted_pressure": round(
                        a.score * a.weight, 2
                    ),
                    "pressure_level": a.pressure_level.value,
                    "factors": a.factors,
                    "strategic_response": a.strategic_response,
                    "evidence": [
                        {
                            "description": e.description,
                            "source": e.source,
                            "quality": e.quality.value,
                            "observation": e.observation
                        }
                        for e in a.evidence
                    ]
                }
                for a in self.profile.assessments
            ]
        }


class ScenarioAnalyzer:
    """Evaluates how changes in industry conditions affect pressure."""

    def __init__(self, analysis: IndustryAnalysis):
        self.analysis = analysis

    def simulate(
        self,
        adjustments: dict[ForceType, float]
    ) -> dict:
        original = self.analysis.competitive_pressure
        scenario_scores = {}

        for assessment in self.analysis.profile.assessments:
            adjustment = adjustments.get(assessment.force, 0.0)

            if not -10 <= adjustment <= 10:
                raise ValueError("Scenario adjustments must be between -10 and 10.")

            new_score = max(
                0.0,
                min(10.0, assessment.score + adjustment)
            )

            scenario_scores[assessment.force.value] = new_score

        scenario_pressure = sum(
            scenario_scores[a.force.value] * a.weight
            for a in self.analysis.profile.assessments
        )

        return {
            "baseline_pressure": round(original, 2),
            "scenario_pressure": round(scenario_pressure, 2),
            "pressure_change": round(
                scenario_pressure - original, 2
            ),
            "scenario_attractiveness": round(
                10 - scenario_pressure, 2
            ),
            "force_scores": scenario_scores
        }


class SensitivityAnalyzer:
    """Identifies the impact of each force on total pressure."""

    def __init__(self, analysis: IndustryAnalysis):
        self.analysis = analysis

    def calculate(self) -> list[dict]:
        results = []

        for assessment in self.analysis.profile.assessments:
            results.append({
                "force": assessment.force.value,
                "weight": assessment.weight,
                "maximum_pressure_contribution": round(
                    assessment.weight * 10, 2
                ),
                "current_contribution": round(
                    assessment.weight * assessment.score, 2
                ),
                "impact_of_one_point_change": round(
                    assessment.weight, 3
                )
            })

        return sorted(
            results,
            key=lambda item: item["maximum_pressure_contribution"],
            reverse=True
        )


def create_example_industry() -> IndustryProfile:
    """Build a hypothetical cloud computing industry assessment."""

    return IndustryProfile(
        name="Cloud Computing Services",
        geographic_scope="Global",
        industry_definition=(
            "Commercial infrastructure, platform and cloud software "
            "services delivered over network infrastructure."
        ),
        analysis_period="2026",
        market_size_usd=750_000_000_000,
        growth_rate_percent=15.0,
        assessments=[
            ForceAssessment(
                force=ForceType.COMPETITIVE_RIVALRY,
                score=8.5,
                weight=0.25,
                factors=[
                    "Strong competition among hyperscale providers",
                    "Price competition in infrastructure services",
                    "Continuous product innovation",
                    "High customer acquisition expenditure"
                ],
                evidence=[
                    Evidence(
                        "Concentrated hyperscale market",
                        "Industry market-share research",
                        EvidenceQuality.HIGH,
                        "Large providers compete across multiple service categories."
                    )
                ],
                strategic_response=(
                    "Differentiate through reliability, specialized services "
                    "and integrated customer solutions."
                )
            ),
            ForceAssessment(
                force=ForceType.NEW_ENTRANTS,
                score=6.0,
                weight=0.15,
                factors=[
                    "High infrastructure capital requirements",
                    "Technical and operational expertise",
                    "Economies of scale",
                    "Opportunities in specialized cloud niches"
                ],
                evidence=[
                    Evidence(
                        "Infrastructure investment requirements",
                        "Capital expenditure analysis",
                        EvidenceQuality.HIGH,
                        "Large-scale data centers require substantial capital."
                    )
                ],
                strategic_response=(
                    "Strengthen scale advantages and develop differentiated "
                    "specialized offerings."
                )
            ),
            ForceAssessment(
                force=ForceType.SUPPLIER_POWER,
                score=7.0,
                weight=0.20,
                factors=[
                    "Dependence on advanced semiconductor suppliers",
                    "Specialized networking hardware",
                    "Data center power and land constraints",
                    "Limited availability of some components"
                ],
                evidence=[
                    Evidence(
                        "Specialized hardware concentration",
                        "Technology supply-chain analysis",
                        EvidenceQuality.MEDIUM,
                        "Some critical hardware categories have limited suppliers."
                    )
                ],
                strategic_response=(
                    "Diversify sourcing, negotiate long-term contracts "
                    "and optimize hardware utilization."
                )
            ),
            ForceAssessment(
                force=ForceType.BUYER_POWER,
                score=6.5,
                weight=0.20,
                factors=[
                    "Enterprise procurement negotiations",
                    "Multi-cloud adoption",
                    "Cloud migration costs",
                    "Large-volume customer discounts"
                ],
                evidence=[
                    Evidence(
                        "Enterprise procurement behavior",
                        "Enterprise technology purchasing research",
                        EvidenceQuality.MEDIUM,
                        "Large organizations can negotiate commercial terms."
                    )
                ],
                strategic_response=(
                    "Increase switching costs through service quality, "
                    "integration and measurable business value."
                )
            ),
            ForceAssessment(
                force=ForceType.SUBSTITUTES,
                score=5.0,
                weight=0.20,
                factors=[
                    "On-premises infrastructure",
                    "Private cloud infrastructure",
                    "Edge computing",
                    "Hybrid computing architectures"
                ],
                evidence=[
                    Evidence(
                        "Alternative infrastructure models",
                        "Enterprise infrastructure assessment",
                        EvidenceQuality.MEDIUM,
                        "Some workloads remain economically suitable for local infrastructure."
                    )
                ],
                strategic_response=(
                    "Support hybrid architectures and offer workload-specific "
                    "deployment choices."
                )
            )
        ]
    )


def print_report(analysis: IndustryAnalysis) -> None:
    report = analysis.report()

    print("\n" + "=" * 72)
    print("PORTER'S FIVE FORCES: INDUSTRY ANALYSIS")
    print("=" * 72)

    print(f"Industry: {report['industry']}")
    print(f"Geography: {report['geographic_scope']}")
    print(f"Period: {report['analysis_period']}")
    print(f"Market size: ${report['market_size_usd']:,.0f}")
    print(f"Growth rate: {report['growth_rate_percent']}%")

    print("\nINDUSTRY ATTRACTIVENESS")
    print(f"Competitive pressure: {report['competitive_pressure']}/10")
    print(
        f"Attractiveness: "
        f"{report['industry_attractiveness_score']}/10"
    )
    print(f"Classification: {report['industry_attractiveness']}")

    print("\nFORCE ASSESSMENTS")

    for assessment in analysis.strategic_priorities():
        print(f"\n{assessment.force.value}")
        print(f"Pressure: {assessment.score}/10")
        print(f"Level: {assessment.pressure_level.value}")
        print(f"Weight: {assessment.weight:.0%}")
        print(f"Response: {assessment.strategic_response}")

        for factor in assessment.factors:
            print(f"  - {factor}")

    print("\nSTRATEGIC PRIORITIES")

    for index, assessment in enumerate(
        analysis.strategic_priorities(), start=1
    ):
        print(f"{index}. {assessment.force.value}")

    print("\n" + "=" * 72)


def export_report(
    analysis: IndustryAnalysis,
    destination: str = "porters_five_forces_report.json"
) -> None:
    path = Path(destination)

    # Prevent accidental output to a directory or an invalid destination.
    if path.exists() and path.is_dir():
        raise IsADirectoryError(f"Destination is a directory: {path}")

    payload = analysis.report()

    with path.open("w", encoding="utf-8") as file:
        json.dump(payload, file, indent=4, ensure_ascii=False)

    logger.info("Report exported to %s", path.resolve())


def run_tests(analysis: IndustryAnalysis) -> None:
    assert len(analysis.profile.assessments) == 5
    assert 0 <= analysis.competitive_pressure <= 10
    assert 0 <= analysis.attractiveness_score <= 10
    assert analysis.strongest_force.score >= analysis.weakest_force.score

    # Equal-weight changes must have predictable effects.
    scenario = ScenarioAnalyzer(analysis).simulate({
        ForceType.COMPETITIVE_RIVALRY: -1.0
    })

    expected_change = -analysis.profile.assessments[0].weight

    assert abs(
        scenario["pressure_change"] - expected_change
    ) < 0.000001

    # Invalid force scores must be rejected.
    try:
        invalid = ForceAssessment(
            force=ForceType.NEW_ENTRANTS,
            score=11,
            weight=0.2,
            factors=["Invalid score"]
        )
        invalid.validate()
    except ValueError:
        pass
    else:
        raise AssertionError("Invalid score was accepted.")

    print("\nAll validation tests passed.")


def main() -> None:
    profile = create_example_industry()
    profile.validate()

    analysis = IndustryAnalysis(profile)

    print_report(analysis)

    print("\nSCENARIO ANALYSIS")

    scenario = ScenarioAnalyzer(analysis).simulate({
        ForceType.COMPETITIVE_RIVALRY: -1.0,
        ForceType.SUPPLIER_POWER: -0.5,
        ForceType.NEW_ENTRANTS: 1.0
    })

    print(json.dumps(scenario, indent=4))

    print("\nSENSITIVITY ANALYSIS")

    sensitivity = SensitivityAnalyzer(analysis).calculate()

    for item in sensitivity:
        print(
            f"{item['force']}: "
            f"contribution={item['current_contribution']}, "
            f"weight={item['weight']:.0%}"
        )

    run_tests(analysis)
    export_report(analysis)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, TypeError) as error:
        logger.error("Analysis failed: %s", error)
        raise SystemExit(1)
