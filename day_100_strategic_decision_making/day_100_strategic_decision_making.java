import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumSet;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

public class StrategicDecisionSystem {

    enum Status {
        DRAFT,
        EVALUATING,
        REVIEW,
        APPROVED,
        REJECTED,
        DEFERRED,
        IMPLEMENTED
    }

    enum RiskSeverity {
        LOW,
        MEDIUM,
        HIGH,
        CRITICAL
    }

    record Criterion(
        String name,
        double weight,
        boolean maximize
    ) {
        Criterion {
            if (name == null || name.isBlank()) {
                throw new IllegalArgumentException(
                    "Criterion name is required."
                );
            }

            if (!Double.isFinite(weight) || weight < 0) {
                throw new IllegalArgumentException(
                    "Invalid criterion weight."
                );
            }
        }
    }

    record Risk(
        String description,
        double probability,
        double impact,
        RiskSeverity severity
    ) {
        Risk {
            Objects.requireNonNull(description);
            Objects.requireNonNull(severity);

            if (!Double.isFinite(probability) ||
                probability < 0 || probability > 1 ||
                !Double.isFinite(impact) || impact < 0) {
                throw new IllegalArgumentException("Invalid risk.");
            }
        }

        double expectedLoss() {
            return probability * impact;
        }
    }

    record Alternative(
        String id,
        String name,
        Map<String, Double> scores,
        double cost,
        double benefit,
        List<Risk> risks,
        Set<String> satisfiedRequirements
    ) {
        Alternative {
            if (id == null || id.isBlank() ||
                name == null || name.isBlank()) {
                throw new IllegalArgumentException(
                    "Alternative identity is required."
                );
            }

            if (!Double.isFinite(cost) || cost < 0 ||
                !Double.isFinite(benefit) || benefit < 0) {
                throw new IllegalArgumentException(
                    "Invalid financial values."
                );
            }

            scores = Map.copyOf(scores);
            risks = List.copyOf(risks);
            satisfiedRequirements = Set.copyOf(satisfiedRequirements);
        }

        double expectedLoss() {
            return risks.stream()
                .mapToDouble(Risk::expectedLoss)
                .sum();
        }

        boolean hasCriticalRisk() {
            return risks.stream()
                .anyMatch(r -> r.severity() == RiskSeverity.CRITICAL);
        }

        double netValue() {
            return benefit - cost - expectedLoss();
        }
    }

    record Approval(
        String role,
        String reviewer,
        String rationale,
        Instant timestamp
    ) {
        Approval {
            if (role == null || role.isBlank() ||
                reviewer == null || reviewer.isBlank() ||
                rationale == null || rationale.isBlank()) {
                throw new IllegalArgumentException(
                    "Complete approval information is required."
                );
            }

            Objects.requireNonNull(timestamp);
        }
    }

    record DecisionEvent(
        Status previous,
        Status current,
        String actor,
        String rationale,
        Instant timestamp
    ) {}

    record Policy(
        double budget,
        double minimumScore,
        double minimumNetValue,
        Set<String> mandatoryRequirements,
        Set<String> requiredApprovalRoles,
        boolean prohibitCriticalRisk
    ) {
        Policy {
            if (!Double.isFinite(budget) || budget < 0 ||
                !Double.isFinite(minimumScore) ||
                minimumScore < 0 || minimumScore > 100 ||
                !Double.isFinite(minimumNetValue)) {
                throw new IllegalArgumentException(
                    "Invalid decision policy."
                );
            }

            mandatoryRequirements = Set.copyOf(
                mandatoryRequirements
            );

            requiredApprovalRoles = Set.copyOf(
                requiredApprovalRoles
            );

            if (requiredApprovalRoles.isEmpty()) {
                throw new IllegalArgumentException(
                    "At least one approval role is required."
                );
            }
        }
    }

    record Evaluation(
        String alternativeId,
        String alternativeName,
        double score,
        double expectedLoss,
        double netValue,
        boolean eligible,
        List<String> violations
    ) {}

    static class DecisionException extends RuntimeException {
        DecisionException(String message) {
            super(message);
        }
    }

    interface DecisionEvaluator {
        List<Evaluation> evaluate();
    }

    static class DecisionCase implements DecisionEvaluator {

        private final String id = UUID.randomUUID().toString();
        private final String title;
        private final String objective;
        private final String owner;
        private final List<Criterion> criteria;
        private final List<Alternative> alternatives;
        private final Policy policy;

        private final Map<String, Approval> approvals =
            new HashMap<>();

