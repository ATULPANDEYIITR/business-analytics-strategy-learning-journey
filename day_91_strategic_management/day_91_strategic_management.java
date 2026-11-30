import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.EnumMap;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

/*
 * Strategic Management and Competitive Advantage
 *
 * Enterprise-oriented Java 17 implementation.
 *
 * Architecture:
 * - Immutable organizational and strategic domain objects
 * - Environmental and competitive analysis services
 * - VRIO resource evaluation
 * - Strategic alternative assessment
 * - Policy-driven strategy selection
 * - Initiative lifecycle management
 * - Financial controls
 * - KPI monitoring
 * - Risk management
 * - Integrated executive reporting
 *
 * Java 17 standard library only.
 */

public class StrategicManagement {

    // ========================================================
    // ENUMERATIONS
    // ========================================================

    enum CompetitivePosition {
        COST_LEADERSHIP,
        DIFFERENTIATION,
        FOCUS,
        HYBRID
    }

    enum InitiativeStatus {
        PROPOSED,
        APPROVED,
        IMPLEMENTING,
        COMPLETED,
        SUSPENDED
    }

    enum SWOTCategory {
        STRENGTH,
        WEAKNESS,
        OPPORTUNITY,
        THREAT
    }

    enum PESTELCategory {
        POLITICAL,
        ECONOMIC,
        SOCIAL,
        TECHNOLOGICAL,
        ENVIRONMENTAL,
        LEGAL
    }

    enum RiskSeverity {
        LOW,
        MEDIUM,
        HIGH,
        CRITICAL
    }

    // ========================================================
    // DOMAIN EXCEPTIONS
    // ========================================================

    static class StrategyException extends RuntimeException {
        StrategyException(String message) {
            super(message);
        }
    }

    static class ValidationException extends StrategyException {
        ValidationException(String message) {
            super(message);
        }
    }

    static class PolicyViolationException extends StrategyException {
        PolicyViolationException(String message) {
            super(message);
        }
    }

    // ========================================================
    // VALIDATION UTILITIES
    // ========================================================

    static final class Validation {

        private Validation() {}

        static String text(String value, String field) {
            if (value == null || value.isBlank()) {
                throw new ValidationException(
                    field + " cannot be empty."
                );
            }

            return value.trim();
        }

        static double score(double value, String field) {
            if (!Double.isFinite(value) || value < 0 || value > 10) {
                throw new ValidationException(
                    field + " must be between 0 and 10."
                );
            }

            return value;
        }

        static double positive(double value, String field) {
            if (!Double.isFinite(value) || value <= 0) {
                throw new ValidationException(
                    field + " must be positive."
                );
            }

            return value;
        }
    }

    // ========================================================
    // ORGANIZATIONAL DOMAIN
    // ========================================================

    record StrategicObjective(
        String id,
        String description,
        LocalDate targetDate
    ) {
        StrategicObjective {
            id = Validation.text(id, "Objective ID");
            description = Validation.text(
                description, "Objective description"
            );

            Objects.requireNonNull(targetDate);
        }
    }

    record Organization(
        String name,
        String industry,
        String vision,
        String mission,
        List<StrategicObjective> objectives
    ) {
        Organization {
            name = Validation.text(name, "Organization name");
            industry = Validation.text(industry, "Industry");
            vision = Validation.text(vision, "Vision");
            mission = Validation.text(mission, "Mission");

            objectives = List.copyOf(objectives);

            Set<String> identifiers = new HashSet<>();

            for (StrategicObjective objective : objectives) {
                if (!identifiers.add(objective.id())) {
                    throw new ValidationException(
                        "Duplicate objective identifier."
                    );
                }
            }

            if (objectives.isEmpty()) {
                throw new ValidationException(
                    "At least one objective is required."
                );
            }
        }
    }

    // ========================================================
    // PESTEL ANALYSIS
    // ========================================================

    record EnvironmentalFactor(
        String name,
        PESTELCategory category,
        double impact,
        double probability,
        String description
    ) {
        EnvironmentalFactor {
            name = Validation.text(name, "Factor name");
            Objects.requireNonNull(category);
            description = Validation.text(
                description, "Description"
            );

            Validation.score(impact, "Impact");
            Validation.score(probability, "Probability");
        }

        double exposure() {
            return impact * probability / 10.0;
        }
    }

