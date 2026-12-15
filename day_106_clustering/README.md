# Data-Driven Customer and Market Segmentation Using Clustering

## 1. Project Overview

This project implements customer and market segmentation using unsupervised machine learning.

Customer segmentation divides a customer population into groups with similar behavioral, demographic, financial, or purchasing characteristics.

Market segmentation helps organizations identify customer groups with different needs, spending patterns, purchasing frequencies, and commercial potential.

The project implements K-Means clustering independently in:

1. Python 3
2. JavaScript (Node.js)
3. C++17
4. Java 17
5. PostgreSQL

All implementations use the same underlying mathematical approach.

## 2. Business Problem

Organizations frequently maintain large customer datasets containing:

- Annual income
- Spending behavior
- Purchase frequency
- Transaction values
- Customer engagement
- Product preferences
- Purchase history

Treating every customer identically can result in ineffective marketing campaigns, inefficient resource allocation, and missed business opportunities.

Clustering identifies groups of customers with similar characteristics without requiring predefined segment labels.

Typical business applications include:

- Targeted marketing campaigns
- Customer retention strategies
- Personalized recommendations
- Customer lifetime value analysis
- Pricing strategies
- Product positioning
- Market opportunity identification
- Customer relationship management

## 3. Example Customer Segments

The demonstration dataset contains three customer characteristics:

| Feature | Description |
|---|---|
| Annual income | Customer's annual income |
| Spending score | Behavioral spending score |
| Purchase frequency | Number of purchases in a defined period |

Illustrative business interpretations include:

**Cluster 0: Budget-conscious customers**

Customers with comparatively lower income and lower spending activity.

Potential strategy: Affordable products, discounts, and value-oriented promotions.

**Cluster 1: High-value customers**

Customers with higher spending activity and frequent purchases.

Potential strategy: Loyalty programs, premium products, and personalized services.

**Cluster 2: Moderate-engagement customers**

Customers with intermediate purchasing and spending behavior.

Potential strategy: Cross-selling, product recommendations, and engagement campaigns.

These labels are illustrative. Actual cluster meanings must be determined from the calculated feature profiles rather than assuming that a particular cluster number always represents a particular customer type.

## 4. Technical Architecture

The project follows this processing pipeline:

1. Customer data ingestion.
2. Input validation.
3. Feature extraction.
4. Feature normalization.
5. K-Means++ centroid initialization.
6. Distance calculation.
7. Customer cluster assignment.
8. Centroid recalculation.
9. Convergence detection.
10. Segment profiling.
11. Model evaluation.
12. New customer prediction.

### K-Means Algorithm

K-Means partitions a dataset into K clusters.

Each cluster is represented by a centroid, which is the arithmetic mean of the feature vectors belonging to that cluster.

The algorithm minimizes the within-cluster sum of squared distances.

The Euclidean distance between two feature vectors is:

d(x, c) = sqrt(sum((x_i - c_i)^2))

Where:

- x represents a customer feature vector.
- c represents a cluster centroid.
- i represents an individual feature.

### Feature Normalization

Customer features can have different measurement scales.

For example:

- Annual income may range from thousands to millions.
- Spending scores may range from 0 to 100.
- Purchase frequency may range from 0 to several hundred.

Without normalization, features with larger numerical ranges can dominate distance calculations.

The implementations use standardization:

z = (x - mean) / standard_deviation

Constant features use a scale of 1 to avoid division by zero.

### Centroid Initialization

K-Means++ initialization selects initial centroids using squared distances from existing centroids.

This generally improves initialization compared with arbitrary centroid selection.

The Python, JavaScript, C++, and Java implementations use seeded random number generators for reproducibility.

The PostgreSQL implementation uses deterministic customer-ID-based initialization.

### Cluster Assignment

Every customer is assigned to the nearest centroid.

The process repeats until:

- Customer assignments remain unchanged and centroid movement is below the tolerance, or
- The maximum iteration limit is reached.

Empty clusters are reinitialized using a customer farthest from the existing centroids.

## 5. Implementation Details

### Python

The Python implementation uses native Python libraries.

Key capabilities:

- CSV data ingestion
- Numeric validation
- Feature standardization
- K-Means++ initialization
- Cluster assignment
- Customer profiling
- Inertia calculation
- Silhouette score calculation
- New customer prediction
- JSON reporting
- CSV result export

