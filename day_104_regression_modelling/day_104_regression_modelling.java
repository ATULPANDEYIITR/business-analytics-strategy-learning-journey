import java.io.BufferedReader;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

/**
 * Predictive Business Regression Model.
 * Implements Ordinary Least Squares without external dependencies.
 */
public class PredictiveBusinessRegression {

    private record Observation(double marketingSpend, double revenue) {}

    private record RegressionModel(
            double intercept,
            double slope,
            double rSquared,
            double rmse,
            double mae,
            int observations
    ) {
        double predict(double spend) {
            if (!Double.isFinite(spend)) {
                throw new IllegalArgumentException(
                        "Prediction input must be finite."
                );
            }

            return intercept + slope * spend;
        }
    }

    private static void validateDataset(List<Observation> data) {
        if (data == null || data.size() < 3) {
            throw new IllegalArgumentException(
                    "At least three observations are required."
            );
        }

        double meanX = 0.0;

        for (Observation item : data) {
            if (item == null ||
                    !Double.isFinite(item.marketingSpend()) ||
                    !Double.isFinite(item.revenue())) {
                throw new IllegalArgumentException(
                        "Dataset contains invalid numeric values."
                );
            }

            meanX += item.marketingSpend();
        }

        meanX /= data.size();

        double varianceX = 0.0;

        for (Observation item : data) {
            varianceX += Math.pow(item.marketingSpend() - meanX, 2);
        }

        if (varianceX <= 1e-12) {
            throw new IllegalArgumentException(
                    "Marketing spend must have variation."
            );
        }
    }

    private static RegressionModel trainRegression(
            List<Observation> data
    ) {
        validateDataset(data);

        int n = data.size();

        double meanX = 0.0;
        double meanY = 0.0;

        for (Observation item : data) {
            meanX += item.marketingSpend();
            meanY += item.revenue();
        }

        meanX /= n;
        meanY /= n;

        double covariance = 0.0;
        double varianceX = 0.0;
        double totalVariance = 0.0;

        for (Observation item : data) {
            double dx = item.marketingSpend() - meanX;
            double dy = item.revenue() - meanY;

            covariance += dx * dy;
            varianceX += dx * dx;
            totalVariance += dy * dy;
        }

        double slope = covariance / varianceX;
        double intercept = meanY - slope * meanX;

        double squaredError = 0.0;
        double absoluteError = 0.0;

        for (Observation item : data) {
            double predicted =
                    intercept + slope * item.marketingSpend();

            double residual = item.revenue() - predicted;

            squaredError += residual * residual;
            absoluteError += Math.abs(residual);
        }

        double rSquared = totalVariance > 0
                ? 1.0 - squaredError / totalVariance
                : 1.0;

        return new RegressionModel(
                intercept,
                slope,
                rSquared,
                Math.sqrt(squaredError / n),
                absoluteError / n,
                n
        );
    }

    private static List<Observation> loadCSV(String filename)
            throws IOException {

        Path path = Path.of(filename).toAbsolutePath().normalize();

        if (!path.getParent().equals(Path.of("").toAbsolutePath().normalize())
                || !Files.isRegularFile(path)
                || !Files.isReadable(path)) {
            throw new IllegalArgumentException(
                    "CSV must be a readable file in the current directory."
            );
        }

        List<Observation> data = new ArrayList<>();

        try (BufferedReader reader = Files.newBufferedReader(path)) {
            String header = reader.readLine();

            if (header == null) {
                throw new IllegalArgumentException("CSV file is empty.");
            }

            String[] headers = header.replace("\uFEFF", "").split(",", -1);

            int xIndex = -1;
            int yIndex = -1;

            for (int i = 0; i < headers.length; i++) {
                String name = headers[i].trim();

                if (name.equals("marketing_spend")) {
                    xIndex = i;
                } else if (name.equals("revenue")) {
                    yIndex = i;
                }
            }

            if (xIndex < 0 || yIndex < 0) {
                throw new IllegalArgumentException(
                        "Required CSV columns are missing."
                );
            }

            String line;
            int rowNumber = 1;

            while ((line = reader.readLine()) != null) {
                rowNumber++;

                if (line.isBlank()) {
                    continue;
                }

                String[] values = line.split(",", -1);

                if (values.length != headers.length) {
                    throw new IllegalArgumentException(
                            "Invalid CSV structure at row " + rowNumber
                    );
                }

                try {
                    double x = Double.parseDouble(values[xIndex].trim());
                    double y = Double.parseDouble(values[yIndex].trim());

                    data.add(new Observation(x, y));
                } catch (NumberFormatException exception) {
                    throw new IllegalArgumentException(
                            "Invalid numeric data at row " + rowNumber
                    );
                }
            }
        }

        validateDataset(data);
        return data;
    }

    public static void main(String[] args) {
        try {
            double spend = 15000.0;
            String csvFile = null;

            for (int i = 0; i < args.length; i++) {
                switch (args[i]) {
                    case "--spend" -> {
                        if (++i >= args.length) {
                            throw new IllegalArgumentException(
                                    "Missing spend value."
                            );
                        }
                        spend = Double.parseDouble(args[i]);
                    }
                    case "--csv" -> {
                        if (++i >= args.length) {
                            throw new IllegalArgumentException(
                                    "Missing CSV filename."
                            );
                        }
                        csvFile = args[i];
                    }
                    default -> throw new IllegalArgumentException(
                            "Unknown argument: " + args[i]
                    );
                }
            }

            if (!Double.isFinite(spend) || spend < 0) {
                throw new IllegalArgumentException(
                        "Marketing spend must be finite and non-negative."
                );
            }

            List<Observation> data;

            if (csvFile != null) {
                data = loadCSV(csvFile);
            } else {
                data = List.of(
                        new Observation(1000, 12000),
                        new Observation(2000, 18000),
                        new Observation(3000, 22000),
                        new Observation(4000, 28000),
                        new Observation(5000, 31000),
                        new Observation(6000, 39000),
                        new Observation(7000, 42000),
                        new Observation(8000, 48000),
                        new Observation(9000, 52000),
                        new Observation(10000, 57000)
                );
            }

            RegressionModel model = trainRegression(data);

            System.out.println("\nPREDICTIVE BUSINESS REGRESSION MODEL");
            System.out.println("---------------------------------------------");

            System.out.printf(Locale.ROOT,
                    "Observations      : %d%n", model.observations());

            System.out.printf(Locale.ROOT,
                    "Intercept         : %.4f%n", model.intercept());

            System.out.printf(Locale.ROOT,
                    "Slope             : %.4f%n", model.slope());

            System.out.printf(Locale.ROOT,
                    "R-squared         : %.4f%n", model.rSquared());

            System.out.printf(Locale.ROOT,
                    "RMSE              : %.4f%n", model.rmse());

            System.out.printf(Locale.ROOT,
                    "MAE               : %.4f%n", model.mae());

            System.out.printf(Locale.ROOT,
                    "Marketing spend   : %.2f%n", spend);

            System.out.printf(Locale.ROOT,
                    "Predicted revenue : %.2f%n", model.predict(spend));

            System.out.println("---------------------------------------------");

            if (model.rSquared() < 0.5) {
                System.out.println("Warning: Low explanatory power.");
            }

        } catch (IOException | IllegalArgumentException exception) {
            System.err.println("Error: " + exception.getMessage());
            System.exit(1);
        }
    }
}