    static final class PESTELService {

        private final List<EnvironmentalFactor> factors =
            new ArrayList<>();

        void add(EnvironmentalFactor factor) {
            factors.add(Objects.requireNonNull(factor));
        }

        Map<PESTELCategory, Double> evaluate() {
            Map<PESTELCategory, List<Double>> grouped =
                new EnumMap<>(PESTELCategory.class);

            for (EnvironmentalFactor factor : factors) {
                grouped.computeIfAbsent(
                    factor.category(),
                    ignored -> new ArrayList<>()
                ).add(factor.exposure());
            }

            Map<PESTELCategory, Double> result =
                new EnumMap<>(PESTELCategory.class);

            grouped.forEach((category, values) -> {
                double average = values.stream()
                    .mapToDouble(Double::doubleValue)
                    .average()
                    .orElse(0);

                result.put(category, average);
            });

            return Collections.unmodifiableMap(result);
        }

        List<EnvironmentalFactor> highExposure(double threshold) {
            Validation.score(threshold, "Exposure threshold");

            return factors.stream()
                .filter(factor -> factor.exposure() >= threshold)
                .sorted(
                    Comparator.comparingDouble(
                        EnvironmentalFactor::exposure
                    ).reversed()
                )
                .toList();
        }
    }

    // ========================================================
    // SWOT ANALYSIS
    // ========================================================

    record SWOTFactor(
        String description,
        SWOTCategory category,
        double importance
    ) {
        SWOTFactor {
            description = Validation.text(
                description, "SWOT description"
            );

            Objects.requireNonNull(category);
            Validation.score(importance, "Importance");
        }
    }

    static final class SWOTService {

        private final List<SWOTFactor> factors =
            new ArrayList<>();

        void add(SWOTFactor factor) {
            factors.add(Objects.requireNonNull(factor));
        }

        Map<SWOTCategory, List<SWOTFactor>> matrix() {
            Map<SWOTCategory, List<SWOTFactor>> result =
                new EnumMap<>(SWOTCategory.class);

            for (SWOTCategory category : SWOTCategory.values()) {
                result.put(
                    category,
                    factors.stream()
                        .filter(factor -> factor.category() == category)
                        .toList()
                );
            }

            return Collections.unmodifiableMap(result);
        }

        double strategicBalance() {
            return factors.stream()
                .mapToDouble(factor -> {
                    boolean positive =
                        factor.category() == SWOTCategory.STRENGTH
                        || factor.category() == SWOTCategory.OPPORTUNITY;

                    return positive
                        ? factor.importance()
                        : -factor.importance();
                })
                .sum();
        }
    }

    // ========================================================
    // PORTER'S FIVE FORCES
    // ========================================================

    enum CompetitiveForce {
        COMPETITIVE_RIVALRY,
        THREAT_OF_NEW_ENTRANTS,
        THREAT_OF_SUBSTITUTES,
        BUYER_BARGAINING_POWER,
        SUPPLIER_BARGAINING_POWER
    }

    record ForceAssessment(
        CompetitiveForce force,
        double intensity,
        String explanation
    ) {
        ForceAssessment {
            Objects.requireNonNull(force);
            Validation.score(intensity, "Force intensity");
            explanation = Validation.text(
                explanation, "Explanation"
            );
        }
    }

    static final class IndustryAnalysisService {

        private final Map<CompetitiveForce, ForceAssessment> assessments =
            new EnumMap<>(CompetitiveForce.class);

        void assess(ForceAssessment assessment) {
            assessments.put(
                assessment.force(),
                assessment
            );
        }

        double averageIntensity() {
            if (assessments.size() != CompetitiveForce.values().length) {
                throw new PolicyViolationException(
                    "All five competitive forces are required."
                );
            }

            return assessments.values().stream()
                .mapToDouble(ForceAssessment::intensity)
                .average()
                .orElseThrow();
        }

        double industryAttractiveness() {
            return 10 - averageIntensity();
        }

        Map<CompetitiveForce, ForceAssessment> report() {
            return Map.copyOf(assessments);
        }
    }

