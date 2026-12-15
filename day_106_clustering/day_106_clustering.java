import java.util.*;
import java.io.*;

public class CustomerSegmentation {

    private final int k;
    private final int maxIterations;
    private final Random random;

    private double[] means;
    private double[] scales;
    private double[][] centroids;
    private int[] labels;
    private boolean fitted;

    public CustomerSegmentation(int k, int maxIterations, long seed) {
        if (k < 2) {
            throw new IllegalArgumentException("k must be at least 2.");
        }

        if (maxIterations < 1) {
            throw new IllegalArgumentException("Iterations must be positive.");
        }

        this.k = k;
        this.maxIterations = maxIterations;
        this.random = new Random(seed);
        this.fitted = false;
    }

    private double distance(double[] a, double[] b) {
        double sum = 0.0;

        for (int i = 0; i < a.length; i++) {
            double difference = a[i] - b[i];
            sum += difference * difference;
        }

        return Math.sqrt(sum);
    }

    private double mean(double[] values) {
        double sum = 0.0;

        for (double value : values) {
            sum += value;
        }

        return sum / values.length;
    }

    private double[][] normalize(double[][] data) {
        if (data == null || data.length < k) {
            throw new IllegalArgumentException(
                "Dataset must contain at least k records."
            );
        }

        int dimensions = data[0].length;

        if (dimensions == 0) {
            throw new IllegalArgumentException("Features cannot be empty.");
        }

        for (double[] row : data) {
            if (row == null || row.length != dimensions) {
                throw new IllegalArgumentException(
                    "Inconsistent feature dimensions."
                );
            }

            for (double value : row) {
                if (!Double.isFinite(value)) {
                    throw new IllegalArgumentException(
                        "Input contains invalid numeric values."
                    );
                }
            }
        }

        means = new double[dimensions];
        scales = new double[dimensions];

        for (int j = 0; j < dimensions; j++) {
            for (double[] row : data) {
                means[j] += row[j];
            }

            means[j] /= data.length;

            double variance = 0.0;

            for (double[] row : data) {
                double difference = row[j] - means[j];
                variance += difference * difference;
            }

            scales[j] = Math.sqrt(variance / data.length);

            if (scales[j] == 0.0) {
                scales[j] = 1.0;
            }
        }

        double[][] normalized = new double[data.length][dimensions];

        for (int i = 0; i < data.length; i++) {
            for (int j = 0; j < dimensions; j++) {
                normalized[i][j] =
                    (data[i][j] - means[j]) / scales[j];
            }
        }

        return normalized;
    }

    private double[][] initialize(double[][] data) {
        List<double[]> centers = new ArrayList<>();

        centers.add(data[random.nextInt(data.length)].clone());

        while (centers.size() < k) {
            double[] distances = new double[data.length];
            double total = 0.0;

            for (int i = 0; i < data.length; i++) {
                double minimum = Double.MAX_VALUE;

                for (double[] center : centers) {
                    double d = distance(data[i], center);
                    minimum = Math.min(minimum, d * d);
                }

                distances[i] = minimum;
                total += minimum;
            }

            if (total == 0.0) {
                List<double[]> candidates = new ArrayList<>();

                for (double[] row : data) {
                    boolean duplicate = centers.stream()
                        .anyMatch(center -> distance(row, center) == 0.0);

                    if (!duplicate) {
                        candidates.add(row);
                    }
                }

                if (candidates.isEmpty()) {
                    throw new IllegalArgumentException(
                        "Insufficient distinct customer profiles."
                    );
                }

                centers.add(
                    candidates.get(random.nextInt(candidates.size())).clone()
                );

                continue;
            }

            double threshold = random.nextDouble() * total;
            int selected = data.length - 1;

            for (int i = 0; i < data.length; i++) {
                threshold -= distances[i];

                if (threshold <= 0.0) {
                    selected = i;
                    break;
                }
            }

            centers.add(data[selected].clone());
        }

        return centers.toArray(new double[0][]);
    }

    public int[] fit(double[][] rawData) {
        double[][] data = normalize(rawData);
        centroids = initialize(data);
        labels = new int[data.length];
        Arrays.fill(labels, -1);

        for (int iteration = 0; iteration < maxIterations; iteration++) {
            int[] nextLabels = new int[data.length];

            for (int i = 0; i < data.length; i++) {
                double minimum = Double.MAX_VALUE;
                int best = 0;

                for (int cluster = 0; cluster < k; cluster++) {
                    double d = distance(data[i], centroids[cluster]);

                    if (d < minimum) {
                        minimum = d;
                        best = cluster;
                    }
                }

                nextLabels[i] = best;
            }

            List<List<double[]>> groups = new ArrayList<>();

            for (int cluster = 0; cluster < k; cluster++) {
                groups.add(new ArrayList<>());
            }

            for (int i = 0; i < data.length; i++) {
                groups.get(nextLabels[i]).add(data[i]);
            }

            double[][] nextCentroids = new double[k][data[0].length];

            for (int cluster = 0; cluster < k; cluster++) {
                List<double[]> group = groups.get(cluster);

                if (group.isEmpty()) {
                    int farthest = 0;
                    double maximum = -1.0;

                    for (int i = 0; i < data.length; i++) {
                        double nearest = Double.MAX_VALUE;

                        for (double[] center : centroids) {
                            nearest = Math.min(
                                nearest,
                                distance(data[i], center)
                            );
                        }

                        if (nearest > maximum) {
                            maximum = nearest;
                            farthest = i;
                        }
                    }

                    nextCentroids[cluster] = data[farthest].clone();
                    continue;
                }

                for (double[] row : group) {
                    for (int j = 0; j < row.length; j++) {
                        nextCentroids[cluster][j] += row[j];
                    }
                }

                for (int j = 0; j < data[0].length; j++) {
                    nextCentroids[cluster][j] /= group.size();
                }
            }

            double movement = 0.0;

            for (int cluster = 0; cluster < k; cluster++) {
                movement = Math.max(
                    movement,
                    distance(centroids[cluster], nextCentroids[cluster])
                );
            }

            boolean unchanged = Arrays.equals(labels, nextLabels);

            labels = nextLabels;
            centroids = nextCentroids;

            if (unchanged && movement < 1e-6) {
                break;
            }
        }

        fitted = true;
        return labels.clone();
    }

