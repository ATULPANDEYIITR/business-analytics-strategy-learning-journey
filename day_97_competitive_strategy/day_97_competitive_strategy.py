#!/usr/bin/env python3
"""
Competitive Strategy and Competitor Analysis
Strategic Positioning Simulation

Features:
- Competitor profiling
- Market segmentation
- SWOT analysis
- Competitive benchmarking
- Porter's Five Forces
- Strategic group analysis
- Positioning assessment
- Competitive advantage scoring
- Strategic recommendations
- JSON reporting
- Input validation and automated tests

Python 3.10+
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

LOGGER = logging.getLogger("competitive_strategy")


class StrategyError(Exception):
    """Base exception for strategy operations."""


class ValidationError(StrategyError):
    """Raised when strategic data is invalid."""


class Positioning(str, Enum):
    COST_LEADERSHIP = "cost_leadership"
    DIFFERENTIATION = "differentiation"
    FOCUS = "focus"
    INTEGRATED = "integrated"


class ThreatLevel(str, Enum):
    LOW = "low"
    MODERATE = "moderate"
    HIGH = "high"


@dataclass
class Competitor:
    name: str
    market_share: float
    price_index: float
    product_quality: float
    innovation: float
    customer_satisfaction: float
    distribution_strength: float
    brand_strength: float
    operational_efficiency: float
    strategy: Positioning

    def validate(self) -> None:
        if not self.name.strip():
            raise ValidationError("Competitor name cannot be empty.")

        if not 0 <= self.market_share <= 100:
            raise ValidationError("Market share must be between 0 and 100.")

        metrics = [
            self.price_index,
            self.product_quality,
            self.innovation,
            self.customer_satisfaction,
            self.distribution_strength,
            self.brand_strength,
            self.operational_efficiency,
        ]

        if any(not 0 <= value <= 100 for value in metrics):
            raise ValidationError("Competitor metrics must be between 0 and 100.")

        if not isinstance(self.strategy, Positioning):
            raise ValidationError("Invalid positioning strategy.")


@dataclass
class Company:
    name: str
    market_share: float
    price_index: float
    product_quality: float
    innovation: float
    customer_satisfaction: float
    distribution_strength: float
    brand_strength: float
    operational_efficiency: float
    strategy: Positioning

    def validate(self) -> None:
        competitor = Competitor(
            name=self.name,
            market_share=self.market_share,
            price_index=self.price_index,
            product_quality=self.product_quality,
            innovation=self.innovation,
            customer_satisfaction=self.customer_satisfaction,
            distribution_strength=self.distribution_strength,
            brand_strength=self.brand_strength,
            operational_efficiency=self.operational_efficiency,
            strategy=self.strategy,
        )
        competitor.validate()


@dataclass
class MarketForces:
    supplier_power: int
    buyer_power: int
    competitive_rivalry: int
    threat_of_substitutes: int
    threat_of_new_entrants: int

    def validate(self) -> None:
        values = asdict(self)
        if any(not 1 <= value <= 5 for value in values.values()):
            raise ValidationError("Five Forces values must be between 1 and 5.")


@dataclass
class MarketSegment:
    name: str
    size: float
    growth_rate: float
    profitability: float
    accessibility: float
    strategic_fit: float

    def validate(self) -> None:
        if not self.name.strip():
            raise ValidationError("Segment name cannot be empty.")

        if self.size <= 0:
            raise ValidationError("Segment size must be positive.")

        if not 0 <= self.growth_rate <= 100:
            raise ValidationError("Growth rate must be between 0 and 100.")

        for value in (
            self.profitability,
            self.accessibility,
            self.strategic_fit,
        ):
            if not 0 <= value <= 100:
                raise ValidationError("Segment scores must be between 0 and 100.")


@dataclass
class SWOT:
    strengths: list[str] = field(default_factory=list)
    weaknesses: list[str] = field(default_factory=list)
    opportunities: list[str] = field(default_factory=list)
    threats: list[str] = field(default_factory=list)

    def validate(self) -> None:
        for category in asdict(self).values():
            if any(not item.strip() for item in category):
                raise ValidationError("SWOT entries cannot be empty.")


@dataclass
class StrategyResult:
    company: str
    competitor_count: int
    relative_market_share: float
    competitive_score: float
    market_attractiveness: float
    market_pressure: float
    strongest_competitor: str
    weakest_dimension: str
    strategic_position: str
    recommendations: list[str]
    segment_rankings: list[dict]
    competitor_scores: list[dict]


class CompetitiveAnalyzer:
    """
    Evaluates competitors using weighted benchmarking.

    Scores are normalized to 0-100.
    Price index is treated as a cost indicator:
    lower prices produce a better cost competitiveness score.
    """

    WEIGHTS = {
        "market_share": 0.15,
        "price_competitiveness": 0.15,
        "product_quality": 0.15,
        "innovation": 0.15,
        "customer_satisfaction": 0.15,
        "distribution_strength": 0.10,
        "brand_strength": 0.10,
        "operational_efficiency": 0.05,
    }

    def __init__(
        self,
        company: Company,
        competitors: list[Competitor],
        forces: MarketForces,
        segments: list[MarketSegment],
        swot: SWOT,
    ):
        self.company = company
        self.competitors = competitors
        self.forces = forces
        self.segments = segments
        self.swot = swot

        self.company.validate()
        self.forces.validate()
        self.swot.validate()

        if not competitors:
            raise ValidationError("At least one competitor is required.")

        names = [company.name.lower()]
        names.extend(c.name.lower() for c in competitors)

        if len(names) != len(set(names)):
            raise ValidationError("Company and competitor names must be unique.")

        for competitor in competitors:
            competitor.validate()

        for segment in segments:
            segment.validate()

    @staticmethod
    def _cost_score(price_index: float) -> float:
        return max(0.0, min(100.0, 200.0 - price_index))

    @classmethod
    def _metrics(cls, entity) -> dict[str, float]:
        return {
            "market_share": entity.market_share,
            "price_competitiveness": cls._cost_score(entity.price_index),
            "product_quality": entity.product_quality,
            "innovation": entity.innovation,
            "customer_satisfaction": entity.customer_satisfaction,
            "distribution_strength": entity.distribution_strength,
            "brand_strength": entity.brand_strength,
            "operational_efficiency": entity.operational_efficiency,
        }

    @classmethod
    def competitive_score(cls, entity) -> float:
        metrics = cls._metrics(entity)

        return round(
            sum(
                metrics[key] * weight
                for key, weight in cls.WEIGHTS.items()
            ),
            2,
        )

    def benchmark(self) -> list[dict]:
        entities = [self.company] + self.competitors

        results = [
            {
                "name": entity.name,
                "score": self.competitive_score(entity),
                "market_share": entity.market_share,
                "strategy": entity.strategy.value,
            }
            for entity in entities
        ]

        return sorted(
            results,
            key=lambda result: result["score"],
            reverse=True,
        )

    def relative_market_share(self) -> float:
        largest = max(
            competitor.market_share
            for competitor in self.competitors
        )

        if largest == 0:
            return 0.0

        return round(self.company.market_share / largest, 3)

    def market_attractiveness(self) -> float:
        if not self.segments:
            return 0.0

        scores = []

        for segment in self.segments:
            score = (
                segment.growth_rate * 0.25
                + segment.profitability * 0.35
                + segment.accessibility * 0.15
                + segment.strategic_fit * 0.25
            )
            scores.append(score)

        return round(statistics.mean(scores), 2)

    def market_pressure(self) -> float:
        self.forces.validate()

        values = list(asdict(self.forces).values())

        return round(
            (sum(values) / len(values) - 1) / 4 * 100,
            2,
        )

    def rank_segments(self) -> list[dict]:
        rankings = []

        for segment in self.segments:
            score = (
                segment.growth_rate * 0.20
                + segment.profitability * 0.30
                + segment.accessibility * 0.20
                + segment.strategic_fit * 0.30
            )

            rankings.append({
                "segment": segment.name,
                "score": round(score, 2),
                "size": segment.size,
                "growth_rate": segment.growth_rate,
            })

        return sorted(
            rankings,
            key=lambda item: item["score"],
            reverse=True,
        )

    def weakest_dimension(self) -> str:
        metrics = self._metrics(self.company)

        return min(metrics, key=metrics.get)

    def strongest_competitor(self) -> str:
        return max(
            self.competitors,
            key=self.competitive_score,
        ).name

    def five_forces_assessment(self) -> dict:
        results = {}

        for name, value in asdict(self.forces).items():
            if value >= 4:
                level = ThreatLevel.HIGH
            elif value >= 3:
                level = ThreatLevel.MODERATE
            else:
                level = ThreatLevel.LOW

            results[name] = {
                "rating": value,
                "threat": level.value,
            }

        return results

    def generate_recommendations(self) -> list[str]:
        recommendations = []
        company_score = self.competitive_score(self.company)
        market_pressure = self.market_pressure()

        dimension = self.weakest_dimension()

        recommendations.append(
            f"Prioritize improvement in {dimension.replace('_', ' ')}."
        )

        if self.relative_market_share() < 1:
            recommendations.append(
                "Develop a focused strategy to improve relative market share."
            )

        if self.company.price_index > 110:
            recommendations.append(
                "Review cost structure and pricing competitiveness."
            )

        if self.company.innovation < 60:
            recommendations.append(
                "Increase product development and innovation investment."
            )

        if self.company.customer_satisfaction < 70:
            recommendations.append(
                "Improve customer experience and retention processes."
            )

        if market_pressure >= 70:
            recommendations.append(
                "Strengthen differentiation and reduce exposure to "
                "competitive price pressure."
            )

        if self.segments:
            best = self.rank_segments()[0]
            recommendations.append(
                f"Evaluate expansion into the {best['segment']} segment."
            )

        if company_score < 60:
            recommendations.append(
                "Review the current competitive positioning and "
                "resource allocation."
            )

        if self.swot.threats:
            recommendations.append(
                "Develop mitigation plans for identified external threats."
            )

        return recommendations

    def analyze(self) -> StrategyResult:
        rankings = self.benchmark()

        company_score = self.competitive_score(self.company)

        return StrategyResult(
            company=self.company.name,
            competitor_count=len(self.competitors),
            relative_market_share=self.relative_market_share(),
            competitive_score=company_score,
            market_attractiveness=self.market_attractiveness(),
            market_pressure=self.market_pressure(),
            strongest_competitor=self.strongest_competitor(),
            weakest_dimension=self.weakest_dimension(),
            strategic_position=self.company.strategy.value,
            recommendations=self.generate_recommendations(),
            segment_rankings=self.rank_segments(),
            competitor_scores=rankings,
        )


def create_demo_analyzer() -> CompetitiveAnalyzer:
    company = Company(
        name="Apex Technologies",
        market_share=22,
        price_index=105,
        product_quality=84,
        innovation=78,
        customer_satisfaction=82,
        distribution_strength=75,
        brand_strength=80,
        operational_efficiency=76,
        strategy=Positioning.DIFFERENTIATION,
    )

    competitors = [
        Competitor(
            name="Vertex Systems",
            market_share=35,
            price_index=95,
            product_quality=82,
            innovation=85,
            customer_satisfaction=79,
            distribution_strength=90,
            brand_strength=88,
            operational_efficiency=84,
            strategy=Positioning.INTEGRATED,
        ),
        Competitor(
            name="Nova Digital",
            market_share=18,
            price_index=80,
            product_quality=73,
            innovation=70,
            customer_satisfaction=76,
            distribution_strength=68,
            brand_strength=72,
            operational_efficiency=90,
            strategy=Positioning.COST_LEADERSHIP,
        ),
        Competitor(
            name="Orion Innovations",
            market_share=12,
            price_index=120,
            product_quality=94,
            innovation=95,
            customer_satisfaction=88,
            distribution_strength=65,
            brand_strength=85,
            operational_efficiency=70,
            strategy=Positioning.DIFFERENTIATION,
        ),
    ]

    forces = MarketForces(
        supplier_power=3,
        buyer_power=4,
        competitive_rivalry=5,
        threat_of_substitutes=3,
        threat_of_new_entrants=2,
    )

    segments = [
        MarketSegment(
            name="Enterprise Solutions",
            size=5000,
            growth_rate=18,
            profitability=85,
            accessibility=70,
            strategic_fit=90,
        ),
        MarketSegment(
            name="Small Business",
            size=8000,
            growth_rate=25,
            profitability=65,
            accessibility=90,
            strategic_fit=75,
        ),
        MarketSegment(
            name="Public Sector",
            size=3000,
            growth_rate=12,
            profitability=78,
            accessibility=60,
            strategic_fit=88,
        ),
    ]

    swot = SWOT(
        strengths=[
            "Strong product quality",
            "Established customer relationships",
            "Recognized brand",
        ],
        weaknesses=[
            "Lower market share than the market leader",
            "Moderate operational efficiency",
        ],
        opportunities=[
            "Enterprise digital transformation",
            "Expansion into public-sector solutions",
        ],
        threats=[
            "Aggressive competitor pricing",
            "Rapid technological change",
        ],
    )

    return CompetitiveAnalyzer(
        company,
        competitors,
        forces,
        segments,
        swot,
    )


def save_report(result: StrategyResult, filename: str) -> None:
    path = Path(filename)

    if path.suffix.lower() != ".json":
        raise ValidationError("Report filename must use .json extension.")

    # Avoid silently writing to an existing file.
    if path.exists():
        raise FileExistsError(f"Report already exists: {path}")

    with path.open("x", encoding="utf-8") as file:
        json.dump(asdict(result), file, indent=4)


def run_tests() -> None:
    analyzer = create_demo_analyzer()

    assert len(analyzer.benchmark()) == 4
    assert analyzer.competitive_score(analyzer.company) > 0
    assert analyzer.relative_market_share() < 1
    assert 0 <= analyzer.market_pressure() <= 100
    assert len(analyzer.rank_segments()) == 3
    assert analyzer.weakest_dimension() in analyzer.WEIGHTS

    try:
        MarketForces(6, 3, 3, 3, 3).validate()
    except ValidationError:
        pass
    else:
        raise AssertionError("Invalid market forces were accepted.")

    LOGGER.info("All automated tests passed.")


def main() -> None:
    run_tests()

    analyzer = create_demo_analyzer()
    result = analyzer.analyze()

    print("\nCOMPETITIVE STRATEGY REPORT")
    print("=" * 55)

    print(f"Company: {result.company}")
    print(f"Competitive Score: {result.competitive_score}")
    print(f"Relative Market Share: {result.relative_market_share}")
    print(f"Market Attractiveness: {result.market_attractiveness}")
    print(f"Market Pressure: {result.market_pressure}")
    print(f"Strongest Competitor: {result.strongest_competitor}")
    print(f"Weakest Dimension: {result.weakest_dimension}")

    print("\nCOMPETITIVE BENCHMARK")
    for item in result.competitor_scores:
        print(
            f"{item['name']:<22} "
            f"Score: {item['score']:<6} "
            f"Share: {item['market_share']}%"
        )

    print("\nMARKET SEGMENTS")
    for item in result.segment_rankings:
        print(
            f"{item['segment']:<22} "
            f"Attractiveness: {item['score']}"
        )

    print("\nSTRATEGIC RECOMMENDATIONS")
    for index, recommendation in enumerate(
        result.recommendations, start=1
    ):
        print(f"{index}. {recommendation}")

    print("\nPORTER'S FIVE FORCES")
    for name, assessment in analyzer.five_forces_assessment().items():
        print(
            f"{name}: {assessment['rating']}/5 "
            f"({assessment['threat']})"
        )

    print("\nSWOT ANALYSIS")
    for category, items in asdict(analyzer.swot).items():
        print(f"{category.upper()}:")
        for item in items:
            print(f"  - {item}")

    print("\nAnalysis completed successfully.")


if __name__ == "__main__":
    main()
