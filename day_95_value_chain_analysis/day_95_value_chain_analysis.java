import java.util.*;
import java.util.stream.Collectors;

/*
 * Value Chain Analysis
 * Enterprise-oriented competitive advantage and strategy model.
 *
 * Java version: 17
 * Dependencies: Java standard library only.
 */

public class ValueChainEnterprise {

    enum ActivityCategory {
        PRIMARY,
        SUPPORT
    }

    enum CompetitivePosition {
        STRENGTH,
        PARITY,
        WEAKNESS,
        UNBENCHMARKED
    }

    enum InitiativeStatus {
        PROPOSED,
        APPROVED,
        IMPLEMENTED,
        REJECTED
    }

    static class DomainException extends RuntimeException {
        DomainException(String message) {
            super(message);
        }
    }

    record Activity(
        String id,
        String name,
        ActivityCategory category,
        double cost,
        double performance,
        double strategicImportance,
        Double benchmark,
        String competitiveDriver
    ) {
        Activity {
            if (id == null || id.isBlank() ||
                name == null || name.isBlank() ||
                competitiveDriver == null ||
                competitiveDriver.isBlank()) {
                throw new DomainException(
                    "Activity identification and driver are required."
                );
            }

            Objects.requireNonNull(category, "Category is required.");

            if (!Double.isFinite(cost) || cost < 0) {
                throw new DomainException("Invalid activity cost.");
            }

            if (!Double.isFinite(performance) ||
                performance < 0 || performance > 100) {
                throw new DomainException("Invalid performance score.");
            }

            if (!Double.isFinite(strategicImportance) ||
                strategicImportance < 0 ||
                strategicImportance > 100) {
                throw new DomainException("Invalid strategic importance.");
            }

            if (benchmark != null &&
                (!Double.isFinite(benchmark) ||
                 benchmark < 0 || benchmark > 100)) {
                throw new DomainException("Invalid industry benchmark.");
            }
        }
    }

    record Initiative(
        String id,
        String activityId,
        String description,
        double investment,
        double annualSavings,
        double performanceGain,
        int durationYears,
        double discountRate,
        InitiativeStatus status
    ) {
        Initiative {
            if (id == null || id.isBlank() ||
                activityId == null || activityId.isBlank() ||
                description == null || description.isBlank()) {
                throw new DomainException(
                    "Initiative identification is required."
                );
            }

            if (!Double.isFinite(investment) || investment < 0 ||
                !Double.isFinite(annualSavings) || annualSavings < 0) {
                throw new DomainException(
                    "Invalid financial assumptions."
                );
            }

            if (!Double.isFinite(performanceGain) ||
                performanceGain < 0 || performanceGain > 100) {
                throw new DomainException("Invalid performance gain.");
            }

            if (durationYears < 1 || durationYears > 50) {
                throw new DomainException("Invalid duration.");
            }

            if (!Double.isFinite(discountRate) ||
                discountRate < 0 || discountRate >= 1) {
                throw new DomainException("Invalid discount rate.");
            }

            Objects.requireNonNull(status);
        }
    }

    record ActivityAssessment(
        String activityName,
        ActivityCategory category,
        double cost,
        double costShare,
        double performance,
        Double benchmarkGap,
        CompetitivePosition position,
        double improvementPriority,
        String driver
    ) {}

    record FinancialResult(
        double revenue,
        double totalCost,
        double operatingSurplus,
        double operatingMargin
    ) {}

    record InitiativeEvaluation(
        String description,
        double investment,
        double presentValue,
        double netPresentValue,
        Double paybackYears,
        boolean economicallyViable
    ) {}

    interface FinancialPolicy {
        boolean isInvestmentViable(InitiativeEvaluation evaluation);
    }

    static class PositiveNPVPolicy implements FinancialPolicy {
        @Override
        public boolean isInvestmentViable(
            InitiativeEvaluation evaluation
        ) {
            return evaluation.netPresentValue() > 0;
        }
    }

    static class Repository {
        private final String companyName;
        private final String industry;
        private final double annualRevenue;

        private final Map<String, Activity> activities =
            new LinkedHashMap<>();

        private final Map<String, Initiative> initiatives =
            new LinkedHashMap<>();

