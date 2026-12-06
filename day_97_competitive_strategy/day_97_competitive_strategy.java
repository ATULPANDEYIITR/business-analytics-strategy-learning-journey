import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumMap;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

/*
 * Competitive Strategy and Enterprise Strategic Positioning
 *
 * Java 17
 *
 * Enterprise architecture:
 * - Domain entities and immutable records
 * - Competitor intelligence services
 * - Market segmentation
 * - Competitive benchmarking
 * - Strategic positioning
 * - Porter's Five Forces
 * - Approval-based strategic decisions
 * - Investment governance
 * - Threat management
 * - Audit events
 * - Strategic reporting
 */

public class CompetitiveStrategy {

    enum Positioning {
        COST_LEADERSHIP,
        DIFFERENTIATION,
        FOCUS,
        INTEGRATED
    }

    enum DecisionType {
        MARKET_EXPANSION,
        PRODUCT_DIFFERENTIATION,
        COST_REDUCTION,
        MARKET_DEFENSE,
        STRATEGIC_REPOSITIONING
    }

    enum DecisionStatus {
        APPROVED,
        REJECTED
    }

    enum ThreatLevel {
        LOW,
        MODERATE,
        HIGH
    }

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

    record Company(
        UUID id,
        String name,
        double marketShare,
        double priceIndex,
        double productQuality,
        double innovation,
        double customerSatisfaction,
        double distributionStrength,
        double brandStrength,
        double operationalEfficiency,
        Positioning positioning
    ) {
        Company {
            Objects.requireNonNull(id);
            Objects.requireNonNull(positioning);

            validateName(name);

            validateScore(marketShare, "Market share");
            validateScore(priceIndex, "Price index");
            validateScore(productQuality, "Product quality");
            validateScore(innovation, "Innovation");
            validateScore(customerSatisfaction, "Customer satisfaction");
            validateScore(distributionStrength, "Distribution strength");
            validateScore(brandStrength, "Brand strength");
            validateScore(operationalEfficiency, "Operational efficiency");
        }

        static Company create(
            String name,
            double marketShare,
            double priceIndex,
            double productQuality,
            double innovation,
            double customerSatisfaction,
            double distributionStrength,
            double brandStrength,
            double operationalEfficiency,
            Positioning positioning
        ) {
            return new Company(
                UUID.randomUUID(),
                name,
                marketShare,
                priceIndex,
                productQuality,
                innovation,
                customerSatisfaction,
                distributionStrength,
                brandStrength,
                operationalEfficiency,
                positioning
            );
        }
    }

    record MarketSegment(
        String name,
        double size,
        double growth,
        double profitability,
        double accessibility,
        double strategicFit
    ) {
        MarketSegment {
            validateName(name);

            if (!Double.isFinite(size) || size <= 0) {
                throw new ValidationException(
                    "Segment size must be positive."
                );
            }

            validateScore(growth, "Growth");
            validateScore(profitability, "Profitability");
            validateScore(accessibility, "Accessibility");
            validateScore(strategicFit, "Strategic fit");
        }
    }

    record MarketForces(
        int supplierPower,
        int buyerPower,
        int competitiveRivalry,
        int substituteThreat,
        int entrantThreat
    ) {
        MarketForces {
            for (int value : List.of(
                supplierPower,
                buyerPower,
                competitiveRivalry,
                substituteThreat,
                entrantThreat
            )) {
                if (value < 1 || value > 5) {
                    throw new ValidationException(
                        "Five Forces ratings must be between 1 and 5."
                    );
                }
            }
        }

        double normalizedPressure() {
            double average = (
                supplierPower +
                buyerPower +
                competitiveRivalry +
                substituteThreat +
                entrantThreat
            ) / 5.0;

            return (average - 1) * 25;
        }

        Map<String, ThreatLevel> classify() {
            Map<String, ThreatLevel> results = new HashMap<>();

            results.put("Supplier power", classify(supplierPower));
            results.put("Buyer power", classify(buyerPower));
            results.put("Competitive rivalry", classify(competitiveRivalry));
            results.put("Substitute threat", classify(substituteThreat));
            results.put("New entrant threat", classify(entrantThreat));

            return Map.copyOf(results);
        }

        private ThreatLevel classify(int value) {
            if (value >= 4) {
                return ThreatLevel.HIGH;
            }

            if (value == 3) {
                return ThreatLevel.MODERATE;
            }

            return ThreatLevel.LOW;
        }
    }

