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
 * SWOT Analysis: Enterprise Strategic Governance System
 *
 * Java 17
 *
 * Features:
 * - Immutable domain records
 * - Explicit factor classification
 * - Evidence ownership and validation
 * - Strategic analysis services
 * - TOWS strategy generation
 * - Approval-based strategy governance
 * - Budget feasibility
 * - Strategy lifecycle management
 * - Reporting and validation
 */

public class SWOTEnterprise {

    enum Category {
        STRENGTH,
        WEAKNESS,
        OPPORTUNITY,
        THREAT
    }

    enum StrategyType {
        SO,
        WO,
        ST,
        WT
    }

    enum StrategyStatus {
        PROPOSED,
        UNDER_REVIEW,
        APPROVED,
        REJECTED,
        IMPLEMENTED
    }

    record Factor(
        String id,
        Category category,
        String description,
        int impact,
        double confidence,
        String evidence,
        String owner
    ) {
        Factor {
            Objects.requireNonNull(category);

            if (id == null || id.isBlank()
                    || description == null || description.isBlank()
                    || evidence == null || evidence.isBlank()
                    || owner == null || owner.isBlank()) {
                throw new IllegalArgumentException(
                    "Factor identity, description, evidence "
                    + "and owner are required."
                );
            }

            if (impact < 1 || impact > 5) {
                throw new IllegalArgumentException(
                    "Impact must be between 1 and 5."
                );
            }

            if (!Double.isFinite(confidence)
                    || confidence < 0 || confidence > 1) {
                throw new IllegalArgumentException(
                    "Confidence must be between 0 and 1."
                );
            }
        }

        double priority() {
            return impact * confidence;
        }

        boolean isInternal() {
            return category == Category.STRENGTH
                    || category == Category.WEAKNESS;
        }
    }

    record Strategy(
        String id,
        StrategyType type,
        List<String> factorIds,
        int expectedBenefit,
        int implementationCost,
        double feasibility,
        String description
    ) {
        Strategy {
            Objects.requireNonNull(type);
            factorIds = List.copyOf(factorIds);

            if (id == null || id.isBlank()
                    || description == null || description.isBlank()) {
                throw new IllegalArgumentException(
                    "Strategy identity and description are required."
                );
            }

            if (factorIds.size() != 2
                    || expectedBenefit < 1
                    || expectedBenefit > 10
                    || implementationCost < 1
                    || !Double.isFinite(feasibility)
                    || feasibility < 0
                    || feasibility > 1) {
                throw new IllegalArgumentException(
                    "Invalid strategy parameters."
                );
            }
        }

        double score() {
            return expectedBenefit * feasibility
                    / implementationCost;
        }
    }

    record StrategyDecision(
        String strategyId,
        String reviewer,
        boolean approved,
        String justification
    ) {
        StrategyDecision {
            if (strategyId == null || strategyId.isBlank()
                    || reviewer == null || reviewer.isBlank()
                    || justification == null
                    || justification.isBlank()) {
                throw new IllegalArgumentException(
                    "Decision fields cannot be empty."
                );
            }
        }
    }

    static final class SWOTException extends RuntimeException {
        SWOTException(String message) {
            super(message);
        }
    }

    static class AnalysisRepository {
        private final Map<String, Factor> factors =
                new HashMap<>();

        private final Map<String, Strategy> strategies =
                new HashMap<>();

        private final Map<String, StrategyStatus> statuses =
                new HashMap<>();

        private final Set<String> authorizedReviewers =
                new HashSet<>();

        synchronized void addFactor(Factor factor) {
            Objects.requireNonNull(factor);

            if (factors.containsKey(factor.id())) {
                throw new SWOTException(
                    "Duplicate factor: " + factor.id()
                );
            }

            factors.put(factor.id(), factor);
        }

        synchronized void addStrategy(Strategy strategy) {
            if (strategies.containsKey(strategy.id())) {
                throw new SWOTException(
                    "Duplicate strategy."
                );
            }

            for (String factorId : strategy.factorIds()) {
                if (!factors.containsKey(factorId)) {
                    throw new SWOTException(
                        "Unknown factor: " + factorId
                    );
                }
            }

            strategies.put(strategy.id(), strategy);
            statuses.put(
                strategy.id(),
                StrategyStatus.PROPOSED
            );
        }

        synchronized List<Factor> getFactors(Category category) {
            return factors.values()
                    .stream()
                    .filter(f -> f.category() == category)
                    .sorted(
                        Comparator.comparingDouble(
                            Factor::priority
                        ).reversed()
                    )
                    .toList();
        }

