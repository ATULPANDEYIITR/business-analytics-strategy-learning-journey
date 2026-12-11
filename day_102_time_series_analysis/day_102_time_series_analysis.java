import java.io.BufferedReader;
import java.io.BufferedWriter;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.YearMonth;
import java.util.ArrayList;
import java.util.Collections;
import java.util.EnumMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.TreeMap;
import java.util.stream.Collectors;

/*
 * Time-Series Analysis: Enterprise Forecasting System
 *
 * Java 17
 * No third-party dependencies.
 *
 * Enterprise design:
 * - Immutable domain records
 * - Dedicated ingestion and validation services
 * - Configurable forecasting policies
 * - Seasonal decomposition
 * - Out-of-sample model evaluation
 * - Forecast eligibility validation
 * - Structured reporting
 */

public class TimeSeriesAnalysis {

    enum Frequency {
        MONTHLY(12),
        QUARTERLY(4),
        WEEKLY(52);

        private final int seasonalPeriod;

        Frequency(int seasonalPeriod) {
            this.seasonalPeriod = seasonalPeriod;
        }

        public int seasonalPeriod() {
            return seasonalPeriod;
        }
    }

    enum ModelStatus {
        READY,
        INSUFFICIENT_DATA,
        INVALID_DATA,
        FORECAST_GENERATED
    }

    static class TimeSeriesException extends RuntimeException {
        TimeSeriesException(String message) {
            super(message);
        }

        TimeSeriesException(String message, Throwable cause) {
            super(message, cause);
        }
    }

    static class ValidationException extends TimeSeriesException {
        ValidationException(String message) {
            super(message);
        }
    }

    static class InsufficientDataException extends TimeSeriesException {
        InsufficientDataException(String message) {
            super(message);
        }
    }

    record Observation(YearMonth period, double value) {
        Observation {
            Objects.requireNonNull(period, "Period is required.");

            if (!Double.isFinite(value)) {
                throw new ValidationException(
                    "Observation value must be finite."
                );
            }
        }
    }

    record Trend(
        double slope,
        double intercept,
        double rSquared
    ) {
        double predict(int index) {
            return intercept + slope * index;
        }
    }

    record Forecast(
        int index,
        double predictedValue,
        double lowerBound,
        double upperBound
    ) {}

    record Metrics(
        double mae,
        double rmse,
        Double mape
    ) {}

    record ForecastPolicy(
        int horizon,
        double confidenceMultiplier,
        int maximumHorizon
    ) {
        ForecastPolicy {
            if (horizon < 1 || horizon > maximumHorizon ||
                maximumHorizon > 120) {
                throw new ValidationException(
                    "Invalid forecasting horizon."
                );
            }

            if (!Double.isFinite(confidenceMultiplier) ||
                confidenceMultiplier <= 0) {
                throw new ValidationException(
                    "Invalid confidence multiplier."
                );
            }
        }

        static ForecastPolicy standard(int horizon) {
            return new ForecastPolicy(horizon, 1.96, 120);
        }
    }

    static final class ObservationRepository {
        private final TreeMap<YearMonth, Observation> data =
            new TreeMap<>();

        public synchronized void insert(Observation observation) {
            Objects.requireNonNull(observation);

            if (data.putIfAbsent(
                observation.period(),
                observation
            ) != null) {
                throw new ValidationException(
                    "Duplicate observation period: " +
                    observation.period()
                );
            }
        }

        public synchronized List<Observation> findAll() {
            return List.copyOf(data.values());
        }

        public synchronized List<Double> values() {
            return data.values()
                .stream()
                .map(Observation::value)
                .collect(Collectors.toUnmodifiableList());
        }

        public synchronized int size() {
            return data.size();
        }

        public synchronized List<YearMonth> missingMonths() {
            List<Observation> observations = findAll();
            List<YearMonth> missing = new ArrayList<>();

            if (observations.isEmpty()) {
                return missing;
            }

            YearMonth current = observations.getFirst().period();
            YearMonth last = observations.getLast().period();

            Set<YearMonth> existing = data.keySet();

            while (!current.isAfter(last)) {
                if (!existing.contains(current)) {
                    missing.add(current);
                }

                current = current.plusMonths(1);
            }

            return List.copyOf(missing);
        }
    }

