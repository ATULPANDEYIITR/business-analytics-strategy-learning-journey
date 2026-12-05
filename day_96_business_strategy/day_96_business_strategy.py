#!/usr/bin/env python3
"""
Business Strategy Decision Engine
Models cost leadership, differentiation, and focus strategies.
Uses weighted evaluation, resource constraints, sensitivity analysis,
competitive positioning, and portfolio selection.
"""

from __future__ import annotations

import json
import logging
from dataclasses import dataclass, asdict
from enum import Enum
from itertools import combinations
from typing import Optional


logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s"
)
logger = logging.getLogger("business_strategy")


class StrategyType(Enum):
    COST_LEADERSHIP = "Cost Leadership"
    DIFFERENTIATION = "Differentiation"
    FOCUS = "Focus"


class RiskLevel(Enum):
    LOW = "Low"
    MEDIUM = "Medium"
    HIGH = "High"


@dataclass(frozen=True)
class MarketSegment:
    name: str
    size: float
    growth: float
    price_sensitivity: float
    differentiation_demand: float
    competitive_intensity: float
    profitability: float

    def validate(self) -> None:
        if not self.name.strip():
            raise ValueError("Segment name cannot be empty.")

        if self.size <= 0:
            raise ValueError("Market size must be positive.")

        values = (
            self.growth,
            self.price_sensitivity,
            self.differentiation_demand,
            self.competitive_intensity,
            self.profitability
        )

        if any(not 0 <= value <= 100 for value in values):
            raise ValueError("Segment metrics must be between 0 and 100.")


@dataclass(frozen=True)
class BusinessCapabilities:
    operational_efficiency: float
    innovation: float
    brand_strength: float
    customer_relationships: float
    financial_capacity: float
    specialization: float

    def validate(self) -> None:
        for name, value in asdict(self).items():
            if not 0 <= value <= 100:
                raise ValueError(f"{name} must be between 0 and 100.")


@dataclass(frozen=True)
class Strategy:
    strategy_type: StrategyType
    investment: float
    expected_margin: float
    execution_risk: float
    market_coverage: float
    competitive_advantage: float
    description: str

    def validate(self) -> None:
        if self.investment < 0:
            raise ValueError("Investment cannot be negative.")

        for value in (
            self.expected_margin,
            self.execution_risk,
            self.market_coverage,
            self.competitive_advantage
        ):
            if not 0 <= value <= 100:
                raise ValueError("Strategy metrics must be between 0 and 100.")


@dataclass
class EvaluationResult:
    strategy: str
    segment: str
    capability_fit: float
    market_fit: float
    advantage_score: float
    risk_adjustment: float
    final_score: float
    investment: float
    feasible: bool
    risk_level: str