    // ========================================================
    // VRIO ANALYSIS
    // ========================================================

    record StrategicResource(
        String name,
        boolean valuable,
        boolean rare,
        boolean inimitable,
        boolean organized
    ) {
        StrategicResource {
            name = Validation.text(name, "Resource name");
        }

        String implication() {
            if (!valuable) {
                return "COMPETITIVE_DISADVANTAGE";
            }

            if (!rare) {
                return "COMPETITIVE_PARITY";
            }

            if (!inimitable) {
                return "TEMPORARY_ADVANTAGE";
            }

            if (!organized) {
                return "UNREALIZED_POTENTIAL";
            }

            return "SUSTAINED_ADVANTAGE";
        }
    }

    static final class ResourceBasedAnalysis {

        private final List<StrategicResource> resources =
            new ArrayList<>();

        void add(StrategicResource resource) {
            resources.add(Objects.requireNonNull(resource));
        }

        List<Map.Entry<StrategicResource, String>> evaluate() {
            return resources.stream()
                .map(resource -> Map.entry(
                    resource,
                    resource.implication()
                ))
                .toList();
        }

        List<StrategicResource> sustainedAdvantages() {
            return resources.stream()
                .filter(resource ->
                    resource.implication().equals("SUSTAINED_ADVANTAGE")
                )
                .toList();
        }
    }

    // ========================================================
    // STRATEGIC ALTERNATIVE
    // ========================================================

    record StrategicAlternative(
        String name,
        CompetitivePosition position,
        double marketFit,
        double financialReturn,
        double capabilityFit,
        double competitiveStrength,
        double risk
    ) {
        StrategicAlternative {
            name = Validation.text(name, "Alternative name");
            Objects.requireNonNull(position);

            Validation.score(marketFit, "Market fit");
            Validation.score(financialReturn, "Financial return");
            Validation.score(capabilityFit, "Capability fit");
            Validation.score(
                competitiveStrength, "Competitive strength"
            );
            Validation.score(risk, "Risk");
        }

        double score() {
            return (
                marketFit * 0.25
                + financialReturn * 0.25
                + capabilityFit * 0.20
                + competitiveStrength * 0.30
                - risk * 0.15
            );
        }
    }

    record EvaluationResult(
        StrategicAlternative alternative,
        double score,
        boolean eligible,
        String decisionReason
    ) {}

    // ========================================================
    // STRATEGY POLICY
    // ========================================================

    record StrategyPolicy(
        double minimumScore,
        double maximumRisk,
        double minimumCapabilityFit
    ) {
        StrategyPolicy {
            Validation.score(minimumScore, "Minimum score");
            Validation.score(maximumRisk, "Maximum risk");
            Validation.score(
                minimumCapabilityFit,
                "Minimum capability fit"
            );
        }

        boolean permits(StrategicAlternative alternative) {
            return alternative.score() >= minimumScore
                && alternative.risk() <= maximumRisk
                && alternative.capabilityFit() >= minimumCapabilityFit;
        }
    }

    // ========================================================
    // STRATEGIC DECISION SERVICE
    // ========================================================

    static final class StrategyDecisionService {

        private final StrategyPolicy policy;

        StrategyDecisionService(StrategyPolicy policy) {
            this.policy = Objects.requireNonNull(policy);
        }

        List<EvaluationResult> evaluate(
            List<StrategicAlternative> alternatives
        ) {
            if (alternatives == null || alternatives.isEmpty()) {
                throw new ValidationException(
                    "Strategic alternatives cannot be empty."
                );
            }

            return alternatives.stream()
                .map(alternative -> {
                    boolean eligible = policy.permits(alternative);

                    return new EvaluationResult(
                        alternative,
                        alternative.score(),
                        eligible,
                        eligible
                            ? "Meets strategic policy"
                            : "Fails strategic policy"
                    );
                })
                .sorted(
                    Comparator.comparingDouble(
                        EvaluationResult::score
                    ).reversed()
                )
                .toList();
        }

        EvaluationResult select(
            List<StrategicAlternative> alternatives
        ) {
            return evaluate(alternatives).stream()
                .filter(EvaluationResult::eligible)
                .findFirst()
                .orElseThrow(() ->
                    new PolicyViolationException(
                        "No eligible strategic alternative."
                    )
                );
        }
    }

