import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

/*
 * Enterprise Business Strategy Governance System.
 *
 * Provides:
 * - Strategic option management
 * - Cost leadership, differentiation, and focus evaluation
 * - Capability and market alignment
 * - Investment approval policies
 * - Risk assessment
 * - Portfolio optimization
 * - Immutable evaluation records
 * - Audit events and state management
 */

public class BusinessStrategyEnterprise {

    enum StrategyType {
        COST_LEADERSHIP,
        DIFFERENTIATION,
        FOCUS
    }

    enum StrategyStatus {
        PROPOSED,
        EVALUATED,
        APPROVED,
        REJECTED,
        IMPLEMENTED
    }

    enum RiskLevel {
        LOW,
        MEDIUM,
        HIGH
    }

    enum Decision {
        APPROVE,
        REJECT,
        HOLD
    }

    static final class ValidationException
            extends RuntimeException {
        ValidationException(String message) {
            super(message);
        }
    }

    static final class GovernanceException
            extends RuntimeException {
        GovernanceException(String message) {
            super(message);
        }
    }

    static void validateRange(
            String field,
            double value,
            double minimum,
            double maximum) {

        if (!Double.isFinite(value)
                || value < minimum
                || value > maximum) {
            throw new ValidationException(
                    field + " must be between "
                            + minimum + " and " + maximum
            );
        }
    }

    static double normalize(double value) {
        return Math.max(0, Math.min(100, value));
    }

    record MarketSegment(
            String name,
            double size,
            double growth,
            double priceSensitivity,
            double differentiationDemand,
            double competitiveIntensity,
            double profitability) {

        MarketSegment {
            if (name == null || name.isBlank()) {
                throw new ValidationException(
                        "Market segment name is required."
                );
            }

            validateRange("Market size", size, 0.000001, 1e15);
            validateRange("Growth", growth, 0, 100);
            validateRange("Price sensitivity", priceSensitivity, 0, 100);
            validateRange(
                    "Differentiation demand",
                    differentiationDemand,
                    0,
                    100
            );
            validateRange(
                    "Competitive intensity",
                    competitiveIntensity,
                    0,
                    100
            );
            validateRange("Profitability", profitability, 0, 100);
        }
    }

    record Capabilities(
            double operationalEfficiency,
            double innovation,
            double brandStrength,
            double customerRelationships,
            double financialCapacity,
            double specialization) {

        Capabilities {
            validateRange(
                    "Operational efficiency",
                    operationalEfficiency,
                    0,
                    100
            );

            validateRange("Innovation", innovation, 0, 100);
            validateRange("Brand strength", brandStrength, 0, 100);

            validateRange(
                    "Customer relationships",
                    customerRelationships,
                    0,
                    100
            );

            validateRange(
                    "Financial capacity",
                    financialCapacity,
                    0,
                    100
            );

            validateRange(
                    "Specialization",
                    specialization,
                    0,
                    100
            );
        }
    }

    record StrategyOption(
            UUID id,
            String name,
            StrategyType type,
            double investment,
            double expectedMargin,
            double executionRisk,
            double marketCoverage,
            double competitiveAdvantage,
            Set<UUID> dependencies) {

        StrategyOption {
            Objects.requireNonNull(id);
            Objects.requireNonNull(type);

            if (name == null || name.isBlank()) {
                throw new ValidationException(
                        "Strategy name is required."
                );
            }

            validateRange(
                    "Investment",
                    investment,
                    0,
                    1e15
            );

            validateRange(
                    "Expected margin",
                    expectedMargin,
                    0,
                    100
            );

            validateRange(
                    "Execution risk",
                    executionRisk,
                    0,
                    100
            );

            validateRange(
                    "Market coverage",
                    marketCoverage,
                    0,
                    100
            );

            validateRange(
                    "Competitive advantage",
                    competitiveAdvantage,
                    0,
                    100
            );

            dependencies = Set.copyOf(dependencies);

            if (dependencies.contains(id)) {
                throw new ValidationException(
                        "A strategy cannot depend on itself."
                );
            }
        }
    }

    record Evaluation(
            UUID evaluationId,
            UUID strategyId,
            String strategyName,
            StrategyType type,
            String segment,
            double capabilityFit,
            double marketFit,
            double advantage,
            double riskPenalty,
            double score,
            double investment,
            boolean eligible,
            RiskLevel riskLevel,
            Instant evaluatedAt) {
    }

