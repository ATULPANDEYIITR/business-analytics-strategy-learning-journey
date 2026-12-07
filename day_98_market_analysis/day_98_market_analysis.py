#!/usr/bin/env python3
"""
Market Analysis: Market Size, Growth, Attractiveness and Trends

A self-contained market analysis engine covering:
- TAM, SAM and SOM estimation
- Top-down and bottom-up market sizing
- Historical and forecast market growth
- CAGR calculations
- Market segmentation
- Market attractiveness scoring
- Competitive intensity
- Trend identification
- Scenario and sensitivity analysis
- Data validation and CSV/JSON reporting

All demonstration data is synthetic and is not an estimate of
any actual commercial market.
"""

from __future__ import annotations

import csv
import json
import logging
import math
import statistics
from dataclasses import asdict, dataclass, field
from datetime import datetime, timezone
from enum import Enum
from pathlib import Path
from typing import Any


logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(message)s",
)
logger = logging.getLogger("market_analysis")


class AnalysisError(Exception):
    """Base exception for market analysis."""


class ValidationError(AnalysisError):
    """Raised when market data violates validation rules."""


class MarketStatus(str, Enum):
    EMERGING = "emerging"
    GROWING = "growing"
    MATURE = "mature"
    DECLINING = "declining"


@dataclass(frozen=True)
class MarketSegment:
    name: str
    customer_count: int
    annual_spend_per_customer: float
    addressable_percentage: float
    serviceable_percentage: float
    obtainable_percentage: float
    growth_rate: float
    competition_intensity: float

    def __post_init__(self) -> None:
        if not self.name.strip():
            raise ValidationError("Segment name cannot be empty.")

        if self.customer_count < 0:
            raise ValidationError("Customer count cannot be negative.")

        if self.annual_spend_per_customer < 0:
            raise ValidationError("Annual spending cannot be negative.")

        for name, value in (
            ("addressable_percentage", self.addressable_percentage),
            ("serviceable_percentage", self.serviceable_percentage),
            ("obtainable_percentage", self.obtainable_percentage),
            ("competition_intensity", self.competition_intensity),
        ):
            if not 0 <= value <= 1:
                raise ValidationError(f"{name} must be between 0 and 1.")

        if self.growth_rate <= -1:
            raise ValidationError("Growth rate must be greater than -100%.")

    @property
    def tam(self) -> float:
        return self.customer_count * self.annual_spend_per_customer

    @property
    def sam(self) -> float:
        return self.tam * self.addressable_percentage

    @property
    def serviceable_market(self) -> float:
        return self.sam * self.serviceable_percentage

    @property
    def som(self) -> float:
        return (
            self.serviceable_market
            * self.obtainable_percentage
        )


@dataclass(frozen=True)
class MarketObservation:
    year: int
    revenue: float

    def __post_init__(self) -> None:
        if self.year < 1900 or self.year > 2200:
            raise ValidationError("Invalid observation year.")

        if not math.isfinite(self.revenue) or self.revenue < 0:
            raise ValidationError("Revenue must be finite and non-negative.")


@dataclass
class MarketMetrics:
    tam: float
    sam: float
    som: float
    historical_cagr: float
    forecast_cagr: float
    projected_revenue: float
    market_status: str
    attractiveness_score: float
    attractiveness_rating: str
    strengths: list[str] = field(default_factory=list)
    risks: list[str] = field(default_factory=list)


