from __future__ import annotations

import json
import math
import statistics
import uuid
from dataclasses import asdict, dataclass, field
from datetime import datetime, timezone
from enum import Enum
from pathlib import Path
from typing import Any


class DecisionError(Exception):
    """Raised when a decision cannot be evaluated safely."""


class DecisionStatus(str, Enum):
    DRAFT = "DRAFT"
    UNDER_REVIEW = "UNDER_REVIEW"
    APPROVED = "APPROVED"
    REJECTED = "REJECTED"
    DEFERRED = "DEFERRED"
    IMPLEMENTED = "IMPLEMENTED"


class RiskLevel(str, Enum):
    LOW = "LOW"
    MEDIUM = "MEDIUM"
    HIGH = "HIGH"
    CRITICAL = "CRITICAL"


@dataclass(frozen=True)
class Criterion:
    name: str
    weight: float
    maximize: bool = True

    def __post_init__(self) -> None:
        if not self.name.strip():
            raise DecisionError("Criterion name cannot be empty.")
        if not math.isfinite(self.weight) or self.weight < 0:
            raise DecisionError("Criterion weight must be finite and nonnegative.")


@dataclass(frozen=True)
class Risk:
    description: str
    probability: float
    financial_impact: float
    level: RiskLevel

    def __post_init__(self) -> None:
        if not 0 <= self.probability <= 1:
            raise DecisionError("Risk probability must be between 0 and 1.")
        if not math.isfinite(self.financial_impact) or self.financial_impact < 0:
            raise DecisionError("Risk impact must be nonnegative and finite.")

    @property
    def expected_loss(self) -> float:
        return self.probability * self.financial_impact


@dataclass
class Alternative:
    name: str
    scores: dict[str, float]
    estimated_cost: float
    estimated_benefit: float
    risks: list[Risk] = field(default_factory=list)
    constraints_satisfied: bool = True

    def __post_init__(self) -> None:
        if not self.name.strip():
            raise DecisionError("Alternative name cannot be empty.")
        if not math.isfinite(self.estimated_cost) or self.estimated_cost < 0:
            raise DecisionError("Cost must be nonnegative and finite.")
        if not math.isfinite(self.estimated_benefit):
            raise DecisionError("Benefit must be finite.")
        if any(not math.isfinite(v) or v < 0 or v > 100
               for v in self.scores.values()):
            raise DecisionError("Criterion scores must be between 0 and 100.")

    @property
    def expected_loss(self) -> float:
        return sum(r.expected_loss for r in self.risks)

    @property
    def risk_adjusted_value(self) -> float:
        return self.estimated_benefit - self.estimated_cost - self.expected_loss


@dataclass
class Scenario:
    name: str
    probability: float
    outcomes: dict[str, float]

    def __post_init__(self) -> None:
        if not 0 <= self.probability <= 1:
            raise DecisionError("Scenario probability must be between 0 and 1.")
        if any(not math.isfinite(v) for v in self.outcomes.values()):
            raise DecisionError("Scenario outcomes must be finite.")


@dataclass
class DecisionRecord:
    title: str
    objective: str
    owner: str
    alternatives: list[Alternative]
    criteria: list[Criterion]
    budget: float
    status: DecisionStatus = DecisionStatus.DRAFT
    selected_alternative: str | None = None
    rationale: str = ""
    identifier: str = field(default_factory=lambda: str(uuid.uuid4()))
    created_at: str = field(
        default_factory=lambda: datetime.now(timezone.utc).isoformat()
    )
    history: list[dict[str, Any]] = field(default_factory=list)