        private final List<DecisionEvent> history =
            new ArrayList<>();

        private Status status = Status.DRAFT;
        private String selectedAlternative;
        private String selectionRationale;

        private static final Map<Status, Set<Status>> TRANSITIONS =
            Map.of(
                Status.DRAFT, EnumSet.of(
                    Status.EVALUATING, Status.REJECTED
                ),
                Status.EVALUATING, EnumSet.of(
                    Status.REVIEW, Status.REJECTED, Status.DEFERRED
                ),
                Status.REVIEW, EnumSet.of(
                    Status.APPROVED, Status.REJECTED, Status.DEFERRED
                ),
                Status.APPROVED, EnumSet.of(
                    Status.IMPLEMENTED, Status.DEFERRED
                ),
                Status.REJECTED, EnumSet.of(Status.DRAFT),
                Status.DEFERRED, EnumSet.of(
                    Status.EVALUATING, Status.REVIEW, Status.REJECTED
                ),
                Status.IMPLEMENTED, EnumSet.noneOf(Status.class)
            );

        DecisionCase(
            String title,
            String objective,
            String owner,
            List<Criterion> criteria,
            List<Alternative> alternatives,
            Policy policy
        ) {
            if (title == null || title.isBlank() ||
                objective == null || objective.isBlank() ||
                owner == null || owner.isBlank()) {
                throw new IllegalArgumentException(
                    "Decision identity and ownership are required."
                );
            }

            this.title = title;
            this.objective = objective;
            this.owner = owner;
            this.criteria = List.copyOf(criteria);
            this.alternatives = List.copyOf(alternatives);
            this.policy = Objects.requireNonNull(policy);

            validate();
        }

        private void validate() {
            if (criteria.isEmpty() || alternatives.isEmpty()) {
                throw new IllegalArgumentException(
                    "Criteria and alternatives are required."
                );
            }

            Set<String> criterionNames = new HashSet<>();

            double totalWeight = criteria.stream()
                .mapToDouble(Criterion::weight)
                .sum();

            if (totalWeight <= 0) {
                throw new IllegalArgumentException(
                    "Criterion weights must have a positive total."
                );
            }

            for (Criterion criterion : criteria) {
                if (!criterionNames.add(criterion.name())) {
                    throw new IllegalArgumentException(
                        "Duplicate criterion: " + criterion.name()
                    );
                }
            }

            Set<String> optionIds = new HashSet<>();

            for (Alternative alternative : alternatives) {
                if (!optionIds.add(alternative.id())) {
                    throw new IllegalArgumentException(
                        "Duplicate alternative ID."
                    );
                }

                for (Criterion criterion : criteria) {
                    Double score = alternative.scores().get(
                        criterion.name()
                    );

                    if (score == null ||
                        !Double.isFinite(score) ||
                        score < 0 || score > 100) {
                        throw new IllegalArgumentException(
                            "Invalid score for " +
                            alternative.name() + ": " +
                            criterion.name()
                        );
                    }
                }
            }
        }

        @Override
        public List<Evaluation> evaluate() {
            double totalWeight = criteria.stream()
                .mapToDouble(Criterion::weight)
                .sum();

            List<Evaluation> results = new ArrayList<>();

            for (Alternative alternative : alternatives) {
                double weightedScore = 0;

                for (Criterion criterion : criteria) {
                    double min = alternatives.stream()
                        .mapToDouble(a ->
                            a.scores().get(criterion.name())
                        )
                        .min()
                        .orElseThrow();

                    double max = alternatives.stream()
                        .mapToDouble(a ->
                            a.scores().get(criterion.name())
                        )
                        .max()
                        .orElseThrow();

                    double value = alternative.scores().get(
                        criterion.name()
                    );

                    double normalized;

                    if (max == min) {
                        normalized = 100;
                    } else if (criterion.maximize()) {
                        normalized =
                            (value - min) / (max - min) * 100;
                    } else {
                        normalized =
                            (max - value) / (max - min) * 100;
                    }

                    weightedScore +=
                        normalized * criterion.weight();
                }

                weightedScore /= totalWeight;

                List<String> violations = new ArrayList<>();

                if (alternative.cost() > policy.budget()) {
                    violations.add("Budget exceeded.");
                }

                if (weightedScore < policy.minimumScore()) {
                    violations.add("Strategic score below threshold.");
                }

                if (alternative.netValue() <
                    policy.minimumNetValue()) {
                    violations.add("Net value below threshold.");
                }

                Set<String> missingRequirements =
                    new HashSet<>(policy.mandatoryRequirements());

                missingRequirements.removeAll(
                    alternative.satisfiedRequirements()
                );

                if (!missingRequirements.isEmpty()) {
                    violations.add(
                        "Missing requirements: " +
                        missingRequirements
                    );
                }

                if (policy.prohibitCriticalRisk() &&
                    alternative.hasCriticalRisk()) {
                    violations.add("Critical risk is prohibited.");
                }

                results.add(new Evaluation(
                    alternative.id(),
                    alternative.name(),
                    weightedScore,
                    alternative.expectedLoss(),
                    alternative.netValue(),
                    violations.isEmpty(),
                    List.copyOf(violations)
                ));
            }

            return results.stream()
                .sorted(
                    Comparator
                        .comparing(Evaluation::eligible).reversed()
                        .thenComparing(
                            Evaluation::score,
                            Comparator.reverseOrder()
                        )
                        .thenComparing(
                            Evaluation::netValue,
                            Comparator.reverseOrder()
                        )
                )
                .toList();
        }