class MarketAnalyzer:
    """Calculates market size, growth and commercial attractiveness."""

    def __init__(
        self,
        segments: list[MarketSegment],
        observations: list[MarketObservation],
        forecast_years: int = 5,
    ) -> None:
        if not segments:
            raise ValidationError("At least one market segment is required.")

        if len({segment.name for segment in segments}) != len(segments):
            raise ValidationError("Segment names must be unique.")

        if len(observations) < 2:
            raise ValidationError("At least two historical observations are required.")

        if forecast_years < 1 or forecast_years > 50:
            raise ValidationError("Forecast horizon must be between 1 and 50 years.")

        ordered = sorted(observations, key=lambda item: item.year)

        if len({item.year for item in ordered}) != len(ordered):
            raise ValidationError("Observation years must be unique.")

        if any(
            ordered[index].year >= ordered[index + 1].year
            for index in range(len(ordered) - 1)
        ):
            raise ValidationError("Observation years must increase.")

        self.segments = segments
        self.observations = ordered
        self.forecast_years = forecast_years

    @staticmethod
    def calculate_cagr(
        beginning_value: float,
        ending_value: float,
        periods: int,
    ) -> float:
        if beginning_value <= 0 or ending_value < 0 or periods <= 0:
            raise ValidationError("Invalid CAGR inputs.")

        if ending_value == 0:
            return -1.0

        return (ending_value / beginning_value) ** (1 / periods) - 1

    @staticmethod
    def project_value(
        current_value: float,
        growth_rate: float,
        years: int,
    ) -> float:
        if current_value < 0 or growth_rate <= -1 or years < 0:
            raise ValidationError("Invalid projection inputs.")

        return current_value * ((1 + growth_rate) ** years)

    def calculate_market_size(self) -> dict[str, float]:
        return {
            "tam": sum(segment.tam for segment in self.segments),
            "sam": sum(segment.sam for segment in self.segments),
            "som": sum(segment.som for segment in self.segments),
        }

    def historical_growth(self) -> float:
        first = self.observations[0]
        last = self.observations[-1]

        return self.calculate_cagr(
            first.revenue,
            last.revenue,
            last.year - first.year,
        )

    def forecast_growth(self) -> float:
        # The geometric average of segment growth assumptions is used
        # to avoid allowing the largest segment alone to determine growth.
        positive_weights = [
            segment.tam for segment in self.segments
            if segment.tam > 0
        ]

        if not positive_weights:
            return 0.0

        total = sum(positive_weights)

        return sum(
            segment.growth_rate * segment.tam
            for segment in self.segments
        ) / total

    def forecast(self) -> list[dict[str, float | int]]:
        current = self.observations[-1]
        growth = self.forecast_growth()
        results = []

        for year_offset in range(1, self.forecast_years + 1):
            results.append({
                "year": current.year + year_offset,
                "revenue": self.project_value(
                    current.revenue,
                    growth,
                    year_offset,
                ),
            })

        return results

    def segment_analysis(self) -> list[dict[str, Any]]:
        return [
            {
                "name": segment.name,
                "tam": segment.tam,
                "sam": segment.sam,
                "serviceable_market": segment.serviceable_market,
                "som": segment.som,
                "growth_rate": segment.growth_rate,
                "competition_intensity": segment.competition_intensity,
            }
            for segment in sorted(
                self.segments,
                key=lambda item: item.sam,
                reverse=True,
            )
        ]

    def attractiveness(self) -> dict[str, Any]:
        """
        Weighted scoring model.

        Each criterion is scored from 0 to 100.
        Higher competition intensity reduces attractiveness.
        """
        weights = {
            "market_growth": 0.25,
            "market_size": 0.20,
            "customer_access": 0.20,
            "competition": 0.20,
            "segment_obtainability": 0.15,
        }

        growth = self.forecast_growth()
        sizes = self.calculate_market_size()

        growth_score = min(100, max(0, growth * 1000))

        # Logarithmic normalization prevents large markets from
        # dominating the scoring model.
        size_score = (
            min(100, math.log10(1 + sizes["sam"]) * 10)
            if sizes["sam"] > 0 else 0
        )

        if self.segments:
            customer_access = statistics.mean(
                segment.addressable_percentage
                * segment.serviceable_percentage
                * 100
                for segment in self.segments
            )

            competition_score = statistics.mean(
                (1 - segment.competition_intensity) * 100
                for segment in self.segments
            )

            obtainability = statistics.mean(
                segment.obtainable_percentage * 100
                for segment in self.segments
            )
        else:
            customer_access = competition_score = obtainability = 0

        components = {
            "market_growth": growth_score,
            "market_size": size_score,
            "customer_access": customer_access,
            "competition": competition_score,
            "segment_obtainability": obtainability,
        }

        score = sum(
            components[key] * weights[key]
            for key in weights
        )

        if score >= 75:
            rating = "Highly attractive"
        elif score >= 60:
            rating = "Attractive"
        elif score >= 40:
            rating = "Moderately attractive"
        else:
            rating = "Low attractiveness"

        strengths = []
        risks = []

        if growth_score >= 60:
            strengths.append("Strong forecast market growth.")
        else:
            risks.append("Limited forecast market growth.")

        if competition_score >= 60:
            strengths.append("Relatively favorable competitive intensity.")
        else:
            risks.append("High competitive intensity.")

        if obtainability >= 50:
            strengths.append("Meaningful obtainable market potential.")
        else:
            risks.append("Limited achievable market penetration.")

        return {
            "score": round(score, 2),
            "rating": rating,
            "components": components,
            "weights": weights,
            "strengths": strengths,
            "risks": risks,
        }

    def market_status(self) -> MarketStatus:
        growth = self.forecast_growth()

        if growth >= 0.20:
            return MarketStatus.EMERGING
        if growth >= 0.05:
            return MarketStatus.GROWING
        if growth >= 0:
            return MarketStatus.MATURE
        return MarketStatus.DECLINING

    def scenario_analysis(self) -> dict[str, float]:
        current_revenue = self.observations[-1].revenue
        base_growth = self.forecast_growth()

        scenarios = {
            "pessimistic": base_growth - 0.05,
            "base": base_growth,
            "optimistic": base_growth + 0.05,
        }

        return {
            name: self.project_value(
                current_revenue,
                growth,
                self.forecast_years,
            )
            for name, growth in scenarios.items()
        }

    def sensitivity_analysis(self) -> list[dict[str, float]]:
        current = self.observations[-1].revenue
        base_growth = self.forecast_growth()

        results = []

        for adjustment in (-0.10, -0.05, 0, 0.05, 0.10):
            growth = base_growth + adjustment

            if growth <= -1:
                continue

            results.append({
                "growth_adjustment": adjustment,
                "adjusted_growth": growth,
                "forecast_revenue": self.project_value(
                    current,
                    growth,
                    self.forecast_years,
                ),
            })

        return results

    def identify_trends(self) -> list[dict[str, str]]:
        results = []
        historical = self.historical_growth()
        forecast = self.forecast_growth()

        if forecast > historical:
            results.append({
                "trend": "Accelerating growth",
                "interpretation": "Forecast growth exceeds historical growth.",
            })
        elif forecast < historical:
            results.append({
                "trend": "Growth deceleration",
                "interpretation": "Forecast growth is below historical growth.",
            })
        else:
            results.append({
                "trend": "Stable growth",
                "interpretation": "Historical and forecast growth are similar.",
            })

        for segment in self.segments:
            if segment.growth_rate >= 0.20:
                results.append({
                    "trend": f"High-growth segment: {segment.name}",
                    "interpretation": "Segment growth exceeds 20% annually.",
                })

            if segment.competition_intensity >= 0.80:
                results.append({
                    "trend": f"Competitive pressure: {segment.name}",
                    "interpretation": "Competition intensity is high.",
                })

        return results

    def generate_report(self) -> MarketMetrics:
        sizes = self.calculate_market_size()
        historical = self.historical_growth()
        forecast_growth = self.forecast_growth()
        projected = self.forecast()[-1]["revenue"]
        attractiveness = self.attractiveness()

        return MarketMetrics(
            tam=round(sizes["tam"], 2),
            sam=round(sizes["sam"], 2),
            som=round(sizes["som"], 2),
            historical_cagr=round(historical, 6),
            forecast_cagr=round(forecast_growth, 6),
            projected_revenue=round(float(projected), 2),
            market_status=self.market_status().value,
            attractiveness_score=attractiveness["score"],
            attractiveness_rating=attractiveness["rating"],
            strengths=attractiveness["strengths"],
            risks=attractiveness["risks"],
        )