class DecisionFramework:
    """
    Multi-criteria decision analysis with financial, risk,
    scenario, sensitivity and governance evaluation.
    """

    def __init__(self, decision: DecisionRecord):
        self.decision = decision
        self._validate()

    def _validate(self) -> None:
        d = self.decision

        if not d.title.strip() or not d.objective.strip():
            raise DecisionError("Title and objective are required.")
        if not d.owner.strip():
            raise DecisionError("Decision owner is required.")
        if not math.isfinite(d.budget) or d.budget < 0:
            raise DecisionError("Budget must be nonnegative and finite.")
        if not d.alternatives:
            raise DecisionError("At least one alternative is required.")
        if not d.criteria:
            raise DecisionError("At least one criterion is required.")

        names = [a.name for a in d.alternatives]
        if len(names) != len(set(names)):
            raise DecisionError("Alternative names must be unique.")

        criteria_names = [c.name for c in d.criteria]
        if len(criteria_names) != len(set(criteria_names)):
            raise DecisionError("Criterion names must be unique.")

        if sum(c.weight for c in d.criteria) <= 0:
            raise DecisionError("At least one criterion must have positive weight.")

        for alternative in d.alternatives:
            missing = set(criteria_names) - set(alternative.scores)
            if missing:
                raise DecisionError(
                    f"{alternative.name} is missing scores: {sorted(missing)}"
                )

    def _normalized_scores(self) -> dict[str, dict[str, float]]:
        """Normalize criteria so that higher normalized values are better."""
        result: dict[str, dict[str, float]] = {}

        for criterion in self.decision.criteria:
            values = {
                a.name: a.scores[criterion.name]
                for a in self.decision.alternatives
            }

            low, high = min(values.values()), max(values.values())

            if high == low:
                normalized = {name: 100.0 for name in values}
            elif criterion.maximize:
                normalized = {
                    name: (value - low) / (high - low) * 100
                    for name, value in values.items()
                }
            else:
                normalized = {
                    name: (high - value) / (high - low) * 100
                    for name, value in values.items()
                }

            result[criterion.name] = normalized

        return result

    def evaluate(self) -> list[dict[str, Any]]:
        normalized = self._normalized_scores()
        total_weight = sum(c.weight for c in self.decision.criteria)
        results = []

        for alternative in self.decision.alternatives:
            weighted_score = sum(
                normalized[c.name][alternative.name] * c.weight
                for c in self.decision.criteria
            ) / total_weight

            eligible = (
                alternative.constraints_satisfied
                and alternative.estimated_cost <= self.decision.budget
                and not any(
                    r.level == RiskLevel.CRITICAL
                    for r in alternative.risks
                )
            )

            results.append({
                "alternative": alternative.name,
                "weighted_score": round(weighted_score, 2),
                "estimated_cost": alternative.estimated_cost,
                "estimated_benefit": alternative.estimated_benefit,
                "expected_loss": round(alternative.expected_loss, 2),
                "risk_adjusted_value": round(
                    alternative.risk_adjusted_value, 2
                ),
                "eligible": eligible,
            })

        return sorted(
            results,
            key=lambda x: (
                x["eligible"],
                x["weighted_score"],
                x["risk_adjusted_value"]
            ),
            reverse=True
        )

    def evaluate_scenarios(
        self, scenarios: list[Scenario]
    ) -> dict[str, dict[str, float]]:
        if not scenarios:
            raise DecisionError("At least one scenario is required.")

        probability_sum = sum(s.probability for s in scenarios)
        if not math.isclose(probability_sum, 1.0, abs_tol=1e-9):
            raise DecisionError("Scenario probabilities must sum to 1.")

        alternative_names = {
            a.name for a in self.decision.alternatives
        }

        for scenario in scenarios:
            if set(scenario.outcomes) != alternative_names:
                raise DecisionError(
                    f"Scenario {scenario.name} must contain every alternative."
                )

        results = {}

        for name in alternative_names:
            expected_value = sum(
                s.probability * s.outcomes[name]
                for s in scenarios
            )
            variance = sum(
                s.probability * (s.outcomes[name] - expected_value) ** 2
                for s in scenarios
            )

            results[name] = {
                "expected_value": round(expected_value, 2),
                "standard_deviation": round(math.sqrt(variance), 2),
                "worst_case": min(s.outcomes[name] for s in scenarios),
                "best_case": max(s.outcomes[name] for s in scenarios),
            }

        return results

    def sensitivity_analysis(
        self, criterion_name: str, adjustments: list[float]
    ) -> list[dict[str, Any]]:
        criteria = self.decision.criteria
        target = next(
            (c for c in criteria if c.name == criterion_name), None
        )

        if target is None:
            raise DecisionError("Unknown sensitivity criterion.")

        results = []

        for adjustment in adjustments:
            if not math.isfinite(adjustment) or adjustment < 0:
                raise DecisionError("Adjustments must be finite and nonnegative.")

            adjusted_criteria = [
                Criterion(
                    c.name,
                    c.weight + adjustment if c.name == criterion_name
                    else c.weight,
                    c.maximize
                )
                for c in criteria
            ]

            original = self.decision.criteria
            try:
                self.decision.criteria = adjusted_criteria
                ranking = self.evaluate()
                results.append({
                    "adjustment": adjustment,
                    "winner": next(
                        (
                            r["alternative"] for r in ranking
                            if r["eligible"]
                        ),
                        None
                    ),
                    "ranking": [
                        r["alternative"] for r in ranking
                    ]
                })
            finally:
                self.decision.criteria = original

        return results

    def transition(self, new_status: DecisionStatus, actor: str,
                   rationale: str = "") -> None:
        allowed = {
            DecisionStatus.DRAFT: {
                DecisionStatus.UNDER_REVIEW,
                DecisionStatus.REJECTED
            },
            DecisionStatus.UNDER_REVIEW: {
                DecisionStatus.APPROVED,
                DecisionStatus.REJECTED,
                DecisionStatus.DEFERRED
            },
            DecisionStatus.DEFERRED: {
                DecisionStatus.UNDER_REVIEW,
                DecisionStatus.REJECTED
            },
            DecisionStatus.APPROVED: {
                DecisionStatus.IMPLEMENTED,
                DecisionStatus.DEFERRED
            },
            DecisionStatus.IMPLEMENTED: set(),
            DecisionStatus.REJECTED: {
                DecisionStatus.DRAFT
            }
        }

        if new_status not in allowed[self.decision.status]:
            raise DecisionError(
                f"Invalid transition: {self.decision.status.value} "
                f"to {new_status.value}"
            )

        if not actor.strip():
            raise DecisionError("Transition actor is required.")

        if new_status == DecisionStatus.APPROVED:
            if not self.decision.selected_alternative:
                raise DecisionError("Select an alternative before approval.")

            eligible = {
                r["alternative"]
                for r in self.evaluate()
                if r["eligible"]
            }
            if self.decision.selected_alternative not in eligible:
                raise DecisionError("Selected alternative is not eligible.")

        self.decision.history.append({
            "from": self.decision.status.value,
            "to": new_status.value,
            "actor": actor,
            "rationale": rationale,
            "timestamp": datetime.now(timezone.utc).isoformat()
        })

        self.decision.status = new_status

    def select(self, alternative_name: str, rationale: str) -> None:
        if self.decision.status != DecisionStatus.UNDER_REVIEW:
            raise DecisionError("Selection requires an active review.")

        if not rationale.strip():
            raise DecisionError("Selection rationale is required.")

        eligible = {
            r["alternative"] for r in self.evaluate() if r["eligible"]
        }

        if alternative_name not in eligible:
            raise DecisionError("Alternative is not eligible.")

        self.decision.selected_alternative = alternative_name
        self.decision.rationale = rationale

    def report(self) -> dict[str, Any]:
        return {
            "decision": self.decision.title,
            "identifier": self.decision.identifier,
            "objective": self.decision.objective,
            "owner": self.decision.owner,
            "status": self.decision.status.value,
            "selected_alternative": self.decision.selected_alternative,
            "rationale": self.decision.rationale,
            "evaluation": self.evaluate(),
            "history": self.decision.history
        }

    def export_json(self, destination: str) -> None:
        path = Path(destination)
        if path.suffix.lower() != ".json":
            raise DecisionError("Export destination must be a JSON file.")

        # Prevent accidental disclosure through overly permissive permissions.
        payload = json.dumps(self.report(), indent=2)
        path.write_text(payload + "\n", encoding="utf-8")


