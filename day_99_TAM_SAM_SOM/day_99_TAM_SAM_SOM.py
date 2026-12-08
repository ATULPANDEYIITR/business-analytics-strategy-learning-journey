#!/usr/bin/env python3
"""
TAM, SAM & SOM: Market Sizing and Opportunity Estimation

Implements:
- Total Addressable Market (TAM)
- Serviceable Available Market (SAM)
- Serviceable Obtainable Market (SOM)
- Top-down and bottom-up market sizing
- Customer segmentation
- Geographic and product eligibility
- Revenue estimation
- Adoption and penetration constraints
- Market growth projections
- Scenario analysis
- Sensitivity analysis
- Double-counting validation
- Confidence-weighted estimates
- JSON report generation

Python 3.10+
Standard library only.
"""

from __future__ import annotations

import json
import logging
import math
import statistics
from dataclasses import asdict, dataclass, field
from datetime import date
from enum import Enum
from pathlib import Path
from typing import Iterable


logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(message)s"
)

logger = logging.getLogger("market_sizing")


class MarketSizingError(Exception):
    """Base exception for market sizing operations."""


class ValidationError(MarketSizingError):
    """Invalid market assumptions or input data."""


class CalculationError(MarketSizingError):
    """Invalid or impossible market calculations."""


class MarketMethod(Enum):
    TOP_DOWN = "top_down"
    BOTTOM_UP = "bottom_up"
    HYBRID = "hybrid"


class CustomerSegment(Enum):
    ENTERPRISE = "enterprise"
    MID_MARKET = "mid_market"
    SMALL_BUSINESS = "small_business"
    CONSUMER = "consumer"


class Scenario(Enum):
    CONSERVATIVE = "conservative"
    BASE = "base"
    OPTIMISTIC = "optimistic"


@dataclass(frozen=True)
class MarketAssumptions:
    annual_growth_rate: float
    annual_penetration_rate: float
    serviceable_geographic_share: float
    product_eligibility_share: float
    competitive_capture_share: float
    confidence_score: float = 0.8

    def __post_init__(self):
        rates = {
            "annual_growth_rate": self.annual_growth_rate,
            "annual_penetration_rate": self.annual_penetration_rate,
            "serviceable_geographic_share": self.serviceable_geographic_share,
            "product_eligibility_share": self.product_eligibility_share,
            "competitive_capture_share": self.competitive_capture_share,
            "confidence_score": self.confidence_score,
        }

        for name, value in rates.items():
            if not math.isfinite(value):
                raise ValidationError(f"{name} must be finite")

        for name, value in rates.items():
            if name == "annual_growth_rate":
                if value < -1:
                    raise ValidationError(
                        "Annual growth rate cannot be below -100%"
                    )
            elif not 0 <= value <= 1:
                raise ValidationError(
                    f"{name} must be between 0 and 1"
                )


@dataclass(frozen=True)
class CustomerSegmentData:
    segment_id: str
    name: CustomerSegment
    geographic_market: str
    customer_count: int
    annual_revenue_per_customer: float
    product_eligible: bool = True
    adoption_probability: float = 1.0
    competitive_capture: float = 1.0

    def __post_init__(self):
        if not self.segment_id.strip():
            raise ValidationError("Segment ID cannot be empty")

        if not self.geographic_market.strip():
            raise ValidationError("Geographic market cannot be empty")

        if self.customer_count < 0:
            raise ValidationError("Customer count cannot be negative")

        if not math.isfinite(self.annual_revenue_per_customer):
            raise ValidationError("Revenue must be finite")

        if self.annual_revenue_per_customer < 0:
            raise ValidationError("Revenue cannot be negative")

        for name, value in (
            ("adoption_probability", self.adoption_probability),
            ("competitive_capture", self.competitive_capture),
        ):
            if not math.isfinite(value) or not 0 <= value <= 1:
                raise ValidationError(
                    f"{name} must be between 0 and 1"
                )


@dataclass(frozen=True)
class MarketEstimate:
    tam: float
    sam: float
    som: float
    eligible_customers: int
    obtainable_customers: float
    currency: str
    method: str
    confidence: float

    def __post_init__(self):
        if not 0 <= self.som <= self.sam <= self.tam:
            raise CalculationError(
                "Market hierarchy violated: SOM <= SAM <= TAM"
            )