        synchronized List<Strategy> getStrategies() {
            return strategies.values()
                    .stream()
                    .sorted(
                        Comparator.comparingDouble(
                            Strategy::score
                        ).reversed()
                    )
                    .toList();
        }

        synchronized void authorizeReviewer(String reviewer) {
            if (reviewer == null || reviewer.isBlank()) {
                throw new SWOTException(
                    "Reviewer identity is required."
                );
            }

            authorizedReviewers.add(reviewer);
        }

        synchronized void transition(
            String strategyId,
            StrategyStatus next
        ) {
            if (!strategies.containsKey(strategyId)) {
                throw new SWOTException("Unknown strategy.");
            }

            StrategyStatus current = statuses.get(strategyId);

            boolean valid = switch (current) {
                case PROPOSED ->
                    next == StrategyStatus.UNDER_REVIEW;
                case UNDER_REVIEW ->
                    next == StrategyStatus.APPROVED
                    || next == StrategyStatus.REJECTED;
                case APPROVED ->
                    next == StrategyStatus.IMPLEMENTED;
                case REJECTED, IMPLEMENTED -> false;
            };

            if (!valid) {
                throw new SWOTException(
                    "Invalid strategy state transition: "
                    + current + " -> " + next
                );
            }

            statuses.put(strategyId, next);
        }

        synchronized void recordDecision(
            StrategyDecision decision
        ) {
            if (!authorizedReviewers.contains(decision.reviewer())) {
                throw new SWOTException(
                    "Reviewer is not authorized."
                );
            }

            if (!strategies.containsKey(decision.strategyId())) {
                throw new SWOTException(
                    "Unknown strategy."
                );
            }

            StrategyStatus current =
                    statuses.get(decision.strategyId());

            if (current != StrategyStatus.UNDER_REVIEW) {
                throw new SWOTException(
                    "Strategy is not awaiting review."
                );
            }

            transition(
                decision.strategyId(),
                decision.approved()
                    ? StrategyStatus.APPROVED
                    : StrategyStatus.REJECTED
            );
        }

        synchronized StrategyStatus getStatus(String strategyId) {
            if (!statuses.containsKey(strategyId)) {
                throw new SWOTException("Unknown strategy.");
            }

            return statuses.get(strategyId);
        }
    }

    static class TOWSService {

        private final AnalysisRepository repository;

        TOWSService(AnalysisRepository repository) {
            this.repository = repository;
        }

        List<Strategy> generate() {
            List<Strategy> result = new ArrayList<>();

            generatePair(
                StrategyType.SO,
                Category.STRENGTH,
                Category.OPPORTUNITY,
                result
            );

            generatePair(
                StrategyType.WO,
                Category.WEAKNESS,
                Category.OPPORTUNITY,
                result
            );

            generatePair(
                StrategyType.ST,
                Category.STRENGTH,
                Category.THREAT,
                result
            );

            generatePair(
                StrategyType.WT,
                Category.WEAKNESS,
                Category.THREAT,
                result
            );

            result.sort(
                Comparator.comparingDouble(
                    Strategy::score
                ).reversed()
            );

            return List.copyOf(result);
        }

        private void generatePair(
            StrategyType type,
            Category firstCategory,
            Category secondCategory,
            List<Strategy> result
        ) {
            List<Factor> first =
                    repository.getFactors(firstCategory);

            List<Factor> second =
                    repository.getFactors(secondCategory);

            for (Factor a : first) {
                for (Factor b : second) {
                    int benefit = Math.max(
                        1,
                        Math.min(
                            10,
                            (int) Math.round(
                                (a.priority() + b.priority()) * 2
                            )
                        )
                    );

                    double feasibility =
                            (a.confidence() + b.confidence()) / 2;

                    int cost = Math.max(1, 11 - benefit);

                    String id = UUID.randomUUID().toString();

                    Strategy strategy = new Strategy(
                        id,
                        type,
                        List.of(a.id(), b.id()),
                        benefit,
                        cost,
                        feasibility,
                        type + " strategy linking "
                        + a.description() + " with "
                        + b.description()
                    );

                    repository.addStrategy(strategy);
                    result.add(strategy);
                }
            }
        }
    }

    static class GovernanceService {
        private final AnalysisRepository repository;

        GovernanceService(AnalysisRepository repository) {
            this.repository = repository;
        }

        void submitForReview(String strategyId) {
            repository.transition(
                strategyId,
                StrategyStatus.UNDER_REVIEW
            );
        }

