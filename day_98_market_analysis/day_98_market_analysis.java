import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.nio.file.StandardOpenOption;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;

/*
 * Enterprise Market Intelligence and Strategic Evaluation System.
 *
 * Java 17 implementation featuring:
 * - Immutable market domain records
 * - Market segmentation
 * - TAM, SAM and SOM
 * - Historical and forecast growth
 * - Weighted attractiveness policies
 * - Strategic risk assessment
 * - Market trend classification
 * - Scenario modelling
 * - Service-layer separation
 * - Atomic report persistence
 *
 * Demonstration data is synthetic.
 */

public class MarketAnalysis {

    enum MarketStage {
        EMERGING,
        GROWING,
        MATURE,
        DECLINING
    }

    enum Rating {
        HIGHLY_ATTRACTIVE,
        ATTRACTIVE,
        MODERATE,
        LOW
    }

    enum Criterion {
        GROWTH,
        SIZE,
        CUSTOMER_ACCESS,
        COMPETITION,
        OBTAINABILITY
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

    record MarketSegment(
        String name,
        long customerCount,
        double annualSpend,
        double addressableRate,
        double serviceableRate,
        double obtainableRate,
        double growthRate,
        double competitionIntensity
    ) {
        MarketSegment {
            if (name == null || name.isBlank()) {
                throw new ValidationException(
                    "Segment name is required."
                );
            }

            if (customerCount < 0 || !Double.isFinite(annualSpend)
                || annualSpend < 0) {
                throw new ValidationException(
                    "Invalid customer count or annual spending."
                );
            }

            validateRate(addressableRate, "Addressable rate");
            validateRate(serviceableRate, "Serviceable rate");
            validateRate(obtainableRate, "Obtainable rate");
            validateRate(competitionIntensity, "Competition intensity");

            if (!Double.isFinite(growthRate) || growthRate <= -1) {
                throw new ValidationException("Invalid growth rate.");
            }
        }

        private static void validateRate(double rate, String field) {
            if (!Double.isFinite(rate) || rate < 0 || rate > 1) {
                throw new ValidationException(
                    field + " must be between 0 and 1."
                );
            }
        }

        double tam() {
            return customerCount * annualSpend;
        }

        double sam() {
            return tam() * addressableRate;
        }

        double serviceableMarket() {
            return sam() * serviceableRate;
        }

        double som() {
            return serviceableMarket() * obtainableRate;
        }
    }

    record Observation(int year, double revenue) {
        Observation {
            if (year < 1900 || year > 2200) {
                throw new ValidationException("Invalid observation year.");
            }

            if (!Double.isFinite(revenue) || revenue < 0) {
                throw new ValidationException("Invalid market revenue.");
            }
        }
    }

    record MarketSize(double tam, double sam, double som) {}

    record ForecastPoint(int year, double revenue) {}

    record Scenario(
        String name,
        double growthRate,
        double projectedRevenue
    ) {}

    record MarketReport(
        String reportId,
        String generatedAt,
        MarketSize marketSize,
        double historicalCAGR,
        double forecastGrowth,
        MarketStage marketStage,
        Rating attractivenessRating,
        double attractivenessScore,
        Map<Criterion, Double> componentScores,
        List<ForecastPoint> forecasts,
        List<Scenario> scenarios,
        List<String> strengths,
        List<String> risks
    ) {
        MarketReport {
            componentScores = Map.copyOf(componentScores);
            forecasts = List.copyOf(forecasts);
            scenarios = List.copyOf(scenarios);
            strengths = List.copyOf(strengths);
            risks = List.copyOf(risks);
        }
    }

    static class MarketDataset {
        private final List<Observation> observations;

        MarketDataset(List<Observation> input) {
            if (input == null || input.size() < 2) {
                throw new ValidationException(
                    "At least two historical observations are required."
                );
            }

            List<Observation> sorted = new ArrayList<>(input);
            sorted.sort(Comparator.comparingInt(Observation::year));

            Set<Integer> years = new HashSet<>();

            for (Observation observation : sorted) {
                if (!years.add(observation.year())) {
                    throw new ValidationException(
                        "Duplicate observation year."
                    );
                }
            }

            observations = List.copyOf(sorted);
        }

        double historicalCAGR() {
            Observation first = observations.getFirst();
            Observation last = observations.getLast();

            if (first.revenue() <= 0) {
                throw new ValidationException(
                    "CAGR requires positive starting revenue."
                );
            }

            if (last.revenue() == 0) {
                return -1;
            }

            int periods = last.year() - first.year();

            return Math.pow(
                last.revenue() / first.revenue(),
                1.0 / periods
            ) - 1;
        }

        Observation latest() {
            return observations.getLast();
        }
    }

    interface ScoringPolicy {
        Rating classify(double score);

