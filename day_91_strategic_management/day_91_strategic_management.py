#!/usr/bin/env python3
"""
Strategic Management and Competitive Advantage Engine

Models:
- Strategic vision, mission and objectives
- PESTEL environmental analysis
- SWOT analysis
- Porter's Five Forces
- Resource-based view and VRIO analysis
- Porter's generic competitive strategies
- Strategic alternatives and evaluation
- Strategy selection and implementation
- KPIs, strategic initiatives and performance monitoring
- Risk assessment and strategic adaptation

Python 3.10+
Standard-library only.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from enum import Enum
from typing import Optional
from collections import defaultdict
import json
import logging
import statistics
import unittest


logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s"
)

logger = logging.getLogger("strategic_management")


# ============================================================
# ENUMERATIONS
# ============================================================

class StrategicPosition(Enum):
    COST_LEADERSHIP = "Cost Leadership"
    DIFFERENTIATION = "Differentiation"
    FOCUS = "Focus"
    HYBRID = "Hybrid"


class StrategicStatus(Enum):
    PROPOSED = "Proposed"
    APPROVED = "Approved"
    IMPLEMENTING = "Implementing"
    COMPLETED = "Completed"
    SUSPENDED = "Suspended"


class RiskLevel(Enum):
    LOW = "Low"
    MEDIUM = "Medium"
    HIGH = "High"
    CRITICAL = "Critical"


class FactorCategory(Enum):
    POLITICAL = "Political"
    ECONOMIC = "Economic"
    SOCIAL = "Social"
    TECHNOLOGICAL = "Technological"
    ENVIRONMENTAL = "Environmental"
    LEGAL = "Legal"


class SWOTCategory(Enum):
    STRENGTH = "Strength"
    WEAKNESS = "Weakness"
    OPPORTUNITY = "Opportunity"
    THREAT = "Threat"


# ============================================================
# DOMAIN EXCEPTIONS
# ============================================================

class StrategyError(Exception):
    """Base exception for strategic management operations."""


class ValidationError(StrategyError):
    """Raised when strategic information is invalid."""


class StrategyConflictError(StrategyError):
    """Raised when strategic decisions conflict."""


# ============================================================
# VALIDATION
# ============================================================

def validate_text(value: str, field_name: str) -> str:
    if not isinstance(value, str) or not value.strip():
        raise ValidationError(f"{field_name} cannot be empty.")
    return value.strip()


def validate_score(value: float, field_name: str) -> float:
    if not isinstance(value, (int, float)) or isinstance(value, bool):
        raise ValidationError(f"{field_name} must be numeric.")

    if not 0 <= value <= 10:
        raise ValidationError(f"{field_name} must be between 0 and 10.")

    return float(value)


def validate_weight(value: float) -> float:
    if not 0 <= value <= 1:
        raise ValidationError("Weight must be between 0 and 1.")
    return float(value)


# ============================================================
# ORGANIZATIONAL STRATEGY
# ============================================================

@dataclass
class Organization:
    name: str
    industry: str
    vision: str
    mission: str
    strategic_objectives: list[str]
    resources: dict[str, float] = field(default_factory=dict)

    def __post_init__(self):
        self.name = validate_text(self.name, "Organization name")
        self.industry = validate_text(self.industry, "Industry")
        self.vision = validate_text(self.vision, "Vision")
        self.mission = validate_text(self.mission, "Mission")

        if not self.strategic_objectives:
            raise ValidationError("At least one strategic objective is required.")

        for resource, value in self.resources.items():
            validate_text(resource, "Resource name")
            validate_score(value, "Resource capability")


# ============================================================
# PESTEL ANALYSIS
# ============================================================

@dataclass
class PESTELFactor:
    name: str
    category: FactorCategory
    impact: float
    probability: float
    description: str

    def __post_init__(self):
        self.name = validate_text(self.name, "Factor name")
        self.description = validate_text(self.description, "Description")
        self.impact = validate_score(self.impact, "Impact")
        self.probability = validate_score(
            self.probability, "Probability"
        )

    @property
    def exposure(self) -> float:
        return self.impact * self.probability / 10


class PESTELAnalysis:
    def __init__(self):
        self.factors: list[PESTELFactor] = []

    def add_factor(self, factor: PESTELFactor):
        self.factors.append(factor)

    def evaluate(self) -> dict[str, float]:
        results = defaultdict(list)

        for factor in self.factors:
            results[factor.category.value].append(factor.exposure)

        return {
            category: round(statistics.mean(values), 2)
            for category, values in results.items()
        }

    def high_exposure_factors(self, threshold: float = 6.0):
        validate_score(threshold, "Exposure threshold")

        return sorted(
            [
                factor for factor in self.factors
                if factor.exposure >= threshold
            ],
            key=lambda factor: factor.exposure,
            reverse=True
        )


# ============================================================
# SWOT ANALYSIS
# ============================================================

@dataclass
class SWOTFactor:
    description: str
    category: SWOTCategory
    importance: float

    def __post_init__(self):
        self.description = validate_text(
            self.description, "SWOT description"
        )
        self.importance = validate_score(
            self.importance, "SWOT importance"
        )


class SWOTAnalysis:
    def __init__(self):
        self.factors: list[SWOTFactor] = []

    def add(self, factor: SWOTFactor):
        self.factors.append(factor)

    def report(self) -> dict[str, list[dict]]:
        result = {}

        for category in SWOTCategory:
            result[category.value] = [
                {
                    "description": factor.description,
                    "importance": factor.importance
                }
                for factor in self.factors
                if factor.category == category
            ]

        return result

    def weighted_balance(self) -> float:
        internal_strength = sum(
            f.importance for f in self.factors
            if f.category == SWOTCategory.STRENGTH
        )

        internal_weakness = sum(
            f.importance for f in self.factors
            if f.category == SWOTCategory.WEAKNESS
        )

        external_opportunity = sum(
            f.importance for f in self.factors
            if f.category == SWOTCategory.OPPORTUNITY
        )

        external_threat = sum(
            f.importance for f in self.factors
            if f.category == SWOTCategory.THREAT
        )

        return round(
            internal_strength - internal_weakness
            + external_opportunity - external_threat,
            2
        )


# ============================================================
# PORTER'S FIVE FORCES
# ============================================================

@dataclass
class CompetitiveForce:
    name: str
    intensity: float
    explanation: str

    def __post_init__(self):
        self.name = validate_text(self.name, "Force name")
        self.explanation = validate_text(
            self.explanation, "Force explanation"
        )
        self.intensity = validate_score(
            self.intensity, "Force intensity"
        )


class FiveForcesAnalysis:
    REQUIRED_FORCES = {
        "Competitive Rivalry",
        "Threat of New Entrants",
        "Threat of Substitutes",
        "Buyer Bargaining Power",
        "Supplier Bargaining Power"
    }

    def __init__(self):
        self.forces: dict[str, CompetitiveForce] = {}

    def add_force(self, force: CompetitiveForce):
        if force.name not in self.REQUIRED_FORCES:
            raise ValidationError(
                f"Unknown competitive force: {force.name}"
            )

        self.forces[force.name] = force

    def evaluate(self) -> dict:
        missing = self.REQUIRED_FORCES - self.forces.keys()

        if missing:
            raise ValidationError(
                f"Missing competitive forces: {sorted(missing)}"
            )

        average = statistics.mean(
            force.intensity for force in self.forces.values()
        )

        return {
            "average_intensity": round(average, 2),
            "industry_attractiveness": round(10 - average, 2),
            "forces": {
                name: force.intensity
                for name, force in self.forces.items()
            }
        }


# ============================================================
# VRIO RESOURCE-BASED ANALYSIS
# ============================================================

@dataclass
class Resource:
    name: str
    valuable: bool
    rare: bool
    inimitable: bool
    organized: bool

    def __post_init__(self):
        self.name = validate_text(self.name, "Resource name")

    @property
    def competitive_implication(self) -> str:
        if not self.valuable:
            return "Competitive Disadvantage"

        if not self.rare:
            return "Competitive Parity"

        if not self.inimitable:
            return "Temporary Competitive Advantage"

        if not self.organized:
            return "Unused Competitive Potential"

        return "Sustained Competitive Advantage"


class VRIOAnalysis:
    def __init__(self):
        self.resources: list[Resource] = []

    def add(self, resource: Resource):
        self.resources.append(resource)

    def evaluate(self) -> list[dict]:
        return [
            {
                "resource": resource.name,
                "valuable": resource.valuable,
                "rare": resource.rare,
                "inimitable": resource.inimitable,
                "organized": resource.organized,
                "result": resource.competitive_implication
            }
            for resource in self.resources
        ]

    def sustained_advantages(self) -> list[str]:
        return [
            resource.name
            for resource in self.resources
            if resource.competitive_implication
            == "Sustained Competitive Advantage"
        ]


# ============================================================
# STRATEGIC ALTERNATIVES
# ============================================================

@dataclass
class StrategicAlternative:
    name: str
    position: StrategicPosition
    market_fit: float
    financial_return: float
    implementation_feasibility: float
    competitive_strength: float
    risk: float

    def __post_init__(self):
        self.name = validate_text(self.name, "Alternative name")

        for attribute in (
            "market_fit",
            "financial_return",
            "implementation_feasibility",
            "competitive_strength",
            "risk"
        ):
            setattr(
                self,
                attribute,
                validate_score(getattr(self, attribute), attribute)
            )

    def weighted_score(self) -> float:
        benefits = (
            self.market_fit * 0.25
            + self.financial_return * 0.25
            + self.implementation_feasibility * 0.20
            + self.competitive_strength * 0.30
        )

        return round(benefits - self.risk * 0.15, 2)


class StrategyEvaluator:
    def rank(
        self,
        alternatives: list[StrategicAlternative]
    ) -> list[StrategicAlternative]:

        if not alternatives:
            raise ValidationError("No strategic alternatives supplied.")

        return sorted(
            alternatives,
            key=lambda item: item.weighted_score(),
            reverse=True
        )

    def select(
        self,
        alternatives: list[StrategicAlternative],
        minimum_score: float = 3.0
    ) -> StrategicAlternative:

        ranked = self.rank(alternatives)

        eligible = [
            item for item in ranked
            if item.weighted_score() >= minimum_score
        ]

        if not eligible:
            raise StrategyConflictError(
                "No alternative meets the minimum strategic score."
            )

        return eligible[0]


# ============================================================
# STRATEGIC INITIATIVE MANAGEMENT
# ============================================================

@dataclass
class StrategicInitiative:
    initiative_id: str
    name: str
    objective: str
    owner: str
    budget: float
    status: StrategicStatus = StrategicStatus.PROPOSED
    actual_spending: float = 0.0

    def __post_init__(self):
        self.initiative_id = validate_text(
            self.initiative_id, "Initiative ID"
        )
        self.name = validate_text(self.name, "Initiative name")
        self.objective = validate_text(
            self.objective, "Objective"
        )
        self.owner = validate_text(self.owner, "Owner")

        if self.budget <= 0:
            raise ValidationError("Budget must be positive.")

        if self.actual_spending < 0:
            raise ValidationError("Spending cannot be negative.")

    def transition(self, new_status: StrategicStatus):
        allowed = {
            StrategicStatus.PROPOSED: {
                StrategicStatus.APPROVED,
                StrategicStatus.SUSPENDED
            },
            StrategicStatus.APPROVED: {
                StrategicStatus.IMPLEMENTING,
                StrategicStatus.SUSPENDED
            },
            StrategicStatus.IMPLEMENTING: {
                StrategicStatus.COMPLETED,
                StrategicStatus.SUSPENDED
            },
            StrategicStatus.SUSPENDED: {
                StrategicStatus.APPROVED,
                StrategicStatus.IMPLEMENTING
            },
            StrategicStatus.COMPLETED: set()
        }

        if new_status not in allowed[self.status]:
            raise StrategyConflictError(
                f"Invalid transition: {self.status.value} "
                f"to {new_status.value}"
            )

        self.status = new_status

    def record_spending(self, amount: float):
        if amount <= 0:
            raise ValidationError("Spending must be positive.")

        if self.actual_spending + amount > self.budget:
            raise StrategyConflictError(
                "Spending exceeds approved initiative budget."
            )

        self.actual_spending += amount


# ============================================================
# STRATEGIC KPI MANAGEMENT
# ============================================================

@dataclass
class StrategicKPI:
    name: str
    target: float
    actual: float
    higher_is_better: bool = True

    def __post_init__(self):
        self.name = validate_text(self.name, "KPI name")

        if self.target <= 0:
            raise ValidationError("KPI target must be positive.")

        if self.actual < 0:
            raise ValidationError("KPI actual cannot be negative.")

    @property
    def achievement(self) -> float:
        return round(
            self.actual / self.target * 100, 2
        )

    @property
    def performance_status(self) -> str:
        achieved = (
            self.actual >= self.target
            if self.higher_is_better
            else self.actual <= self.target
        )

        return "On Target" if achieved else "Below Target"


class PerformanceDashboard:
    def __init__(self):
        self.kpis: dict[str, StrategicKPI] = {}

    def register(self, kpi: StrategicKPI):
        if kpi.name in self.kpis:
            raise StrategyConflictError("Duplicate KPI name.")

        self.kpis[kpi.name] = kpi

    def report(self) -> list[dict]:
        return [
            {
                "name": kpi.name,
                "target": kpi.target,
                "actual": kpi.actual,
                "achievement_percent": kpi.achievement,
                "status": kpi.performance_status
            }
            for kpi in self.kpis.values()
        ]


# ============================================================
# STRATEGIC RISK MANAGEMENT
# ============================================================

@dataclass
class StrategicRisk:
    name: str
    probability: float
    impact: float
    mitigation: str

    def __post_init__(self):
        self.name = validate_text(self.name, "Risk name")
        self.mitigation = validate_text(
            self.mitigation, "Mitigation"
        )
        self.probability = validate_score(
            self.probability, "Probability"
        )
        self.impact = validate_score(self.impact, "Impact")

    @property
    def risk_score(self) -> float:
        return round(
            self.probability * self.impact / 10, 2
        )

    @property
    def level(self) -> RiskLevel:
        if self.risk_score >= 8:
            return RiskLevel.CRITICAL
        if self.risk_score >= 6:
            return RiskLevel.HIGH
        if self.risk_score >= 3:
            return RiskLevel.MEDIUM
        return RiskLevel.LOW


# ============================================================
# INTEGRATED STRATEGIC MANAGEMENT SYSTEM
# ============================================================

class StrategicManagementSystem:

    def __init__(self, organization: Organization):
        self.organization = organization
        self.pestel = PESTELAnalysis()
        self.swot = SWOTAnalysis()
        self.five_forces = FiveForcesAnalysis()
        self.vrio = VRIOAnalysis()
        self.evaluator = StrategyEvaluator()
        self.dashboard = PerformanceDashboard()

        self.alternatives: list[StrategicAlternative] = []
        self.initiatives: dict[str, StrategicInitiative] = {}
        self.risks: list[StrategicRisk] = []
        self.selected_strategy: Optional[
            StrategicAlternative
        ] = None

    def add_alternative(self, alternative):
        self.alternatives.append(alternative)

    def add_initiative(self, initiative):
        if initiative.initiative_id in self.initiatives:
            raise StrategyConflictError(
                "Initiative ID already exists."
            )

        self.initiatives[initiative.initiative_id] = initiative

    def add_risk(self, risk):
        self.risks.append(risk)

    def formulate_strategy(self):
        self.selected_strategy = self.evaluator.select(
            self.alternatives
        )

        logger.info(
            "Selected strategy: %s",
            self.selected_strategy.name
        )

        return self.selected_strategy

    def executive_report(self) -> dict:
        if self.selected_strategy is None:
            raise StrategyConflictError(
                "Strategy has not been selected."
            )

        return {
            "organization": self.organization.name,
            "industry": self.organization.industry,
            "vision": self.organization.vision,
            "mission": self.organization.mission,
            "objectives": self.organization.strategic_objectives,
            "selected_strategy": {
                "name": self.selected_strategy.name,
                "position": self.selected_strategy.position.value,
                "score": self.selected_strategy.weighted_score()
            },
            "pestel": self.pestel.evaluate(),
            "swot": self.swot.report(),
            "five_forces": self.five_forces.evaluate(),
            "vrio": self.vrio.evaluate(),
            "kpis": self.dashboard.report(),
            "risks": [
                {
                    "name": risk.name,
                    "score": risk.risk_score,
                    "level": risk.level.value,
                    "mitigation": risk.mitigation
                }
                for risk in self.risks
            ],
            "initiatives": [
                {
                    "id": item.initiative_id,
                    "name": item.name,
                    "status": item.status.value,
                    "budget": item.budget,
                    "spending": item.actual_spending
                }
                for item in self.initiatives.values()
            ]
        }


# ============================================================
# REALISTIC BUSINESS SCENARIO
# ============================================================

def build_demo() -> StrategicManagementSystem:

    organization = Organization(
        name="Apex Digital Systems",
        industry="Enterprise Technology",
        vision="Become a trusted provider of enterprise technology.",
        mission="Deliver secure, efficient and scalable digital services.",
        strategic_objectives=[
            "Increase market share",
            "Improve operating profitability",
            "Develop differentiated technology capabilities",
            "Improve customer retention"
        ],
        resources={
            "Technical expertise": 8.5,
            "Brand reputation": 7.0,
            "Financial capacity": 7.5,
            "Distribution network": 6.5
        }
    )

    system = StrategicManagementSystem(organization)

    # PESTEL
    system.pestel.add_factor(
        PESTELFactor(
            "Data protection regulation",
            FactorCategory.LEGAL,
            8,
            9,
            "New regulatory obligations affect enterprise technology."
        )
    )

    system.pestel.add_factor(
        PESTELFactor(
            "Cloud technology adoption",
            FactorCategory.TECHNOLOGICAL,
            9,
            8,
            "Enterprise demand for scalable cloud infrastructure."
        )
    )

    system.pestel.add_factor(
        PESTELFactor(
            "Economic uncertainty",
            FactorCategory.ECONOMIC,
            7,
            6,
            "Reduced technology expenditure may affect demand."
        )
    )

    # SWOT
    system.swot.add(
        SWOTFactor(
            "Experienced engineering workforce",
            SWOTCategory.STRENGTH,
            9
        )
    )

    system.swot.add(
        SWOTFactor(
            "Limited international distribution",
            SWOTCategory.WEAKNESS,
            6
        )
    )

    system.swot.add(
        SWOTFactor(
            "Increasing cloud adoption",
            SWOTCategory.OPPORTUNITY,
            9
        )
    )

    system.swot.add(
        SWOTFactor(
            "Aggressive global competitors",
            SWOTCategory.THREAT,
            8
        )
    )

    # Five Forces
    force_values = [
        ("Competitive Rivalry", 8),
        ("Threat of New Entrants", 5),
        ("Threat of Substitutes", 6),
        ("Buyer Bargaining Power", 7),
        ("Supplier Bargaining Power", 5)
    ]

    for name, intensity in force_values:
        system.five_forces.add_force(
            CompetitiveForce(
                name,
                intensity,
                f"Assessment of {name.lower()} in the industry."
            )
        )

    # VRIO
    system.vrio.add(
        Resource(
            "Proprietary cybersecurity platform",
            True, True, True, True
        )
    )

    system.vrio.add(
        Resource(
            "Standard office infrastructure",
            True, False, False, True
        )
    )

    system.vrio.add(
        Resource(
            "Specialized engineering knowledge",
            True, True, True, False
        )
    )

    # Strategic alternatives
    alternatives = [
        StrategicAlternative(
            "Enterprise Differentiation",
            StrategicPosition.DIFFERENTIATION,
            9, 8, 8, 9, 3
        ),
        StrategicAlternative(
            "Low-Cost Market Expansion",
            StrategicPosition.COST_LEADERSHIP,
            7, 9, 7, 6, 5
        ),
        StrategicAlternative(
            "Specialized Cybersecurity Focus",
            StrategicPosition.FOCUS,
            9, 8, 9, 9, 2
        ),
        StrategicAlternative(
            "Hybrid Digital Strategy",
            StrategicPosition.HYBRID,
            8, 8, 7, 8, 4
        )
    ]

    for alternative in alternatives:
        system.add_alternative(alternative)

    # Initiatives
    initiative = StrategicInitiative(
        "STR-001",
        "Enterprise Cybersecurity Expansion",
        "Increase enterprise cybersecurity market share.",
        "Chief Strategy Officer",
        500000
    )

    initiative.transition(StrategicStatus.APPROVED)
    initiative.transition(StrategicStatus.IMPLEMENTING)
    initiative.record_spending(125000)

    system.add_initiative(initiative)

    # KPIs
    system.dashboard.register(
        StrategicKPI(
            "Market Share Growth",
            15,
            11
        )
    )

    system.dashboard.register(
        StrategicKPI(
            "Customer Retention",
            95,
            97
        )
    )

    system.dashboard.register(
        StrategicKPI(
            "Operating Cost Reduction",
            10,
            7,
            higher_is_better=False
        )
    )

    # Risks
    system.add_risk(
        StrategicRisk(
            "Cybersecurity regulatory exposure",
            8,
            9,
            "Strengthen compliance monitoring and security controls."
        )
    )

    system.add_risk(
        StrategicRisk(
            "Competitor price pressure",
            7,
            6,
            "Differentiate through service quality and innovation."
        )
    )

    system.formulate_strategy()

    return system


# ============================================================
# UNIT TESTS
# ============================================================

class StrategicManagementTests(unittest.TestCase):

    def test_vrio_sustained_advantage(self):
        resource = Resource(
            "Proprietary algorithm",
            True, True, True, True
        )

        self.assertEqual(
            resource.competitive_implication,
            "Sustained Competitive Advantage"
        )

    def test_invalid_score(self):
        with self.assertRaises(ValidationError):
            validate_score(11, "Score")

    def test_budget_control(self):
        initiative = StrategicInitiative(
            "T1", "Expansion", "Growth", "Manager", 1000
        )

        with self.assertRaises(StrategyConflictError):
            initiative.record_spending(1001)

    def test_invalid_transition(self):
        initiative = StrategicInitiative(
            "T2", "Research", "Innovation", "Manager", 1000
        )

        with self.assertRaises(StrategyConflictError):
            initiative.transition(StrategicStatus.COMPLETED)

    def test_competitive_force_validation(self):
        analysis = FiveForcesAnalysis()

        with self.assertRaises(ValidationError):
            analysis.evaluate()

    def test_risk_calculation(self):
        risk = StrategicRisk(
            "Market risk", 8, 9, "Diversify customers."
        )

        self.assertEqual(risk.risk_score, 7.2)
        self.assertEqual(risk.level, RiskLevel.HIGH)

    def test_strategy_selection(self):
        alternative = StrategicAlternative(
            "Focused differentiation",
            StrategicPosition.FOCUS,
            9, 8, 9, 9, 2
        )

        evaluator = StrategyEvaluator()

        self.assertEqual(
            evaluator.select([alternative]),
            alternative
        )


# ============================================================
# APPLICATION ENTRY POINT
# ============================================================

def main():
    system = build_demo()

    print("\nSTRATEGIC MANAGEMENT REPORT")
    print("=" * 65)

    print(json.dumps(
        system.executive_report(),
        indent=4
    ))

    print("\nSTRATEGIC ALTERNATIVE RANKING")
    print("=" * 65)

    for rank, alternative in enumerate(
        system.evaluator.rank(system.alternatives),
        start=1
    ):
        print(
            f"{rank}. {alternative.name}: "
            f"{alternative.weighted_score()}"
        )

    print("\nSUSTAINED COMPETITIVE ADVANTAGES")
    print("=" * 65)

    for resource in system.vrio.sustained_advantages():
        print(f"- {resource}")

    print("\nRISK REGISTER")
    print("=" * 65)

    for risk in system.risks:
        print(
            f"{risk.name}: {risk.risk_score} "
            f"({risk.level.value})"
        )

    print("\nUNIT TESTS")
    unittest.main(argv=["strategic_management"], exit=False)


if __name__ == "__main__":
    main()
