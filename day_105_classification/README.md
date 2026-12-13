# Customer Churn and Business Outcome Prediction

## 1. Project Overview

This project implements a customer and business outcome prediction system using binary classification.

The primary objective is to estimate the probability that an existing customer will discontinue a business relationship.

The system uses an interpretable logistic regression model to classify customers into two categories:

- CHURN (1): Customer has a predicted likelihood of discontinuing the service.
- RETAIN (0): Customer has a predicted likelihood of continuing the service.

The predicted probability is also converted into business risk categories to support customer retention decisions.

### Business Applications

The implementation can support:

1. Customer churn prediction.
2. Customer retention planning.
3. Customer relationship management.
4. Revenue retention strategies.
5. Customer risk segmentation.
6. Targeted marketing campaigns.
7. Customer experience improvement.
8. Business intelligence reporting.
9. Customer lifecycle management.
10. Predictive business analytics.

## 2. Problem Definition

Customer attrition creates financial and operational challenges for businesses.

Organizations need to identify customers who might discontinue their subscriptions or services before they leave.

Traditional reporting methods often identify churn only after the customer has already discontinued the relationship.

Predictive classification provides an opportunity to identify potential churn risks using customer behavior and account information.

### Input Features

| Feature | Description | Accepted Range |
|---|---|---|
| tenure_months | Duration of customer relationship | 0-600 |
| monthly_charge | Monthly customer payment | 0-1,000,000 |
| support_tickets | Number of support requests | 0-10,000 |
| late_payments | Number of late payments | 0-10,000 |
| usage_decline | Normalized usage decline indicator | 0-1 |
| month_to_month | Month-to-month contract indicator | 0 or 1 |

The usage decline feature represents a normalized measurement of declining customer activity.

For example:

- 0.0 represents no measured usage decline.
- 0.5 represents a moderate usage decline.
- 1.0 represents the maximum measured usage decline.

The month-to-month indicator represents contract type:

- 0: Contract is not month-to-month.
- 1: Contract is month-to-month.

## 3. Mathematical Approach

The project uses logistic regression.

Logistic regression estimates the probability of a binary outcome by applying the sigmoid function to a weighted combination of input features.

### 3.1 Linear Prediction Equation

The model calculates a linear score:

z = -2.4 - 0.035T + 0.045C + 0.42S + 0.65L + 1.10U + 0.90M

Where:

- T = Customer tenure in months.
- C = Monthly charge.
- S = Support tickets.
- L = Late payments.
- U = Usage decline.
- M = Month-to-month contract indicator.

### 3.2 Sigmoid Function

The linear score is transformed into a probability:

P(Churn) = 1 / (1 + e^(-z))

The resulting probability ranges from 0 to 1.

### 3.3 Classification Threshold

The default classification threshold is 0.50.

| Probability | Classification |
|---|---|
| Below 0.50 | RETAIN |
| 0.50 or above | CHURN |

### 3.4 Business Risk Classification

The system also provides a three-level business risk classification.

| Probability | Risk Level | Recommended Action |
|---|---|---|
| Below 0.50 | LOW | Maintain engagement |
| 0.50-0.749999 | MEDIUM | Proactive retention campaign |
| 0.75-1.00 | HIGH | Immediate retention intervention |

These thresholds are configurable model policies rather than universal business standards.

## 4. Implementation Architecture

The project provides five independent executable implementations and one documentation file.

### Python Implementation

File: customer_churn.py

Features:

- Native Python implementation.
- Standard library only.
- Input validation.
- Numerically stable sigmoid calculation.
- JSON output.
- Command-line argument handling.
- Exception handling.

Python is suitable for data science experimentation, model development, automation and integration with analytical workflows.

### JavaScript Implementation

File: customer_churn.js

Features:

- Node.js compatibility.
- Native JavaScript implementation.
- Strict mode.
- Object-based customer representation.
- Input validation.
- Reusable prediction functions.
- JSON output.

JavaScript can support customer-facing applications, API services and business dashboards.

### C++ Implementation

File: customer_churn.cpp

Features:

