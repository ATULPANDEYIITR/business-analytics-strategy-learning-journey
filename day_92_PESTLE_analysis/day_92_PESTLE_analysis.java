import java.time.Instant;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumMap;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.stream.Collectors;

/*
 * PESTLE Enterprise Strategic Assessment System
 *
 * Java 17 implementation featuring:
 * - Immutable domain records
 * - Enterprise validation
 * - Factor lifecycle management
 * - Weighted policy evaluation
 * - Strategic scenario analysis
 * - Audit events
 * - Merge-ready reporting
 */

public class PESTLEEnterprise {

    enum Category {
        POLITICAL,
        ECONOMIC,
        SOCIAL,
        TECHNOLOGICAL,
        LEGAL,
        ENVIRONMENTAL
    }

    enum FactorType {
        THREAT,
        OPPORTUNITY
    }

    enum Priority {
        LOW,
        MEDIUM,
        HIGH,
        CRITICAL
    }

    enum Lifecycle {
        IDENTIFIED,
        ASSESSED,
        APPROVED,
        UNDER_MITIGATION,
        CLOSED
    }

    record Factor(
        String id,
        Category category,
        String title,
        String description,
        int likelihood,
        int impact,
        FactorType type,
        String owner,
        String evidence,
        String mitigation,
        Lifecycle lifecycle,
        Instant createdAt,
        long version
    ) {
        Factor {
            Objects.requireNonNull(id);
            Objects.requireNonNull(category);
            Objects.requireNonNull(type);
            Objects.requireNonNull(lifecycle);
            Objects.requireNonNull(createdAt);

            if (id.isBlank() || title == null || title.isBlank()
                    || description == null || description.isBlank()
                    || owner == null || owner.isBlank()) {
                throw new IllegalArgumentException(
                    "Required factor fields are missing."
                );
            }

            if (likelihood < 1 || likelihood > 5
                    || impact < 1 || impact > 5) {
                throw new IllegalArgumentException(
                    "Scores must be between 1 and 5."
                );
            }

            if (version < 1) {
                throw new IllegalArgumentException(
                    "Version must be positive."
                );
            }
        }

        int score() {
            return likelihood * impact;
        }

        Priority priority() {
            if (score() >= 20) return Priority.CRITICAL;
            if (score() >= 15) return Priority.HIGH;
            if (score() >= 8) return Priority.MEDIUM;
            return Priority.LOW;
        }

        Factor updateScores(int newLikelihood, int newImpact) {
            return new Factor(
                id,
                category,
                title,
                description,
                newLikelihood,
                newImpact,
                type,
                owner,
                evidence,
                mitigation,
                lifecycle,
                createdAt,
                version + 1
            );
        }

        Factor transition(Lifecycle next) {
            Map<Lifecycle, List<Lifecycle>> allowed = Map.of(
                Lifecycle.IDENTIFIED,
                List.of(Lifecycle.ASSESSED),
                Lifecycle.ASSESSED,
                List.of(Lifecycle.APPROVED, Lifecycle.CLOSED),
                Lifecycle.APPROVED,
                List.of(Lifecycle.UNDER_MITIGATION, Lifecycle.CLOSED),
                Lifecycle.UNDER_MITIGATION,
                List.of(Lifecycle.CLOSED),
                Lifecycle.CLOSED,
                List.of()
            );

            if (!allowed.get(lifecycle).contains(next)) {
                throw new IllegalStateException(
                    "Invalid lifecycle transition: "
                    + lifecycle + " -> " + next
                );
            }

            return new Factor(
                id, category, title, description,
                likelihood, impact, type, owner,
                evidence, mitigation, next,
                createdAt, version + 1
            );
        }
    }

    record AssessmentPolicy(
        Map<Category, Double> weights,
        int criticalThreshold,
        int highThreshold,
        int mediumThreshold
    ) {
        AssessmentPolicy {
            EnumMap<Category, Double> copy =
                new EnumMap<>(Category.class);

            copy.putAll(weights);

            for (Category category : Category.values()) {
                double weight = copy.getOrDefault(category, 1.0);

                if (!Double.isFinite(weight)
                        || weight <= 0 || weight > 10) {
                    throw new IllegalArgumentException(
                        "Invalid category weight."
                    );
                }

                copy.put(category, weight);
            }

            weights = Map.copyOf(copy);

            if (criticalThreshold <= highThreshold
                    || highThreshold <= mediumThreshold
                    || mediumThreshold <= 0) {
                throw new IllegalArgumentException(
                    "Priority thresholds are inconsistent."
                );
            }
        }

        double calculate(Factor factor) {
            return factor.score() * weights.get(factor.category());
        }

        Priority classify(Factor factor) {
            double score = calculate(factor);

            if (score >= criticalThreshold) return Priority.CRITICAL;
            if (score >= highThreshold) return Priority.HIGH;
            if (score >= mediumThreshold) return Priority.MEDIUM;

            return Priority.LOW;
        }
    }