class BusinessStrategyEngine:

    def __init__(self, investment_budget: float):
        if investment_budget <= 0:
            raise ValueError("Investment budget must be positive.")

        self.investment_budget = investment_budget
        self.evaluation_history: list[EvaluationResult] = []

    @staticmethod
    def normalize(value: float) -> float:
        return max(0.0, min(100.0, value))

    def capability_fit(
        self,
        strategy: Strategy,
        capabilities: BusinessCapabilities
    ) -> float:

        mapping = {
            StrategyType.COST_LEADERSHIP: [
                capabilities.operational_efficiency,
                capabilities.financial_capacity
            ],
            StrategyType.DIFFERENTIATION: [
                capabilities.innovation,
                capabilities.brand_strength,
                capabilities.customer_relationships
            ],
            StrategyType.FOCUS: [
                capabilities.specialization,
                capabilities.customer_relationships
            ]
        }

        values = mapping[strategy.strategy_type]
        return sum(values) / len(values)

    @staticmethod
    def market_fit(
        strategy: Strategy,
        segment: MarketSegment
    ) -> float:

        if strategy.strategy_type == StrategyType.COST_LEADERSHIP:
            return (
                segment.price_sensitivity * 0.40
                + segment.size / max(segment.size, 1) * 20
                + segment.profitability * 0.20
                + strategy.market_coverage * 0.20
            )

        if strategy.strategy_type == StrategyType.DIFFERENTIATION:
            return (
                segment.differentiation_demand * 0.45
                + segment.profitability * 0.25
                + segment.growth * 0.15
                + strategy.market_coverage * 0.15
            )

        return (
            segment.differentiation_demand * 0.25
            + segment.price_sensitivity * 0.15
            + segment.profitability * 0.30
            + strategy.competitive_advantage * 0.30
        )

    def evaluate(
        self,
        strategy: Strategy,
        segment: MarketSegment,
        capabilities: BusinessCapabilities
    ) -> EvaluationResult:

        strategy.validate()
        segment.validate()
        capabilities.validate()

        fit = self.capability_fit(strategy, capabilities)
        market = self.market_fit(strategy, segment)

        advantage = (
            strategy.competitive_advantage * 0.60
            + market * 0.40
        )

        risk_adjustment = (
            strategy.execution_risk * 0.35
            + segment.competitive_intensity * 0.20
        )

        final_score = self.normalize(
            fit * 0.30
            + market * 0.30
            + advantage * 0.40
            - risk_adjustment * 0.25
        )

        feasible = (
            strategy.investment <= self.investment_budget
            and fit >= 30
        )

        if strategy.execution_risk >= 70:
            risk_level = RiskLevel.HIGH.value
        elif strategy.execution_risk >= 35:
            risk_level = RiskLevel.MEDIUM.value
        else:
            risk_level = RiskLevel.LOW.value

        result = EvaluationResult(
            strategy=strategy.strategy_type.value,
            segment=segment.name,
            capability_fit=round(fit, 2),
            market_fit=round(market, 2),
            advantage_score=round(advantage, 2),
            risk_adjustment=round(risk_adjustment, 2),
            final_score=round(final_score, 2),
            investment=strategy.investment,
            feasible=feasible,
            risk_level=risk_level
        )

        self.evaluation_history.append(result)
        return result

    def rank_strategies(
        self,
        strategies: list[Strategy],
        segment: MarketSegment,
        capabilities: BusinessCapabilities
    ) -> list[EvaluationResult]:

        results = [
            self.evaluate(strategy, segment, capabilities)
            for strategy in strategies
        ]

        return sorted(
            results,
            key=lambda result: (
                result.feasible,
                result.final_score
            ),
            reverse=True
        )

    def optimize_portfolio(
        self,
        strategies: list[Strategy],
        segment: MarketSegment,
        capabilities: BusinessCapabilities
    ) -> dict:

        if len(strategies) > 20:
            raise ValueError(
                "Portfolio optimization supports at most 20 strategies."
            )

        candidates = []

        for strategy in strategies:
            result = self.evaluate(strategy, segment, capabilities)

            if result.feasible:
                candidates.append((strategy, result))

        best_portfolio = []
        best_score = -1.0
        best_investment = 0.0

        # Exhaustive subset evaluation gives an exact result for small portfolios.
        for count in range(1, len(candidates) + 1):
            for subset in combinations(candidates, count):
                investment = sum(item[0].investment for item in subset)

                if investment > self.investment_budget:
                    continue

                score = sum(item[1].final_score for item in subset)

                # Penalize duplicated market positions.
                strategy_types = {
                    item[0].strategy_type for item in subset
                }

                overlap_penalty = (
                    len(subset) - len(strategy_types)
                ) * 12

                adjusted_score = score - overlap_penalty

                if adjusted_score > best_score:
                    best_score = adjusted_score
                    best_portfolio = list(subset)
                    best_investment = investment

        return {
            "selected_strategies": [
                {
                    "strategy": strategy.strategy_type.value,
                    "score": result.final_score,
                    "investment": strategy.investment
                }
                for strategy, result in best_portfolio
            ],
            "total_investment": round(best_investment, 2),
            "remaining_budget": round(
                self.investment_budget - best_investment, 2
            ),
            "portfolio_score": round(max(0, best_score), 2)
        }

    def sensitivity_analysis(
        self,
        strategies: list[Strategy],
        segment: MarketSegment,
        capabilities: BusinessCapabilities,
        growth_change: float
    ) -> list[EvaluationResult]:

        modified_growth = self.normalize(
            segment.growth + growth_change
        )

        modified_segment = MarketSegment(
            name=segment.name + " (Adjusted)",
            size=segment.size,
            growth=modified_growth,
            price_sensitivity=segment.price_sensitivity,
            differentiation_demand=segment.differentiation_demand,
            competitive_intensity=segment.competitive_intensity,
            profitability=segment.profitability
        )

        return self.rank_strategies(
            strategies,
            modified_segment,
            capabilities
        )


