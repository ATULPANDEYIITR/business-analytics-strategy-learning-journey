import java.time.Instant;
import java.time.Year;
import java.util.ArrayList;
import java.util.Collections;
import java.util.EnumMap;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.stream.Collectors;

/*
 * TAM, SAM & SOM
 *
 * Enterprise Market Opportunity Management System
 *
 * Java 17
 *
 * Features:
 * - Immutable market domain records
 * - Customer segmentation
 * - Top-down and bottom-up estimation
 * - Hybrid market reconciliation
 * - Market qualification
 * - Revenue opportunity modeling
 * - Competitive capture
 * - Scenario management
 * - Sensitivity evaluation
 * - Growth forecasting
 * - Model versioning
 * - Audit events
 * - Report generation
 */

public class MarketOpportunitySystem {

    enum SegmentType {
        ENTERPRISE,
        MID_MARKET,
        SMALL_BUSINESS,
        CONSUMER
    }

    enum EstimationMethod {
        TOP_DOWN,
        BOTTOM_UP,
        HYBRID
    }

    enum Scenario {
        CONSERVATIVE,
        BASE,
        OPTIMISTIC
    }

    static class MarketException extends RuntimeException {
        MarketException(String message) {
            super(message);
        }
    }

    static class ValidationException extends MarketException {
        ValidationException(String message) {
            super(message);
        }
    }

    record MarketAssumptions(
        double geographicShare,
        double eligibilityShare,
        double penetrationRate,
        double competitiveCapture,
        double growthRate
    ) {
        MarketAssumptions {
            validateRate(geographicShare, "Geographic share");
            validateRate(eligibilityShare, "Eligibility share");
            validateRate(penetrationRate, "Penetration rate");
            validateRate(competitiveCapture, "Competitive capture");

            if (!Double.isFinite(growthRate)
                    || growthRate < -1
                    || growthRate > 10) {
                throw new ValidationException(
                    "Growth rate must be between -1 and 10"
                );
            }
        }
    }

    record CustomerSegment(
        String id,
        String name,
        SegmentType type,
        String geography,
        long customerCount,
        double annualRevenue,
        boolean productEligible,
        double adoptionRate,
        double competitiveCapture
    ) {
        CustomerSegment {
            Objects.requireNonNull(id);
            Objects.requireNonNull(name);
            Objects.requireNonNull(type);
            Objects.requireNonNull(geography);

            if (id.isBlank() || name.isBlank() || geography.isBlank()) {
                throw new ValidationException(
                    "Segment identity and geography are required"
                );
            }

            if (customerCount < 0) {
                throw new ValidationException(
                    "Customer count cannot be negative"
                );
            }

            if (!Double.isFinite(annualRevenue) || annualRevenue < 0) {
                throw new ValidationException("Invalid annual revenue");
            }

            validateRate(adoptionRate, "Adoption rate");
            validateRate(competitiveCapture, "Competitive capture");
        }

        double tam() {
            return customerCount * annualRevenue;
        }
    }

    record MarketEstimate(
        double tam,
        double sam,
        double som,
        long eligibleCustomers,
        double obtainableCustomers,
        EstimationMethod method,
        String currency,
        long modelVersion,
        Instant calculatedAt
    ) {
        MarketEstimate {
            if (!Double.isFinite(tam)
                    || !Double.isFinite(sam)
                    || !Double.isFinite(som)
                    || tam < 0
                    || sam < 0
                    || som < 0
                    || sam > tam + 0.000001
                    || som > sam + 0.000001) {
                throw new ValidationException(
                    "Invalid market hierarchy"
                );
            }

            if (eligibleCustomers < 0 || obtainableCustomers < 0) {
                throw new ValidationException(
                    "Invalid customer quantities"
                );
            }
        }
    }

    record SegmentReport(
        String segment,
        SegmentType type,
        long customers,
        double tam,
        double sam,
        double som
    ) {}

    record Forecast(
        int year,
        double marketSize
    ) {}

    record AuditEvent(
        Instant timestamp,
        String event,
        long version,
        String details
    ) {}

    interface MarketEstimationService {
        MarketEstimate estimate();
    }

    interface MarketPolicy {
        boolean isEligible(CustomerSegment segment);
    }

    static final class ProductMarketPolicy implements MarketPolicy {
        @Override
        public boolean isEligible(CustomerSegment segment) {
            return segment.productEligible()
                    && segment.customerCount() > 0
                    && segment.annualRevenue() > 0;
        }
    }

    static final class MarketRegistry {

        private final String name;
        private final String currency;

        private final Map<String, CustomerSegment> segments =
            new HashMap<>();

        private final List<AuditEvent> auditEvents =
            new ArrayList<>();