    record ApprovalRecord(
            UUID strategyId,
            String approver,
            Decision decision,
            String justification,
            Instant timestamp) {

        ApprovalRecord {
            Objects.requireNonNull(strategyId);
            Objects.requireNonNull(decision);

            if (approver == null || approver.isBlank()) {
                throw new ValidationException(
                        "Approver identity is required."
                );
            }

            if (justification == null
                    || justification.isBlank()) {
                throw new ValidationException(
                        "Decision justification is required."
                );
            }
        }
    }

    static final class InvestmentPolicy {

        private final double budget;
        private final double minimumScore;
        private final double minimumCapabilityFit;

        InvestmentPolicy(
                double budget,
                double minimumScore,
                double minimumCapabilityFit) {

            validateRange("Budget", budget, 0.000001, 1e15);
            validateRange("Minimum score", minimumScore, 0, 100);
            validateRange(
                    "Minimum capability fit",
                    minimumCapabilityFit,
                    0,
                    100
            );

            this.budget = budget;
            this.minimumScore = minimumScore;
            this.minimumCapabilityFit = minimumCapabilityFit;
        }

        boolean permits(Evaluation evaluation) {
            return evaluation.investment() <= budget
                    && evaluation.score() >= minimumScore
                    && evaluation.capabilityFit()
                    >= minimumCapabilityFit;
        }

        double budget() {
            return budget;
        }
    }

    static final class AuditService {

        private final List<String> events = new ArrayList<>();

        void record(String action, String details) {
            events.add(
                    Instant.now() + " | " + action + " | " + details
            );
        }

        List<String> getEvents() {
            return List.copyOf(events);
        }
    }

    static final class StrategyService {

        private final InvestmentPolicy policy;
        private final AuditService audit;

        private final Map<UUID, StrategyStatus> states =
                new HashMap<>();

        private final Map<UUID, Evaluation> evaluations =
                new HashMap<>();

        private final Map<UUID, ApprovalRecord> approvals =
                new HashMap<>();

        StrategyService(
                InvestmentPolicy policy,
                AuditService audit) {

            this.policy = policy;
            this.audit = audit;
        }

        double calculateCapabilityFit(
                StrategyOption strategy,
                Capabilities capabilities) {

            return switch (strategy.type()) {
                case COST_LEADERSHIP ->
                        (
                                capabilities.operationalEfficiency()
                                        + capabilities.financialCapacity()
                        ) / 2.0;

                case DIFFERENTIATION ->
                        (
                                capabilities.innovation()
                                        + capabilities.brandStrength()
                                        + capabilities.customerRelationships()
                        ) / 3.0;

                case FOCUS ->
                        (
                                capabilities.specialization()
                                        + capabilities.customerRelationships()
                        ) / 2.0;
            };
        }

        double calculateMarketFit(
                StrategyOption strategy,
                MarketSegment segment) {

            return switch (strategy.type()) {
                case COST_LEADERSHIP ->
                        segment.priceSensitivity() * 0.40
                                + segment.profitability() * 0.20
                                + strategy.marketCoverage() * 0.20
                                + 20;

                case DIFFERENTIATION ->
                        segment.differentiationDemand() * 0.45
                                + segment.profitability() * 0.25
                                + segment.growth() * 0.15
                                + strategy.marketCoverage() * 0.15;

                case FOCUS ->
                        segment.differentiationDemand() * 0.25
                                + segment.priceSensitivity() * 0.15
                                + segment.profitability() * 0.30
                                + strategy.competitiveAdvantage() * 0.30;
            };
        }