        Repository(
            String companyName,
            String industry,
            double annualRevenue
        ) {
            if (companyName == null || companyName.isBlank() ||
                industry == null || industry.isBlank()) {
                throw new DomainException(
                    "Company and industry are required."
                );
            }

            if (!Double.isFinite(annualRevenue) ||
                annualRevenue <= 0) {
                throw new DomainException("Revenue must be positive.");
            }

            this.companyName = companyName;
            this.industry = industry;
            this.annualRevenue = annualRevenue;
        }

        void registerActivity(Activity activity) {
            Objects.requireNonNull(activity);

            if (activities.containsKey(activity.id())) {
                throw new DomainException(
                    "Duplicate activity: " + activity.id()
                );
            }

            activities.put(activity.id(), activity);
        }

        void registerInitiative(Initiative initiative) {
            Objects.requireNonNull(initiative);

            if (!activities.containsKey(initiative.activityId())) {
                throw new DomainException(
                    "Initiative references an unknown activity."
                );
            }

            if (initiatives.containsKey(initiative.id())) {
                throw new DomainException("Duplicate initiative.");
            }

            initiatives.put(initiative.id(), initiative);
        }

        void transitionInitiative(
            String initiativeId,
            InitiativeStatus newStatus
        ) {
            Initiative current = initiatives.get(initiativeId);

            if (current == null) {
                throw new DomainException("Unknown initiative.");
            }

            boolean valid = switch (current.status()) {
                case PROPOSED ->
                    newStatus == InitiativeStatus.APPROVED ||
                    newStatus == InitiativeStatus.REJECTED;

                case APPROVED ->
                    newStatus == InitiativeStatus.IMPLEMENTED ||
                    newStatus == InitiativeStatus.REJECTED;

                case IMPLEMENTED, REJECTED -> false;
            };

            if (!valid) {
                throw new DomainException(
                    "Invalid initiative state transition: " +
                    current.status() + " -> " + newStatus
                );
            }

            initiatives.put(
                initiativeId,
                new Initiative(
                    current.id(),
                    current.activityId(),
                    current.description(),
                    current.investment(),
                    current.annualSavings(),
                    current.performanceGain(),
                    current.durationYears(),
                    current.discountRate(),
                    newStatus
                )
            );
        }

        Collection<Activity> activities() {
            return Collections.unmodifiableCollection(
                activities.values()
            );
        }

        Collection<Initiative> initiatives() {
            return Collections.unmodifiableCollection(
                initiatives.values()
            );
        }

        String companyName() {
            return companyName;
        }

        String industry() {
            return industry;
        }

        double annualRevenue() {
            return annualRevenue;
        }
    }

    static class ValueChainService {
        private final Repository repository;
        private final FinancialPolicy financialPolicy;

        ValueChainService(
            Repository repository,
            FinancialPolicy financialPolicy
        ) {
            this.repository = Objects.requireNonNull(repository);
            this.financialPolicy = Objects.requireNonNull(financialPolicy);
        }

        double totalCost() {
            return repository.activities().stream()
                .mapToDouble(Activity::cost)
                .sum();
        }

        double categoryCost(ActivityCategory category) {
            return repository.activities().stream()
                .filter(a -> a.category() == category)
                .mapToDouble(Activity::cost)
                .sum();
        }

        FinancialResult financialResult() {
            double revenue = repository.annualRevenue();
            double cost = totalCost();
            double surplus = revenue - cost;

            return new FinancialResult(
                revenue,
                cost,
                surplus,
                surplus / revenue * 100
            );
        }

        double valueCreationScore() {
            double totalImportance = repository.activities().stream()
                .mapToDouble(Activity::strategicImportance)
                .sum();

            if (totalImportance == 0) {
                return 0;
            }

            double weightedPerformance =
                repository.activities().stream()
                    .mapToDouble(a ->
                        a.performance() * a.strategicImportance()
                    )
                    .sum();

            return weightedPerformance / totalImportance;
        }

