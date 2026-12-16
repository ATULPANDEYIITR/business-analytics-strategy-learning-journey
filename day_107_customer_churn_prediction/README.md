# Customer Churn Prediction

## 1. Project Overview

Customer Churn Prediction is a machine learning application that identifies customers who are likely to discontinue a company's products or services.

Customer churn directly affects business revenue, customer acquisition costs, profitability, and long-term customer relationships.

This project implements a supervised machine learning solution using Logistic Regression and Batch Gradient Descent.

The system analyzes customer information, calculates churn probabilities, classifies customer risk, and recommends appropriate retention interventions.

The project includes six independent implementations:

1. Python 3
2. JavaScript (Node.js)
3. C++17
4. Java 17
5. PostgreSQL
6. Documentation

All implementations use the same training dataset, feature definitions, normalization approach, model parameters, and prediction thresholds.

## 2. Business Problem

Businesses frequently lose customers because of:

- Poor customer service.
- Increasing subscription charges.
- Payment difficulties.
- Reduced product usage.
- Unresolved complaints.
- Competitor offerings.
- Declining customer satisfaction.

Identifying customers after they have already left is expensive.

The proposed solution identifies potential churn before the customer discontinues the service.

The business can use these predictions to initiate targeted retention campaigns.

## 3. Project Objectives

The primary objectives are:

1. Identify customers with a high probability of leaving.
2. Analyze customer behavior and payment patterns.
3. Evaluate the relationship between customer tenure and churn.
4. Estimate individual customer churn probabilities.
5. Classify customers into risk categories.
6. Recommend customer retention interventions.
7. Support data-driven customer relationship management.
8. Provide independent implementations across five technologies.

## 4. Machine Learning Algorithm

### Logistic Regression

Logistic Regression is a supervised classification algorithm used to estimate the probability of a binary outcome.

In this project:

- 0 represents a customer who does not churn.
- 1 represents a customer who churns.

The algorithm calculates a weighted combination of customer features and converts the resulting score into a probability.

The mathematical model is:

    z = b + w1*x1 + w2*x2 + w3*x3 + w4*x4 + w5*x5

Where:

- z = Linear prediction score.
- b = Model bias.
- w1 to w5 = Feature coefficients.
- x1 to x5 = Normalized customer features.

The sigmoid function converts the score into a probability:

    P(churn) = 1 / (1 + exp(-z))

The resulting probability ranges from 0 to 1.

### Batch Gradient Descent

The model learns its coefficients using Batch Gradient Descent.

The training process:

1. Initialize coefficients with zero values.
2. Normalize customer features.
3. Calculate predicted probabilities.
4. Calculate prediction errors.
5. Calculate coefficient gradients.
6. Update the bias and coefficients.
7. Repeat for the configured number of iterations.

The coefficient update rule is:

    w = w - learning_rate * gradient

L2 regularization reduces excessive coefficient growth:

    gradient = average_gradient + lambda * weight

This implementation uses:

- Learning rate: 0.15
- Iterations: 3000
- L2 regularization: 0.01

## 5. Dataset Description

The demonstration dataset contains 16 customer records.

Each record contains five input features and one binary target variable.

### Input features

| Feature | Description | Normalization |
|---|---|---|
| tenure_months | Number of months the customer has used the service | Divide by 60 |
| monthly_charges | Monthly amount paid by the customer | Divide by 200 |
| support_tickets | Number of customer support tickets | Divide by 10 |
| late_payments | Number of late payments | Divide by 6 |
| usage_drop_pct | Percentage decline in product usage | Divide by 100 |

### Target variable

| Value | Meaning |
|---|---|
| 0 | Customer retained |
| 1 | Customer churned |

The dataset is synthetic and is intended for demonstration and testing.

It must not be treated as a representative sample of actual customer behavior.

## 6. Feature Engineering

Feature engineering converts customer information into numerical inputs suitable for machine learning.

The five features represent different aspects of customer behavior.

### Customer tenure

Customers with shorter relationships may have different retention patterns from long-term customers.

### Monthly charges

Changes in subscription costs can influence customer decisions.

### Support tickets

Frequent customer complaints may indicate unresolved service problems.

### Late payments

Repeated payment delays can indicate financial difficulties or declining engagement.

### Usage decline

A significant reduction in product usage may indicate that the customer is considering discontinuing the service.

All features are normalized using fixed scaling factors.

This improves numerical stability and makes gradient-based optimization more practical.

## 7. Customer Risk Classification

The system uses three customer risk categories.

| Churn Probability | Risk Level | Recommended Action |
|---|---|---|
| 0.00–0.39 | Low | Continue regular engagement |
| 0.40–0.69 | Medium | Targeted retention campaign |
| 0.70–1.00 | High | Immediate retention intervention |

The default binary classification threshold is 0.50.

A probability equal to or above this threshold produces a churn prediction of 1.

The risk classification and binary prediction are separate decisions.