- C++17 compatibility.
- Strongly typed customer structures.
- Encapsulated prediction logic.
- Numerical validation.
- Exception handling.
- Efficient mathematical computation.

C++ is suitable for performance-sensitive prediction systems and integration with larger enterprise applications.

### Java Implementation

File: CustomerChurnPredictor.java

Features:

- Java 17 compatibility.
- Record-based customer representation.
- Object-oriented design.
- Strong typing.
- Input validation.
- Exception handling.
- Structured prediction results.

Java is suitable for enterprise business applications and backend prediction services.

### PostgreSQL Implementation

File: customer_churn.sql

Features:

- Customer information storage.
- Prediction result storage.
- Logistic regression calculation.
- Database-side validation.
- Stored prediction procedure.
- Customer risk segmentation.
- Business intelligence queries.
- Model version tracking.

The database implementation supports repeatable prediction and reporting workflows.

## 5. Execution Instructions

### Requirements

| Implementation | Requirement |
|---|---|
| Python | Python 3 |
| JavaScript | Node.js |
| C++ | C++17 compiler |
| Java | Java 17 JDK |
| PostgreSQL | PostgreSQL 12 or later |

No external Python or JavaScript packages are required.

### Python Execution

Run:

python customer_churn.py --tenure 8 --charge 85 --tickets 4 --late-payments 2 --usage-decline 0.8 --month-to-month 1

### JavaScript Execution

Run:

node customer_churn.js

### C++ Execution

Compile:

g++ -std=c++17 -O2 -Wall -Wextra -pedantic customer_churn.cpp -o customer_churn

Execute:

./customer_churn

On Windows:

customer_churn.exe

### Java Execution

Compile:

javac CustomerChurnPredictor.java

Execute:

java CustomerChurnPredictor

### PostgreSQL Execution

Create a database and connect using psql.

Execute:

psql -U postgres -d customer_database -f customer_churn.sql

The script creates the customer_analytics schema, customer table, prediction table, prediction function and reporting queries.

## 6. Example Prediction

Example customer:

| Feature | Value |
|---|---:|
| Tenure | 8 months |
| Monthly charge | 85 |
| Support tickets | 4 |
| Late payments | 2 |
| Usage decline | 0.8 |
| Month-to-month | 1 |

Expected mathematical calculation:

z = -2.4 - (0.035 × 8) + (0.045 × 85) + (0.42 × 4) + (0.65 × 2) + (1.10 × 0.8) + (0.90 × 1)

z = 3.215

Churn probability:

P(Churn) = 1 / (1 + e^(-3.215))

Approximate probability = 0.9613

Expected classification:

- Prediction: 1
- Prediction label: CHURN
- Risk level: HIGH
- Business action: Immediate retention intervention.

All five implementations use the same model coefficients and classification rules.

## 7. Input Validation and Security

The implementations include validation to reduce invalid predictions and prevent unexpected numerical behavior.

Validation covers:

1. Missing input fields.
2. Invalid numeric values.
3. Negative values.
4. Values outside supported ranges.
5. Non-finite floating-point values.
6. Invalid contract indicators.
7. Invalid integer features.
8. Null customer objects where applicable.

The PostgreSQL implementation uses:

- Primary keys.
- Foreign keys.
- NOT NULL constraints.
- CHECK constraints.
- Parameterized function inputs.
- Referential integrity.
- Schema separation.

For production deployment, additional controls should include:

- Authentication and authorization.
- Role-based database permissions.
- Encryption in transit and at rest.
- Audit logging.
- Data minimization.
- Personally identifiable information protection.
- Retention policies.
- Secure API access.
- Model access controls.

Customer information should only be processed for authorized business purposes.

## 8. Model Evaluation Considerations

The supplied coefficients are illustrative, predefined model parameters.

They are not coefficients obtained from a trained customer dataset.

Consequently, the implementation demonstrates logistic regression inference rather than a complete model-training pipeline.

A production implementation should train the model using historical customer data containing verified churn outcomes.

Recommended model evaluation metrics include:

| Metric | Purpose |
|---|---|
| Accuracy | Overall classification correctness |
| Precision | Reliability of predicted churn cases |
| Recall | Ability to identify actual churn cases |
| F1-score | Balance between precision and recall |
| ROC-AUC | Discrimination between churn and retention |
| PR-AUC | Performance under class imbalance |
| Log Loss | Quality of probability predictions |
| Brier Score | Probability prediction accuracy |

### Recommended Model Development Process

1. Collect historical customer records.
2. Establish a clearly defined churn outcome.
3. Clean and validate customer information.
4. Handle missing values.
5. Encode categorical variables.
6. Analyze feature distributions.
7. Split data using a time-aware strategy where appropriate.
8. Train logistic regression.
9. Optimize model parameters.
10. Evaluate classification performance.
11. Calibrate predicted probabilities.
12. Select a business-appropriate threshold.
13. Validate performance on unseen data.
14. Deploy the approved model.
15. Monitor performance and data drift.

Random train-test splitting may produce misleading results when customer records have strong temporal dependencies.

## 9. Business Intelligence and Decision Support

The predicted churn probability can support several business decisions.

### Customer Retention

Identify customers who require proactive intervention.

### Revenue Protection

Prioritize customers based on churn risk and estimated revenue exposure.

### Customer Experience

Investigate repeated support requests and declining product usage.

### Marketing Optimization

Develop targeted retention campaigns rather than applying identical incentives to every customer.

### Operational Planning

Estimate potential customer attrition and support demand.

### Management Reporting

Aggregate predictions into risk segments for business intelligence dashboards.

A useful future extension is to combine churn probability with customer lifetime value.

This would allow businesses to prioritize interventions based on both the probability of churn and the expected financial impact.

Importantly, a high churn probability does not automatically mean that offering a discount is profitable. Intervention costs, customer value and estimated treatment effectiveness should also be considered.

## 10. Performance and Complexity Analysis

Each implementation evaluates one customer using a fixed number of mathematical operations.

Let n represent the number of customer records.

| Operation | Time Complexity | Space Complexity |
|---|---|---|
| Input validation | O(1) per customer | O(1) |
| Linear score calculation | O(1) per customer | O(1) |
| Sigmoid calculation | O(1) per customer | O(1) |
| Binary classification | O(1) per customer | O(1) |
| Risk segmentation | O(1) per customer | O(1) |
| Batch prediction | O(n) | O(1) additional per record |

The model has a fixed number of features, so prediction time remains constant per customer.

The PostgreSQL implementation uses indexes on customer identifiers, risk categories and prediction timestamps to support reporting queries.

## 11. Limitations and Technical Considerations

1. The coefficients are illustrative and must not be treated as empirically validated predictions.
2. Probability calibration depends on representative training data.
3. Customer behavior can change over time.
4. Business environments may introduce distribution drift.
5. Historical relationships do not establish causation.
6. Prediction thresholds should reflect intervention costs and business objectives.
7. Customer segments may experience different model performance.
8. Sensitive customer attributes should not be used without a justified and lawful basis.
9. Prediction outcomes should be monitored against actual customer behavior.
10. Retention recommendations should be evaluated through controlled business experiments.

The system should not automatically deny services, impose penalties or make consequential customer decisions solely from a churn prediction.

## 12. Future Enhancements

Potential extensions include:

- Random Forest classification.
- Gradient Boosting.
- XGBoost.
- LightGBM.
- Neural network classification.
- Customer lifetime value prediction.
- Revenue forecasting.
- Customer segmentation.
- Explainable AI using SHAP.
- Model monitoring and drift detection.
- REST API integration using FastAPI or Spring Boot.
- Real-time prediction pipelines.
- Automated retention campaign optimization.
- A business intelligence dashboard.
- A/B testing for retention interventions.

## 13. Conclusion

This project demonstrates how classification techniques can convert customer behavior and account information into actionable business risk predictions.

The five independent implementations provide a common logistic regression model across Python, JavaScript, C++17, Java 17 and PostgreSQL.

The resulting architecture establishes a foundation for customer churn analytics, predictive business intelligence, retention planning and future machine learning development.

The next development stage should replace the illustrative coefficients with parameters trained and validated using representative historical customer data.