def save_json(data: Any, path: Path) -> None:
    """Write structured reports without exposing serialization failures."""
    try:
        path.write_text(
            json.dumps(data, indent=2, allow_nan=False),
            encoding="utf-8",
        )
    except (OSError, TypeError, ValueError) as exc:
        raise AnalysisError(f"Could not write JSON report: {exc}") from exc


def save_csv(rows: list[dict[str, Any]], path: Path) -> None:
    if not rows:
        raise ValidationError("Cannot export an empty CSV dataset.")

    try:
        with path.open("w", newline="", encoding="utf-8") as file:
            writer = csv.DictWriter(file, fieldnames=list(rows[0].keys()))
            writer.writeheader()
            writer.writerows(rows)
    except OSError as exc:
        raise AnalysisError(f"Could not write CSV report: {exc}") from exc


def create_demo_analyzer() -> MarketAnalyzer:
    # Illustrative business-to-business technology market.
    segments = [
        MarketSegment(
            name="Enterprise",
            customer_count=10000,
            annual_spend_per_customer=50000,
            addressable_percentage=0.75,
            serviceable_percentage=0.60,
            obtainable_percentage=0.10,
            growth_rate=0.16,
            competition_intensity=0.70,
        ),
        MarketSegment(
            name="Mid-market",
            customer_count=40000,
            annual_spend_per_customer=12000,
            addressable_percentage=0.80,
            serviceable_percentage=0.65,
            obtainable_percentage=0.08,
            growth_rate=0.21,
            competition_intensity=0.55,
        ),
        MarketSegment(
            name="Small business",
            customer_count=150000,
            annual_spend_per_customer=2500,
            addressable_percentage=0.55,
            serviceable_percentage=0.50,
            obtainable_percentage=0.04,
            growth_rate=0.12,
            competition_intensity=0.85,
        ),
    ]

    observations = [
        MarketObservation(2021, 250_000_000),
        MarketObservation(2022, 280_000_000),
        MarketObservation(2023, 320_000_000),
        MarketObservation(2024, 360_000_000),
        MarketObservation(2025, 410_000_000),
    ]

    return MarketAnalyzer(
        segments=segments,
        observations=observations,
        forecast_years=5,
    )


