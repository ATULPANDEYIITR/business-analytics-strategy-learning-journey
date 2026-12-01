#!/usr/bin/env python3
"""
PESTLE Analysis Engine
Political, Economic, Social, Technological, Legal and Environmental Analysis.

Features:
- Structured PESTLE factor management
- Impact and likelihood scoring
- Risk and opportunity classification
- Weighted prioritisation
- SWOT opportunity and threat mapping
- Scenario analysis
- CSV and JSON reporting
- Input validation and automated tests
"""

from __future__ import annotations

import csv
import json
import logging
from dataclasses import asdict, dataclass, field
from datetime import datetime, timezone
from enum import Enum
from pathlib import Path
from typing import Optional


logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s"
)

LOGGER = logging.getLogger("pestle")


class PESTLECategory(str, Enum):
    POLITICAL = "Political"
    ECONOMIC = "Economic"
    SOCIAL = "Social"
    TECHNOLOGICAL = "Technological"
    LEGAL = "Legal"
    ENVIRONMENTAL = "Environmental"


class FactorType(str, Enum):
    OPPORTUNITY = "Opportunity"
    THREAT = "Threat"


class Priority(str, Enum):
    CRITICAL = "Critical"
    HIGH = "High"
    MEDIUM = "Medium"
    LOW = "Low"


@dataclass
class PESTLEFactor:
    factor_id: str
    category: PESTLECategory
    title: str
    description: str
    likelihood: int
    impact: int
    evidence: str
    owner: str
    timeframe: str = "Medium-term"
    mitigation: str = ""
    opportunity: bool = False
    tags: list[str] = field(default_factory=list)
    created_at: str = field(
        default_factory=lambda: datetime.now(timezone.utc).isoformat()
    )

    def __post_init__(self):
        if not self.factor_id.strip():
            raise ValueError("Factor ID cannot be empty.")

        if not self.title.strip():
            raise ValueError("Factor title cannot be empty.")

        if not self.owner.strip():
            raise ValueError("Factor owner cannot be empty.")

        if not 1 <= self.likelihood <= 5:
            raise ValueError("Likelihood must be between 1 and 5.")

        if not 1 <= self.impact <= 5:
            raise ValueError("Impact must be between 1 and 5.")

        if not self.description.strip():
            raise ValueError("Description cannot be empty.")

    @property
    def score(self) -> int:
        return self.likelihood * self.impact

    @property
    def factor_type(self) -> FactorType:
        return (
            FactorType.OPPORTUNITY
            if self.opportunity
            else FactorType.THREAT
        )

    @property
    def priority(self) -> Priority:
        if self.score >= 20:
            return Priority.CRITICAL
        if self.score >= 15:
            return Priority.HIGH
        if self.score >= 8:
            return Priority.MEDIUM
        return Priority.LOW

    def to_dict(self) -> dict:
        result = asdict(self)
        result["category"] = self.category.value
        result["factor_type"] = self.factor_type.value
        result["priority"] = self.priority.value
        result["score"] = self.score
        return result


