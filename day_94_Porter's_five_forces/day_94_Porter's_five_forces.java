import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.stream.Collectors;

/*
 * Porter's Five Forces
 *
 * Enterprise Industry Strategy and Governance System
 *
 * Java 17
 *
 * Features:
 * - Immutable domain records
 * - Explicit competitive-force modeling
 * - Evidence quality validation
 * - Reviewer-independent assessment policies
 * - Industry assessment services
 * - Strategic scenario analysis
 * - Change management
 * - Industry attractiveness reporting
 * - Enterprise validation and exception handling
 */

public class PortersFiveForces {

    enum Force {
        COMPETITIVE_RIVALRY,
        NEW_ENTRANTS,
        SUPPLIER_POWER,
        BUYER_POWER,
        SUBSTITUTES
    }

    enum EvidenceQuality {
        LOW,
        MEDIUM,
        HIGH
    }

    enum PressureLevel {
        LOW,
        MODERATE,
        HIGH,
        VERY_HIGH
    }

    enum Attractiveness {
        HIGHLY_ATTRACTIVE,
        MODERATELY_ATTRACTIVE,
        CHALLENGING,
        HIGHLY_CHALLENGING
    }

    static class DomainException extends RuntimeException {
        DomainException(String message) {
            super(message);
        }
    }

    record Evidence(
        String id,
        String source,
        String observation,
        EvidenceQuality quality,
        Instant observedAt
    ) {
        Evidence {
            Objects.requireNonNull(id);
            Objects.requireNonNull(source);
            Objects.requireNonNull(observation);
            Objects.requireNonNull(quality);
            Objects.requireNonNull(observedAt);

            if (id.isBlank() || source.isBlank() || observation.isBlank()) {
                throw new DomainException("Invalid evidence record.");
            }
        }
    }

    record ForceAssessment(
        Force force,
        double score,
        double weight,
        List<String> indicators,
        List<Evidence> evidence,
        String strategicResponse
    ) {
        ForceAssessment {
            Objects.requireNonNull(force);
            Objects.requireNonNull(indicators);
            Objects.requireNonNull(evidence);
            Objects.requireNonNull(strategicResponse);

            if (!Double.isFinite(score) || score < 0 || score > 10) {
                throw new DomainException("Force score must be between 0 and 10.");
            }

            if (!Double.isFinite(weight) || weight <= 0 || weight > 1) {
                throw new DomainException("Invalid force weight.");
            }

            if (indicators.isEmpty()) {
                throw new DomainException("Assessment requires indicators.");
            }

            indicators = List.copyOf(indicators);
            evidence = List.copyOf(evidence);
        }

        double contribution() {
            return score * weight;
        }

        PressureLevel pressureLevel() {
            if (score < 2.5) return PressureLevel.LOW;
            if (score < 5) return PressureLevel.MODERATE;
            if (score < 7.5) return PressureLevel.HIGH;

            return PressureLevel.VERY_HIGH;
        }

        ForceAssessment withScore(double newScore) {
            return new ForceAssessment(
                force,
                newScore,
                weight,
                indicators,
                evidence,
                strategicResponse
            );
        }
    }