def create_example_data():
    segments = [
        MarketSegment(
            name="Mass Market",
            size=1000000,
            growth=12,
            price_sensitivity=85,
            differentiation_demand=35,
            competitive_intensity=75,
            profitability=55
        ),
        MarketSegment(
            name="Premium Technology",
            size=250000,
            growth=22,
            price_sensitivity=30,
            differentiation_demand=90,
            competitive_intensity=55,
            profitability=85
        ),
        MarketSegment(
            name="Specialized Enterprise",
            size=100000,
            growth=18,
            price_sensitivity=45,
            differentiation_demand=80,
            competitive_intensity=40,
            profitability=90
        )
    ]

    capabilities = BusinessCapabilities(
        operational_efficiency=85,
        innovation=90,
        brand_strength=75,
        customer_relationships=80,
        financial_capacity=85,
        specialization=95
    )

    strategies = [
        Strategy(
            strategy_type=StrategyType.COST_LEADERSHIP,
            investment=400000,
            expected_margin=15,
            execution_risk=35,
            market_coverage=95,
            competitive_advantage=85,
            description="Scale operations and reduce unit costs."
        ),
        Strategy(
            strategy_type=StrategyType.DIFFERENTIATION,
            investment=600000,
            expected_margin=35,
            execution_risk=45,
            market_coverage=75,
            competitive_advantage=90,
            description="Compete through innovation and premium value."
        ),
        Strategy(
            strategy_type=StrategyType.FOCUS,
            investment=250000,
            expected_margin=30,
            execution_risk=25,
            market_coverage=35,
            competitive_advantage=88,
            description="Serve a specialized customer segment."
        )
    ]

    return segments, capabilities, strategies


def run_tests(engine, strategies, segment, capabilities):
    assert engine.evaluate(
        strategies[0], segment, capabilities
    ).final_score >= 0

    assert engine.evaluate(
        strategies[0], segment, capabilities
    ).final_score <= 100

    try:
        MarketSegment(
            name="Invalid",
            size=-1,
            growth=10,
            price_sensitivity=50,
            differentiation_demand=50,
            competitive_intensity=50,
            profitability=50
        ).validate()
    except ValueError:
        pass
    else:
        raise AssertionError("Negative market size was accepted.")

    try:
        Strategy(
            StrategyType.FOCUS,
            -100,
            30,
            20,
            30,
            80,
            "Invalid investment"
        ).validate()
    except ValueError:
        pass
    else:
        raise AssertionError("Negative investment was accepted.")

    logger.info("All validation tests passed.")


def main():
    segments, capabilities, strategies = create_example_data()

    engine = BusinessStrategyEngine(
        investment_budget=1000000
    )

    run_tests(
        engine,
        strategies,
        segments[0],
        capabilities
    )

    print("\nBUSINESS STRATEGY EVALUATION")

    for segment in segments:
        print(f"\nMarket Segment: {segment.name}")

        results = engine.rank_strategies(
            strategies,
            segment,
            capabilities
        )

        for result in results:
            print(json.dumps(asdict(result), indent=2))

    print("\nOPTIMIZED STRATEGY PORTFOLIO")

    portfolio = engine.optimize_portfolio(
        strategies,
        segments[2],
        capabilities
    )

    print(json.dumps(portfolio, indent=2))

    print("\nMARKET SENSITIVITY ANALYSIS")

    sensitivity = engine.sensitivity_analysis(
        strategies,
        segments[1],
        capabilities,
        growth_change=15
    )

    for result in sensitivity:
        print(
            f"{result.strategy}: "
            f"{result.final_score}/100"
        )

    print("\nEvaluation records:", len(engine.evaluation_history))


if __name__ == "__main__":
    main()