    static final class CSVIngestionService {

        public ObservationRepository load(Path file) {
            ObservationRepository repository =
                new ObservationRepository();

            try (BufferedReader reader = Files.newBufferedReader(
                file,
                StandardCharsets.UTF_8
            )) {
                String header = reader.readLine();

                if (!"period,value".equals(header)) {
                    throw new ValidationException(
                        "Expected period,value CSV header."
                    );
                }

                String line;
                int lineNumber = 1;

                while ((line = reader.readLine()) != null) {
                    lineNumber++;

                    if (line.isBlank()) {
                        continue;
                    }

                    String[] fields = line.split(",", -1);

                    if (fields.length != 2) {
                        throw new ValidationException(
                            "Malformed CSV row " + lineNumber
                        );
                    }

                    try {
                        YearMonth period =
                            YearMonth.parse(fields[0].trim());

                        double value =
                            Double.parseDouble(fields[1].trim());

                        repository.insert(
                            new Observation(period, value)
                        );

                    } catch (RuntimeException exception) {
                        throw new ValidationException(
                            "Invalid row " + lineNumber +
                            ": " + exception.getMessage()
                        );
                    }
                }

            } catch (IOException exception) {
                throw new TimeSeriesException(
                    "CSV ingestion failed.",
                    exception
                );
            }

            return repository;
        }
    }

    static final class RegressionService {

        public Trend fit(List<Double> values) {
            int n = values.size();

            if (n < 3) {
                throw new InsufficientDataException(
                    "At least three observations are required."
                );
            }

            double xMean = (n - 1) / 2.0;
            double yMean = values.stream()
                .mapToDouble(Double::doubleValue)
                .average()
                .orElseThrow();

            double numerator = 0;
            double denominator = 0;

            for (int i = 0; i < n; i++) {
                numerator +=
                    (i - xMean) * (values.get(i) - yMean);

                denominator += Math.pow(i - xMean, 2);
            }

            if (denominator == 0) {
                throw new ValidationException(
                    "Regression denominator is zero."
                );
            }

            double slope = numerator / denominator;
            double intercept = yMean - slope * xMean;

            double residualSS = 0;
            double totalSS = 0;

            for (int i = 0; i < n; i++) {
                double prediction = intercept + slope * i;

                residualSS += Math.pow(
                    values.get(i) - prediction,
                    2
                );

                totalSS += Math.pow(
                    values.get(i) - yMean,
                    2
                );
            }

            double rSquared = totalSS == 0
                ? 1.0
                : 1.0 - residualSS / totalSS;

            return new Trend(slope, intercept, rSquared);
        }
    }

    static final class SeasonalDecompositionService {

        public List<Double> calculate(
            List<Double> values,
            int period
        ) {
            if (period < 2 || values.size() < period * 2) {
                throw new InsufficientDataException(
                    "Two complete seasonal cycles are required."
                );
            }

            Trend trend = new RegressionService().fit(values);

            Map<Integer, List<Double>> groups = new TreeMap<>();

            for (int i = 0; i < period; i++) {
                groups.put(i, new ArrayList<>());
            }

            for (int i = 0; i < values.size(); i++) {
                groups.get(i % period).add(
                    values.get(i) - trend.predict(i)
                );
            }

            List<Double> indices = new ArrayList<>();

            for (int i = 0; i < period; i++) {
                List<Double> group = groups.get(i);

                double average = group.stream()
                    .mapToDouble(Double::doubleValue)
                    .average()
                    .orElseThrow();

                indices.add(average);
            }

            double center = indices.stream()
                .mapToDouble(Double::doubleValue)
                .average()
                .orElseThrow();

            return indices.stream()
                .map(value -> value - center)
                .toList();
        }
    }

    static final class MovingAverageService {

        public List<Double> calculate(
            List<Double> values,
            int window
        ) {
            if (window < 1 || window > values.size()) {
                throw new ValidationException(
                    "Invalid moving-average window."
                );
            }

            List<Double> result = new ArrayList<>(
                Collections.nCopies(values.size(), null)
            );

            double sum = 0;

            for (int i = 0; i < window; i++) {
                sum += values.get(i);
            }

            result.set(window - 1, sum / window);

            for (int i = window; i < values.size(); i++) {
                sum += values.get(i) - values.get(i - window);
                result.set(i, sum / window);
            }

            return Collections.unmodifiableList(result);
        }
    }