def build_example() -> DecisionFramework:
    criteria = [
        Criterion("Strategic Alignment", 0.30),
        Criterion("Financial Return", 0.25),
        Criterion("Implementation Feasibility", 0.20),
        Criterion("Operational Resilience", 0.15),
        Criterion("Regulatory Compliance", 0.10),
    ]

    alternatives = [
        Alternative(
            "Cloud Modernization",
            {
                "Strategic Alignment": 92,
                "Financial Return": 85,
                "Implementation Feasibility": 75,
                "Operational Resilience": 88,
                "Regulatory Compliance": 90,
            },
            estimated_cost=450000,
            estimated_benefit=760000,
            risks=[
                Risk("Migration disruption", 0.20, 100000, RiskLevel.HIGH),
                Risk("Vendor dependency", 0.15, 60000, RiskLevel.MEDIUM),
            ]
        ),
        Alternative(
            "On-Premise Expansion",
            {
                "Strategic Alignment": 75,
                "Financial Return": 65,
                "Implementation Feasibility": 85,
                "Operational Resilience": 78,
                "Regulatory Compliance": 95,
            },
            estimated_cost=350000,
            estimated_benefit=510000,
            risks=[
                Risk("Infrastructure failure", 0.10, 80000, RiskLevel.MEDIUM)
            ]
        ),
        Alternative(
            "Hybrid Infrastructure",
            {
                "Strategic Alignment": 90,
                "Financial Return": 80,
                "Implementation Feasibility": 82,
                "Operational Resilience": 95,
                "Regulatory Compliance": 96,
            },
            estimated_cost=500000,
            estimated_benefit=820000,
            risks=[
                Risk("Integration complexity", 0.15, 70000, RiskLevel.MEDIUM)
            ]
        ),
    ]

    decision = DecisionRecord(
        title="Enterprise Infrastructure Strategy",
        objective="Select an infrastructure strategy for five-year operations.",
        owner="Chief Technology Officer",
        alternatives=alternatives,
        criteria=criteria,
        budget=500000
    )

    return DecisionFramework(decision)