    record StrategicObservation(
        UUID id,
        String competitor,
        String category,
        String description,
        int severity,
        Instant timestamp
    ) {
        StrategicObservation {
            Objects.requireNonNull(id);
            Objects.requireNonNull(timestamp);

            validateName(competitor);
            validateName(category);
            validateName(description);

            if (severity < 1 || severity > 5) {
                throw new ValidationException(
                    "Severity must be between 1 and 5."
                );
            }
        }

        static StrategicObservation create(
            String competitor,
            String category,
            String description,
            int severity
        ) {
            return new StrategicObservation(
                UUID.randomUUID(),
                competitor,
                category,
                description,
                severity,
                Instant.now()
            );
        }
    }

    record Benchmark(
        String company,
        double score,
        double marketShare,
        Positioning positioning
    ) {}

    record SegmentRanking(
        String segment,
        double attractiveness,
        double marketSize
    ) {}

    record DecisionRequest(
        UUID id,
        DecisionType type,
        double investment,
        double availableBudget,
        boolean regulatoryApproval,
        boolean riskAssessmentCompleted,
        String justification
    ) {
        DecisionRequest {
            Objects.requireNonNull(id);
            Objects.requireNonNull(type);

            if (!Double.isFinite(investment) ||
                !Double.isFinite(availableBudget) ||
                investment < 0 ||
                availableBudget < 0) {
                throw new ValidationException(
                    "Invalid investment amounts."
                );
            }

            validateName(justification);
        }
    }

    record DecisionResult(
        UUID requestId,
        DecisionStatus status,
        List<String> reasons,
        Instant evaluatedAt
    ) {
        DecisionResult {
            reasons = List.copyOf(reasons);
            Objects.requireNonNull(status);
            Objects.requireNonNull(evaluatedAt);
        }
    }

    record AuditEvent(
        String action,
        String subject,
        Instant timestamp
    ) {}

    interface DecisionPolicy {
        List<String> evaluate(
            DecisionRequest request,
            MarketForces forces
        );
    }

    static class ResourcePolicy implements DecisionPolicy {

        @Override
        public List<String> evaluate(
            DecisionRequest request,
            MarketForces forces
        ) {
            List<String> reasons = new ArrayList<>();

            if (request.investment() > request.availableBudget()) {
                reasons.add("Investment exceeds available budget.");
            }

            if (!request.regulatoryApproval()) {
                reasons.add("Regulatory approval is missing.");
            }

            if (!request.riskAssessmentCompleted()) {
                reasons.add("Risk assessment is incomplete.");
            }

            if (
                forces.normalizedPressure() >= 75 &&
                request.type() == DecisionType.MARKET_EXPANSION
            ) {
                reasons.add(
                    "High competitive pressure requires additional review."
                );
            }

            return List.copyOf(reasons);
        }
    }

    static class CompetitorRepository {
        private final Map<String, Company> companies = new HashMap<>();

        void register(Company company) {
            String key = company.name().toLowerCase();

            if (companies.containsKey(key)) {
                throw new StrategyException(
                    "Competitor already exists: " + company.name()
                );
            }

            companies.put(key, company);
        }

        Company find(String name) {
            Company company = companies.get(name.toLowerCase());

            if (company == null) {
                throw new StrategyException(
                    "Competitor not found: " + name
                );
            }

            return company;
        }

        List<Company> findAll() {
            return List.copyOf(companies.values());
        }

        int count() {
            return companies.size();
        }
    }

    static class IntelligenceService {
        private final List<StrategicObservation> observations =
            new ArrayList<>();

        void record(StrategicObservation observation) {
            observations.add(observation);
        }