    record IndustryProfile(
        String id,
        String name,
        String geography,
        String period,
        double marketSize,
        double growthRate,
        Map<Force, ForceAssessment> assessments
    ) {
        IndustryProfile {
            Objects.requireNonNull(id);
            Objects.requireNonNull(name);
            Objects.requireNonNull(geography);
            Objects.requireNonNull(period);
            Objects.requireNonNull(assessments);

            if (id.isBlank() || name.isBlank() ||
                geography.isBlank() || period.isBlank()) {
                throw new DomainException("Industry metadata is incomplete.");
            }

            if (!Double.isFinite(marketSize) || marketSize < 0) {
                throw new DomainException("Invalid market size.");
            }

            if (!Double.isFinite(growthRate) ||
                growthRate < -100 || growthRate > 1000) {
                throw new DomainException("Invalid growth rate.");
            }

            EnumMap<Force, ForceAssessment> copy =
                new EnumMap<>(Force.class);

            copy.putAll(assessments);

            if (copy.size() != 5 ||
                !copy.keySet().equals(Set.of(Force.values()))) {
                throw new DomainException(
                    "Exactly five distinct force assessments are required."
                );
            }

            double totalWeight = copy.values()
                .stream()
                .mapToDouble(ForceAssessment::weight)
                .sum();

            if (Math.abs(totalWeight - 1.0) > 0.000001) {
                throw new DomainException("Force weights must total 1.");
            }

            assessments = Map.copyOf(copy);
        }

        double competitivePressure() {
            return assessments.values()
                .stream()
                .mapToDouble(ForceAssessment::contribution)
                .sum();
        }

        double attractivenessScore() {
            return 10.0 - competitivePressure();
        }

        Attractiveness attractiveness() {
            double score = attractivenessScore();

            if (score >= 7.5) return Attractiveness.HIGHLY_ATTRACTIVE;
            if (score >= 5) return Attractiveness.MODERATELY_ATTRACTIVE;
            if (score >= 2.5) return Attractiveness.CHALLENGING;

            return Attractiveness.HIGHLY_CHALLENGING;
        }

        ForceAssessment strongestForce() {
            return assessments.values()
                .stream()
                .max(Comparator.comparingDouble(ForceAssessment::score))
                .orElseThrow();
        }

        ForceAssessment weakestForce() {
            return assessments.values()
                .stream()
                .min(Comparator.comparingDouble(ForceAssessment::score))
                .orElseThrow();
        }

        IndustryProfile updateForce(Force force, double score) {
            if (!assessments.containsKey(force)) {
                throw new DomainException("Unknown force.");
            }

            EnumMap<Force, ForceAssessment> updated =
                new EnumMap<>(Force.class);

            updated.putAll(assessments);
            updated.put(force, updated.get(force).withScore(score));

            return new IndustryProfile(
                id,
                name,
                geography,
                period,
                marketSize,
                growthRate,
                updated
            );
        }
    }

    interface AnalysisPolicy {
        void validate(IndustryProfile industry);
    }

    static class EnterpriseAnalysisPolicy implements AnalysisPolicy {

        @Override
        public void validate(IndustryProfile industry) {
            if (industry.assessments().values().stream()
                .anyMatch(a -> a.evidence().isEmpty())) {
                throw new DomainException(
                    "Every force requires supporting evidence."
                );
            }

            Set<String> evidenceIds = new HashSet<>();

            for (ForceAssessment assessment :
                 industry.assessments().values()) {

                for (Evidence evidence : assessment.evidence()) {
                    if (!evidenceIds.add(evidence.id())) {
                        throw new DomainException(
                            "Duplicate evidence identifier: " + evidence.id()
                        );
                    }
                }
            }
        }
    }

    static class IndustryAnalysisService {

        private final AnalysisPolicy policy;

        IndustryAnalysisService(AnalysisPolicy policy) {
            this.policy = Objects.requireNonNull(policy);
        }

        IndustryProfile approveForReporting(IndustryProfile industry) {
            policy.validate(industry);
            return industry;
        }

        void printReport(IndustryProfile industry) {
            policy.validate(industry);

            System.out.println("\n======================================");
            System.out.println("PORTER'S FIVE FORCES ANALYSIS");
            System.out.println("======================================");

            System.out.println("Industry: " + industry.name());
            System.out.println("Geography: " + industry.geography());
            System.out.println("Period: " + industry.period());

            System.out.printf(
                "Market size: $%,.2f%n",
                industry.marketSize()
            );

            System.out.printf(
                "Growth rate: %.2f%%%n",
                industry.growthRate()
            );

            System.out.printf(
                "Competitive pressure: %.2f/10%n",
                industry.competitivePressure()
            );

            System.out.printf(
                "Attractiveness score: %.2f/10%n",
                industry.attractivenessScore()
            );

            System.out.println(
                "Classification: " + industry.attractiveness()
            );

            System.out.println("\nFORCE ASSESSMENTS");

            industry.assessments().values()
                .stream()
                .sorted(
                    Comparator.comparingDouble(ForceAssessment::score)
                        .reversed()
                )
                .forEach(this::printAssessment);

            System.out.println(
                "\nStrongest force: " + industry.strongestForce().force()
            );

            System.out.println(
                "Weakest force: " + industry.weakestForce().force()
            );
        }