class PESTLEAnalysis:
    def __init__(
        self,
        organisation: str,
        industry: str,
        country: str
    ):
        if not all(
            value.strip()
            for value in (organisation, industry, country)
        ):
            raise ValueError("Organisation, industry and country are required.")

        self.organisation = organisation
        self.industry = industry
        self.country = country
        self.factors: dict[str, PESTLEFactor] = {}
        self.weights = {
            category: 1.0
            for category in PESTLECategory
        }

    def add_factor(self, factor: PESTLEFactor) -> None:
        if factor.factor_id in self.factors:
            raise ValueError("Duplicate factor ID.")

        self.factors[factor.factor_id] = factor

    def update_factor(
        self,
        factor_id: str,
        **changes
    ) -> None:
        if factor_id not in self.factors:
            raise KeyError("Factor not found.")

        allowed = {
            "title", "description", "likelihood",
            "impact", "evidence", "owner",
            "timeframe", "mitigation", "opportunity",
            "tags"
        }

        if not changes or not set(changes).issubset(allowed):
            raise ValueError("Invalid update fields.")

        current = self.factors[factor_id]
        updated = PESTLEFactor(
            factor_id=current.factor_id,
            category=current.category,
            title=changes.get("title", current.title),
            description=changes.get("description", current.description),
            likelihood=changes.get("likelihood", current.likelihood),
            impact=changes.get("impact", current.impact),
            evidence=changes.get("evidence", current.evidence),
            owner=changes.get("owner", current.owner),
            timeframe=changes.get("timeframe", current.timeframe),
            mitigation=changes.get("mitigation", current.mitigation),
            opportunity=changes.get("opportunity", current.opportunity),
            tags=changes.get("tags", current.tags)
        )

        self.factors[factor_id] = updated

    def remove_factor(self, factor_id: str) -> None:
        if factor_id not in self.factors:
            raise KeyError("Factor not found.")
        del self.factors[factor_id]

    def set_weight(
        self,
        category: PESTLECategory,
        weight: float
    ) -> None:
        if not 0 < weight <= 10:
            raise ValueError("Weight must be greater than 0 and at most 10.")
        self.weights[category] = weight

    def weighted_score(self, factor: PESTLEFactor) -> float:
        return round(
            factor.score * self.weights[factor.category],
            2
        )

    def category_report(self) -> dict:
        report = {}

        for category in PESTLECategory:
            selected = [
                factor for factor in self.factors.values()
                if factor.category == category
            ]

            report[category.value] = {
                "factor_count": len(selected),
                "average_score": round(
                    sum(f.score for f in selected) / len(selected), 2
                ) if selected else 0,
                "threats": sum(not f.opportunity for f in selected),
                "opportunities": sum(f.opportunity for f in selected),
                "weighted_score": round(
                    sum(self.weighted_score(f) for f in selected), 2
                )
            }

        return report

    def ranked_factors(self) -> list[PESTLEFactor]:
        return sorted(
            self.factors.values(),
            key=lambda f: (
                self.weighted_score(f),
                f.score
            ),
            reverse=True
        )

    def risk_register(self) -> list[dict]:
        return [
            factor.to_dict()
            for factor in self.ranked_factors()
            if not factor.opportunity
        ]

    def opportunity_register(self) -> list[dict]:
        return [
            factor.to_dict()
            for factor in self.ranked_factors()
            if factor.opportunity
        ]

    def scenario_analysis(
        self,
        likelihood_adjustment: int = 0,
        impact_adjustment: int = 0
    ) -> list[dict]:
        if not -4 <= likelihood_adjustment <= 4:
            raise ValueError("Invalid likelihood adjustment.")

        if not -4 <= impact_adjustment <= 4:
            raise ValueError("Invalid impact adjustment.")

        results = []

        for factor in self.ranked_factors():
            likelihood = max(
                1, min(5, factor.likelihood + likelihood_adjustment)
            )
            impact = max(
                1, min(5, factor.impact + impact_adjustment)
            )

            results.append({
                "factor_id": factor.factor_id,
                "category": factor.category.value,
                "original_score": factor.score,
                "scenario_score": likelihood * impact,
                "likelihood": likelihood,
                "impact": impact
            })

        return results

    def executive_report(self) -> dict:
        ranked = self.ranked_factors()

        return {
            "organisation": self.organisation,
            "industry": self.industry,
            "country": self.country,
            "generated_at": datetime.now(timezone.utc).isoformat(),
            "total_factors": len(self.factors),
            "category_analysis": self.category_report(),
            "top_factors": [
                factor.to_dict()
                | {"weighted_score": self.weighted_score(factor)}
                for factor in ranked[:5]
            ],
            "critical_factors": [
                f.to_dict()
                for f in ranked
                if f.priority == Priority.CRITICAL
            ],
            "threat_count": len(self.risk_register()),
            "opportunity_count": len(self.opportunity_register())
        }

    def export_json(self, filename: str) -> None:
        path = Path(filename)
        path.parent.mkdir(parents=True, exist_ok=True)

        payload = {
            "organisation": self.organisation,
            "industry": self.industry,
            "country": self.country,
            "weights": {
                category.value: weight
                for category, weight in self.weights.items()
            },
            "factors": [
                f.to_dict() for f in self.factors.values()
            ],
            "report": self.executive_report()
        }

        path.write_text(
            json.dumps(payload, indent=4),
            encoding="utf-8"
        )

    def export_csv(self, filename: str) -> None:
        path = Path(filename)
        path.parent.mkdir(parents=True, exist_ok=True)

        fields = [
            "factor_id", "category", "title",
            "description", "likelihood", "impact",
            "score", "priority", "factor_type",
            "owner", "evidence", "mitigation"
        ]

        with path.open(
            "w",
            newline="",
            encoding="utf-8"
        ) as file:
            writer = csv.DictWriter(file, fieldnames=fields)
            writer.writeheader()

            for factor in self.ranked_factors():
                row = factor.to_dict()
                writer.writerow({
                    field: row.get(field, "")
                    for field in fields
                })