        List<StrategicObservation> highPriority() {
            return observations.stream()
                .filter(item -> item.severity() >= 4)
                .sorted(
                    Comparator.comparingInt(
                        StrategicObservation::severity
                    ).reversed()
                )
                .toList();
        }

        List<StrategicObservation> findAll() {
            return List.copyOf(observations);
        }
    }

    static class CompetitiveAnalysisService {

        private static final Map<String, Double> WEIGHTS = Map.of(
            "marketShare", 0.15,
            "priceCompetitiveness", 0.15,
            "productQuality", 0.15,
            "innovation", 0.15,
            "customerSatisfaction", 0.15,
            "distributionStrength", 0.10,
            "brandStrength", 0.10,
            "operationalEfficiency", 0.05
        );

        double calculateScore(Company company) {
            Map<String, Double> metrics = Map.of(
                "marketShare", company.marketShare(),
                "priceCompetitiveness",
                    Math.max(0, Math.min(
                        100,
                        200 - company.priceIndex()
                    )),
                "productQuality", company.productQuality(),
                "innovation", company.innovation(),
                "customerSatisfaction", company.customerSatisfaction(),
                "distributionStrength", company.distributionStrength(),
                "brandStrength", company.brandStrength(),
                "operationalEfficiency", company.operationalEfficiency()
            );

            return WEIGHTS.entrySet().stream()
                .mapToDouble(entry ->
                    metrics.get(entry.getKey()) * entry.getValue()
                )
                .sum();
        }

        List<Benchmark> benchmark(
            Company ownCompany,
            CompetitorRepository repository
        ) {
            List<Company> all = new ArrayList<>();
            all.add(ownCompany);
            all.addAll(repository.findAll());

            return all.stream()
                .map(company -> new Benchmark(
                    company.name(),
                    calculateScore(company),
                    company.marketShare(),
                    company.positioning()
                ))
                .sorted(
                    Comparator.comparingDouble(
                        Benchmark::score
                    ).reversed()
                )
                .toList();
        }

        double relativeMarketShare(
            Company company,
            CompetitorRepository repository
        ) {
            double leaderShare = repository.findAll().stream()
                .mapToDouble(Company::marketShare)
                .max()
                .orElse(0);

            return leaderShare == 0
                ? 0
                : company.marketShare() / leaderShare;
        }

        String weakestDimension(Company company) {
            Map<String, Double> metrics = new HashMap<>();

            metrics.put("Product quality", company.productQuality());
            metrics.put("Innovation", company.innovation());
            metrics.put(
                "Customer satisfaction",
                company.customerSatisfaction()
            );
            metrics.put(
                "Distribution strength",
                company.distributionStrength()
            );
            metrics.put("Brand strength", company.brandStrength());
            metrics.put(
                "Operational efficiency",
                company.operationalEfficiency()
            );
            metrics.put(
                "Price competitiveness",
                Math.max(0, Math.min(
                    100,
                    200 - company.priceIndex()
                ))
            );

            return metrics.entrySet().stream()
                .min(Map.Entry.comparingByValue())
                .orElseThrow()
                .getKey();
        }
    }

    static class MarketAnalysisService {

        List<SegmentRanking> rankSegments(
            List<MarketSegment> segments
        ) {
            return segments.stream()
                .map(segment -> {
                    double attractiveness =
                        segment.growth() * 0.20 +
                        segment.profitability() * 0.30 +
                        segment.accessibility() * 0.20 +
                        segment.strategicFit() * 0.30;

                    return new SegmentRanking(
                        segment.name(),
                        attractiveness,
                        segment.size()
                    );
                })
                .sorted(
                    Comparator.comparingDouble(
                        SegmentRanking::attractiveness
                    ).reversed()
                )
                .toList();
        }
    }

    static class StrategicDecisionService {

        private final DecisionPolicy policy;
        private final List<AuditEvent> audit = new ArrayList<>();

        StrategicDecisionService(DecisionPolicy policy) {
            this.policy = Objects.requireNonNull(policy);
        }