    // ========================================================
    // INITIATIVE MANAGEMENT
    // ========================================================

    static final class StrategicInitiative {

        private final String id;
        private final String name;
        private final String owner;
        private final double budget;

        private double spending;
        private InitiativeStatus status;

        StrategicInitiative(
            String id,
            String name,
            String owner,
            double budget
        ) {
            this.id = Validation.text(id, "Initiative ID");
            this.name = Validation.text(name, "Initiative name");
            this.owner = Validation.text(owner, "Owner");

            this.budget = Validation.positive(
                budget, "Budget"
            );

            this.spending = 0;
            this.status = InitiativeStatus.PROPOSED;
        }

        void transition(InitiativeStatus next) {
            Map<InitiativeStatus, Set<InitiativeStatus>> allowed =
                Map.of(
                    InitiativeStatus.PROPOSED,
                    Set.of(
                        InitiativeStatus.APPROVED,
                        InitiativeStatus.SUSPENDED
                    ),
                    InitiativeStatus.APPROVED,
                    Set.of(
                        InitiativeStatus.IMPLEMENTING,
                        InitiativeStatus.SUSPENDED
                    ),
                    InitiativeStatus.IMPLEMENTING,
                    Set.of(
                        InitiativeStatus.COMPLETED,
                        InitiativeStatus.SUSPENDED
                    ),
                    InitiativeStatus.SUSPENDED,
                    Set.of(
                        InitiativeStatus.APPROVED,
                        InitiativeStatus.IMPLEMENTING
                    ),
                    InitiativeStatus.COMPLETED,
                    Set.of()
                );

            if (!allowed.get(status).contains(next)) {
                throw new PolicyViolationException(
                    "Invalid initiative transition: "
                    + status + " -> " + next
                );
            }

            status = next;
        }

        void recordSpending(double amount) {
            Validation.positive(amount, "Spending");

            if (status != InitiativeStatus.IMPLEMENTING) {
                throw new PolicyViolationException(
                    "Initiative is not implementing."
                );
            }

            if (spending + amount > budget) {
                throw new PolicyViolationException(
                    "Initiative budget exceeded."
                );
            }

            spending += amount;
        }

        String id() {
            return id;
        }

        String name() {
            return name;
        }

        String owner() {
            return owner;
        }

        double budget() {
            return budget;
        }

        double spending() {
            return spending;
        }

        InitiativeStatus status() {
            return status;
        }
    }

    // ========================================================
    // INITIATIVE PORTFOLIO SERVICE
    // ========================================================

    static final class InitiativePortfolioService {

        private final double totalBudget;

        private double reservedBudget;

        private final Map<String, StrategicInitiative> initiatives =
            new HashMap<>();

        InitiativePortfolioService(double totalBudget) {
            this.totalBudget = Validation.positive(
                totalBudget, "Portfolio budget"
            );
        }

        void register(StrategicInitiative initiative) {
            if (initiatives.containsKey(initiative.id())) {
                throw new PolicyViolationException(
                    "Duplicate initiative ID."
                );
            }

            if (reservedBudget + initiative.budget() > totalBudget) {
                throw new PolicyViolationException(
                    "Portfolio budget exceeded."
                );
            }

            initiatives.put(initiative.id(), initiative);
            reservedBudget += initiative.budget();
        }

        StrategicInitiative find(String id) {
            StrategicInitiative result = initiatives.get(id);

            if (result == null) {
                throw new StrategyException("Initiative not found.");
            }

            return result;
        }

        double remainingBudget() {
            return totalBudget - reservedBudget;
        }

        List<StrategicInitiative> report() {
            return List.copyOf(initiatives.values());
        }
    }

    // ========================================================
    // KPI MANAGEMENT
    // ========================================================

    record StrategicKPI(
        String name,
        double target,
        double actual,
        boolean higherIsBetter
    ) {
        StrategicKPI {
            name = Validation.text(name, "KPI name");
            Validation.positive(target, "KPI target");

            if (!Double.isFinite(actual) || actual < 0) {
                throw new ValidationException(
                    "KPI actual must be non-negative."
                );
            }
        }

        boolean achieved() {
            return higherIsBetter
                ? actual >= target
                : actual <= target;
        }

        double achievementPercentage() {
            return actual / target * 100;
        }
    }