        private MarketAssumptions assumptions;
        private long version = 0;

        MarketRegistry(
            String name,
            String currency,
            MarketAssumptions assumptions
        ) {
            if (name == null || name.isBlank()
                    || currency == null || currency.isBlank()) {
                throw new ValidationException(
                    "Market name and currency are required"
                );
            }

            this.name = name;
            this.currency = currency;
            this.assumptions = Objects.requireNonNull(assumptions);
        }

        synchronized void registerSegment(CustomerSegment segment) {
            Objects.requireNonNull(segment);

            if (segments.containsKey(segment.id())) {
                throw new ValidationException(
                    "Duplicate segment ID: " + segment.id()
                );
            }

            segments.put(segment.id(), segment);
            version++;

            audit(
                "SEGMENT_REGISTERED",
                segment.name()
            );
        }

        synchronized void updateAssumptions(
            MarketAssumptions updated,
            long expectedVersion
        ) {
            Objects.requireNonNull(updated);

            if (expectedVersion != version) {
                throw new MarketException(
                    "Concurrent modification detected. Reload the model."
                );
            }

            assumptions = updated;
            version++;

            audit(
                "ASSUMPTIONS_UPDATED",
                "Market assumptions changed"
            );
        }

        synchronized List<CustomerSegment> segments() {
            return List.copyOf(segments.values());
        }

        synchronized MarketAssumptions assumptions() {
            return assumptions;
        }

        synchronized long version() {
            return version;
        }

        synchronized List<AuditEvent> auditEvents() {
            return List.copyOf(auditEvents);
        }

        String name() {
            return name;
        }

        String currency() {
            return currency;
        }

        private void audit(String event, String details) {
            auditEvents.add(
                new AuditEvent(
                    Instant.now(),
                    event,
                    version,
                    details
                )
            );
        }
    }

    static final class MarketEstimator {

        private final MarketRegistry registry;
        private final MarketPolicy policy;

        MarketEstimator(
            MarketRegistry registry,
            MarketPolicy policy
        ) {
            this.registry = registry;
            this.policy = policy;
        }

        MarketEstimate bottomUp() {
            List<CustomerSegment> segments = registry.segments();

            if (segments.isEmpty()) {
                throw new MarketException(
                    "At least one customer segment is required"
                );
            }

            MarketAssumptions a = registry.assumptions();

            double tam = segments.stream()
                .mapToDouble(CustomerSegment::tam)
                .sum();

            List<CustomerSegment> eligible = segments.stream()
                .filter(policy::isEligible)
                .collect(Collectors.toList());

            double sam = eligible.stream()
                .mapToDouble(segment ->
                    segment.tam()
                    * a.geographicShare()
                    * a.eligibilityShare()
                )
                .sum();

            double som = eligible.stream()
                .mapToDouble(segment ->
                    segment.tam()
                    * a.geographicShare()
                    * a.eligibilityShare()
                    * segment.adoptionRate()
                    * segment.competitiveCapture()
                    * a.penetrationRate()
                    * a.competitiveCapture()
                )
                .sum();

            long customers = eligible.stream()
                .mapToLong(CustomerSegment::customerCount)
                .sum();

            double obtainableCustomers = eligible.stream()
                .mapToDouble(segment ->
                    segment.customerCount()
                    * segment.adoptionRate()
                    * segment.competitiveCapture()
                    * a.penetrationRate()
                    * a.competitiveCapture()
                )
                .sum();

            return result(
                tam,
                sam,
                som,
                customers,
                obtainableCustomers,
                EstimationMethod.BOTTOM_UP
            );
        }

        MarketEstimate topDown(double externalTam) {
            if (!Double.isFinite(externalTam) || externalTam < 0) {
                throw new ValidationException("Invalid external TAM");
            }

            MarketAssumptions a = registry.assumptions();

            double sam =
                externalTam *
                a.geographicShare() *
                a.eligibilityShare();

            double som =
                sam *
                a.penetrationRate() *
                a.competitiveCapture();

            long customers = registry.segments().stream()
                .filter(policy::isEligible)
                .mapToLong(CustomerSegment::customerCount)
                .sum();

            return result(
                externalTam,
                sam,
                som,
                customers,
                customers *
                a.penetrationRate() *
                a.competitiveCapture(),
                EstimationMethod.TOP_DOWN
            );
        }