def create_demo_analysis() -> PESTLEAnalysis:
    analysis = PESTLEAnalysis(
        organisation="National Digital Infrastructure Ltd",
        industry="Information Technology",
        country="India"
    )

    examples = [
        PESTLEFactor(
            "P001", PESTLECategory.POLITICAL,
            "Government digital infrastructure policy",
            "Public investment and policy support for digital infrastructure.",
            4, 5, "Government policy monitoring",
            "Policy Research Team",
            mitigation="Monitor policy changes and maintain regulatory engagement."
        ),
        PESTLEFactor(
            "E001", PESTLECategory.ECONOMIC,
            "Interest rate volatility",
            "Changing financing costs may affect capital expenditure.",
            3, 4, "Financial market analysis",
            "Finance Department",
            mitigation="Use scenario-based financial planning."
        ),
        PESTLEFactor(
            "S001", PESTLECategory.SOCIAL,
            "Digital literacy expansion",
            "Increasing digital literacy can expand service adoption.",
            4, 4, "Digital adoption assessment",
            "Market Research Team",
            opportunity=True
        ),
        PESTLEFactor(
            "T001", PESTLECategory.TECHNOLOGICAL,
            "Cybersecurity threat escalation",
            "Sophisticated attacks may disrupt critical systems.",
            5, 5, "Security threat intelligence",
            "Cybersecurity Department",
            mitigation="Implement monitoring, incident response and security testing."
        ),
        PESTLEFactor(
            "L001", PESTLECategory.LEGAL,
            "Data protection compliance",
            "Changes in data protection obligations may require operational changes.",
            4, 5, "Legal compliance assessment",
            "Legal Department",
            mitigation="Maintain data governance and compliance audits."
        ),
        PESTLEFactor(
            "ENV001", PESTLECategory.ENVIRONMENTAL,
            "Energy consumption",
            "Data centre energy requirements may increase operating costs.",
            4, 4, "Energy consumption assessment",
            "Infrastructure Department",
            mitigation="Improve energy efficiency and renewable energy adoption."
        ),
        PESTLEFactor(
            "T002", PESTLECategory.TECHNOLOGICAL,
            "Cloud automation opportunity",
            "Automation can improve infrastructure scalability.",
            4, 4, "Technology assessment",
            "Engineering Department",
            opportunity=True
        )
    ]

    for factor in examples:
        analysis.add_factor(factor)

    analysis.set_weight(PESTLECategory.TECHNOLOGICAL, 1.3)
    analysis.set_weight(PESTLECategory.LEGAL, 1.2)

    return analysis


def run_tests() -> None:
    analysis = create_demo_analysis()

    assert len(analysis.factors) == 7
    assert analysis.factors["T001"].score == 25
    assert analysis.factors["T001"].priority == Priority.CRITICAL
    assert len(analysis.risk_register()) == 5
    assert len(analysis.opportunity_register()) == 2

    try:
        PESTLEFactor(
            "INVALID", PESTLECategory.POLITICAL,
            "Invalid factor", "Test", 6, 3,
            "Test evidence", "Test owner"
        )
    except ValueError:
        pass
    else:
        raise AssertionError("Invalid likelihood was accepted.")

    try:
        analysis.add_factor(analysis.factors["P001"])
    except ValueError:
        pass
    else:
        raise AssertionError("Duplicate factor was accepted.")

    LOGGER.info("All automated tests passed.")


def main() -> None:
    analysis = create_demo_analysis()

    run_tests()

    print("\nPESTLE ANALYSIS")
    print("=" * 65)
    print(f"Organisation: {analysis.organisation}")
    print(f"Industry: {analysis.industry}")
    print(f"Country: {analysis.country}")

    print("\nCATEGORY REPORT")

    for category, data in analysis.category_report().items():
        print(
            f"{category:16} "
            f"Factors={data['factor_count']} "
            f"Average={data['average_score']} "
            f"Threats={data['threats']} "
            f"Opportunities={data['opportunities']}"
        )

    print("\nPRIORITISED FACTORS")

    for factor in analysis.ranked_factors():
        print(
            f"{factor.factor_id} | "
            f"{factor.category.value} | "
            f"{factor.title} | "
            f"Score={factor.score} | "
            f"Priority={factor.priority.value} | "
            f"Type={factor.factor_type.value}"
        )

    print("\nSCENARIO ANALYSIS")
    for scenario in analysis.scenario_analysis(
        likelihood_adjustment=1,
        impact_adjustment=0
    ):
        print(scenario)

    analysis.export_json("output/pestle_report.json")
    analysis.export_csv("output/pestle_factors.csv")

    print("\nReports exported to output/.")


if __name__ == "__main__":
    main()