        void decide(StrategyDecision decision) {
            repository.recordDecision(decision);
        }

        boolean eligibleForImplementation(
            String strategyId,
            int availableCapacity,
            double minimumFeasibility
        ) {
            if (availableCapacity < 0
                    || minimumFeasibility < 0
                    || minimumFeasibility > 1) {
                throw new SWOTException(
                    "Invalid resource constraints."
                );
            }

            Strategy strategy = repository.getStrategies()
                    .stream()
                    .filter(s -> s.id().equals(strategyId))
                    .findFirst()
                    .orElseThrow(
                        () -> new SWOTException("Unknown strategy.")
                    );

            return repository.getStatus(strategyId)
                    == StrategyStatus.APPROVED
                    && strategy.implementationCost()
                    <= availableCapacity
                    && strategy.feasibility()
                    >= minimumFeasibility;
        }
    }

    static class ReportingService {
        private final AnalysisRepository repository;

        ReportingService(AnalysisRepository repository) {
            this.repository = repository;
        }

        void printReport() {
            System.out.println("\nSWOT ANALYSIS");

            for (Category category : Category.values()) {
                System.out.println("\n" + category);

                repository.getFactors(category)
                        .forEach(factor ->
                            System.out.printf(
                                "%s | %s | Impact=%d | "
                                + "Confidence=%.2f | Priority=%.2f%n",
                                factor.id(),
                                factor.description(),
                                factor.impact(),
                                factor.confidence(),
                                factor.priority()
                            )
                        );
            }

            System.out.println("\nTOWS STRATEGIES");

            repository.getStrategies()
                    .forEach(strategy ->
                        System.out.printf(
                            "%s | %s | Score=%.2f | Cost=%d%n",
                            strategy.id(),
                            strategy.type(),
                            strategy.score(),
                            strategy.implementationCost()
                        )
                    );
        }
    }

    public static void main(String[] args) {
        try {
            AnalysisRepository repository =
                    new AnalysisRepository();

            List<Factor> factors = List.of(
                new Factor(
                    "S1", Category.STRENGTH,
                    "Experienced technical workforce",
                    5, 0.95, "Workforce assessment", "HR"
                ),
                new Factor(
                    "S2", Category.STRENGTH,
                    "Established customer relationships",
                    4, 0.90, "Retention report", "Sales"
                ),
                new Factor(
                    "W1", Category.WEAKNESS,
                    "Legacy infrastructure",
                    5, 0.95, "Infrastructure audit", "IT"
                ),
                new Factor(
                    "W2", Category.WEAKNESS,
                    "Limited R&D funding",
                    4, 0.85, "Financial report", "Finance"
                ),
                new Factor(
                    "O1", Category.OPPORTUNITY,
                    "Enterprise cloud adoption",
                    5, 0.90, "Market research", "Strategy"
                ),
                new Factor(
                    "O2", Category.OPPORTUNITY,
                    "Cybersecurity market growth",
                    4, 0.95, "Industry research", "Sales"
                ),
                new Factor(
                    "T1", Category.THREAT,
                    "Increasing cyberattacks",
                    5, 0.95, "Threat assessment", "Security"
                ),
                new Factor(
                    "T2", Category.THREAT,
                    "Aggressive competition",
                    4, 0.90, "Competitor analysis", "Strategy"
                )
            );

            factors.forEach(repository::addFactor);

            TOWSService tows =
                    new TOWSService(repository);

            tows.generate();

            ReportingService reporting =
                    new ReportingService(repository);

            reporting.printReport();

            GovernanceService governance =
                    new GovernanceService(repository);

            List<Strategy> strategies =
                    repository.getStrategies();

            if (!strategies.isEmpty()) {
                Strategy selected = strategies.get(0);

                repository.authorizeReviewer(
                    "strategy.director"
                );

                governance.submitForReview(selected.id());

                governance.decide(
                    new StrategyDecision(
                        selected.id(),
                        "strategy.director",
                        true,
                        "Strategic and resource assessment accepted."
                    )
                );

                System.out.println(
                    "\nImplementation eligibility: "
                    + governance.eligibleForImplementation(
                        selected.id(),
                        10,
                        0.5
                    )
                );

                System.out.println(
                    "Strategy status: "
                    + repository.getStatus(selected.id())
                );
            }

            System.out.println("\nEnterprise validation passed.");

        } catch (RuntimeException error) {
            System.err.println(
                "SWOT enterprise failure: " + error.getMessage()
            );

            System.exit(1);
        }
    }
}