@dataclass
class MarketModel:
    name: str
    currency: str = "USD"
    segments: list[CustomerSegmentData] = field(default_factory=list)
    assumptions: MarketAssumptions | None = None

    def add_segment(self, segment: CustomerSegmentData) -> None:
        if any(
            existing.segment_id == segment.segment_id
            for existing in self.segments
        ):
            raise ValidationError(
                f"Duplicate segment ID: {segment.segment_id}"
            )

        self.segments.append(segment)

    def validate(self) -> None:
        if not self.name.strip():
            raise ValidationError("Market name cannot be empty")

        if not self.currency.strip():
            raise ValidationError("Currency cannot be empty")

        if not self.segments:
            raise ValidationError("At least one segment is required")

        if self.assumptions is None:
            raise ValidationError("Market assumptions are required")

    def top_down(
        self,
        total_market_revenue: float
    ) -> MarketEstimate:
        """
        Estimate market opportunity from an externally measured
        total market revenue figure.
        """
        self.validate()

        if not math.isfinite(total_market_revenue):
            raise ValidationError("TAM must be finite")

        if total_market_revenue < 0:
            raise ValidationError("TAM cannot be negative")

        assumptions = self.assumptions

        tam = total_market_revenue

        sam = (
            tam
            * assumptions.serviceable_geographic_share
            * assumptions.product_eligibility_share
        )

        som = (
            sam
            * assumptions.annual_penetration_rate
            * assumptions.competitive_capture_share
        )

        eligible_customers = sum(
            segment.customer_count
            for segment in self.segments
            if segment.product_eligible
        )

        obtainable_customers = (
            eligible_customers
            * assumptions.annual_penetration_rate
            * assumptions.competitive_capture_share
        )

        return MarketEstimate(
            tam=tam,
            sam=sam,
            som=som,
            eligible_customers=eligible_customers,
            obtainable_customers=obtainable_customers,
            currency=self.currency,
            method=MarketMethod.TOP_DOWN.value,
            confidence=assumptions.confidence_score,
        )

    def bottom_up(self) -> MarketEstimate:
        """
        Estimate market size using customer counts multiplied
        by annual revenue per customer.
        """
        self.validate()

        tam = sum(
            segment.customer_count
            * segment.annual_revenue_per_customer
            for segment in self.segments
        )

        sam = sum(
            segment.customer_count
            * segment.annual_revenue_per_customer
            * self.assumptions.serviceable_geographic_share
            * self.assumptions.product_eligibility_share
            for segment in self.segments
            if segment.product_eligible
        )

        obtainable_segments = [
            segment
            for segment in self.segments
            if segment.product_eligible
        ]

        som = sum(
            segment.customer_count
            * segment.annual_revenue_per_customer
            * self.assumptions.serviceable_geographic_share
            * self.assumptions.product_eligibility_share
            * segment.adoption_probability
            * segment.competitive_capture
            * self.assumptions.annual_penetration_rate
            for segment in obtainable_segments
        )

        eligible_customers = sum(
            segment.customer_count
            for segment in obtainable_segments
        )

        obtainable_customers = sum(
            segment.customer_count
            * segment.adoption_probability
            * segment.competitive_capture
            * self.assumptions.annual_penetration_rate
            for segment in obtainable_segments
        )

        return MarketEstimate(
            tam=tam,
            sam=sam,
            som=som,
            eligible_customers=eligible_customers,
            obtainable_customers=obtainable_customers,
            currency=self.currency,
            method=MarketMethod.BOTTOM_UP.value,
            confidence=self.assumptions.confidence_score,
        )

    def hybrid(
        self,
        external_tam: float,
        top_down_weight: float = 0.5
    ) -> MarketEstimate:
        """
        Reconcile top-down and bottom-up estimates.

        The weight controls the contribution of the top-down
        estimate. Both approaches must use the same currency,
        market definition and measurement period.
        """
        if not 0 <= top_down_weight <= 1:
            raise ValidationError("Weight must be between 0 and 1")

        top = self.top_down(external_tam)
        bottom = self.bottom_up()

        weight = top_down_weight

        tam = (
            top.tam * weight
            + bottom.tam * (1 - weight)
        )

        sam = (
            top.sam * weight
            + bottom.sam * (1 - weight)
        )

        som = (
            top.som * weight
            + bottom.som * (1 - weight)
        )

        return MarketEstimate(
            tam=tam,
            sam=sam,
            som=som,
            eligible_customers=bottom.eligible_customers,
            obtainable_customers=bottom.obtainable_customers,
            currency=self.currency,
            method=MarketMethod.HYBRID.value,
            confidence=min(
                top.confidence,
                bottom.confidence
            ),
        )

    def segment_report(self) -> list[dict]:
        """Return revenue opportunity by customer segment."""
        self.validate()

        assumptions = self.assumptions
        results = []

        for segment in self.segments:
            tam = (
                segment.customer_count
                * segment.annual_revenue_per_customer
            )

            sam = 0.0
            som = 0.0

            if segment.product_eligible:
                sam = (
                    tam
                    * assumptions.serviceable_geographic_share
                    * assumptions.product_eligibility_share
                )

                som = (
                    sam
                    * assumptions.annual_penetration_rate
                    * segment.adoption_probability
                    * segment.competitive_capture
                )

            results.append({
                "segment_id": segment.segment_id,
                "segment": segment.name.value,
                "geography": segment.geographic_market,
                "customers": segment.customer_count,
                "tam": round(tam, 2),
                "sam": round(sam, 2),
                "som": round(som, 2),
            })

        return results

    def forecast(
        self,
        initial_market: float,
        years: int
    ) -> list[dict]:
        """Compound annual market growth."""
        if initial_market < 0 or not math.isfinite(initial_market):
            raise ValidationError("Invalid initial market")

        if years < 0 or years > 50:
            raise ValidationError("Forecast horizon must be 0-50 years")

        growth = self.assumptions.annual_growth_rate

        return [
            {
                "year": date.today().year + year,
                "market_size": round(
                    initial_market * ((1 + growth) ** year),
                    2
                ),
            }
            for year in range(years + 1)
        ]

    def scenario_analysis(
        self,
        base_tam: float
    ) -> dict[str, MarketEstimate]:
        """Compare conservative, base and optimistic outcomes."""
        self.validate()

        if not math.isfinite(base_tam) or base_tam < 0:
            raise ValidationError("Invalid base TAM")

        original = self.assumptions

        adjustments = {
            Scenario.CONSERVATIVE: (0.70, 0.75),
            Scenario.BASE: (1.0, 1.0),
            Scenario.OPTIMISTIC: (1.15, 1.20),
        }

        results = {}

        for scenario, (market_factor, capture_factor) in adjustments.items():
            geographic_share = min(
                1.0,
                original.serviceable_geographic_share * market_factor
            )

            penetration = min(
                1.0,
                original.annual_penetration_rate * capture_factor
            )

            competitive_share = min(
                1.0,
                original.competitive_capture_share * capture_factor
            )

            self.assumptions = MarketAssumptions(
                annual_growth_rate=original.annual_growth_rate,
                annual_penetration_rate=penetration,
                serviceable_geographic_share=geographic_share,
                product_eligibility_share=original.product_eligibility_share,
                competitive_capture_share=competitive_share,
                confidence_score=original.confidence_score,
            )

            results[scenario.value] = self.top_down(base_tam)

        self.assumptions = original

        return results

    def sensitivity_analysis(
        self,
        base_tam: float,
        parameter_changes: dict[str, tuple[float, float]]
    ) -> dict:
        """
        Evaluate the effect of changing individual assumptions.

        Each parameter maps to a lower and upper value.
        """
        self.validate()

        allowed = {
            "annual_penetration_rate",
            "serviceable_geographic_share",
            "product_eligibility_share",
            "competitive_capture_share",
        }

        original = self.assumptions
        results = {}

        for parameter, (lower, upper) in parameter_changes.items():
            if parameter not in allowed:
                raise ValidationError(
                    f"Unsupported sensitivity parameter: {parameter}"
                )

            for label, value in (
                ("low", lower),
                ("high", upper),
            ):
                values = asdict(original)
                values[parameter] = value

                self.assumptions = MarketAssumptions(**values)
                estimate = self.top_down(base_tam)

                results[f"{parameter}_{label}"] = {
                    "tam": estimate.tam,
                    "sam": estimate.sam,
                    "som": estimate.som,
                }

        self.assumptions = original

        return results

    def monte_carlo_simulation(
        self,
        base_tam: float,
        iterations: int = 1000,
        seed: int = 42
    ) -> dict:
        """
        Simulate uncertainty using bounded uniform distributions.

        This is an illustrative assumption model, not an empirical
        probability distribution.
        """
        import random

        self.validate()

        if base_tam < 0 or not math.isfinite(base_tam):
            raise ValidationError("Invalid TAM")

        if not 100 <= iterations <= 100000:
            raise ValidationError(
                "Iterations must be between 100 and 100000"
            )

        rng = random.Random(seed)
        original = self.assumptions
        samples = []

        for _ in range(iterations):
            geographic = rng.uniform(
                max(0, original.serviceable_geographic_share * 0.8),
                min(1, original.serviceable_geographic_share * 1.2)
            )

            eligibility = rng.uniform(
                max(0, original.product_eligibility_share * 0.8),
                min(1, original.product_eligibility_share * 1.2)
            )

            penetration = rng.uniform(
                max(0, original.annual_penetration_rate * 0.7),
                min(1, original.annual_penetration_rate * 1.3)
            )

            capture = rng.uniform(
                max(0, original.competitive_capture_share * 0.8),
                min(1, original.competitive_capture_share * 1.2)
            )

            sam = base_tam * geographic * eligibility
            som = sam * penetration * capture
            samples.append(som)

        self.assumptions = original

        ordered = sorted(samples)

        return {
            "iterations": iterations,
            "mean_som": statistics.mean(samples),
            "median_som": statistics.median(samples),
            "minimum_som": min(samples),
            "maximum_som": max(samples),
            "p10_som": ordered[int(0.10 * (iterations - 1))],
            "p90_som": ordered[int(0.90 * (iterations - 1))],
            "standard_deviation": statistics.pstdev(samples),
        }

    def export_report(
        self,
        estimate: MarketEstimate,
        output_file: str = "market_sizing_report.json"
    ) -> Path:
        report = {
            "market": self.name,
            "currency": self.currency,
            "generated_on": date.today().isoformat(),
            "estimate": asdict(estimate),
            "segments": self.segment_report(),
            "assumptions": asdict(self.assumptions),
        }

        path = Path(output_file)
        path.write_text(
            json.dumps(report, indent=4),
            encoding="utf-8"
        )

        logger.info("Report saved to %s", path.resolve())
        return path