        DecisionResult evaluate(
            DecisionRequest request,
            MarketForces forces
        ) {
            List<String> reasons = policy.evaluate(request, forces);

            DecisionStatus status = reasons.isEmpty()
                ? DecisionStatus.APPROVED
                : DecisionStatus.REJECTED;

            audit.add(new AuditEvent(
                status.name(),
                request.id().toString(),
                Instant.now()
            ));

            return new DecisionResult(
                request.id(),
                status,
                reasons,
                Instant.now()
            );
        }

        List<AuditEvent> auditTrail() {
            return List.copyOf(audit);
        }
    }

    static class StrategyReportService {

        Map<String, Object> generate(
            Company company,
            CompetitorRepository repository,
            CompetitiveAnalysisService analysis,
            MarketAnalysisService marketAnalysis,
            IntelligenceService intelligence,
            MarketForces forces
        ) {
            List<Benchmark> benchmark = analysis.benchmark(
                company,
                repository
            );

            List<SegmentRanking> segments =
                marketAnalysis.rankSegments(
                    createSegments()
                );

            List<String> recommendations = new ArrayList<>();

            String weakest = analysis.weakestDimension(company);

            recommendations.add(
                "Improve " + weakest + " through targeted investment."
            );

            if (
                analysis.relativeMarketShare(company, repository) < 1
            ) {
                recommendations.add(
                    "Strengthen market position against the leading competitor."
                );
            }

            if (company.innovation() < 60) {
                recommendations.add(
                    "Increase innovation and product development capacity."
                );
            }

            if (!intelligence.highPriority().isEmpty()) {
                recommendations.add(
                    "Review high-priority competitor intelligence."
                );
            }

            if (!segments.isEmpty()) {
                recommendations.add(
                    "Evaluate expansion into " +
                    segments.get(0).segment() + "."
                );
            }

            Map<String, Object> report = new HashMap<>();

            report.put("generatedAt", Instant.now().toString());
            report.put("company", company.name());
            report.put("competitiveScore", analysis.calculateScore(company));
            report.put(
                "relativeMarketShare",
                analysis.relativeMarketShare(company, repository)
            );
            report.put("weakestDimension", weakest);
            report.put("benchmark", benchmark);
            report.put("segments", segments);
            report.put("fiveForces", forces.classify());
            report.put("marketPressure", forces.normalizedPressure());
            report.put("highPriorityObservations", intelligence.highPriority());
            report.put("recommendations", recommendations);

            return Map.copyOf(report);
        }
    }

    static List<MarketSegment> createSegments() {
        return List.of(
            new MarketSegment(
                "Enterprise Solutions", 5000, 18, 85, 70, 90
            ),
            new MarketSegment(
                "Small Business", 8000, 25, 65, 90, 75
            ),
            new MarketSegment(
                "Public Sector", 3000, 12, 78, 60, 88
            )
        );
    }

    static void validateName(String name) {
        if (
            name == null ||
            name.isBlank() ||
            name.length() > 1000
        ) {
            throw new ValidationException("Invalid text field.");
        }
    }

    static void validateScore(double value, String field) {
        if (
            !Double.isFinite(value) ||
            value < 0 ||
            value > 100
        ) {
            throw new ValidationException(
                field + " must be between 0 and 100."
            );
        }
    }

    static void runTests(
        CompetitiveAnalysisService analysis,
        Company company,
        CompetitorRepository repository
    ) {
        if (repository.count() != 3) {
            throw new AssertionError("Competitor count mismatch.");
        }

        if (analysis.calculateScore(company) <= 0) {
            throw new AssertionError("Invalid competitive score.");
        }

        if (
            analysis.relativeMarketShare(company, repository) >= 1
        ) {
            throw new AssertionError(
                "Expected a lower relative market share."
            );
        }

        try {
            Company.create(
                "Invalid Company",
                150,
                100,
                80,
                80,
                80,
                80,
                80,
                80,
                Positioning.FOCUS
            );

            throw new AssertionError(
                "Invalid market share was accepted."
            );
        } catch (ValidationException expected) {
            System.out.println(
                "Validation test passed: " + expected.getMessage()
            );
        }

        System.out.println("Enterprise validation tests passed.");
    }