        Evaluation evaluate(
                StrategyOption strategy,
                MarketSegment segment,
                Capabilities capabilities) {

            StrategyStatus current = states.getOrDefault(
                    strategy.id(),
                    StrategyStatus.PROPOSED
            );

            if (current != StrategyStatus.PROPOSED
                    && current != StrategyStatus.EVALUATED) {
                throw new GovernanceException(
                        "Only proposed or evaluated strategies "
                                + "can be evaluated."
                );
            }

            double fit = calculateCapabilityFit(
                    strategy,
                    capabilities
            );

            double market = calculateMarketFit(
                    strategy,
                    segment
            );

            double advantage =
                    strategy.competitiveAdvantage() * 0.60
                            + market * 0.40;

            double riskPenalty =
                    strategy.executionRisk() * 0.35
                            + segment.competitiveIntensity() * 0.20;

            double score = normalize(
                    fit * 0.30
                            + market * 0.30
                            + advantage * 0.40
                            - riskPenalty * 0.25
            );

            RiskLevel riskLevel =
                    strategy.executionRisk() >= 70
                            ? RiskLevel.HIGH
                            : strategy.executionRisk() >= 35
                            ? RiskLevel.MEDIUM
                            : RiskLevel.LOW;

            boolean eligible =
                    strategy.investment() <= policy.budget()
                            && fit >= policy.minimumCapabilityFit();

            Evaluation result = new Evaluation(
                    UUID.randomUUID(),
                    strategy.id(),
                    strategy.name(),
                    strategy.type(),
                    segment.name(),
                    fit,
                    market,
                    advantage,
                    riskPenalty,
                    score,
                    strategy.investment(),
                    eligible,
                    riskLevel,
                    Instant.now()
            );

            evaluations.put(strategy.id(), result);
            states.put(strategy.id(), StrategyStatus.EVALUATED);

            audit.record(
                    "STRATEGY_EVALUATED",
                    strategy.name() + " score=" + score
            );

            return result;
        }

        ApprovalRecord approve(
                StrategyOption strategy,
                String approver,
                Decision decision,
                String justification) {

            Evaluation evaluation = evaluations.get(strategy.id());

            if (evaluation == null) {
                throw new GovernanceException(
                        "Strategy must be evaluated before approval."
                );
            }

            if (states.get(strategy.id())
                    != StrategyStatus.EVALUATED) {
                throw new GovernanceException(
                        "Strategy is not in an approvable state."
                );
            }

            if (approvals.containsKey(strategy.id())) {
                throw new GovernanceException(
                        "An approval decision already exists."
                );
            }

            if (decision == Decision.APPROVE
                    && !policy.permits(evaluation)) {
                throw new GovernanceException(
                        "Investment policy rejected this strategy."
                );
            }

            ApprovalRecord approval = new ApprovalRecord(
                    strategy.id(),
                    approver,
                    decision,
                    justification,
                    Instant.now()
            );

            approvals.put(strategy.id(), approval);

            StrategyStatus next = switch (decision) {
                case APPROVE -> StrategyStatus.APPROVED;
                case REJECT -> StrategyStatus.REJECTED;
                case HOLD -> StrategyStatus.EVALUATED;
            };

            states.put(strategy.id(), next);

            audit.record(
                    "STRATEGY_DECISION",
                    strategy.name() + " " + decision
            );

            return approval;
        }

        void implement(StrategyOption strategy) {
            if (states.get(strategy.id())
                    != StrategyStatus.APPROVED) {
                throw new GovernanceException(
                        "Only approved strategies can be implemented."
                );
            }

            states.put(
                    strategy.id(),
                    StrategyStatus.IMPLEMENTED
            );

            audit.record(
                    "STRATEGY_IMPLEMENTED",
                    strategy.name()
            );
        }

        StrategyStatus getStatus(UUID id) {
            return states.getOrDefault(
                    id,
                    StrategyStatus.PROPOSED
            );
        }

        List<Evaluation> getEvaluations() {
            return List.copyOf(evaluations.values());
        }
    }

    record Portfolio(
            List<Evaluation> selections,
            double investment,
            double remainingBudget,
            double score) {
    }

    static final class PortfolioOptimizer {

        private final InvestmentPolicy policy;

        PortfolioOptimizer(InvestmentPolicy policy) {
            this.policy = policy;
        }

        Portfolio optimize(List<Evaluation> evaluations) {
            if (evaluations.size() > 20) {
                throw new ValidationException(
                        "Portfolio optimization supports 20 options."
                );
            }

            List<Evaluation> candidates = evaluations.stream()
                    .filter(e -> e.eligible())
                    .toList();

            List<Evaluation> best = List.of();
            double bestScore = 0;
            double bestCost = 0;

            int combinations = 1 << candidates.size();

            for (int mask = 1; mask < combinations; mask++) {
                List<Evaluation> selected = new ArrayList<>();

                double cost = 0;
                double score = 0;

                for (int i = 0; i < candidates.size(); i++) {
                    if ((mask & (1 << i)) != 0) {
                        Evaluation item = candidates.get(i);
                        selected.add(item);
                        cost += item.investment();
                        score += item.score();
                    }
                }

                if (cost > policy.budget()) {
                    continue;
                }

                long uniqueTypes = selected.stream()
                        .map(Evaluation::type)
                        .distinct()
                        .count();

                score -= (
                        selected.size() - uniqueTypes
                ) * 12.0;

                if (score > bestScore) {
                    best = List.copyOf(selected);
                    bestScore = score;
                    bestCost = cost;
                }
            }

            return new Portfolio(
                    best,
                    bestCost,
                    policy.budget() - bestCost,
                    bestScore
            );
        }
    }