For example, a customer with a probability of 0.65 receives a binary churn prediction of 1 but remains in the Medium risk category.

Businesses can adjust these thresholds according to their retention budgets and business requirements.

## 8. Project Architecture

The system follows a simple machine learning pipeline.

Customer Data

    |
    v

Input Validation

    |
    v

Feature Normalization

    |
    v

Training Dataset

    |
    v

Logistic Regression

    |
    v

Batch Gradient Descent

    |
    v

Churn Probability Calculation

    |
    v

Risk Classification

    |
    v

Retention Recommendations

    |
    v

Prediction Output

Each language implements this pipeline independently.

No language depends on another implementation.

## 9. Implementation Details

### Python

The Python implementation uses:

- Classes and object-oriented programming.
- Python lists and dictionaries.
- Mathematical functions from the math module.
- Input validation.
- Batch gradient descent.
- Logistic regression.
- Exception handling.

No third-party machine learning library is required.

### JavaScript

The JavaScript implementation uses:

- Modern JavaScript syntax.
- Classes.
- Arrays.
- Arrow functions.
- Array operations.
- Node.js runtime.
- Error handling.

No npm packages are required.

### C++17

The C++ implementation uses:

- Classes.
- Structures.
- std::array.
- std::vector.
- Standard mathematical functions.
- Exception handling.
- Strongly typed data structures.

The implementation is compatible with the C++17 standard.

### Java 17

The Java implementation uses:

- Object-oriented programming.
- Classes and methods.
- Records.
- Arrays.
- Collections.
- Encapsulation.
- Exception handling.

The implementation uses Java 17 language features.

### PostgreSQL

The PostgreSQL implementation includes:

- Relational database tables.
- Primary keys.
- Foreign keys.
- CHECK constraints.
- Database indexes.
- PL/pgSQL functions.
- Logistic regression training.
- Model coefficient storage.
- Customer prediction history.
- Risk classification queries.

The database implementation stores the trained model and customer predictions.

## 10. Execution Instructions

### Python

Requirements:

- Python 3.8 or later.

Save the implementation as:

    customer_churn.py

Execute:

    python customer_churn.py

### JavaScript

Requirements:

- Node.js.

Save the implementation as:

    customer_churn.js

Execute:

    node customer_churn.js

### C++17

Requirements:

- GCC or another C++17-compatible compiler.

Save the implementation as:

    customer_churn.cpp

Compile:

    g++ -std=c++17 -O2 -Wall -Wextra customer_churn.cpp -o customer_churn

Execute on Linux:

    ./customer_churn

Execute on Windows:

    customer_churn.exe

### Java 17

Requirements:

- JDK 17 or later.

Save the implementation as:

    CustomerChurnPrediction.java

Compile:

    javac CustomerChurnPrediction.java

Execute:

    java CustomerChurnPrediction

### PostgreSQL

Requirements:

- PostgreSQL 14 or later.
- A database user with permission to create tables and functions.

Create a database:

    createdb customer_churn_db

Execute the SQL file:

    psql -d customer_churn_db -f customer_churn.sql

The SQL script creates the necessary tables, inserts demonstration records, trains the model, and generates predictions.

## 11. Example Customer Input

The demonstration implementations evaluate three customers.

| Customer | Tenure | Charges | Tickets | Late Payments | Usage Decline |
|---|---:|---:|---:|---:|---:|
| Customer 1 | 5 | 175 | 8 | 5 | 90% |
| Customer 2 | 36 | 85 | 1 | 0 | 10% |
| Customer 3 | 15 | 125 | 4 | 2 | 50% |

The system calculates a separate probability for each customer.

The first customer has several behavioral indicators that may be associated with churn.

The second customer has a longer relationship and fewer negative indicators.

The third customer represents an intermediate behavioral profile.

Actual predictions are calculated from the trained coefficients rather than manually assigned.

## 12. Input Validation and Error Handling

The implementations validate:

- Required number of customer features.
- Numeric input types.
- Finite numerical values.
- Valid feature ranges.
- Binary training labels.
- Minimum training dataset size.
- Presence of both target classes.
- Positive learning rates.
- Valid iteration counts.
- Non-negative regularization.
- Valid prediction thresholds.
- Model training before prediction.

The PostgreSQL implementation also uses:

- NOT NULL constraints.
- CHECK constraints.
- Primary key constraints.
- Foreign key constraints.
- Explicit function-level validation.

Invalid input results in an error instead of an uncontrolled prediction.

## 13. Security Considerations

A production customer churn platform should implement additional security controls.

### Customer data protection

Customer information should be protected using appropriate encryption at rest and in transit.

### Access control

Implement role-based access control for customer information and model management.

### Database security

Use parameterized queries when integrating the database with application interfaces.

Avoid granting unnecessary database privileges.

### Personal information

Collect only customer information necessary for the intended business purpose.

Apply appropriate data retention and deletion policies.

### Model integrity

Restrict access to training datasets and model coefficients.