        private void printAssessment(ForceAssessment assessment) {
            System.out.println("\n" + assessment.force());
            System.out.printf("Score: %.2f/10%n", assessment.score());
            System.out.printf("Weight: %.0f%%%n", assessment.weight() * 100);
            System.out.println("Pressure: " + assessment.pressureLevel());

            System.out.println("Indicators:");

            assessment.indicators().forEach(
                indicator -> System.out.println(" - " + indicator)
            );

            System.out.println(
                "Evidence records: " + assessment.evidence().size()
            );

            System.out.println(
                "Strategic response: " + assessment.strategicResponse()
            );
        }
    }

    static class ScenarioService {

        Map<Force, Double> simulate(
            IndustryProfile industry,
            Map<Force, Double> adjustments
        ) {
            EnumMap<Force, Double> results = new EnumMap<>(Force.class);

            for (ForceAssessment assessment :
                 industry.assessments().values()) {

                double adjustment = adjustments.getOrDefault(
                    assessment.force(),
                    0.0
                );

                if (!Double.isFinite(adjustment) ||
                    adjustment < -10 || adjustment > 10) {
                    throw new DomainException("Invalid scenario adjustment.");
                }

                double newScore = Math.max(
                    0,
                    Math.min(10, assessment.score() + adjustment)
                );

                results.put(assessment.force(), newScore);
            }

            return Map.copyOf(results);
        }

        double calculatePressure(
            IndustryProfile industry,
            Map<Force, Double> scenarioScores
        ) {
            return industry.assessments().values()
                .stream()
                .mapToDouble(assessment ->
                    scenarioScores.get(assessment.force())
                        * assessment.weight()
                )
                .sum();
        }
    }

    static class ChangeManagementService {

        private IndustryProfile current;
        private final List<String> auditLog = new ArrayList<>();

        ChangeManagementService(IndustryProfile initial) {
            current = Objects.requireNonNull(initial);
        }

        synchronized void update(
            Force force,
            double score,
            String reason
        ) {
            if (reason == null || reason.isBlank()) {
                throw new DomainException(
                    "A reason is required for an assessment change."
                );
            }

            double previous = current.assessments().get(force).score();

            IndustryProfile updated = current.updateForce(force, score);

            // Publish state only after validation succeeds.
            current = updated;

            auditLog.add(
                Instant.now() + " | " +
                force + " | " +
                previous + " -> " +
                score + " | " +
                reason
            );
        }

        synchronized IndustryProfile current() {
            return current;
        }

        synchronized List<String> auditLog() {
            return List.copyOf(auditLog);
        }
    }

    static Evidence evidence(
        String id,
        String source,
        String observation,
        EvidenceQuality quality
    ) {
        return new Evidence(
            id,
            source,
            observation,
            quality,
            Instant.now()
        );
    }

    static IndustryProfile createIndustry() {
        EnumMap<Force, ForceAssessment> assessments =
            new EnumMap<>(Force.class);

        assessments.put(
            Force.COMPETITIVE_RIVALRY,
            new ForceAssessment(
                Force.COMPETITIVE_RIVALRY,
                8.5,
                0.25,
                List.of(
                    "Price competition",
                    "Market concentration",
                    "Innovation investment",
                    "Customer acquisition costs"
                ),
                List.of(
                    evidence(
                        "EV-001",
                        "Market research",
                        "Hyperscale providers compete across cloud services.",
                        EvidenceQuality.HIGH
                    )
                ),
                "Improve service differentiation and retention."
            )
        );

        assessments.put(
            Force.NEW_ENTRANTS,
            new ForceAssessment(
                Force.NEW_ENTRANTS,
                6.0,
                0.15,
                List.of(
                    "Capital requirements",
                    "Economies of scale",
                    "Technical expertise",
                    "Specialized market opportunities"
                ),
                List.of(
                    evidence(
                        "EV-002",
                        "Capital analysis",
                        "Large infrastructure investments create barriers.",
                        EvidenceQuality.HIGH
                    )
                ),
                "Reinforce scale and technical advantages."
            )
        );

        assessments.put(
            Force.SUPPLIER_POWER,
            new ForceAssessment(
                Force.SUPPLIER_POWER,
                7.0,
                0.20,
                List.of(
                    "Semiconductor concentration",
                    "Hardware specialization",
                    "Energy dependency",
                    "Supplier switching costs"
                ),
                List.of(
                    evidence(
                        "EV-003",
                        "Supply chain analysis",
                        "Critical components have limited suppliers.",
                        EvidenceQuality.MEDIUM
                    )
                ),
                "Diversify sourcing and optimize component utilization."
            )
        );

        assessments.put(
            Force.BUYER_POWER,
            new ForceAssessment(
                Force.BUYER_POWER,
                6.5,
                0.20,
                List.of(
                    "Enterprise procurement",
                    "Buyer concentration",
                    "Switching costs",
                    "Volume discounts"
                ),
                List.of(
                    evidence(
                        "EV-004",
                        "Enterprise purchasing research",
                        "Large enterprise customers negotiate terms.",
                        EvidenceQuality.MEDIUM
                    )
                ),
                "Increase integration and customer value."
            )
        );

        assessments.put(
            Force.SUBSTITUTES,
            new ForceAssessment(
                Force.SUBSTITUTES,
                5.0,
                0.20,
                List.of(
                    "On-premises infrastructure",
                    "Private cloud",
                    "Edge computing",
                    "Hybrid architecture"
                ),
                List.of(
                    evidence(
                        "EV-005",
                        "Infrastructure analysis",
                        "Alternative computing architectures remain viable.",
                        EvidenceQuality.MEDIUM
                    )
                ),
                "Support hybrid deployment strategies."
            )
        );

        return new IndustryProfile(
            "IND-CLOUD-2026",
            "Cloud Computing Services",
            "Global",
            "2026",
            750000000000.0,
            15.0,
            assessments
        );
    }

