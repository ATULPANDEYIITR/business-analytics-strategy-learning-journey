"use strict";

/*
 * Customer and Market Segmentation using K-Means.
 * Runtime: Node.js 18+
 * No external dependencies.
 */

const fs = require("node:fs");

class CustomerSegmentation {
    constructor(k = 3, maxIterations = 200, seed = 42) {
        if (!Number.isInteger(k) || k < 2) {
            throw new Error("k must be an integer greater than or equal to 2.");
        }

        if (!Number.isInteger(maxIterations) || maxIterations < 1) {
            throw new Error("maxIterations must be positive.");
        }

        this.k = k;
        this.maxIterations = maxIterations;
        this.seed = seed >>> 0;
        this.features = [];
        this.means = [];
        this.scales = [];
        this.centroids = [];
        this.labels = [];
        this.fitted = false;
    }

    random() {
        this.seed = (1664525 * this.seed + 1013904223) >>> 0;
        return this.seed / 4294967296;
    }

    distance(a, b) {
        return Math.sqrt(
            a.reduce((sum, value, i) => sum + (value - b[i]) ** 2, 0)
        );
    }

    mean(values) {
        return values.reduce((sum, value) => sum + value, 0) / values.length;
    }

    standardDeviation(values, mean) {
        const variance = this.mean(
            values.map(value => (value - mean) ** 2)
        );

        return Math.sqrt(variance) || 1;
    }

    validate(records) {
        if (!Array.isArray(records) || records.length < this.k) {
            throw new Error("Dataset must contain at least k records.");
        }

        if (
            records.some(
                record =>
                    record === null ||
                    typeof record !== "object" ||
                    Array.isArray(record)
            )
        ) {
            throw new Error("Every customer must be an object.");
        }

        this.features = Object.keys(records[0]);

        if (this.features.length === 0) {
            throw new Error("At least one feature is required.");
        }

        const data = records.map((record, index) => {
            if (
                Object.keys(record).length !== this.features.length ||
                this.features.some(feature => !(feature in record))
            ) {
                throw new Error(`Inconsistent features at row ${index}.`);
            }

            return this.features.map(feature => {
                const value = Number(record[feature]);

                if (!Number.isFinite(value)) {
                    throw new Error(
                        `Invalid ${feature} value at row ${index}.`
                    );
                }

                return value;
            });
        });

        return data;
    }

    normalize(data) {
        const dimensions = this.features.length;

        this.means = [];
        this.scales = [];

        for (let j = 0; j < dimensions; j++) {
            const column = data.map(row => row[j]);
            const mean = this.mean(column);

            this.means.push(mean);
            this.scales.push(this.standardDeviation(column, mean));
        }

        return data.map(row =>
            row.map(
                (value, j) =>
                    (value - this.means[j]) / this.scales[j]
            )
        );
    }

    initialize(data) {
        const centroids = [
            [...data[Math.floor(this.random() * data.length)]]
        ];

        while (centroids.length < this.k) {
            const distances = data.map(row =>
                Math.min(
                    ...centroids.map(center => this.distance(row, center) ** 2)
                )
            );

            const total = distances.reduce((a, b) => a + b, 0);

            if (total === 0) {
                const candidates = data.filter(
                    row => !centroids.some(
                        center => this.distance(row, center) === 0
                    )
                );

                if (candidates.length === 0) {
                    throw new Error("Insufficient distinct customer profiles.");
                }

                centroids.push([...candidates[
                    Math.floor(this.random() * candidates.length)
                ]]);

                continue;
            }

            let threshold = this.random() * total;
            let selected = data[data.length - 1];

            for (let i = 0; i < data.length; i++) {
                threshold -= distances[i];

                if (threshold <= 0) {
                    selected = data[i];
                    break;
                }
            }

            centroids.push([...selected]);
        }

        return centroids;
    }

    fit(records) {
        const rawData = this.validate(records);
        const data = this.normalize(rawData);

        let centroids = this.initialize(data);
        let labels = new Array(data.length).fill(-1);

        for (let iteration = 0; iteration < this.maxIterations; iteration++) {
            const nextLabels = data.map(row => {
                let best = 0;
                let minimum = Infinity;

                for (let cluster = 0; cluster < this.k; cluster++) {
                    const distance = this.distance(row, centroids[cluster]);

                    if (distance < minimum) {
                        minimum = distance;
                        best = cluster;
                    }
                }

                return best;
            });

            const groups = Array.from(
                { length: this.k },
                () => []
            );

            data.forEach((row, i) => groups[nextLabels[i]].push(row));

            const nextCentroids = groups.map((group, cluster) => {
                if (group.length === 0) {
                    const farthest = data.reduce(
                        (best, row) => {
                            const distance = Math.min(
                                ...centroids.map(center => this.distance(row, center))
                            );

                            return distance > best.distance
                                ? { row, distance }
                                : best;
                        },
                        { row: data[0], distance: -1 }
                    );

                    return [...farthest.row];
                }

                return this.features.map((_, j) =>
                    this.mean(group.map(row => row[j]))
                );
            });

            const movement = Math.max(
                ...centroids.map(
                    (center, i) =>
                        this.distance(center, nextCentroids[i])
                )
            );

            const unchanged = nextLabels.every(
                (label, i) => label === labels[i]
            );

            centroids = nextCentroids;
            labels = nextLabels;

            if (unchanged && movement < 1e-6) {
                break;
            }
        }

        this.centroids = centroids;
        this.labels = labels;
        this.fitted = true;

        return labels;
    }

