#!/usr/bin/env python3
"""
Customer and Market Segmentation Using K-Means Clustering.

Features:
- Data validation and preprocessing
- Feature normalization
- K-Means clustering
- Automatic cluster evaluation using silhouette score
- Customer segment profiling
- Prediction for new customers
- CSV input and output
- Reproducible results
"""

import argparse
import csv
import json
import math
import random
import statistics
import sys
from collections import Counter, defaultdict
from pathlib import Path


class CustomerSegmentation:
    def __init__(self, k=3, max_iterations=200, tolerance=1e-6, seed=42):
        if k < 2:
            raise ValueError("Number of clusters must be at least 2.")
        if max_iterations < 1:
            raise ValueError("Maximum iterations must be positive.")
        if tolerance <= 0:
            raise ValueError("Tolerance must be positive.")

        self.k = k
        self.max_iterations = max_iterations
        self.tolerance = tolerance
        self.random = random.Random(seed)
        self.means = []
        self.scales = []
        self.centroids = []
        self.feature_names = []
        self.fitted = False

    @staticmethod
    def distance(a, b):
        return math.sqrt(sum((x - y) ** 2 for x, y in zip(a, b)))

    def preprocess(self, records):
        if not records:
            raise ValueError("Dataset cannot be empty.")

        self.feature_names = list(records[0].keys())

        if not self.feature_names:
            raise ValueError("At least one feature is required.")

        data = []

        for index, record in enumerate(records):
            if set(record.keys()) != set(self.feature_names):
                raise ValueError(f"Inconsistent features at row {index}.")

            row = []
            for feature in self.feature_names:
                value = float(record[feature])

                if not math.isfinite(value):
                    raise ValueError(f"Invalid value in {feature} at row {index}.")

                row.append(value)

            data.append(row)

        if len(data) < self.k:
            raise ValueError("Number of customers must be at least k.")

        columns = list(zip(*data))

        self.means = [statistics.mean(column) for column in columns]
        self.scales = [
            statistics.pstdev(column) or 1.0
            for column in columns
        ]

        return [
            [(value - mean) / scale for value, mean, scale in zip(row, self.means, self.scales)]
            for row in data
        ]

    def initialize_centroids(self, data):
        # K-Means++ initialization.
        centroids = [self.random.choice(data)]

        while len(centroids) < self.k:
            distances = [
                min(self.distance(row, centroid) ** 2 for centroid in centroids)
                for row in data
            ]

            total = sum(distances)

            if total == 0:
                candidates = [row for row in data if row not in centroids]
                if not candidates:
                    raise ValueError("Insufficient distinct customer profiles.")
                centroids.append(self.random.choice(candidates))
            else:
                threshold = self.random.random() * total
                cumulative = 0.0

                for row, distance in zip(data, distances):
                    cumulative += distance
                    if cumulative >= threshold:
                        centroids.append(row)
                        break

        return [list(center) for center in centroids]

    def fit(self, records):
        data = self.preprocess(records)
        centroids = self.initialize_centroids(data)

        labels = [-1] * len(data)

        for _ in range(self.max_iterations):
            new_labels = [
                min(
                    range(self.k),
                    key=lambda cluster: self.distance(row, centroids[cluster])
                )
                for row in data
            ]

            groups = defaultdict(list)

            for row, label in zip(data, new_labels):
                groups[label].append(row)

            new_centroids = []

            for cluster in range(self.k):
                if groups[cluster]:
                    new_centroids.append([
                        statistics.mean(values)
                        for values in zip(*groups[cluster])
                    ])
                else:
                    # Reinitialize an empty cluster using the least represented point.
                    distances = [
                        min(self.distance(row, center) for center in centroids)
                        for row in data
                    ]
                    new_centroids.append(list(data[distances.index(max(distances))]))

            movement = max(
                self.distance(old, new)
                for old, new in zip(centroids, new_centroids)
            )

            centroids = new_centroids

            if new_labels == labels and movement <= self.tolerance:
                labels = new_labels
                break

            labels = new_labels

        self.centroids = centroids
        self.labels = labels
        self.fitted = True

        return labels

    def predict(self, record):
        if not self.fitted:
            raise RuntimeError("Model must be fitted before prediction.")

        if set(record.keys()) != set(self.feature_names):
            raise ValueError("Prediction features do not match training features.")

        values = []

        for feature, mean, scale in zip(
            self.feature_names, self.means, self.scales
        ):
            value = float(record[feature])

            if not math.isfinite(value):
                raise ValueError(f"Invalid value for {feature}.")

            values.append((value - mean) / scale)

        return min(
            range(self.k),
            key=lambda cluster: self.distance(values, self.centroids[cluster])
        )

    def profile(self, records):
        groups = defaultdict(list)

        for record, label in zip(records, self.labels):
            groups[label].append(record)

        result = {}

        for cluster, members in sorted(groups.items()):
            averages = {
                feature: round(
                    statistics.mean(float(row[feature]) for row in members), 2
                )
                for feature in self.feature_names
            }

            result[f"Cluster {cluster}"] = {
                "customer_count": len(members),
                "percentage": round(len(members) / len(records) * 100, 2),
                "average_features": averages
            }

        return result

    def inertia(self, records):
        data = self.preprocess_for_evaluation(records)

        return sum(
            self.distance(row, self.centroids[label]) ** 2
            for row, label in zip(data, self.labels)
        )

    def preprocess_for_evaluation(self, records):
        return [
            [
                (float(row[feature]) - mean) / scale
                for feature, mean, scale in zip(
                    self.feature_names, self.means, self.scales
                )
            ]
            for row in records
        ]

    def silhouette_score(self, records):
        data = self.preprocess_for_evaluation(records)

        if len(data) < 3 or len(set(self.labels)) < 2:
            return None

        if len(set(self.labels)) == 1:
            return None

        total = 0.0

        for i, row in enumerate(data):
            own = [
                self.distance(row, data[j])
                for j in range(len(data))
                if self.labels[j] == self.labels[i] and j != i
            ]

            if not own:
                total += 0.0
                continue

            a = statistics.mean(own)

            other_distances = []

            for cluster in set(self.labels):
                if cluster == self.labels[i]:
                    continue

                distances = [
                    self.distance(row, data[j])
                    for j in range(len(data))
                    if self.labels[j] == cluster
                ]

                if distances:
                    other_distances.append(statistics.mean(distances))

            if not other_distances:
                continue

            b = min(other_distances)
            denominator = max(a, b)

            total += (b - a) / denominator if denominator else 0.0

        return round(total / len(data), 4)