    static UUID id() {
        return UUID.randomUUID();
    }

    public static void main(String[] args) {
        try {
            InvestmentPolicy policy = new InvestmentPolicy(
                    1_000_000,
                    40,
                    30
            );

            AuditService audit = new AuditService();

            StrategyService service = new StrategyService(
                    policy,
                    audit
            );

            MarketSegment segment = new MarketSegment(
                    "Enterprise Technology",
                    250000,
                    22,
                    30,
                    90,
                    55,
                    85
            );

            Capabilities capabilities = new Capabilities(
                    85,
                    90,
                    75,
                    80,
                    85,
                    95
            );

            List<StrategyOption> strategies = List.of(
                    new StrategyOption(
                            id(),
                            "Operational Scale",
                            StrategyType.COST_LEADERSHIP,
                            400000,
                            15,
                            35,
                            95,
                            85,
                            Set.of()
                    ),
                    new StrategyOption(
                            id(),
                            "Premium Innovation",
                            StrategyType.DIFFERENTIATION,
                            600000,
                            35,
                            45,
                            75,
                            90,
                            Set.of()
                    ),
                    new StrategyOption(
                            id(),
                            "Enterprise Niche",
                            StrategyType.FOCUS,
                            250000,
                            30,
                            25,
                            35,
                            88,
                            Set.of()
                    )
            );

            System.out.println("STRATEGY EVALUATION");

            List<Evaluation> evaluations = strategies.stream()
                    .map(strategy -> service.evaluate(
                            strategy,
                            segment,
                            capabilities
                    ))
                    .sorted(
                            Comparator.comparingDouble(
                                    Evaluation::score
                            ).reversed()
                    )
                    .toList();

            for (Evaluation evaluation : evaluations) {
                System.out.printf(
                        "%-24s Score: %6.2f | Fit: %6.2f "
                                + "| Investment: %.2f | Eligible: %s%n",
                        evaluation.strategyName(),
                        evaluation.score(),
                        evaluation.capabilityFit(),
                        evaluation.investment(),
                        evaluation.eligible()
                );
            }

            System.out.println("\nGOVERNANCE DECISION");

            StrategyOption selected = strategies.get(0);

            ApprovalRecord approval = service.approve(
                    selected,
                    "Chief Strategy Officer",
                    Decision.APPROVE,
                    "Capability alignment and investment policy satisfied."
            );

            System.out.println(
                    approval.approver() + ": " + approval.decision()
            );

            service.implement(selected);

            System.out.println(
                    "Implementation status: "
                            + service.getStatus(selected.id())
            );

            System.out.println("\nPORTFOLIO OPTIMIZATION");

            Portfolio portfolio = new PortfolioOptimizer(
                    policy
            ).optimize(evaluations);

            System.out.println(
                    "Selected strategies: "
                            + portfolio.selections().size()
            );

            System.out.println(
                    "Investment: " + portfolio.investment()
            );

            System.out.println(
                    "Remaining budget: "
                            + portfolio.remainingBudget()
            );

            System.out.println(
                    "Portfolio score: " + portfolio.score()
            );

            System.out.println("\nAUDIT EVENTS");

            audit.getEvents().forEach(System.out::println);

            // Policy enforcement test.
            try {
                service.approve(
                        strategies.get(1),
                        "Finance Director",
                        Decision.APPROVE,
                        "Test of approval without an eligible evaluation."
                );

                throw new AssertionError(
                        "Governance accepted an invalid approval."
                );
            } catch (GovernanceException expected) {
                System.out.println(
                        "Governance validation passed: "
                                + expected.getMessage()
                );
            }

        } catch (RuntimeException exception) {
            System.err.println(
                    "Strategy system failure: "
                            + exception.getMessage()
            );

            System.exit(1);
        }
    }
}