        Map<Criterion, Double> weights();
    }

    static class StrategicAttractivenessPolicy
        implements ScoringPolicy {

        private final Map<Criterion, Double> weights =
            new EnumMap<>(Criterion.class);

        StrategicAttractivenessPolicy() {
            weights.put(Criterion.GROWTH, 0.25);
            weights.put(Criterion.SIZE, 0.20);
            weights.put(Criterion.CUSTOMER_ACCESS, 0.20);
            weights.put(Criterion.COMPETITION, 0.20);
            weights.put(Criterion.OBTAINABILITY, 0.15);

            double total = weights.values()
                .stream()
                .mapToDouble(Double::doubleValue)
                .sum();

            if (Math.abs(total - 1.0) > 1e-9) {
                throw new MarketException(
                    "Policy weights must total 1."
                );
            }
        }

        @Override
        public Map<Criterion, Double> weights() {
            return Map.copyOf(weights);
        }

        @Override
        public Rating classify(double score) {
            if (score >= 75) return Rating.HIGHLY_ATTRACTIVE;
            if (score >= 60) return Rating.ATTRACTIVE;
            if (score >= 40) return Rating.MODERATE;

            return Rating.LOW;
        }
    }

    static class MarketAnalysisService {
        private final List<MarketSegment> segments;
        private final MarketDataset dataset;
        private final int forecastYears;
        private final ScoringPolicy policy;

        MarketAnalysisService(
            List<MarketSegment> segments,
            MarketDataset dataset,
            int forecastYears,
            ScoringPolicy policy
        ) {
            if (segments == null || segments.isEmpty()) {
                throw new ValidationException(
                    "At least one segment is required."
                );
            }

            if (forecastYears < 1 || forecastYears > 50) {
                throw new ValidationException(
                    "Invalid forecast horizon."
                );
            }

            Objects.requireNonNull(dataset);
            Objects.requireNonNull(policy);

            Set<String> names = new HashSet<>();

            for (MarketSegment segment : segments) {
                if (!names.add(segment.name())) {
                    throw new ValidationException(
                        "Duplicate segment name: " + segment.name()
                    );
                }
            }

            this.segments = List.copyOf(segments);
            this.dataset = dataset;
            this.forecastYears = forecastYears;
            this.policy = policy;
        }

        MarketSize calculateMarketSize() {
            return new MarketSize(
                segments.stream()
                    .mapToDouble(MarketSegment::tam).sum(),
                segments.stream()
                    .mapToDouble(MarketSegment::sam).sum(),
                segments.stream()
                    .mapToDouble(MarketSegment::som).sum()
            );
        }

        double forecastGrowth() {
            double total = segments.stream()
                .mapToDouble(MarketSegment::tam)
                .sum();

            if (total == 0) {
                return 0;
            }

            return segments.stream()
                .mapToDouble(
                    segment -> segment.growthRate() * segment.tam()
                )
                .sum() / total;
        }

        List<ForecastPoint> forecast() {
            Observation latest = dataset.latest();
            double growth = forecastGrowth();

            List<ForecastPoint> results = new ArrayList<>();

            for (int year = 1; year <= forecastYears; year++) {
                double revenue = latest.revenue()
                    * Math.pow(1 + growth, year);

                results.add(new ForecastPoint(
                    latest.year() + year,
                    revenue
                ));
            }

            return List.copyOf(results);
        }

        Map<Criterion, Double> evaluateComponents() {
            MarketSize size = calculateMarketSize();

            double count = segments.size();

            double access = segments.stream()
                .mapToDouble(
                    segment -> segment.addressableRate()
                        * segment.serviceableRate() * 100
                )
                .average()
                .orElse(0);

            double competition = segments.stream()
                .mapToDouble(
                    segment -> segment.competitionIntensity() * 100
                )
                .average()
                .orElse(0);

            double obtainability = segments.stream()
                .mapToDouble(
                    segment -> segment.obtainableRate() * 100
                )
                .average()
                .orElse(0);

            double sizeScore = size.sam() > 0
                ? Math.min(100, Math.log10(1 + size.sam()) * 10)
                : 0;

            double growthScore = Math.min(
                100,
                Math.max(0, forecastGrowth() * 1000)
            );

            Map<Criterion, Double> scores =
                new EnumMap<>(Criterion.class);

            scores.put(Criterion.GROWTH, growthScore);
            scores.put(Criterion.SIZE, sizeScore);
            scores.put(Criterion.CUSTOMER_ACCESS, access);
            scores.put(Criterion.COMPETITION, 100 - competition);
            scores.put(Criterion.OBTAINABILITY, obtainability);

            return Map.copyOf(scores);
        }