        void select(String alternativeId, String rationale) {
            if (status != Status.REVIEW) {
                throw new DecisionException(
                    "Selection requires REVIEW status."
                );
            }

            if (rationale == null || rationale.isBlank()) {
                throw new DecisionException(
                    "Selection rationale is mandatory."
                );
            }

            Evaluation selected = evaluate().stream()
                .filter(e -> e.alternativeId().equals(alternativeId))
                .findFirst()
                .orElseThrow(() ->
                    new DecisionException("Alternative not found.")
                );

            if (!selected.eligible()) {
                throw new DecisionException(
                    "Selected alternative is ineligible."
                );
            }

            selectedAlternative = alternativeId;
            selectionRationale = rationale;
        }

        void approve(Approval approval) {
            if (status != Status.REVIEW) {
                throw new DecisionException(
                    "Approvals require REVIEW status."
                );
            }

            if (!policy.requiredApprovalRoles().contains(
                approval.role()
            )) {
                throw new DecisionException(
                    "Reviewer role is not authorized."
                );
            }

            if (approvals.putIfAbsent(
                approval.role(), approval
            ) != null) {
                throw new DecisionException(
                    "Duplicate approval for role: " + approval.role()
                );
            }
        }

        void transition(
            Status next,
            String actor,
            String rationale
        ) {
            if (actor == null || actor.isBlank()) {
                throw new DecisionException("Actor is required.");
            }

            if (!TRANSITIONS.get(status).contains(next)) {
                throw new DecisionException(
                    "Invalid transition: " + status + " -> " + next
                );
            }

            if (next == Status.APPROVED) {
                if (selectedAlternative == null) {
                    throw new DecisionException(
                        "No alternative has been selected."
                    );
                }

                Set<String> missing = new HashSet<>(
                    policy.requiredApprovalRoles()
                );

                missing.removeAll(approvals.keySet());

                if (!missing.isEmpty()) {
                    throw new DecisionException(
                        "Missing approvals: " + missing
                    );
                }

                boolean eligible = evaluate().stream()
                    .anyMatch(e ->
                        e.alternativeId().equals(selectedAlternative) &&
                        e.eligible()
                    );

                if (!eligible) {
                    throw new DecisionException(
                        "Selected alternative is no longer eligible."
                    );
                }
            }

            Status previous = status;
            status = next;

            history.add(new DecisionEvent(
                previous,
                next,
                actor,
                rationale == null ? "" : rationale,
                Instant.now()
            ));
        }

        void printReport() {
            System.out.println("\nENTERPRISE DECISION REPORT");
            System.out.println("Title: " + title);
            System.out.println("Owner: " + owner);
            System.out.println("Objective: " + objective);
            System.out.println("ID: " + id);
            System.out.println("Status: " + status);

            System.out.printf(
                "%-25s %12s %15s %15s %12s%n",
                "Alternative",
                "Score",
                "Expected Loss",
                "Net Value",
                "Eligible"
            );

            for (Evaluation evaluation : evaluate()) {
                System.out.printf(
                    "%-25s %12.2f %15.2f %15.2f %12s%n",
                    evaluation.alternativeName(),
                    evaluation.score(),
                    evaluation.expectedLoss(),
                    evaluation.netValue(),
                    evaluation.eligible()
                );

                evaluation.violations().forEach(
                    reason -> System.out.println("  - " + reason)
                );
            }

            System.out.println(
                "Selected alternative: " + selectedAlternative
            );

            System.out.println(
                "Approvals: " + approvals.keySet()
            );

            System.out.println(
                "Selection rationale: " + selectionRationale
            );

            System.out.println("\nAUDIT HISTORY");

            history.forEach(event -> System.out.println(
                event.timestamp() + " | " +
                event.previous() + " -> " +
                event.current() + " | " +
                event.actor() + " | " +
                event.rationale()
            ));
        }
    }