No third-party machine learning package is required.

### JavaScript

The JavaScript implementation uses Node.js.

Key capabilities:

- Native arrays and objects
- Seeded random number generation
- K-Means clustering
- Customer profiling
- Prediction
- Inertia calculation
- Silhouette score calculation
- CSV input and output

No external npm dependencies are required.

### C++17

The C++ implementation uses standard library components.

Key capabilities:

- Vector-based numerical computation
- Mersenne Twister random number generation
- K-Means++ initialization
- Cluster assignment
- Centroid updates
- Empty-cluster recovery
- Customer prediction
- Inertia calculation
- Segment reporting

The implementation is compatible with the C++17 standard.

### Java 17

The Java implementation uses native Java collections and numerical operations.

Key capabilities:

- Object-oriented model structure
- Array-based numerical processing
- Randomized initialization
- Cluster assignment
- Centroid updates
- Customer prediction
- Inertia calculation
- Segment reporting

No external Java dependencies are required.

### PostgreSQL

The SQL implementation uses PostgreSQL database functionality.

It creates:

- `customers`
- `segmentation_models`
- `customer_segments`
- `cluster_centroids`

It also provides:

- Customer data constraints
- Database indexes
- Normalization
- K-Means iteration
- Cluster assignments
- Centroid persistence
- Segment profiles
- Inertia calculation
- New customer prediction

The SQL implementation uses PL/pgSQL for iterative clustering.

The demonstration prediction function reconstructs normalization statistics from the current customer table. For production use, normalization statistics must be persisted separately for each model, and the prediction function must use those stored values.

## 6. Project Structure

Recommended file organization:

    customer-market-segmentation/
    |
    |-- customer_segmentation.py
    |-- customer_segmentation.js
    |-- customer_segmentation.cpp
    |-- CustomerSegmentation.java
    |-- customer_segmentation.sql
    |-- README.md
    |
    |-- data/
        |
        |-- customers.csv
    |
    |-- output/
        |
        |-- segmented_customers.csv

## 7. Execution Instructions

### Python 3

Requirements:

- Python 3.8 or later

Run:

    python customer_segmentation.py

Specify the cluster count:

    python customer_segmentation.py --clusters 3

Use a CSV dataset:

    python customer_segmentation.py --input data/customers.csv --clusters 3

Export cluster assignments:

    python customer_segmentation.py --input data/customers.csv --clusters 3 --output output/segmented_customers.csv

Expected CSV structure:

    annual_income,spending_score,purchase_frequency
    25000,20,2
    28000,25,3
    90000,90,15

All input columns must contain valid numerical features.

### JavaScript

Requirements:

- Node.js 18 or later

Run:

    node customer_segmentation.js

Specify the cluster count:

    node customer_segmentation.js --clusters 3

Use CSV input:

    node customer_segmentation.js --input data/customers.csv --clusters 3

Export results:

    node customer_segmentation.js --input data/customers.csv --clusters 3 --output output/segmented_customers.csv

### C++17

Requirements:

- GCC or another C++17-compatible compiler

Compile:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic customer_segmentation.cpp -o segmentation

Run:

    ./segmentation

Specify clusters:

    ./segmentation --clusters 3

On Windows:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic customer_segmentation.cpp -o segmentation.exe

    .\segmentation.exe --clusters 3

### Java 17

Requirements:

- JDK 17 or later

Compile:

    javac CustomerSegmentation.java

Run:

    java CustomerSegmentation

Specify clusters:

    java CustomerSegmentation --clusters 3

### PostgreSQL

Requirements:

- PostgreSQL 14 or later
- Permission to create schemas, tables, and functions

Execute:

    psql -U postgres -d your_database -f customer_segmentation.sql

The script creates the `customer_analytics` schema and its database objects.

The SQL script uses PostgreSQL psql variable substitution and the `\gset` command. Run it using the `psql` client rather than a generic SQL-only execution interface.

## 8. Model Evaluation

### Inertia

Inertia measures the sum of squared distances between customers and their assigned centroids.

A lower value indicates more compact clusters.

However, inertia generally decreases when the number of clusters increases.

It should not be used alone to select the optimal number of clusters.

### Silhouette Score

The silhouette coefficient evaluates how well each customer fits its assigned cluster compared with other clusters.