    static final class KPIService {

        private final Map<String, StrategicKPI> metrics =
            new HashMap<>();

        void register(StrategicKPI kpi) {
            if (metrics.putIfAbsent(kpi.name(), kpi) != null) {
                throw new PolicyViolationException(
                    "Duplicate KPI name."
                );
            }
        }

        List<StrategicKPI> report() {
            return metrics.values().stream()
                .sorted(Comparator.comparing(StrategicKPI::name))
                .toList();
        }

        long achievedCount() {
            return metrics.values().stream()
                .filter(StrategicKPI::achieved)
                .count();
        }
    }

    // ========================================================
    // RISK MANAGEMENT
    // ========================================================

    record StrategicRisk(
        String name,
        double probability,
        double impact,
        String mitigation
    ) {
        StrategicRisk {
            name = Validation.text(name, "Risk name");
            mitigation = Validation.text(
                mitigation, "Mitigation"
            );

            Validation.score(probability, "Probability");
            Validation.score(impact, "Impact");
        }

        double exposure() {
            return probability * impact / 10.0;
        }

        RiskSeverity severity() {
            double score = exposure();

            if (score >= 8) return RiskSeverity.CRITICAL;
            if (score >= 6) return RiskSeverity.HIGH;
            if (score >= 3) return RiskSeverity.MEDIUM;

            return RiskSeverity.LOW;
        }
    }

    static final class RiskManagementService {

        private final List<StrategicRisk> risks =
            new ArrayList<>();

        void register(StrategicRisk risk) {
            risks.add(Objects.requireNonNull(risk));
        }

        List<StrategicRisk> prioritized() {
            return risks.stream()
                .sorted(
                    Comparator.comparingDouble(
                        StrategicRisk::exposure
                    ).reversed()
                )
                .toList();
        }
    }

    // ========================================================
    // INTEGRATED ENTERPRISE STRATEGY SERVICE
    // ========================================================

    static final class EnterpriseStrategyService {

        private final Organization organization;

        private final PESTELService pestel = new PESTELService();
        private final SWOTService swot = new SWOTService();

        private final IndustryAnalysisService industry =
            new IndustryAnalysisService();

        private final ResourceBasedAnalysis resources =
            new ResourceBasedAnalysis();

        private final StrategyDecisionService decisionService =
            new StrategyDecisionService(
                new StrategyPolicy(3.0, 8.0, 4.0)
            );

        private final InitiativePortfolioService initiatives =
            new InitiativePortfolioService(1_000_000);

        private final KPIService kpis = new KPIService();

        private final RiskManagementService risks =
            new RiskManagementService();

        private Optional<EvaluationResult> selected =
            Optional.empty();

        EnterpriseStrategyService(Organization organization) {
            this.organization = Objects.requireNonNull(organization);
        }

        PESTELService pestel() {
            return pestel;
        }

        SWOTService swot() {
            return swot;
        }

        IndustryAnalysisService industry() {
            return industry;
        }

        ResourceBasedAnalysis resources() {
            return resources;
        }

        InitiativePortfolioService initiatives() {
            return initiatives;
        }

        KPIService kpis() {
            return kpis;
        }

        RiskManagementService risks() {
            return risks;
        }

        EvaluationResult formulate(
            List<StrategicAlternative> alternatives
        ) {
            selected = Optional.of(
                decisionService.select(alternatives)
            );

            return selected.get();
        }