    static void runTests(IndustryProfile industry) {
        if (industry.assessments().size() != 5) {
            throw new AssertionError("Force count test failed.");
        }

        if (Math.abs(industry.competitivePressure() - 6.8) > 0.000001) {
            throw new AssertionError("Pressure calculation failed.");
        }

        if (Math.abs(industry.attractivenessScore() - 3.2) > 0.000001) {
            throw new AssertionError("Attractiveness calculation failed.");
        }

        ScenarioService service = new ScenarioService();

        Map<Force, Double> scenario = service.simulate(
            industry,
            Map.of(Force.COMPETITIVE_RIVALRY, -1.0)
        );

        double scenarioPressure = service.calculatePressure(
            industry,
            scenario
        );

        if (Math.abs(scenarioPressure - 6.55) > 0.000001) {
            throw new AssertionError("Scenario calculation failed.");
        }

        System.out.println("\nAll enterprise validation tests passed.");
    }

    public static void main(String[] args) {
        try {
            IndustryProfile industry = createIndustry();

            AnalysisPolicy policy = new EnterpriseAnalysisPolicy();

            IndustryAnalysisService analysisService =
                new IndustryAnalysisService(policy);

            industry = analysisService.approveForReporting(industry);

            analysisService.printReport(industry);

            ScenarioService scenarioService = new ScenarioService();

            Map<Force, Double> adjustments = Map.of(
                Force.COMPETITIVE_RIVALRY, -1.0,
                Force.NEW_ENTRANTS, 1.0,
                Force.SUPPLIER_POWER, 0.5,
                Force.BUYER_POWER, -0.5
            );

            Map<Force, Double> scenario =
                scenarioService.simulate(industry, adjustments);

            double pressure = scenarioService.calculatePressure(
                industry,
                scenario
            );

            System.out.println("\nSCENARIO ANALYSIS");

            scenario.forEach((force, score) ->
                System.out.printf("%s: %.2f%n", force, score)
            );

            System.out.printf(
                "Scenario competitive pressure: %.2f%n",
                pressure
            );

            System.out.printf(
                "Scenario attractiveness: %.2f%n",
                10 - pressure
            );

            ChangeManagementService changes =
                new ChangeManagementService(industry);

            changes.update(
                Force.SUPPLIER_POWER,
                8.0,
                "Increased semiconductor supply concentration."
            );

            System.out.println("\nCHANGE AUDIT");

            changes.auditLog().forEach(System.out::println);

            runTests(industry);

        } catch (DomainException error) {
            System.err.println(
                "Domain validation failed: " + error.getMessage()
            );

            System.exit(1);
        } catch (Exception error) {
            System.err.println(
                "Application failure: " + error.getMessage()
            );

            System.exit(1);
        }
    }
}