    public static void main(String[] args) {
        try {
            Company ownCompany = Company.create(
                "Apex Technologies",
                22, 105, 84, 78, 82, 75, 80, 76,
                Positioning.DIFFERENTIATION
            );

            CompetitorRepository repository =
                new CompetitorRepository();

            repository.register(Company.create(
                "Vertex Systems",
                35, 95, 82, 85, 79, 90, 88, 84,
                Positioning.INTEGRATED
            ));

            repository.register(Company.create(
                "Nova Digital",
                18, 80, 73, 70, 76, 68, 72, 90,
                Positioning.COST_LEADERSHIP
            ));

            repository.register(Company.create(
                "Orion Innovations",
                12, 120, 94, 95, 88, 65, 85, 70,
                Positioning.DIFFERENTIATION
            ));

            MarketForces forces = new MarketForces(
                3, 4, 5, 3, 2
            );

            CompetitiveAnalysisService analysis =
                new CompetitiveAnalysisService();

            MarketAnalysisService marketAnalysis =
                new MarketAnalysisService();

            IntelligenceService intelligence =
                new IntelligenceService();

            intelligence.record(
                StrategicObservation.create(
                    "Vertex Systems",
                    "Pricing",
                    "New enterprise pricing structure announced.",
                    4
                )
            );

            intelligence.record(
                StrategicObservation.create(
                    "Orion Innovations",
                    "Innovation",
                    "Premium product launch detected.",
                    5
                )
            );

            runTests(analysis, ownCompany, repository);

            StrategyReportService reportService =
                new StrategyReportService();

            Map<String, Object> report = reportService.generate(
                ownCompany,
                repository,
                analysis,
                marketAnalysis,
                intelligence,
                forces
            );

            System.out.println("\nENTERPRISE COMPETITIVE REPORT");
            System.out.println("==============================");

            System.out.println("Company: " + ownCompany.name());
            System.out.println(
                "Competitive Score: " +
                report.get("competitiveScore")
            );

            System.out.println(
                "Relative Market Share: " +
                report.get("relativeMarketShare")
            );

            System.out.println(
                "Weakest Dimension: " +
                report.get("weakestDimension")
            );

            System.out.println("\nCOMPETITIVE BENCHMARK");

            @SuppressWarnings("unchecked")
            List<Benchmark> benchmark =
                (List<Benchmark>) report.get("benchmark");

            benchmark.forEach(item ->
                System.out.printf(
                    "%-24s Score: %.2f Share: %.2f%%%n",
                    item.company(),
                    item.score(),
                    item.marketShare()
                )
            );

            System.out.println("\nMARKET SEGMENTS");

            @SuppressWarnings("unchecked")
            List<SegmentRanking> segments =
                (List<SegmentRanking>) report.get("segments");

            segments.forEach(item ->
                System.out.printf(
                    "%-24s Attractiveness: %.2f%n",
                    item.segment(),
                    item.attractiveness()
                )
            );

            System.out.println("\nFIVE FORCES");

            System.out.println(report.get("fiveForces"));

            System.out.println("\nSTRATEGIC RECOMMENDATIONS");

            @SuppressWarnings("unchecked")
            List<String> recommendations =
                (List<String>) report.get("recommendations");

            recommendations.forEach(
                item -> System.out.println("- " + item)
            );

            StrategicDecisionService decisionService =
                new StrategicDecisionService(
                    new ResourcePolicy()
                );

            DecisionRequest request = new DecisionRequest(
                UUID.randomUUID(),
                DecisionType.MARKET_EXPANSION,
                500000,
                750000,
                true,
                true,
                "Expansion into enterprise solutions."
            );

            DecisionResult result = decisionService.evaluate(
                request,
                forces
            );

            System.out.println("\nSTRATEGIC DECISION GOVERNANCE");
            System.out.println("Status: " + result.status());

            result.reasons().forEach(
                reason -> System.out.println("Restriction: " + reason)
            );

            System.out.println(
                "\nAudit events: " +
                decisionService.auditTrail().size()
            );

        } catch (StrategyException error) {
            System.err.println(
                "Strategic processing failed: " + error.getMessage()
            );

            System.exit(1);
        }
    }
}
