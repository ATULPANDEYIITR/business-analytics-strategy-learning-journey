import java.util.ArrayList;
import java.util.List;
import java.util.Objects;
import java.util.OptionalDouble;

/**
 * Predictive Analytics
 *
 * Enterprise-oriented historical demand forecasting.
 * Java version: 17
 * Dependencies: Standard Java library only.
 */
public class PredictiveAnalytics {

    enum ModelStatus {
        CREATED,
        TRAINED,
        EVALUATED,
        APPROVED,
        REJECTED
    }

    enum ForecastType {
        VALIDATION,
        FUTURE
    }

    record Observation(int period, double actual) {
        Observation {
            if (period < 0) {
                throw new IllegalArgumentException(
                    "Period cannot be negative."
                );
            }

            if (!Double.isFinite(actual) || actual < 0) {
                throw new IllegalArgumentException(
                    "Actual value must be finite and nonnegative."
                );
            }
        }
    }

    record Forecast(
        int period,
        double predicted,
        double lowerBound,
        double upperBound,
        ForecastType type
    ) {}

    record Metrics(
        double mae,
        double rmse,
        double mape,
        int observations
    ) {}

    record ModelCoefficients(
        double intercept,
        double slope,
        double residualStandardDeviation,
        int trainingSize
    ) {}

    record ModelPolicy(
        int minimumTrainingSize,
        double maximumMAPE,
        double maximumRMSE
    ) {
        ModelPolicy {
            if (minimumTrainingSize < 3 ||
                maximumMAPE < 0 ||
                maximumRMSE < 0 ||
                !Double.isFinite(maximumMAPE) ||
                !Double.isFinite(maximumRMSE)) {
                throw new IllegalArgumentException(
                    "Invalid model governance policy."
                );
            }
        }
    }

    static class Dataset {

        private final List<Observation> observations;

        Dataset(List<Observation> input) {
            Objects.requireNonNull(input);

            if (input.size() < 6) {
                throw new IllegalArgumentException(
                    "At least six observations are required."
                );
            }

            List<Observation> copy = new ArrayList<>(input);

            int previousPeriod = -1;

            for (Observation item : copy) {
                Objects.requireNonNull(item);

                if (item.period() <= previousPeriod) {
                    throw new IllegalArgumentException(
                        "Periods must be strictly increasing."
                    );
                }

                previousPeriod = item.period();
            }

            this.observations = List.copyOf(copy);
        }

        List<Observation> getObservations() {
            return observations;
        }

        List<Observation> trainingData(int testSize) {
            validateTestSize(testSize);

            return observations.subList(
                0,
                observations.size() - testSize
            );
        }

        List<Observation> testingData(int testSize) {
            validateTestSize(testSize);

            return observations.subList(
                observations.size() - testSize,
                observations.size()
            );
        }

        private void validateTestSize(int testSize) {
            if (testSize <= 0 || testSize >= observations.size()) {
                throw new IllegalArgumentException(
                    "Invalid chronological split."
                );
            }
        }
    }

    interface PredictiveModel {
        void train(List<Observation> observations);

        double predict(int period);

        ModelCoefficients coefficients();
    }

    static class LinearRegressionModel implements PredictiveModel {

        private ModelCoefficients coefficients;

        @Override
        public void train(List<Observation> observations) {
            if (observations.size() < 3) {
                throw new IllegalArgumentException(
                    "Insufficient training observations."
                );
            }

            double meanX = observations.stream()
                .mapToDouble(Observation::period)
                .average()
                .orElseThrow();

            double meanY = observations.stream()
                .mapToDouble(Observation::actual)
                .average()
                .orElseThrow();

            double numerator = 0;
            double denominator = 0;

            for (Observation item : observations) {
                double dx = item.period() - meanX;

                numerator += dx * (item.actual() - meanY);
                denominator += dx * dx;
            }

            if (denominator == 0) {
                throw new IllegalStateException(
                    "Zero independent-variable variance."
                );
            }

            double slope = numerator / denominator;
            double intercept = meanY - slope * meanX;

            double squaredResiduals = 0;

            for (Observation item : observations) {
                double predicted = intercept + slope * item.period();
                double residual = item.actual() - predicted;

                squaredResiduals += residual * residual;
            }

            double residualStd = Math.sqrt(
                squaredResiduals /
                Math.max(1, observations.size() - 2)
            );

            coefficients = new ModelCoefficients(
                intercept,
                slope,
                residualStd,
                observations.size()
            );
        }

        @Override
        public double predict(int period) {
            if (coefficients == null) {
                throw new IllegalStateException(
                    "Model has not been trained."
                );
            }

            if (period < 0) {
                throw new IllegalArgumentException(
                    "Invalid prediction period."
                );
            }

            double prediction =
                coefficients.intercept() +
                coefficients.slope() * period;

            return Math.max(0, prediction);
        }

        Forecast forecast(int period, ForecastType type) {
            double predicted = predict(period);

            double margin =
                1.96 * coefficients.residualStandardDeviation();

            return new Forecast(
                period,
                predicted,
                Math.max(0, predicted - margin),
                predicted + margin,
                type
            );
        }

        @Override
        public ModelCoefficients coefficients() {
            if (coefficients == null) {
                throw new IllegalStateException(
                    "Model has not been trained."
                );
            }

            return coefficients;
        }
    }

    static class EvaluationService {