def build_example_market() -> MarketModel:
    assumptions = MarketAssumptions(
        annual_growth_rate=0.12,
        annual_penetration_rate=0.08,
        serviceable_geographic_share=0.60,
        product_eligibility_share=0.75,
        competitive_capture_share=0.25,
        confidence_score=0.85,
    )

    market = MarketModel(
        name="Enterprise Cybersecurity Software",
        currency="USD",
        assumptions=assumptions,
    )

    market.add_segment(
        CustomerSegmentData(
            "SEG-001",
            CustomerSegment.ENTERPRISE,
            "India",
            5000,
            24000,
            True,
            0.75,
            0.30,
        )
    )

    market.add_segment(
        CustomerSegmentData(
            "SEG-002",
            CustomerSegment.MID_MARKET,
            "India",
            25000,
            6000,
            True,
            0.55,
            0.25,
        )
    )

    market.add_segment(
        CustomerSegmentData(
            "SEG-003",
            CustomerSegment.SMALL_BUSINESS,
            "India",
            80000,
            1200,
            True,
            0.35,
            0.20,
        )
    )

    market.add_segment(
        CustomerSegmentData(
            "SEG-004",
            CustomerSegment.CONSUMER,
            "India",
            500000,
            60,
            False,
            0.10,
            0.10,
        )
    )

    return market