        double attractivenessScore() {
            Map<Criterion, Double> components =
                evaluateComponents();

            return policy.weights().entrySet().stream()
                .mapToDouble(entry ->
                    components.get(entry.getKey()) * entry.getValue()
                )
                .sum();
        }

        MarketStage classifyMarket() {
            double growth = forecastGrowth();

            if (growth >= 0.20) return MarketStage.EMERGING;
            if (growth >= 0.05) return MarketStage.GROWING;
            if (growth >= 0) return MarketStage.MATURE;

            return MarketStage.DECLINING;
        }

        List<Scenario> scenarios() {
            double growth = forecastGrowth();
            double revenue = dataset.latest().revenue();

            return List.of(
                scenario("Pessimistic", growth - 0.05, revenue),
                scenario("Base", growth, revenue),
                scenario("Optimistic", growth + 0.05, revenue)
            );
        }

        private Scenario scenario(
            String name,
            double growth,
            double revenue
        ) {
            if (growth <= -1) {
                throw new MarketException(
                    "Scenario growth cannot be below -100%."
                );
            }

            return new Scenario(
                name,
                growth,
                revenue * Math.pow(1 + growth, forecastYears)
            );
        }

        List<String> strengths() {
            Map<Criterion, Double> components = evaluateComponents();

            List<String> results = new ArrayList<>();

            if (components.get(Criterion.GROWTH) >= 60) {
                results.add("Strong market growth potential.");
            }

            if (components.get(Criterion.COMPETITION) >= 50) {
                results.add("Relatively favorable competition conditions.");
            }

            if (components.get(Criterion.OBTAINABILITY) >= 50) {
                results.add("Meaningful obtainable market opportunity.");
            }

            return results;
        }

        List<String> risks() {
            Map<Criterion, Double> components = evaluateComponents();

            List<String> results = new ArrayList<>();

            if (components.get(Criterion.GROWTH) < 40) {
                results.add("Limited market growth.");
            }

            if (components.get(Criterion.COMPETITION) < 40) {
                results.add("Intense competitive pressure.");
            }

            if (components.get(Criterion.OBTAINABILITY) < 30) {
                results.add("Low estimated market penetration.");
            }

            return results;
        }

        MarketReport generateReport() {
            double score = attractivenessScore();

            return new MarketReport(
                UUID.randomUUID().toString(),
                java.time.Instant.now().toString(),
                calculateMarketSize(),
                dataset.historicalCAGR(),
                forecastGrowth(),
                classifyMarket(),
                policy.classify(score),
                score,
                evaluateComponents(),
                forecast(),
                scenarios(),
                strengths(),
                risks()
            );
        }
    }

    static class ReportRepository {
        private final Path directory;

        ReportRepository(Path directory) {
            this.directory = directory;
        }

        void save(MarketReport report) {
            try {
                Files.createDirectories(directory);

                Path target = directory.resolve("market_report.json");

                String json = toJson(report);

                Path temporary = Files.createTempFile(
                    directory,
                    "market-report-",
                    ".tmp"
                );

                try {
                    Files.writeString(
                        temporary,
                        json,
                        StandardCharsets.UTF_8,
                        StandardOpenOption.TRUNCATE_EXISTING
                    );

                    try {
                        Files.move(
                            temporary,
                            target,
                            StandardCopyOption.REPLACE_EXISTING,
                            StandardCopyOption.ATOMIC_MOVE
                        );
                    } catch (IOException atomicFailure) {
                        Files.move(
                            temporary,
                            target,
                            StandardCopyOption.REPLACE_EXISTING
                        );
                    }
                } finally {
                    Files.deleteIfExists(temporary);
                }

            } catch (IOException exception) {
                throw new MarketException(
                    "Report persistence failed: " +
                    exception.getMessage()
                );
            }
        }