Maintain model version history and audit logs.

### Prediction security

Validate all external inputs before using them in model calculations.

Do not expose internal customer records through public APIs.

## 14. Performance Optimization

The implementations use several optimization techniques.

### Feature normalization

Scaling features improves the numerical behavior of gradient descent.

### Batch processing

Gradients are calculated across the complete training dataset before coefficient updates.

### Efficient data structures

Each language uses native arrays or equivalent data structures for feature storage.

### Regularization

L2 regularization helps control coefficient growth.

### Database indexing

Indexes support efficient retrieval of customer predictions and risk categories.

### Computational complexity

Let:

- N = Number of training records.
- F = Number of features.
- I = Number of training iterations.

Training complexity:

    O(I * N * F)

Prediction complexity:

    O(F)

Model storage complexity:

    O(F)

For this implementation, F = 5.

The algorithm is suitable for small and medium-sized demonstration datasets. Larger datasets may require optimized numerical libraries, distributed processing, or dedicated machine learning infrastructure.

## 15. Model Evaluation

The demonstration implementation focuses on training and prediction.

A production deployment should evaluate the model using a separate validation and test dataset.

Recommended evaluation metrics include:

| Metric | Purpose |
|---|---|
| Accuracy | Measures overall classification correctness |
| Precision | Measures the proportion of predicted churners who actually churn |
| Recall | Measures the proportion of actual churners identified |
| F1-score | Balances precision and recall |
| ROC-AUC | Measures discrimination across classification thresholds |
| PR-AUC | Evaluates performance when churn classes are imbalanced |
| Log Loss | Measures the quality of predicted probabilities |
| Brier Score | Measures probability prediction accuracy |

Customer churn datasets are frequently imbalanced.

Consequently, accuracy alone is insufficient for evaluating a churn prediction model.

Recall and precision should be considered according to the financial cost of missed churners and unnecessary retention interventions.

## 16. Business Applications

Customer churn prediction can support several business activities.

### Telecommunications

Identify subscribers who may switch to competing service providers.

### Banking

Identify customers who may close accounts or discontinue financial products.

### E-commerce

Identify customers whose purchasing frequency is declining.

### Subscription businesses

Identify subscribers who may cancel recurring memberships.

### Insurance

Identify policyholders who may not renew their policies.

### SaaS businesses

Identify organizations that may discontinue software subscriptions.

## 17. Customer Retention Strategy

Predictions should be converted into measurable business actions.

High-risk customers:

- Prioritize customer service.
- Investigate unresolved complaints.
- Review pricing concerns.
- Offer relevant retention incentives.
- Arrange direct customer engagement.

Medium-risk customers:

- Initiate personalized communication.
- Offer product education.
- Monitor usage patterns.
- Review customer feedback.

Low-risk customers:

- Continue regular engagement.
- Monitor satisfaction.
- Encourage product adoption.
- Maintain service quality.

Retention offers should be relevant to customer needs rather than automatically distributed to every predicted churner.

## 18. Important Technical Limitations

This project uses a small synthetic dataset.

Its predictions are not validated against real customer outcomes.

The demonstration model does not include:

- Real customer transaction histories.
- Subscription cancellation records.
- Customer demographics.
- Contract types.
- Customer satisfaction surveys.
- Competitor information.
- Time-series behavioral analysis.
- Cross-validation.
- Hyperparameter optimization.
- Probability calibration.
- Automated model monitoring.

The model should not be deployed for real business decisions without training and validation on representative historical customer data.

Feature relationships may differ across industries, products, customer segments, and geographic markets.

A production model should also be evaluated for fairness, data leakage, concept drift, and operational effectiveness.

## 19. Future Enhancements

Potential improvements include:

1. Integration with real CRM systems.
2. CSV and Excel dataset ingestion.
3. Automated customer data pipelines.
4. Random Forest classification.
5. Gradient Boosting.
6. XGBoost and LightGBM.
7. Neural network-based churn prediction.
8. Customer segmentation.
9. SHAP-based prediction explanations.
10. Automated retention campaign management.
11. REST API integration using FastAPI.
12. Interactive dashboards.
13. Model versioning and monitoring.
14. Automated model retraining.
15. Customer lifetime value integration.
16. Retention campaign effectiveness measurement.
17. Churn prediction using time-series data.

## 20. Expected Project Outcome

The project demonstrates how customer behavioral information can be transformed into actionable churn predictions.

It provides a complete implementation of logistic regression in Python, JavaScript, C++17, Java 17, and PostgreSQL.

The resulting system demonstrates:

- Supervised machine learning.
- Binary classification.
- Feature normalization.
- Gradient descent.
- Probability estimation.
- Customer risk categorization.
- Retention recommendation generation.
- Relational database integration.
- Input validation.
- Error handling.
- Cross-language implementation.

The central business objective is to identify customers who may leave before they actually discontinue the service, allowing organizations to take informed and measurable retention actions.