    static final class ForecastingService {

        private final ForecastPolicy policy;
        private final RegressionService regression =
            new RegressionService();

        ForecastingService(ForecastPolicy policy) {
            this.policy = policy;
        }

        public List<Forecast> forecast(
            List<Double> values,
            List<Double> seasonal
        ) {
            if (seasonal.isEmpty()) {
                throw new ValidationException(
                    "Seasonal indices are required."
                );
            }

            Trend trend = regression.fit(values);

            double residualSquares = 0;

            for (int i = 0; i < values.size(); i++) {
                double fitted =
                    trend.predict(i) +
                    seasonal.get(i % seasonal.size());

                residualSquares += Math.pow(
                    values.get(i) - fitted,
                    2
                );
            }

            double residualStd = Math.sqrt(
                residualSquares /
                Math.max(1, values.size() - 2)
            );

            List<Forecast> results = new ArrayList<>();

            for (int step = 0; step < policy.horizon(); step++) {
                int index = values.size() + step;

                double prediction =
                    trend.predict(index) +
                    seasonal.get(index % seasonal.size());

                double uncertainty =
                    policy.confidenceMultiplier() *
                    residualStd *
                    Math.sqrt(
                        1.0 + (double) step / values.size()
                    );

                results.add(new Forecast(
                    index,
                    prediction,
                    prediction - uncertainty,
                    prediction + uncertainty
                ));
            }

            return List.copyOf(results);
        }
    }

    static final class EvaluationService {

        public Metrics evaluate(
            List<Double> actual,
            List<Double> predicted
        ) {
            if (actual.isEmpty() ||
                actual.size() != predicted.size()) {
                throw new ValidationException(
                    "Evaluation arrays must have equal nonzero length."
                );
            }

            double absolute = 0;
            double squared = 0;
            double percentage = 0;
            int percentageCount = 0;

            for (int i = 0; i < actual.size(); i++) {
                double a = actual.get(i);
                double p = predicted.get(i);

                if (!Double.isFinite(a) ||
                    !Double.isFinite(p)) {
                    throw new ValidationException(
                        "Evaluation values must be finite."
                    );
                }

                double error = a - p;

                absolute += Math.abs(error);
                squared += error * error;

                if (a != 0) {
                    percentage += Math.abs(error / a);
                    percentageCount++;
                }
            }

            Double mape = percentageCount == 0
                ? null
                : percentage / percentageCount * 100;

            return new Metrics(
                absolute / actual.size(),
                Math.sqrt(squared / actual.size()),
                mape
            );
        }
    }

    record AnalysisReport(
        ModelStatus status,
        int observationCount,
        double trendSlope,
        double trendRSquared,
        List<Double> seasonalIndices,
        List<YearMonth> missingPeriods,
        Metrics validationMetrics,
        List<Forecast> forecasts
    ) {}

    static final class AnalysisService {

        private final RegressionService regression =
            new RegressionService();

        private final SeasonalDecompositionService decomposition =
            new SeasonalDecompositionService();

        private final EvaluationService evaluation =
            new EvaluationService();

        private final MovingAverageService movingAverage =
            new MovingAverageService();

        public AnalysisReport analyze(
            ObservationRepository repository,
            ForecastPolicy policy
        ) {
            List<Double> values = repository.values();

            if (values.size() < 24) {
                throw new InsufficientDataException(
                    "Monthly analysis requires 24 observations."
                );
            }

            List<Double> training =
                values.subList(0, values.size() - 12);

            List<Double> testing =
                values.subList(values.size() - 12, values.size());

            Trend validationTrend = regression.fit(training);

            List<Double> validationSeasonal =
                decomposition.calculate(training, 12);

            List<Double> validationPredictions = new ArrayList<>();

            for (int i = 0; i < testing.size(); i++) {
                int index = training.size() + i;

                validationPredictions.add(
                    validationTrend.predict(index) +
                    validationSeasonal.get(index % 12)
                );
            }

            Metrics metrics = evaluation.evaluate(
                testing,
                validationPredictions
            );

            Trend finalTrend = regression.fit(values);

            List<Double> seasonal =
                decomposition.calculate(values, 12);

            List<Double> averages =
                movingAverage.calculate(values, 12);

            List<Forecast> forecasts =
                new ForecastingService(policy).forecast(
                    values,
                    seasonal
                );

            System.out.printf(
                "Latest 12-period moving average: %.3f%n",
                averages.getLast()
            );

            return new AnalysisReport(
                ModelStatus.FORECAST_GENERATED,
                values.size(),
                finalTrend.slope(),
                finalTrend.rSquared(),
                seasonal,
                repository.missingMonths(),
                metrics,
                forecasts
            );
        }
    }