        private String toJson(MarketReport report) {
            StringBuilder json = new StringBuilder();

            json.append("{\n");
            json.append("  \"reportId\": \"")
                .append(report.reportId()).append("\",\n");

            json.append("  \"generatedAt\": \"")
                .append(report.generatedAt()).append("\",\n");

            json.append("  \"dataClassification\": ")
                .append("\"Synthetic demonstration data\",\n");

            MarketSize size = report.marketSize();

            json.append("  \"marketSize\": {\n");
            json.append("    \"tam\": ").append(size.tam()).append(",\n");
            json.append("    \"sam\": ").append(size.sam()).append(",\n");
            json.append("    \"som\": ").append(size.som()).append("\n");
            json.append("  },\n");

            json.append("  \"historicalCAGR\": ")
                .append(report.historicalCAGR()).append(",\n");

            json.append("  \"forecastGrowth\": ")
                .append(report.forecastGrowth()).append(",\n");

            json.append("  \"marketStage\": \"")
                .append(report.marketStage()).append("\",\n");

            json.append("  \"attractivenessRating\": \"")
                .append(report.attractivenessRating()).append("\",\n");

            json.append("  \"attractivenessScore\": ")
                .append(report.attractivenessScore()).append(",\n");

            json.append("  \"forecasts\": [");

            for (int i = 0; i < report.forecasts().size(); i++) {
                ForecastPoint point = report.forecasts().get(i);

                if (i > 0) json.append(",");

                json.append("\n    {\"year\": ")
                    .append(point.year())
                    .append(", \"revenue\": ")
                    .append(point.revenue())
                    .append("}");
            }

            json.append("\n  ],\n");

            json.append("  \"scenarios\": [");

            for (int i = 0; i < report.scenarios().size(); i++) {
                Scenario scenario = report.scenarios().get(i);

                if (i > 0) json.append(",");

                json.append("\n    {\"name\": \"")
                    .append(scenario.name())
                    .append("\", \"growthRate\": ")
                    .append(scenario.growthRate())
                    .append(", \"projectedRevenue\": ")
                    .append(scenario.projectedRevenue())
                    .append("}");
            }

            json.append("\n  ],\n");

            json.append("  \"componentScores\": {");

            int index = 0;

            for (var entry : report.componentScores().entrySet()) {
                if (index++ > 0) json.append(",");

                json.append("\n    \"")
                    .append(entry.getKey())
                    .append("\": ")
                    .append(entry.getValue());
            }

            json.append("\n  }\n");
            json.append("}\n");

            return json.toString();
        }
    }

    static void runTests(MarketAnalysisService service) {
        MarketSize size = service.calculateMarketSize();

        if (!(size.tam() >= size.sam() && size.sam() >= size.som())) {
            throw new MarketException("Market hierarchy test failed.");
        }

        if (service.forecast().size() != 5) {
            throw new MarketException("Forecast test failed.");
        }

        if (service.attractivenessScore() < 0) {
            throw new MarketException("Invalid attractiveness score.");
        }

        try {
            new MarketSegment(
                "Invalid",
                100,
                1000,
                1.5,
                0.5,
                0.1,
                0.1,
                0.5
            );

            throw new MarketException(
                "Invalid segment was accepted."
            );

        } catch (ValidationException expected) {
            // Expected validation failure.
        }

        System.out.println("All validation tests passed.");
    }

    public static void main(String[] args) {
        try {
            List<MarketSegment> segments = List.of(
                new MarketSegment(
                    "Enterprise",
                    10000,
                    50000,
                    0.75,
                    0.60,
                    0.10,
                    0.16,
                    0.70
                ),
                new MarketSegment(
                    "Mid-market",
                    40000,
                    12000,
                    0.80,
                    0.65,
                    0.08,
                    0.21,
                    0.55
                ),
                new MarketSegment(
                    "Small business",
                    150000,
                    2500,
                    0.55,
                    0.50,
                    0.04,
                    0.12,
                    0.85
                )
            );

            MarketDataset dataset = new MarketDataset(List.of(
                new Observation(2021, 250000000),
                new Observation(2022, 280000000),
                new Observation(2023, 320000000),
                new Observation(2024, 360000000),
                new Observation(2025, 410000000)
            ));

            MarketAnalysisService service =
                new MarketAnalysisService(
                    segments,
                    dataset,
                    5,
                    new StrategicAttractivenessPolicy()
                );

            runTests(service);

            MarketReport report = service.generateReport();

            System.out.println("\nMARKET ANALYSIS REPORT");
            System.out.println("==============================");
            System.out.println("Report ID: " + report.reportId());
            System.out.println("Market size: " + report.marketSize());
            System.out.println(
                "Historical CAGR: " + report.historicalCAGR() * 100 + "%"
            );
            System.out.println(
                "Forecast growth: " + report.forecastGrowth() * 100 + "%"
            );
            System.out.println("Market stage: " + report.marketStage());
            System.out.println(
                "Attractiveness: " + report.attractivenessRating()
            );
            System.out.println(
                "Attractiveness score: " + report.attractivenessScore()
            );

            System.out.println("\nFORECAST");

            report.forecasts().forEach(System.out::println);

            System.out.println("\nSCENARIOS");

            report.scenarios().forEach(System.out::println);

            System.out.println("\nSTRENGTHS");
            report.strengths().forEach(System.out::println);

            System.out.println("\nRISKS");
            report.risks().forEach(System.out::println);

            ReportRepository repository = new ReportRepository(
                Path.of("market_analysis_output")
            );

            repository.save(report);

            System.out.println(
                "\nReport saved to market_analysis_output/market_report.json"
            );

        } catch (MarketException exception) {
            System.err.println(
                "Market analysis error: " + exception.getMessage()
            );
            System.exit(1);
        }
    }
}