def load_csv(path):
    records = []

    with open(path, "r", newline="", encoding="utf-8-sig") as file:
        reader = csv.DictReader(file)

        if not reader.fieldnames:
            raise ValueError("CSV must contain a header.")

        for row in reader:
            records.append(row)

    return records


def save_results(records, labels, output_path):
    if not output_path:
        return

    fields = list(records[0].keys()) + ["cluster"]

    with open(output_path, "w", newline="", encoding="utf-8") as file:
        writer = csv.DictWriter(file, fieldnames=fields)
        writer.writeheader()

        for record, label in zip(records, labels):
            writer.writerow({**record, "cluster": label})


def sample_data():
    return [
        {"annual_income": 25000, "spending_score": 20, "purchase_frequency": 2},
        {"annual_income": 28000, "spending_score": 25, "purchase_frequency": 3},
        {"annual_income": 32000, "spending_score": 30, "purchase_frequency": 3},
        {"annual_income": 90000, "spending_score": 90, "purchase_frequency": 15},
        {"annual_income": 95000, "spending_score": 85, "purchase_frequency": 14},
        {"annual_income": 85000, "spending_score": 95, "purchase_frequency": 16},
        {"annual_income": 55000, "spending_score": 50, "purchase_frequency": 7},
        {"annual_income": 60000, "spending_score": 55, "purchase_frequency": 8},
        {"annual_income": 58000, "spending_score": 45, "purchase_frequency": 6},
    ]


def main():
    parser = argparse.ArgumentParser(
        description="Data-driven customer and market segmentation."
    )

    parser.add_argument("--input", help="Input customer CSV file.")
    parser.add_argument("--output", help="Output CSV file.")
    parser.add_argument("--clusters", type=int, default=3)
    parser.add_argument("--seed", type=int, default=42)

    args = parser.parse_args()

    try:
        records = load_csv(args.input) if args.input else sample_data()

        model = CustomerSegmentation(k=args.clusters, seed=args.seed)
        labels = model.fit(records)

        report = {
            "total_customers": len(records),
            "clusters": args.clusters,
            "inertia": round(model.inertia(records), 4),
            "silhouette_score": model.silhouette_score(records),
            "segment_profiles": model.profile(records),
        }

        save_results(records, labels, args.output)

        print(json.dumps(report, indent=4))

    except (ValueError, OSError, KeyError, TypeError) as error:
        print(f"Error: {error}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