        MarketEstimate hybrid(
            double externalTam,
            double topDownWeight
        ) {
            validateRate(topDownWeight, "Top-down weight");

            MarketEstimate top = topDown(externalTam);
            MarketEstimate bottom = bottomUp();

            double bottomWeight = 1 - topDownWeight;

            return result(
                top.tam() * topDownWeight
                    + bottom.tam() * bottomWeight,

                top.sam() * topDownWeight
                    + bottom.sam() * bottomWeight,

                top.som() * topDownWeight
                    + bottom.som() * bottomWeight,

                bottom.eligibleCustomers(),
                bottom.obtainableCustomers(),
                EstimationMethod.HYBRID
            );
        }

        List<SegmentReport> segmentReport() {
            MarketAssumptions a = registry.assumptions();

            return registry.segments().stream()
                .map(segment -> {
                    boolean eligible = policy.isEligible(segment);

                    double sam = eligible
                        ? segment.tam()
                            * a.geographicShare()
                            * a.eligibilityShare()
                        : 0;

                    double som = eligible
                        ? sam
                            * segment.adoptionRate()
                            * segment.competitiveCapture()
                            * a.penetrationRate()
                            * a.competitiveCapture()
                        : 0;

                    return new SegmentReport(
                        segment.name(),
                        segment.type(),
                        segment.customerCount(),
                        segment.tam(),
                        sam,
                        som
                    );
                })
                .toList();
        }

        List<MarketEstimate> sensitivity(
            double externalTam,
            String parameter,
            List<Double> values
        ) {
            MarketAssumptions original = registry.assumptions();

            List<MarketEstimate> results = new ArrayList<>();

            for (double value : values) {
                MarketAssumptions modified = switch (parameter) {
                    case "geographic" -> new MarketAssumptions(
                        value,
                        original.eligibilityShare(),
                        original.penetrationRate(),
                        original.competitiveCapture(),
                        original.growthRate()
                    );

                    case "eligibility" -> new MarketAssumptions(
                        original.geographicShare(),
                        value,
                        original.penetrationRate(),
                        original.competitiveCapture(),
                        original.growthRate()
                    );

                    case "penetration" -> new MarketAssumptions(
                        original.geographicShare(),
                        original.eligibilityShare(),
                        value,
                        original.competitiveCapture(),
                        original.growthRate()
                    );

                    case "competition" -> new MarketAssumptions(
                        original.geographicShare(),
                        original.eligibilityShare(),
                        original.penetrationRate(),
                        value,
                        original.growthRate()
                    );

                    default -> throw new ValidationException(
                        "Unsupported sensitivity parameter"
                    );
                };

                MarketRegistry temporary = new MarketRegistry(
                    registry.name(),
                    registry.currency(),
                    modified
                );

                registry.segments().forEach(
                    temporary::registerSegment
                );

                results.add(
                    new MarketEstimator(temporary, policy)
                        .topDown(externalTam)
                );
            }

            return Collections.unmodifiableList(results);
        }

        List<Forecast> forecast(
            double initialTam,
            int years
        ) {
            if (!Double.isFinite(initialTam) || initialTam < 0) {
                throw new ValidationException("Invalid initial TAM");
            }

            if (years < 0 || years > 50) {
                throw new ValidationException(
                    "Forecast period must be 0-50 years"
                );
            }

            double growth = registry.assumptions().growthRate();
            int currentYear = Year.now().getValue();

            List<Forecast> forecasts = new ArrayList<>();

            for (int i = 0; i <= years; i++) {
                forecasts.add(
                    new Forecast(
                        currentYear + i,
                        initialTam * Math.pow(1 + growth, i)
                    )
                );
            }

            return List.copyOf(forecasts);
        }

        private MarketEstimate result(
            double tam,
            double sam,
            double som,
            long customers,
            double obtainableCustomers,
            EstimationMethod method
        ) {
            return new MarketEstimate(
                tam,
                sam,
                som,
                customers,
                obtainableCustomers,
                method,
                registry.currency(),
                registry.version(),
                Instant.now()
            );
        }
    }

    static final class ScenarioManager {

        private final Map<Scenario, Double> multipliers =
            new EnumMap<>(Scenario.class);

        ScenarioManager() {
            multipliers.put(Scenario.CONSERVATIVE, 0.70);
            multipliers.put(Scenario.BASE, 1.00);
            multipliers.put(Scenario.OPTIMISTIC, 1.15);
        }

        Map<Scenario, Double> evaluate(MarketEstimate estimate) {
            Map<Scenario, Double> results =
                new EnumMap<>(Scenario.class);

            multipliers.forEach((scenario, factor) ->
                results.put(
                    scenario,
                    estimate.som() * factor
                )
            );

            return Collections.unmodifiableMap(results);
        }
    }

    private static void validateRate(
        double value,
        String name
    ) {
        if (!Double.isFinite(value) || value < 0 || value > 1) {
            throw new ValidationException(
                name + " must be between 0 and 1"
            );
        }
    }