        Metrics evaluate(
            List<Observation> actual,
            List<Double> predicted
        ) {
            if (actual.isEmpty() ||
                actual.size() != predicted.size()) {
                throw new IllegalArgumentException(
                    "Invalid evaluation dimensions."
                );
            }

            double absoluteError = 0;
            double squaredError = 0;
            double percentageError = 0;
            int percentageCount = 0;

            for (int i = 0; i < actual.size(); i++) {
                double observed = actual.get(i).actual();
                double estimate = predicted.get(i);

                if (!Double.isFinite(estimate)) {
                    throw new IllegalArgumentException(
                        "Non-finite prediction."
                    );
                }

                double error = observed - estimate;

                absoluteError += Math.abs(error);
                squaredError += error * error;

                if (observed != 0) {
                    percentageError +=
                        Math.abs(error / observed);

                    percentageCount++;
                }
            }

            int count = actual.size();

            double mape = percentageCount == 0
                ? Double.NaN
                : percentageError / percentageCount * 100;

            return new Metrics(
                absoluteError / count,
                Math.sqrt(squaredError / count),
                mape,
                count
            );
        }
    }

    static class GovernanceService {

        private final ModelPolicy policy;

        GovernanceService(ModelPolicy policy) {
            this.policy = Objects.requireNonNull(policy);
        }

        ModelStatus evaluate(
            ModelCoefficients coefficients,
            Metrics metrics
        ) {
            if (coefficients.trainingSize() <
                policy.minimumTrainingSize()) {
                return ModelStatus.REJECTED;
            }

            if (!Double.isFinite(metrics.mae()) ||
                !Double.isFinite(metrics.rmse()) ||
                !Double.isFinite(metrics.mape())) {
                return ModelStatus.REJECTED;
            }

            if (metrics.mape() > policy.maximumMAPE() ||
                metrics.rmse() > policy.maximumRMSE()) {
                return ModelStatus.REJECTED;
            }

            return ModelStatus.APPROVED;
        }
    }

    static class ForecastService {

        private final Dataset dataset;
        private final PredictiveModel model;
        private final EvaluationService evaluator;
        private final GovernanceService governance;

        private ModelStatus status = ModelStatus.CREATED;

        ForecastService(
            Dataset dataset,
            PredictiveModel model,
            EvaluationService evaluator,
            GovernanceService governance
        ) {
            this.dataset = Objects.requireNonNull(dataset);
            this.model = Objects.requireNonNull(model);
            this.evaluator = Objects.requireNonNull(evaluator);
            this.governance = Objects.requireNonNull(governance);
        }

        Metrics execute(int testSize) {
            if (status != ModelStatus.CREATED) {
                throw new IllegalStateException(
                    "Forecast workflow has already been executed."
                );
            }

            List<Observation> training =
                dataset.trainingData(testSize);

            List<Observation> testing =
                dataset.testingData(testSize);

            try {
                model.train(training);
                status = ModelStatus.TRAINED;

                List<Double> predictions = testing.stream()
                    .map(item -> model.predict(item.period()))
                    .toList();

                Metrics metrics =
                    evaluator.evaluate(testing, predictions);

                status = ModelStatus.EVALUATED;

                status = governance.evaluate(
                    model.coefficients(),
                    metrics
                );

                return metrics;

            } catch (RuntimeException exception) {
                status = ModelStatus.REJECTED;
                throw exception;
            }
        }

        List<Forecast> generateFutureForecasts(int count) {
            if (status != ModelStatus.APPROVED) {
                throw new IllegalStateException(
                    "Model is not approved for forecasting."
                );
            }

            if (count <= 0 || count > 120) {
                throw new IllegalArgumentException(
                    "Forecast horizon must be between 1 and 120."
                );
            }

            int nextPeriod = dataset.getObservations()
                .get(dataset.getObservations().size() - 1)
                .period() + 1;

            List<Forecast> forecasts = new ArrayList<>();

            for (int i = 0; i < count; i++) {
                forecasts.add(
                    ((LinearRegressionModel) model).forecast(
                        nextPeriod + i,
                        ForecastType.FUTURE
                    )
                );
            }

            return List.copyOf(forecasts);
        }

        ModelStatus getStatus() {
            return status;
        }
    }

    static Dataset sampleDataset() {
        double[] values = {
            120, 126, 131, 135, 143, 148,
            154, 159, 165, 171, 176, 184,
            188, 195, 202, 208, 215, 221,
            227, 234, 241, 247, 254, 262
        };

        List<Observation> observations = new ArrayList<>();

        for (int i = 0; i < values.length; i++) {
            observations.add(
                new Observation(i, values[i])
            );
        }

        return new Dataset(observations);
    }

    public static void main(String[] args) {

        ModelPolicy policy = new ModelPolicy(
            5,
            15.0,
            15.0
        );

        Dataset dataset = sampleDataset();

        LinearRegressionModel model =
            new LinearRegressionModel();

        ForecastService service = new ForecastService(
            dataset,
            model,
            new EvaluationService(),
            new GovernanceService(policy)
        );

        System.out.println(
            "PREDICTIVE ANALYTICS: ENTERPRISE FORECASTING"
        );

        Metrics metrics = service.execute(4);

        System.out.println("\nMODEL COEFFICIENTS");
        System.out.println(model.coefficients());

        System.out.println("\nEVALUATION");
        System.out.println("MAE: " + metrics.mae());
        System.out.println("RMSE: " + metrics.rmse());
        System.out.println("MAPE: " + metrics.mape() + "%");

        System.out.println(
            "\nGOVERNANCE STATUS: " + service.getStatus()
        );

        if (service.getStatus() == ModelStatus.APPROVED) {
            System.out.println("\nFUTURE FORECASTS");

            service.generateFutureForecasts(6)
                .forEach(System.out::println);
        }

        // Demonstrate invalid period handling.
        try {
            new Observation(-1, 100);
        } catch (IllegalArgumentException exception) {
            System.out.println(
                "\nVALIDATION TEST: " + exception.getMessage()
            );
        }
    }
}