    public static void main(String[] args) {
        List<Criterion> criteria = List.of(
            new Criterion("Strategic Alignment", 0.30, true),
            new Criterion("Financial Return", 0.25, true),
            new Criterion("Feasibility", 0.20, true),
            new Criterion("Operational Resilience", 0.15, true),
            new Criterion("Regulatory Compliance", 0.10, true)
        );

        List<Alternative> alternatives = List.of(
            new Alternative(
                "ALT-01",
                "Cloud Modernization",
                Map.of(
                    "Strategic Alignment", 95.0,
                    "Financial Return", 90.0,
                    "Feasibility", 75.0,
                    "Operational Resilience", 85.0,
                    "Regulatory Compliance", 88.0
                ),
                500000,
                850000,
                List.of(
                    new Risk(
                        "Migration disruption",
                        0.20,
                        100000,
                        RiskSeverity.HIGH
                    )
                ),
                Set.of("SECURITY_REVIEW", "DATA_RESIDENCY")
            ),

            new Alternative(
                "ALT-02",
                "Hybrid Infrastructure",
                Map.of(
                    "Strategic Alignment", 90.0,
                    "Financial Return", 85.0,
                    "Feasibility", 85.0,
                    "Operational Resilience", 95.0,
                    "Regulatory Compliance", 96.0
                ),
                550000,
                900000,
                List.of(
                    new Risk(
                        "Integration complexity",
                        0.10,
                        70000,
                        RiskSeverity.MEDIUM
                    )
                ),
                Set.of("SECURITY_REVIEW", "DATA_RESIDENCY")
            ),

            new Alternative(
                "ALT-03",
                "Legacy Expansion",
                Map.of(
                    "Strategic Alignment", 65.0,
                    "Financial Return", 70.0,
                    "Feasibility", 95.0,
                    "Operational Resilience", 65.0,
                    "Regulatory Compliance", 80.0
                ),
                350000,
                500000,
                List.of(
                    new Risk(
                        "Security exposure",
                        0.40,
                        200000,
                        RiskSeverity.CRITICAL
                    )
                ),
                Set.of("SECURITY_REVIEW")
            )
        );

        Policy policy = new Policy(
            600000,
            50,
            0,
            Set.of("SECURITY_REVIEW", "DATA_RESIDENCY"),
            Set.of("CFO", "CTO", "CISO"),
            true
        );

        try {
            DecisionCase decision = new DecisionCase(
                "Enterprise Digital Transformation",
                "Select a five-year infrastructure strategy.",
                "Chief Strategy Officer",
                criteria,
                alternatives,
                policy
            );

            decision.printReport();

            decision.transition(
                Status.EVALUATING,
                "Strategy Analyst",
                "Initial evaluation completed."
            );

            decision.transition(
                Status.REVIEW,
                "Strategy Committee",
                "Governance review started."
            );

            Evaluation winner = decision.evaluate().stream()
                .filter(Evaluation::eligible)
                .findFirst()
                .orElseThrow(() ->
                    new DecisionException("No eligible alternative.")
                );

            decision.select(
                winner.alternativeId(),
                "Highest eligible score and positive risk-adjusted value."
            );

            decision.approve(new Approval(
                "CFO",
                "Finance Director",
                "Financial assumptions verified.",
                Instant.now()
            ));

            decision.approve(new Approval(
                "CTO",
                "Technology Director",
                "Technical feasibility verified.",
                Instant.now()
            ));

            decision.approve(new Approval(
                "CISO",
                "Security Director",
                "Security and compliance verified.",
                Instant.now()
            ));

            decision.transition(
                Status.APPROVED,
                "Executive Committee",
                "All required approvals received."
            );

            decision.transition(
                Status.IMPLEMENTED,
                "Implementation Director",
                "Implementation authorized."
            );

            decision.printReport();

        } catch (DecisionException | IllegalArgumentException error) {
            System.err.println(
                "Decision processing failed: " + error.getMessage()
            );
            System.exitCode = 1;
        }
    }
}