    record AuditEvent(
        String eventId,
        String factorId,
        String action,
        String actor,
        Instant timestamp,
        String details
    ) {}

    record CategoryReport(
        Category category,
        long factorCount,
        double averageScore,
        long threats,
        long opportunities,
        double weightedScore
    ) {}

    static class AssessmentException extends RuntimeException {
        AssessmentException(String message) {
            super(message);
        }
    }

    static class FactorRepository {
        private final Map<String, Factor> storage = new HashMap<>();

        synchronized void insert(Factor factor) {
            if (storage.containsKey(factor.id())) {
                throw new AssessmentException("Duplicate factor ID.");
            }

            storage.put(factor.id(), factor);
        }

        synchronized Factor get(String id) {
            Factor factor = storage.get(id);

            if (factor == null) {
                throw new AssessmentException("Factor not found.");
            }

            return factor;
        }

        synchronized void update(
            String id,
            long expectedVersion,
            Factor updated
        ) {
            Factor current = get(id);

            if (current.version() != expectedVersion) {
                throw new AssessmentException(
                    "Concurrent modification detected."
                );
            }

            if (!updated.id().equals(id)
                    || updated.version() != current.version() + 1) {
                throw new AssessmentException(
                    "Invalid updated factor."
                );
            }

            storage.put(id, updated);
        }

        synchronized void delete(String id) {
            if (storage.remove(id) == null) {
                throw new AssessmentException("Factor not found.");
            }
        }

        synchronized List<Factor> findAll() {
            return List.copyOf(storage.values());
        }
    }

    static class AssessmentService {
        private final FactorRepository repository;
        private final AssessmentPolicy policy;
        private final List<AuditEvent> audit = new ArrayList<>();

        AssessmentService(
            FactorRepository repository,
            AssessmentPolicy policy
        ) {
            this.repository = repository;
            this.policy = policy;
        }

        void register(Factor factor, String actor) {
            repository.insert(factor);

            log(factor.id(), "REGISTERED", actor, factor.title());
        }

        void reviseScores(
            String id,
            long expectedVersion,
            int likelihood,
            int impact,
            String actor
        ) {
            Factor current = repository.get(id);

            Factor updated = current.updateScores(
                likelihood,
                impact
            );

            repository.update(id, expectedVersion, updated);

            log(id, "SCORE_UPDATED", actor,
                "New score: " + updated.score());
        }

        void transition(
            String id,
            Lifecycle next,
            String actor
        ) {
            Factor current = repository.get(id);
            Factor updated = current.transition(next);

            repository.update(
                id,
                current.version(),
                updated
            );

            log(id, "LIFECYCLE_CHANGED", actor, next.name());
        }

        List<Factor> ranked() {
            return repository.findAll()
                .stream()
                .sorted(
                    Comparator
                        .comparingDouble(policy::calculate)
                        .reversed()
                        .thenComparing(
                            Comparator.comparingInt(Factor::score)
                                .reversed()
                        )
                )
                .toList();
        }

        List<CategoryReport> categoryReports() {
            return java.util.Arrays.stream(Category.values())
                .map(category -> {
                    List<Factor> factors = repository.findAll()
                        .stream()
                        .filter(f -> f.category() == category)
                        .toList();

                    double average = factors.stream()
                        .mapToInt(Factor::score)
                        .average()
                        .orElse(0);

                    long threats = factors.stream()
                        .filter(f -> f.type() == FactorType.THREAT)
                        .count();

                    long opportunities = factors.stream()
                        .filter(f -> f.type() == FactorType.OPPORTUNITY)
                        .count();

                    double weighted = factors.stream()
                        .mapToDouble(policy::calculate)
                        .sum();

                    return new CategoryReport(
                        category,
                        factors.size(),
                        average,
                        threats,
                        opportunities,
                        weighted
                    );
                })
                .toList();
        }