def main() -> None:
    framework = build_example()

    print("\nMULTI-CRITERIA DECISION EVALUATION")
    print("=" * 55)

    for result in framework.evaluate():
        print(
            f"{result['alternative']:<25} "
            f"Score={result['weighted_score']:>6.2f} "
            f"Value={result['risk_adjusted_value']:>10.2f} "
            f"Eligible={result['eligible']}"
        )

    scenarios = [
        Scenario("Optimistic", 0.25, {
            "Cloud Modernization": 450000,
            "On-Premise Expansion": 260000,
            "Hybrid Infrastructure": 480000
        }),
        Scenario("Expected", 0.50, {
            "Cloud Modernization": 300000,
            "On-Premise Expansion": 180000,
            "Hybrid Infrastructure": 350000
        }),
        Scenario("Pessimistic", 0.25, {
            "Cloud Modernization": -100000,
            "On-Premise Expansion": 50000,
            "Hybrid Infrastructure": 100000
        })
    ]

    print("\nSCENARIO ANALYSIS")
    for name, values in framework.evaluate_scenarios(scenarios).items():
        print(name, values)

    print("\nSENSITIVITY ANALYSIS")
    sensitivity = framework.sensitivity_analysis(
        "Financial Return", [0.0, 0.1, 0.2, 0.3]
    )
    for item in sensitivity:
        print(item)

    framework.transition(
        DecisionStatus.UNDER_REVIEW,
        "Strategy Committee",
        "Initial alternatives evaluated."
    )

    eligible = [
        item for item in framework.evaluate() if item["eligible"]
    ]

    if eligible:
        selected = eligible[0]["alternative"]
        framework.select(
            selected,
            "Highest eligible weighted score supported by risk-adjusted analysis."
        )
        framework.transition(
            DecisionStatus.APPROVED,
            "Executive Committee",
            "Decision approved subject to implementation controls."
        )

    print("\nDECISION REPORT")
    print(json.dumps(framework.report(), indent=2))

    try:
        framework.export_json("decision_report.json")
        print("\nReport exported to decision_report.json")
    except (OSError, DecisionError) as error:
        print(f"Export failed: {error}")


if __name__ == "__main__":
    main()