        void printExecutiveReport() {
            EvaluationResult result = selected.orElseThrow(
                () -> new PolicyViolationException(
                    "Strategy has not been selected."
                )
            );

            System.out.println("\nENTERPRISE STRATEGIC REPORT");
            System.out.println("====================================");

            System.out.println("Organization: " + organization.name());
            System.out.println("Industry: " + organization.industry());
            System.out.println("Vision: " + organization.vision());
            System.out.println("Mission: " + organization.mission());

            System.out.println("\nStrategic Objectives:");

            organization.objectives().forEach(
                objective -> System.out.println(
                    "- " + objective.description()
                )
            );

            System.out.println("\nSelected Strategy:");
            System.out.println(
                result.alternative().name()
                + " | " + result.alternative().position()
                + " | Score: " + result.score()
            );

            System.out.println("\nPESTEL:");

            pestel.evaluate().forEach(
                (category, score) -> System.out.println(
                    category + ": " + score
                )
            );

            System.out.println("\nSWOT Strategic Balance:");
            System.out.println(swot.strategicBalance());

            System.out.println("\nIndustry Attractiveness:");
            System.out.println(industry.industryAttractiveness());

            System.out.println("\nVRIO:");

            resources.evaluate().forEach(entry ->
                System.out.println(
                    entry.getKey().name()
                    + " -> " + entry.getValue()
                )
            );

            System.out.println("\nInitiatives:");

            initiatives.report().forEach(item ->
                System.out.println(
                    item.name()
                    + " | " + item.status()
                    + " | Budget: " + item.budget()
                    + " | Spending: " + item.spending()
                )
            );

            System.out.println("\nKPIs:");

            kpis.report().forEach(kpi ->
                System.out.println(
                    kpi.name()
                    + " | Target: " + kpi.target()
                    + " | Actual: " + kpi.actual()
                    + " | " + (kpi.achieved() ? "Achieved" : "Below Target")
                )
            );

            System.out.println("\nStrategic Risks:");

            risks.prioritized().forEach(risk ->
                System.out.println(
                    risk.name()
                    + " | Exposure: " + risk.exposure()
                    + " | Severity: " + risk.severity()
                )
            );
        }
    }

    // ========================================================
    // DEMONSTRATION
    // ========================================================