def main() -> None:
    market = build_example_market()

    market.validate()

    print("\nTAM, SAM AND SOM: MARKET SIZING")
    print("=" * 65)

    bottom_up = market.bottom_up()
    top_down = market.top_down(2_000_000_000)
    hybrid = market.hybrid(
        external_tam=2_000_000_000,
        top_down_weight=0.5,
    )

    for title, estimate in (
        ("BOTTOM-UP", bottom_up),
        ("TOP-DOWN", top_down),
        ("HYBRID", hybrid),
    ):
        print(f"\n{title}")
        print(f"TAM: {estimate.currency} {estimate.tam:,.2f}")
        print(f"SAM: {estimate.currency} {estimate.sam:,.2f}")
        print(f"SOM: {estimate.currency} {estimate.som:,.2f}")
        print(f"Confidence: {estimate.confidence:.0%}")

    print("\nSEGMENT ANALYSIS")
    print("-" * 65)

    for row in market.segment_report():
        print(
            f"{row['segment']:<18} "
            f"Customers: {row['customers']:>9,} "
            f"TAM: {row['tam']:>15,.2f} "
            f"SAM: {row['sam']:>15,.2f} "
            f"SOM: {row['som']:>15,.2f}"
        )

    print("\nSCENARIO ANALYSIS")
    for name, estimate in market.scenario_analysis(
        2_000_000_000
    ).items():
        print(f"{name}: SOM = {estimate.som:,.2f}")

    print("\nSENSITIVITY ANALYSIS")
    sensitivity = market.sensitivity_analysis(
        2_000_000_000,
        {
            "annual_penetration_rate": (0.04, 0.12),
            "competitive_capture_share": (0.10, 0.40),
        }
    )

    for name, result in sensitivity.items():
        print(f"{name}: {result}")

    print("\nMONTE CARLO SIMULATION")
    simulation = market.monte_carlo_simulation(
        2_000_000_000,
        iterations=5000,
    )

    for key, value in simulation.items():
        print(f"{key}: {value:,.2f}" if isinstance(value, float)
              else f"{key}: {value}")

    print("\nMARKET GROWTH FORECAST")
    for year in market.forecast(
        bottom_up.tam,
        years=5
    ):
        print(
            f"{year['year']}: "
            f"{market.currency} {year['market_size']:,.2f}"
        )

    market.export_report(bottom_up)

    print("\nExecution completed successfully.")


if __name__ == "__main__":
    try:
        main()
    except (MarketSizingError, OSError, ValueError) as exc:
        logger.exception("Market sizing failed: %s", exc)
        raise SystemExit(1)