    private static void printEstimate(
        String title,
        MarketEstimate estimate
    ) {
        System.out.println("\n" + title);
        System.out.println("Method: " + estimate.method());
        System.out.printf(
            "TAM: %s %,.2f%n",
            estimate.currency(),
            estimate.tam()
        );
        System.out.printf(
            "SAM: %s %,.2f%n",
            estimate.currency(),
            estimate.sam()
        );
        System.out.printf(
            "SOM: %s %,.2f%n",
            estimate.currency(),
            estimate.som()
        );
        System.out.println(
            "Eligible customers: " + estimate.eligibleCustomers()
        );
        System.out.printf(
            "Obtainable customers: %,.2f%n",
            estimate.obtainableCustomers()
        );
    }

    public static void main(String[] args) {

        try {
            MarketAssumptions assumptions =
                new MarketAssumptions(
                    0.60,
                    0.75,
                    0.08,
                    0.25,
                    0.12
                );

            MarketRegistry registry = new MarketRegistry(
                "Enterprise Cybersecurity Software",
                "USD",
                assumptions
            );

            registry.registerSegment(new CustomerSegment(
                "SEG-001",
                "Large Enterprises",
                SegmentType.ENTERPRISE,
                "India",
                5000,
                24000,
                true,
                0.75,
                0.30
            ));

            registry.registerSegment(new CustomerSegment(
                "SEG-002",
                "Mid-Market",
                SegmentType.MID_MARKET,
                "India",
                25000,
                6000,
                true,
                0.55,
                0.25
            ));

            registry.registerSegment(new CustomerSegment(
                "SEG-003",
                "Small Businesses",
                SegmentType.SMALL_BUSINESS,
                "India",
                80000,
                1200,
                true,
                0.35,
                0.20
            ));

            registry.registerSegment(new CustomerSegment(
                "SEG-004",
                "Individual Consumers",
                SegmentType.CONSUMER,
                "India",
                500000,
                60,
                false,
                0.10,
                0.10
            ));

            MarketEstimator estimator = new MarketEstimator(
                registry,
                new ProductMarketPolicy()
            );

            MarketEstimate bottom = estimator.bottomUp();
            MarketEstimate top = estimator.topDown(
                2_000_000_000.0
            );
            MarketEstimate hybrid = estimator.hybrid(
                2_000_000_000.0,
                0.5
            );

            printEstimate("BOTTOM-UP ESTIMATE", bottom);
            printEstimate("TOP-DOWN ESTIMATE", top);
            printEstimate("HYBRID ESTIMATE", hybrid);

            System.out.println("\nSEGMENT ANALYSIS");

            estimator.segmentReport().forEach(segment ->
                System.out.printf(
                    "%-25s Customers: %8d TAM: %12.2f SAM: %12.2f SOM: %12.2f%n",
                    segment.segment(),
                    segment.customers(),
                    segment.tam(),
                    segment.sam(),
                    segment.som()
                )
            );

            System.out.println("\nSCENARIO ANALYSIS");

            new ScenarioManager()
                .evaluate(top)
                .forEach((scenario, som) ->
                    System.out.printf(
                        "%-15s SOM: %,.2f%n",
                        scenario,
                        som
                    )
                );

            System.out.println("\nSENSITIVITY ANALYSIS");

            estimator.sensitivity(
                2_000_000_000.0,
                "penetration",
                List.of(0.04, 0.06, 0.08, 0.10, 0.12)
            ).forEach(estimate ->
                System.out.printf(
                    "SOM: %,.2f%n",
                    estimate.som()
                )
            );

            System.out.println("\nFIVE-YEAR FORECAST");

            estimator.forecast(bottom.tam(), 5)
                .forEach(forecast ->
                    System.out.printf(
                        "%d: USD %,.2f%n",
                        forecast.year(),
                        forecast.marketSize()
                    )
                );

            System.out.println("\nAUDIT EVENTS");

            registry.auditEvents().forEach(event ->
                System.out.println(
                    event.timestamp()
                    + " | "
                    + event.event()
                    + " | Version "
                    + event.version()
                )
            );

            System.out.println("\nVALIDATION TEST");

            try {
                new MarketAssumptions(
                    1.5,
                    0.75,
                    0.08,
                    0.25,
                    0.12
                );
            } catch (ValidationException exception) {
                System.out.println(
                    "Invalid assumption rejected: "
                    + exception.getMessage()
                );
            }

            System.out.println(
                "\nMarket opportunity processing completed."
            );

        } catch (MarketException exception) {
            System.err.println(
                "Market system failure: " + exception.getMessage()
            );
            System.exit(1);
        }
    }
}