    public static void main(String[] args) {

        try {
            Organization organization = new Organization(
                "Apex Digital Systems",
                "Enterprise Technology",
                "Become a trusted global technology provider.",
                "Deliver secure and innovative enterprise services.",
                List.of(
                    new StrategicObjective(
                        "OBJ-001",
                        "Increase market share.",
                        LocalDate.of(2027, 12, 31)
                    ),
                    new StrategicObjective(
                        "OBJ-002",
                        "Improve operating profitability.",
                        LocalDate.of(2027, 12, 31)
                    ),
                    new StrategicObjective(
                        "OBJ-003",
                        "Strengthen technology differentiation.",
                        LocalDate.of(2027, 12, 31)
                    )
                )
            );

            EnterpriseStrategyService service =
                new EnterpriseStrategyService(organization);

            // Environmental analysis.
            service.pestel().add(
                new EnvironmentalFactor(
                    "Cloud adoption",
                    PESTELCategory.TECHNOLOGICAL,
                    9, 8,
                    "Increasing enterprise cloud demand."
                )
            );

            service.pestel().add(
                new EnvironmentalFactor(
                    "Data protection regulation",
                    PESTELCategory.LEGAL,
                    8, 9,
                    "Increasing regulatory obligations."
                )
            );

            service.pestel().add(
                new EnvironmentalFactor(
                    "Economic uncertainty",
                    PESTELCategory.ECONOMIC,
                    7, 6,
                    "Potential reduction in technology spending."
                )
            );

            // SWOT.
            service.swot().add(
                new SWOTFactor(
                    "Proprietary cybersecurity expertise",
                    SWOTCategory.STRENGTH,
                    9
                )
            );

            service.swot().add(
                new SWOTFactor(
                    "Limited international distribution",
                    SWOTCategory.WEAKNESS,
                    6
                )
            );

            service.swot().add(
                new SWOTFactor(
                    "Enterprise cloud market growth",
                    SWOTCategory.OPPORTUNITY,
                    9
                )
            );

            service.swot().add(
                new SWOTFactor(
                    "Global competitor pressure",
                    SWOTCategory.THREAT,
                    8
                )
            );

            // Five Forces.
            service.industry().assess(
                new ForceAssessment(
                    CompetitiveForce.COMPETITIVE_RIVALRY,
                    8,
                    "High rivalry among enterprise technology firms."
                )
            );

            service.industry().assess(
                new ForceAssessment(
                    CompetitiveForce.THREAT_OF_NEW_ENTRANTS,
                    5,
                    "Moderate entry barriers."
                )
            );

            service.industry().assess(
                new ForceAssessment(
                    CompetitiveForce.THREAT_OF_SUBSTITUTES,
                    6,
                    "Alternative technology solutions."
                )
            );

            service.industry().assess(
                new ForceAssessment(
                    CompetitiveForce.BUYER_BARGAINING_POWER,
                    7,
                    "Large enterprise customers negotiate strongly."
                )
            );

            service.industry().assess(
                new ForceAssessment(
                    CompetitiveForce.SUPPLIER_BARGAINING_POWER,
                    5,
                    "Moderate supplier concentration."
                )
            );

            // VRIO.
            service.resources().add(
                new StrategicResource(
                    "Proprietary security platform",
                    true, true, true, true
                )
            );

            service.resources().add(
                new StrategicResource(
                    "Standard office infrastructure",
                    true, false, false, true
                )
            );

            service.resources().add(
                new StrategicResource(
                    "Specialized engineering knowledge",
                    true, true, true, false
                )
            );

            // Strategic alternatives.
            List<StrategicAlternative> alternatives = List.of(
                new StrategicAlternative(
                    "Enterprise Differentiation",
                    CompetitivePosition.DIFFERENTIATION,
                    9, 8, 8, 9, 3
                ),
                new StrategicAlternative(
                    "Low-Cost Market Expansion",
                    CompetitivePosition.COST_LEADERSHIP,
                    7, 9, 7, 6, 5
                ),
                new StrategicAlternative(
                    "Specialized Cybersecurity Focus",
                    CompetitivePosition.FOCUS,
                    9, 8, 9, 9, 2
                ),
                new StrategicAlternative(
                    "Hybrid Digital Strategy",
                    CompetitivePosition.HYBRID,
                    8, 8, 7, 8, 4
                )
            );

            StrategyDecisionService decisionService =
                new StrategyDecisionService(
                    new StrategyPolicy(3.0, 8.0, 4.0)
                );

            System.out.println("STRATEGY EVALUATION");

            decisionService.evaluate(alternatives).forEach(result ->
                System.out.println(
                    result.alternative().name()
                    + " | Score: " + result.score()
                    + " | Eligible: " + result.eligible()
                )
            );

            EvaluationResult selected =
                service.formulate(alternatives);

            System.out.println(
                "\nSelected: " + selected.alternative().name()
            );

            // Initiative execution.
            StrategicInitiative initiative =
                new StrategicInitiative(
                    "STR-001",
                    "Cybersecurity Expansion",
                    "Chief Strategy Officer",
                    300000
                );

            service.initiatives().register(initiative);

            initiative.transition(InitiativeStatus.APPROVED);
            initiative.transition(InitiativeStatus.IMPLEMENTING);
            initiative.recordSpending(75000);

            // KPI registration.
            service.kpis().register(
                new StrategicKPI(
                    "Market Share Growth",
                    15, 11, true
                )
            );

            service.kpis().register(
                new StrategicKPI(
                    "Operating Cost",
                    90, 95, false
                )
            );

            service.kpis().register(
                new StrategicKPI(
                    "Customer Retention",
                    95, 97, true
                )
            );

            // Strategic risks.
            service.risks().register(
                new StrategicRisk(
                    "Regulatory compliance exposure",
                    8, 9,
                    "Strengthen compliance and monitoring controls."
                )
            );

            service.risks().register(
                new StrategicRisk(
                    "Competitive price pressure",
                    7, 6,
                    "Increase service differentiation."
                )
            );

            service.printExecutiveReport();

            // Policy failure demonstrations.
            try {
                initiative.recordSpending(300000);
            } catch (PolicyViolationException exception) {
                System.out.println(
                    "\nExpected budget control: "
                    + exception.getMessage()
                );
            }

            try {
                Validation.score(12, "Test score");
            } catch (ValidationException exception) {
                System.out.println(
                    "Expected validation: " + exception.getMessage()
                );
            }

        } catch (StrategyException exception) {
            System.err.println(
                "Strategic management failure: " + exception.getMessage()
            );

            System.exit(1);
        }
    }
}