        Map<String, Integer> simulate(
            int likelihoodAdjustment,
            int impactAdjustment
        ) {
            if (Math.abs(likelihoodAdjustment) > 4
                    || Math.abs(impactAdjustment) > 4) {
                throw new IllegalArgumentException(
                    "Invalid scenario adjustment."
                );
            }

            return ranked().stream().collect(
                Collectors.toMap(
                    Factor::id,
                    factor -> {
                        int likelihood = Math.max(
                            1,
                            Math.min(
                                5,
                                factor.likelihood() + likelihoodAdjustment
                            )
                        );

                        int impact = Math.max(
                            1,
                            Math.min(
                                5,
                                factor.impact() + impactAdjustment
                            )
                        );

                        return likelihood * impact;
                    }
                )
            );
        }

        void log(
            String factorId,
            String action,
            String actor,
            String details
        ) {
            audit.add(new AuditEvent(
                UUID.randomUUID().toString(),
                factorId,
                action,
                actor,
                Instant.now(),
                details
            ));
        }

        List<AuditEvent> auditEvents() {
            return List.copyOf(audit);
        }

        void printReport() {
            System.out.println("\nCATEGORY REPORT");

            categoryReports().forEach(System.out::println);

            System.out.println("\nPRIORITISED FACTORS");

            ranked().forEach(factor -> System.out.printf(
                "%s | %s | Score=%d | Weighted=%.2f | %s | %s%n",
                factor.id(),
                factor.category(),
                factor.score(),
                policy.calculate(factor),
                policy.classify(factor),
                factor.type()
            ));

            System.out.println("\nAUDIT EVENT COUNT: " + audit.size());
        }
    }

    private static Factor createFactor(
        String id,
        Category category,
        String title,
        int likelihood,
        int impact,
        FactorType type,
        String owner
    ) {
        return new Factor(
            id,
            category,
            title,
            "Enterprise strategic assessment of " + title,
            likelihood,
            impact,
            type,
            owner,
            "Documentary evidence and internal assessment",
            "Monitor and manage the identified factor",
            Lifecycle.IDENTIFIED,
            Instant.now(),
            1
        );
    }

    public static void main(String[] args) {
        try {
            EnumMap<Category, Double> weights =
                new EnumMap<>(Category.class);

            for (Category category : Category.values()) {
                weights.put(category, 1.0);
            }

            weights.put(Category.TECHNOLOGICAL, 1.3);
            weights.put(Category.LEGAL, 1.2);

            AssessmentPolicy policy = new AssessmentPolicy(
                weights, 20, 15, 8
            );

            FactorRepository repository = new FactorRepository();

            AssessmentService service =
                new AssessmentService(repository, policy);

            service.register(createFactor(
                "P001", Category.POLITICAL,
                "Government digital infrastructure policy",
                4, 5, FactorType.THREAT, "Policy Team"
            ), "policy.admin");

            service.register(createFactor(
                "E001", Category.ECONOMIC,
                "Interest rate volatility",
                3, 4, FactorType.THREAT, "Finance Team"
            ), "finance.admin");

            service.register(createFactor(
                "S001", Category.SOCIAL,
                "Digital literacy expansion",
                4, 4, FactorType.OPPORTUNITY, "Research Team"
            ), "research.admin");

            service.register(createFactor(
                "T001", Category.TECHNOLOGICAL,
                "Cybersecurity threat escalation",
                5, 5, FactorType.THREAT, "Security Team"
            ), "security.admin");

            service.register(createFactor(
                "L001", Category.LEGAL,
                "Data protection compliance",
                4, 5, FactorType.THREAT, "Legal Team"
            ), "legal.admin");

            service.register(createFactor(
                "ENV001", Category.ENVIRONMENTAL,
                "Data centre energy consumption",
                4, 4, FactorType.THREAT, "Infrastructure Team"
            ), "infrastructure.admin");

            service.register(createFactor(
                "T002", Category.TECHNOLOGICAL,
                "Cloud automation opportunity",
                4, 4, FactorType.OPPORTUNITY, "Engineering Team"
            ), "engineering.admin");

            service.transition(
                "T001", Lifecycle.ASSESSED, "security.manager"
            );

            service.reviseScores(
                "E001", 1, 4, 4, "finance.manager"
            );

            service.printReport();

            System.out.println("\nSCENARIO ANALYSIS");
            System.out.println(service.simulate(1, 0));

            System.out.println("\nAUDIT TRAIL");
            service.auditEvents().forEach(System.out::println);

            try {
                service.reviseScores(
                    "E001", 1, 5, 5, "finance.manager"
                );
            } catch (AssessmentException exception) {
                System.out.println(
                    "Expected concurrency failure: "
                    + exception.getMessage()
                );
            }

            System.out.println("\nEnterprise assessment completed.");

        } catch (Exception exception) {
            System.err.println(
                "Assessment failed: " + exception.getMessage()
            );

            System.exit(1);
        }
    }
}