    predict(record) {
        if (!this.fitted) {
            throw new Error("Fit the model before prediction.");
        }

        if (
            !record ||
            typeof record !== "object" ||
            Array.isArray(record) ||
            Object.keys(record).length !== this.features.length ||
            this.features.some(feature => !(feature in record))
        ) {
            throw new Error("Prediction features do not match training features.");
        }

        const values = this.features.map((feature, i) => {
            const value = Number(record[feature]);

            if (!Number.isFinite(value)) {
                throw new Error(`Invalid value for ${feature}.`);
            }

            return (value - this.means[i]) / this.scales[i];
        });

        let best = 0;
        let minimum = Infinity;

        this.centroids.forEach((center, cluster) => {
            const distance = this.distance(values, center);

            if (distance < minimum) {
                minimum = distance;
                best = cluster;
            }
        });

        return best;
    }

    profile(records) {
        const profiles = {};

        for (let cluster = 0; cluster < this.k; cluster++) {
            const members = records.filter(
                (_, i) => this.labels[i] === cluster
            );

            if (members.length === 0) continue;

            const averages = {};

            this.features.forEach(feature => {
                averages[feature] = Number(
                    this.mean(members.map(row => Number(row[feature]))).toFixed(2)
                );
            });

            profiles[`Cluster ${cluster}`] = {
                customerCount: members.length,
                percentage: Number(
                    (members.length / records.length * 100).toFixed(2)
                ),
                averages
            };
        }

        return profiles;
    }

    inertia(data) {
        const normalized = data.map(row =>
            this.features.map(
                (feature, j) =>
                    (Number(row[feature]) - this.means[j]) / this.scales[j]
            )
        );

        return normalized.reduce(
            (sum, row, i) =>
                sum + this.distance(row, this.centroids[this.labels[i]]) ** 2,
            0
        );
    }

    silhouette(data) {
        if (data.length < 3 || new Set(this.labels).size < 2) {
            return null;
        }

        const normalized = data.map(row =>
            this.features.map(
                (feature, j) =>
                    (Number(row[feature]) - this.means[j]) / this.scales[j]
            )
        );

        let total = 0;

        for (let i = 0; i < normalized.length; i++) {
            const own = [];
            const other = new Map();

            for (let j = 0; j < normalized.length; j++) {
                if (i === j) continue;

                const distance = this.distance(normalized[i], normalized[j]);
                const cluster = this.labels[j];

                if (cluster === this.labels[i]) {
                    own.push(distance);
                } else {
                    if (!other.has(cluster)) other.set(cluster, []);
                    other.get(cluster).push(distance);
                }
            }

            if (own.length === 0) continue;

            const a = this.mean(own);

            const b = Math.min(
                ...Array.from(other.values()).map(this.mean)
            );

            total += (b - a) / (Math.max(a, b) || 1);
        }

        return Number((total / normalized.length).toFixed(4));
    }
}

function sampleData() {
    return [
        { income: 25000, spending: 20, frequency: 2 },
        { income: 28000, spending: 25, frequency: 3 },
        { income: 32000, spending: 30, frequency: 3 },
        { income: 90000, spending: 90, frequency: 15 },
        { income: 95000, spending: 85, frequency: 14 },
        { income: 85000, spending: 95, frequency: 16 },
        { income: 55000, spending: 50, frequency: 7 },
        { income: 60000, spending: 55, frequency: 8 },
        { income: 58000, spending: 45, frequency: 6 }
    ];
}

function main() {
    try {
        const args = process.argv.slice(2);
        const inputIndex = args.indexOf("--input");
        const outputIndex = args.indexOf("--output");
        const clusterIndex = args.indexOf("--clusters");

        const input = inputIndex >= 0 ? args[inputIndex + 1] : null;
        const output = outputIndex >= 0 ? args[outputIndex + 1] : null;
        const k = clusterIndex >= 0
            ? Number(args[clusterIndex + 1])
            : 3;

        if (args.includes("--input") && (!input || input.startsWith("--"))) {
            throw new Error("A valid input path is required.");
        }

        if (args.includes("--output") && (!output || output.startsWith("--"))) {
            throw new Error("A valid output path is required.");
        }

        const records = input
            ? (() => {
                const text = fs.readFileSync(input, "utf8");
                const lines = text.trim().split(/\r?\n/);

                if (lines.length < 2) {
                    throw new Error("CSV must contain a header and data.");
                }

                const headers = lines[0].split(",").map(x => x.trim());

                return lines.slice(1).map(line => {
                    const values = line.split(",").map(x => x.trim());

                    if (values.length !== headers.length) {
                        throw new Error("Invalid CSV row.");
                    }

                    return Object.fromEntries(
                        headers.map((header, i) => [header, values[i]])
                    );
                });
            })()
            : sampleData();

        const model = new CustomerSegmentation(k);
        const labels = model.fit(records);

        const report = {
            totalCustomers: records.length,
            clusterCount: k,
            inertia: Number(model.inertia(records).toFixed(4)),
            silhouetteScore: model.silhouette(records),
            segments: model.profile(records)
        };

        if (output) {
            const headers = [...model.features, "cluster"];

            const csv = [
                headers.join(","),
                ...records.map((row, i) =>
                    [...model.features.map(f => JSON.stringify(row[f])), labels[i]].join(",")
                )
            ].join("\n");

            fs.writeFileSync(output, csv + "\n", { encoding: "utf8", flag: "wx" });
        }

        console.log(JSON.stringify(report, null, 2));

    } catch (error) {
        console.error(`Error: ${error.message}`);
        process.exitCode = 1;
    }
}

if (require.main === module) {
    main();
}

module.exports = CustomerSegmentation;