    static ObservationRepository generateSampleData() {
        double[] seasonal = {
            -100, -60, -20, 20, 60, 100,
            130, 110, 70, 20, -40, -90
        };

        ObservationRepository repository =
            new ObservationRepository();

        for (int i = 0; i < 60; i++) {
            YearMonth period = YearMonth.of(2022, 1)
                .plusMonths(i);

            double noise = ((i * 17) % 19 - 9) * 2.0;

            double value =
                1000 + 12 * i + seasonal[i % 12] + noise;

            repository.insert(
                new Observation(period, value)
            );
        }

        return repository;
    }

    static void runTests() {
        Trend trend = new RegressionService().fit(
            List.of(10.0, 12.0, 14.0, 16.0, 18.0)
        );

        if (Math.abs(trend.slope() - 2.0) > 1e-9) {
            throw new AssertionError("Regression test failed.");
        }

        List<Double> averages =
            new MovingAverageService().calculate(
                List.of(1.0, 2.0, 3.0, 4.0),
                2
            );

        if (Math.abs(averages.getLast() - 3.5) > 1e-9) {
            throw new AssertionError("Moving-average test failed.");
        }

        Metrics metrics = new EvaluationService().evaluate(
            List.of(10.0, 20.0),
            List.of(10.0, 18.0)
        );

        if (Math.abs(metrics.mae() - 1.0) > 1e-9) {
            throw new AssertionError("Metrics test failed.");
        }

        System.out.println("All Java 17 tests passed.");
    }

    static void printReport(AnalysisReport report) {
        System.out.println("\nTIME-SERIES ANALYSIS");
        System.out.println("====================");

        System.out.println("Status: " + report.status());
        System.out.println(
            "Observations: " + report.observationCount()
        );

        System.out.printf(
            "Trend slope: %.3f%n",
            report.trendSlope()
        );

        System.out.printf(
            "R-squared: %.4f%n",
            report.trendRSquared()
        );

        System.out.println(
            "Missing months: " + report.missingPeriods()
        );

        System.out.println(
            "Seasonal indices: " + report.seasonalIndices()
        );

        Metrics metrics = report.validationMetrics();

        System.out.printf("MAE: %.3f%n", metrics.mae());
        System.out.printf("RMSE: %.3f%n", metrics.rmse());

        if (metrics.mape() != null) {
            System.out.printf("MAPE: %.3f%%%n", metrics.mape());
        } else {
            System.out.println("MAPE: undefined");
        }

        System.out.println("\nFORECAST");

        for (Forecast forecast : report.forecasts()) {
            System.out.printf(
                "Period %d: prediction=%.2f, lower=%.2f, upper=%.2f%n",
                forecast.index(),
                forecast.predictedValue(),
                forecast.lowerBound(),
                forecast.upperBound()
            );
        }
    }

    public static void main(String[] args) {
        try {
            if (args.length > 0 && args[0].equals("--test")) {
                runTests();
                return;
            }

            ObservationRepository repository =
                args.length > 0
                ? new CSVIngestionService().load(Path.of(args[0]))
                : generateSampleData();

            int horizon = args.length > 1
                ? Integer.parseInt(args[1])
                : 12;

            ForecastPolicy policy =
                ForecastPolicy.standard(horizon);

            AnalysisReport report =
                new AnalysisService().analyze(repository, policy);

            printReport(report);

        } catch (TimeSeriesException exception) {
            System.err.println(
                "Analysis error: " + exception.getMessage()
            );
            System.exit(1);

        } catch (Exception exception) {
            System.err.println(
                "Execution failure: " + exception.getMessage()
            );
            System.exit(1);
        }
    }
}