        List<ActivityAssessment> assessActivities() {
            double total = totalCost();

            return repository.activities().stream()
                .map(activity -> {
                    Double gap = activity.benchmark() == null
                        ? null
                        : activity.performance() - activity.benchmark();

                    CompetitivePosition position;

                    if (gap == null) {
                        position = CompetitivePosition.UNBENCHMARKED;
                    } else if (gap >= 10) {
                        position = CompetitivePosition.STRENGTH;
                    } else if (gap <= -10) {
                        position = CompetitivePosition.WEAKNESS;
                    } else {
                        position = CompetitivePosition.PARITY;
                    }

                    double priority =
                        activity.strategicImportance() *
                        (100 - activity.performance()) / 100;

                    return new ActivityAssessment(
                        activity.name(),
                        activity.category(),
                        activity.cost(),
                        total > 0 ? activity.cost() / total * 100 : 0,
                        activity.performance(),
                        gap,
                        position,
                        priority,
                        activity.competitiveDriver()
                    );
                })
                .sorted(
                    Comparator.comparingDouble(
                        ActivityAssessment::improvementPriority
                    ).reversed()
                )
                .collect(Collectors.toUnmodifiableList());
        }

        InitiativeEvaluation evaluateInitiative(Initiative initiative) {
            double presentValue = 0;

            for (int year = 1;
                 year <= initiative.durationYears();
                 year++) {
                presentValue += initiative.annualSavings() /
                    Math.pow(1 + initiative.discountRate(), year);
            }

            double npv = presentValue - initiative.investment();

            Double payback = initiative.annualSavings() > 0
                ? initiative.investment() / initiative.annualSavings()
                : null;

            return new InitiativeEvaluation(
                initiative.description(),
                initiative.investment(),
                presentValue,
                npv,
                payback,
                npv > 0
            );
        }

        List<InitiativeEvaluation> evaluateInitiatives() {
            return repository.initiatives().stream()
                .map(this::evaluateInitiative)
                .collect(Collectors.toUnmodifiableList());
        }

        Map<String, Object> scenario(
            double costReductionPercentage,
            double revenueGrowthPercentage
        ) {
            if (!Double.isFinite(costReductionPercentage) ||
                costReductionPercentage < 0 ||
                costReductionPercentage > 100) {
                throw new DomainException("Invalid cost reduction.");
            }

            if (!Double.isFinite(revenueGrowthPercentage) ||
                revenueGrowthPercentage < -100) {
                throw new DomainException("Invalid revenue growth.");
            }

            double projectedRevenue =
                repository.annualRevenue() *
                (1 + revenueGrowthPercentage / 100);

            double projectedCost =
                totalCost() *
                (1 - costReductionPercentage / 100);

            double surplus = projectedRevenue - projectedCost;

            Map<String, Object> result = new LinkedHashMap<>();

            result.put("projectedRevenue", projectedRevenue);
            result.put("projectedCost", projectedCost);
            result.put("projectedSurplus", surplus);
            result.put(
                "projectedMargin",
                projectedRevenue > 0
                    ? surplus / projectedRevenue * 100
                    : null
            );

            return Collections.unmodifiableMap(result);
        }

        void printReport() {
            FinancialResult result = financialResult();

            System.out.println("\nENTERPRISE VALUE CHAIN REPORT");
            System.out.println("Company: " + repository.companyName());
            System.out.println("Industry: " + repository.industry());

            System.out.printf(
                "Revenue: %.2f%nCost: %.2f%nSurplus: %.2f%nMargin: %.2f%%%n",
                result.revenue(),
                result.totalCost(),
                result.operatingSurplus(),
                result.operatingMargin()
            );

            System.out.printf(
                "Primary activity costs: %.2f%n",
                categoryCost(ActivityCategory.PRIMARY)
            );

            System.out.printf(
                "Support activity costs: %.2f%n",
                categoryCost(ActivityCategory.SUPPORT)
            );

            System.out.printf(
                "Weighted value creation score: %.2f/100%n",
                valueCreationScore()
            );

            System.out.println("\nACTIVITY ASSESSMENTS");

            assessActivities().forEach(item ->
                System.out.printf(
                    "%-30s | %-12s | Cost share: %6.2f%% | " +
                    "Performance: %5.2f | Priority: %5.2f%n",
                    item.activityName(),
                    item.position(),
                    item.costShare(),
                    item.performance(),
                    item.improvementPriority()
                )
            );

            System.out.println("\nINVESTMENT EVALUATION");

            for (Initiative initiative : repository.initiatives()) {
                InitiativeEvaluation evaluation =
                    evaluateInitiative(initiative);

                System.out.printf(
                    "%s | NPV: %.2f | Viable under policy: %s%n",
                    evaluation.description(),
                    evaluation.netPresentValue(),
                    financialPolicy.isInvestmentViable(evaluation)
                );
            }
        }
    }