Its value ranges from -1 to +1.

| Score | Interpretation |
|---|---|
| Close to +1 | Well-separated clusters |
| Around 0 | Overlapping clusters |
| Below 0 | Possible incorrect assignments |

The Python and JavaScript implementations calculate the silhouette score.

For very large datasets, approximate silhouette evaluation or sampling is recommended because exact calculation is computationally expensive.

### Choosing the Number of Clusters

The optimal K should be selected using:

- Elbow method
- Silhouette analysis
- Cluster stability
- Business interpretability
- Segment size
- Marketing objectives

A statistically compact cluster is not necessarily commercially useful.

## 9. Complexity Analysis

Let:

- n = Number of customers
- k = Number of clusters
- d = Number of features
- i = Number of iterations

### K-Means Training

Each iteration calculates distances between customers and cluster centroids.

Time complexity:

    O(n * k * d * i)

### Centroid Calculation

Centroid calculation processes all customer feature vectors.

Time complexity:

    O(n * d)

### Prediction

A new customer is compared against all cluster centroids.

Time complexity:

    O(k * d)

### Memory Complexity

The primary dataset requires:

    O(n * d)

Centroids require:

    O(k * d)

Cluster labels require:

    O(n)

Overall additional storage is:

    O(n * d + k * d + n)

The silhouette score requires pairwise distance calculations and has O(n² * d) time complexity in its exact implementation.

## 10. Input Validation and Security

The implementations include validation for:

- Empty datasets
- Invalid cluster counts
- Insufficient customer records
- Inconsistent feature dimensions
- Missing or invalid numerical values
- NaN and infinite values
- Invalid prediction dimensions
- Invalid iteration counts
- Invalid convergence tolerances

The PostgreSQL implementation uses:

- Numeric column constraints
- Primary keys
- Foreign keys
- Nonnegative value checks
- Transaction boundaries
- Parameterized database functions

Production systems should also implement:

- Authentication and authorization
- Database least-privilege permissions
- Encryption at rest
- Encryption in transit
- Customer data anonymization
- Audit logging
- Data retention policies
- Access monitoring
- Secure backups

Customer identifiers and personally identifiable information should not be used as clustering features unless there is a justified and documented reason.

## 11. Practical Business Applications

### Retail

Identify budget-conscious, premium, frequent, and occasional customers.

### Banking

Segment customers based on transaction behavior, account activity, and product usage.

### E-Commerce

Identify repeat purchasers, high-value customers, seasonal shoppers, and inactive customers.

### Telecommunications

Identify customers based on usage, subscription patterns, and service engagement.

### Healthcare Markets

Study aggregate service utilization and customer demand patterns using appropriately governed and anonymized data.

### Business-to-Business Markets

Segment organizations based on company size, purchasing behavior, revenue potential, and product adoption.

## 12. Important Technical Considerations

K-Means works best when:

- Features are numerical.
- Clusters are reasonably compact.
- Euclidean distance is meaningful.
- Outliers are controlled.
- Features are appropriately scaled.

K-Means has limitations:

1. The number of clusters must be selected in advance.
2. Results can depend on initialization.
3. Outliers can influence centroids.
4. Non-spherical clusters may be poorly represented.
5. Categorical variables require appropriate encoding or alternative algorithms.
6. Customer behavior can change over time.

Alternative algorithms include:

- DBSCAN
- Hierarchical clustering
- Gaussian mixture models
- K-Medoids
- Spectral clustering

For mixed numerical and categorical customer data, consider Gower distance or algorithms designed for mixed data types.

## 13. Production Improvements

A production-grade segmentation platform can extend this implementation with:

- Automated data pipelines
- Feature engineering
- Customer lifetime value estimation
- RFM analysis
- Automated K selection
- DBSCAN comparison
- Segment visualization
- Interactive dashboards
- Model versioning
- Scheduled model retraining
- Drift detection
- A/B testing
- Campaign performance tracking
- REST API integration

A useful next step is integrating the clustering engine with a FastAPI backend, PostgreSQL storage, and a React dashboard.

## 14. Expected Outcomes

The project demonstrates how organizations can transform raw customer records into meaningful customer segments using unsupervised learning.

The five implementations provide independent approaches to the same segmentation problem.

They demonstrate numerical computing, machine learning fundamentals, database programming, model evaluation, and practical business analytics.