    public int predict(double[] record) {
        if (!fitted) {
            throw new IllegalStateException("Fit the model first.");
        }

        if (record == null || record.length != means.length) {
            throw new IllegalArgumentException(
                "Incorrect prediction dimensions."
            );
        }

        double[] normalized = new double[record.length];

        for (int i = 0; i < record.length; i++) {
            if (!Double.isFinite(record[i])) {
                throw new IllegalArgumentException(
                    "Invalid prediction value."
                );
            }

            normalized[i] = (record[i] - means[i]) / scales[i];
        }

        int best = 0;
        double minimum = Double.MAX_VALUE;

        for (int cluster = 0; cluster < k; cluster++) {
            double d = distance(normalized, centroids[cluster]);

            if (d < minimum) {
                minimum = d;
                best = cluster;
            }
        }

        return best;
    }

    public double calculateInertia(double[][] rawData) {
        if (!fitted || rawData.length != labels.length) {
            throw new IllegalStateException("Invalid evaluation dataset.");
        }

        double total = 0.0;

        for (int i = 0; i < rawData.length; i++) {
            if (rawData[i] == null || rawData[i].length != means.length) {
                throw new IllegalArgumentException("Invalid feature dimensions.");
            }

            double[] normalized = new double[means.length];

            for (int j = 0; j < means.length; j++) {
                if (!Double.isFinite(rawData[i][j])) {
                    throw new IllegalArgumentException("Invalid evaluation value.");
                }

                normalized[j] =
                    (rawData[i][j] - means[j]) / scales[j];
            }

            double d = distance(normalized, centroids[labels[i]]);
            total += d * d;
        }

        return total;
    }

    public void printReport(double[][] data) {
        if (!fitted) {
            throw new IllegalStateException("Model is not fitted.");
        }

        Map<Integer, List<Integer>> groups = new TreeMap<>();

        for (int i = 0; i < labels.length; i++) {
            groups.computeIfAbsent(
                labels[i],
                key -> new ArrayList<>()
            ).add(i);
        }

        System.out.println("\nCUSTOMER SEGMENTATION REPORT");
        System.out.println("Total customers: " + data.length);
        System.out.println("Number of clusters: " + k);
        System.out.printf("Inertia: %.4f%n%n", calculateInertia(data));

        for (Map.Entry<Integer, List<Integer>> entry : groups.entrySet()) {
            List<Integer> members = entry.getValue();

            System.out.println("Cluster " + entry.getKey());
            System.out.println("Customer count: " + members.size());

            System.out.printf(
                "Percentage: %.2f%%%n",
                members.size() * 100.0 / data.length
            );

            for (int j = 0; j < means.length; j++) {
                double sum = 0.0;

                for (int index : members) {
                    sum += data[index][j];
                }

                System.out.printf(
                    "Feature %d average: %.2f%n",
                    j + 1,
                    sum / members.size()
                );
            }

            System.out.println();
        }
    }

    private static double[][] sampleData() {
        return new double[][] {
            {25000, 20, 2},
            {28000, 25, 3},
            {32000, 30, 3},
            {90000, 90, 15},
            {95000, 85, 14},
            {85000, 95, 16},
            {55000, 50, 7},
            {60000, 55, 8},
            {58000, 45, 6}
        };
    }

    public static void main(String[] args) {
        try {
            int k = 3;

            if (args.length == 2 && args[0].equals("--clusters")) {
                k = Integer.parseInt(args[1]);
            } else if (args.length != 0) {
                throw new IllegalArgumentException(
                    "Usage: java CustomerSegmentation [--clusters K]"
                );
            }

            double[][] data = sampleData();

            CustomerSegmentation model =
                new CustomerSegmentation(k, 200, 42);

            model.fit(data);
            model.printReport(data);

            System.out.println("New customer prediction:");
            System.out.println(
                "Cluster: " + model.predict(new double[]{62000, 60, 9})
            );

        } catch (NumberFormatException error) {
            System.err.println("Error: Cluster count must be an integer.");
            System.exit(1);
        } catch (Exception error) {
            System.err.println("Error: " + error.getMessage());
            System.exit(1);
        }
    }
}