def run_tests(analyzer: MarketAnalyzer) -> None:
    sizes = analyzer.calculate_market_size()

    assert sizes["tam"] > sizes["sam"] > sizes["som"] >= 0
    assert analyzer.historical_growth() > 0
    assert len(analyzer.forecast()) == 5
    assert analyzer.attractiveness()["score"] >= 0
    assert len(analyzer.segment_analysis()) == 3

    try:
        MarketSegment(
            "Invalid",
            100,
            1000,
            1.5,
            0.5,
            0.2,
            0.1,
            0.5,
        )
    except ValidationError:
        pass
    else:
        raise AssertionError("Invalid market percentage was accepted.")

    try:
        MarketAnalyzer([], [], 5)
    except ValidationError:
        pass
    else:
        raise AssertionError("Empty market data was accepted.")

    logger.info("All validation tests passed.")


def main() -> None:
    analyzer = create_demo_analyzer()
    run_tests(analyzer)

    report = analyzer.generate_report()

    print("\nMARKET ANALYSIS REPORT")
    print("=" * 65)
    print(json.dumps(asdict(report), indent=2))

    print("\nMARKET SEGMENTS")
    print("=" * 65)

    for segment in analyzer.segment_analysis():
        print(
            f"{segment['name']:<20}"
            f"TAM={segment['tam']:>15,.0f} "
            f"SAM={segment['sam']:>15,.0f} "
            f"SOM={segment['som']:>12,.0f}"
        )

    print("\nREVENUE FORECAST")
    print("=" * 65)

    for item in analyzer.forecast():
        print(f"{item['year']}: {item['revenue']:,.2f}")

    print("\nSCENARIO ANALYSIS")
    print("=" * 65)

    for scenario, revenue in analyzer.scenario_analysis().items():
        print(f"{scenario:<15}: {revenue:,.2f}")

    print("\nMARKET TRENDS")
    print("=" * 65)

    for trend in analyzer.identify_trends():
        print(f"{trend['trend']}: {trend['interpretation']}")

    output_directory = Path("market_analysis_output")
    output_directory.mkdir(parents=True, exist_ok=True)

    save_json(
        {
            "generated_at": datetime.now(timezone.utc).isoformat(),
            "data_classification": "Synthetic demonstration data",
            "report": asdict(report),
            "segments": analyzer.segment_analysis(),
            "forecast": analyzer.forecast(),
            "scenarios": analyzer.scenario_analysis(),
            "sensitivity": analyzer.sensitivity_analysis(),
            "trends": analyzer.identify_trends(),
        },
        output_directory / "market_report.json",
    )

    save_csv(
        analyzer.segment_analysis(),
        output_directory / "market_segments.csv",
    )

    logger.info(
        "Reports saved in %s",
        output_directory.resolve(),
    )


if __name__ == "__main__":
    try:
        main()
    except AnalysisError as exc:
        logger.error("Market analysis failed: %s", exc)
        raise SystemExit(1)