    static Repository createExampleRepository() {
        Repository repository = new Repository(
            "Apex Manufacturing",
            "Industrial Manufacturing",
            10_000_000
        );

        List<Activity> activities = List.of(
            new Activity(
                "A01", "Inbound Logistics", ActivityCategory.PRIMARY,
                700_000, 78, 80, 80.0, "Supplier coordination"
            ),
            new Activity(
                "A02", "Operations", ActivityCategory.PRIMARY,
                2_400_000, 88, 100, 82.0, "Production efficiency"
            ),
            new Activity(
                "A03", "Outbound Logistics", ActivityCategory.PRIMARY,
                850_000, 82, 75, 85.0, "Delivery reliability"
            ),
            new Activity(
                "A04", "Marketing and Sales", ActivityCategory.PRIMARY,
                1_000_000, 74, 85, 78.0, "Brand differentiation"
            ),
            new Activity(
                "A05", "Service", ActivityCategory.PRIMARY,
                450_000, 91, 90, 80.0, "Customer retention"
            ),
            new Activity(
                "A06", "Procurement", ActivityCategory.SUPPORT,
                550_000, 76, 85, 80.0, "Strategic sourcing"
            ),
            new Activity(
                "A07", "Technology Development", ActivityCategory.SUPPORT,
                800_000, 86, 95, 80.0, "Process innovation"
            ),
            new Activity(
                "A08", "Human Resource Management", ActivityCategory.SUPPORT,
                650_000, 79, 70, 82.0, "Workforce capability"
            ),
            new Activity(
                "A09", "Firm Infrastructure", ActivityCategory.SUPPORT,
                600_000, 83, 80, 80.0, "Organizational governance"
            )
        );

        activities.forEach(repository::registerActivity);

        repository.registerInitiative(new Initiative(
            "I01", "A02", "Production automation",
            300_000, 180_000, 8, 3, 0.08,
            InitiativeStatus.PROPOSED
        ));

        repository.registerInitiative(new Initiative(
            "I02", "A01", "Supplier integration",
            120_000, 75_000, 5, 3, 0.08,
            InitiativeStatus.PROPOSED
        ));

        return repository;
    }

    public static void main(String[] args) {
        try {
            Repository repository = createExampleRepository();

            ValueChainService service = new ValueChainService(
                repository,
                new PositiveNPVPolicy()
            );

            service.printReport();

            System.out.println("\nSCENARIO ANALYSIS");

            System.out.println(
                service.scenario(10, 5)
            );

            // Validate the baseline financial model.
            if (Math.abs(service.totalCost() - 8_000_000) > 0.001) {
                throw new DomainException("Cost reconciliation failed.");
            }

            if (Math.abs(
                service.financialResult().operatingMargin() - 20
            ) > 0.001) {
                throw new DomainException("Margin validation failed.");
            }

            // Demonstrate a controlled initiative state transition.
            repository.transitionInitiative(
                "I01",
                InitiativeStatus.APPROVED
            );

            repository.transitionInitiative(
                "I01",
                InitiativeStatus.IMPLEMENTED
            );

            System.out.println(
                "\nInitiative I01 state: " +
                repository.initiatives().stream()
                    .filter(i -> i.id().equals("I01"))
                    .findFirst()
                    .orElseThrow()
                    .status()
            );

            // A terminal state cannot be changed.
            try {
                repository.transitionInitiative(
                    "I01",
                    InitiativeStatus.REJECTED
                );

                throw new DomainException(
                    "Invalid transition was accepted."
                );
            } catch (DomainException exception) {
                if (!exception.getMessage().startsWith(
                    "Invalid initiative state transition"
                )) {
                    throw exception;
                }

                System.out.println(
                    "Invalid state transition correctly rejected."
                );
            }

            // An invalid scenario must not alter the baseline model.
            try {
                service.scenario(120, 5);
                throw new DomainException(
                    "Invalid scenario was accepted."
                );
            } catch (DomainException exception) {
                if (!exception.getMessage().equals(
                    "Invalid cost reduction."
                )) {
                    throw exception;
                }

                System.out.println(
                    "Invalid scenario correctly rejected."
                );
            }

        } catch (RuntimeException exception) {
            System.err.println(
                "Value chain processing failed: " +
                exception.getMessage()
            );
            System.exit(1);
        }
    }
}
