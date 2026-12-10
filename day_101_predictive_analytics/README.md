# Predictive Analytics: Using Historical Data to Predict Outcomes

## 1. Predictive Analytics Fundamentals

Predictive analytics is the process of examining historical and current data to estimate the probability, magnitude, or timing of future outcomes.

It combines data preparation, statistical modelling, machine learning, model evaluation, and operational decision-making.

A predictive analytics system transforms historical observations into an estimated relationship between input variables and an outcome.

The general workflow is:

Historical Data
→ Data Validation
→ Data Preparation
→ Feature Selection
→ Model Training
→ Model Evaluation
→ Prediction
→ Forecast Monitoring
→ Model Updating

The implementations in this project use historical monthly product demand to demonstrate a complete forecasting workflow.

The predicted outcome is future demand, measured as the number of units expected during a period.

## 2. Core Concepts

### 2.1 Historical Data

Historical data consists of observations collected from previous periods.

Each observation contains:

| Attribute | Description | Example |
|---|---|---|
| Period | Position in the time sequence | 0 |
| Observation date | Date of measurement | January 2025 |
| Actual value | Recorded outcome | 120 units |
| Series name | Identity of the measured variable | Monthly product demand |

Historical observations establish the evidence used to estimate relationships and patterns.

Data quality directly affects prediction quality. Duplicate periods, missing observations, inconsistent measurement units, and incorrect values can introduce misleading relationships.

### 2.2 Predictors and Target Variables

A predictor is an input variable used by a model.

A target variable is the outcome the model attempts to predict.

In this implementation:

- Predictor: Period number.
- Target: Actual monthly demand.
- Output: Predicted monthly demand.

The model assumes a relationship between time and demand.

This is a univariate forecasting example because it uses one predictor.

A production forecasting system may use several predictors, including:

- Historical demand.
- Product prices.
- Marketing expenditure.
- Seasonal indicators.
- Customer activity.
- Inventory levels.
- Economic indicators.

The additional predictors must be available at the time a prediction is made. Using information that becomes available only after the prediction date introduces data leakage.

### 2.3 Regression Analysis

Regression estimates the relationship between an independent variable and a dependent variable.

The implementations use ordinary least squares linear regression.

The model is:

\[
\hat{Y} = \beta_0 + \beta_1X
\]

Where:

- \(\hat{Y}\) = predicted outcome.
- \(X\) = independent variable.
- \(\beta_0\) = intercept.
- \(\beta_1\) = regression coefficient or slope.

The slope represents the estimated change in the outcome for a one-unit increase in the predictor.

The intercept represents the estimated outcome when the predictor is zero.

The slope is calculated as:

\[
\beta_1 =
\frac{\sum (X_i-\bar X)(Y_i-\bar Y)}
{\sum (X_i-\bar X)^2}
\]

The intercept is:

\[
\beta_0 = \bar Y-\beta_1\bar X
\]

Ordinary least squares minimizes the sum of squared residuals.

A residual is the difference between an observed value and its corresponding model estimate.

\[
e_i=Y_i-\hat Y_i
\]

The method is computationally efficient and provides interpretable coefficients. Its limitation is that a linear trend cannot adequately represent every nonlinear, seasonal, or irregular pattern.

## 3. Data Preparation and Validation

Data preparation establishes whether observations are suitable for modelling.

The implementations enforce the following conditions:

| Validation | Purpose |
|---|---|
| Nonempty dataset | Prevent training without evidence |
| Minimum observations | Ensure sufficient training data |
| Nonnegative outcomes | Enforce the demand domain |
| Finite numerical values | Prevent invalid calculations |
| Unique periods | Prevent duplicate measurements |
| Chronological ordering | Preserve temporal relationships |
| Valid testing size | Prevent empty training or testing partitions |

Chronological ordering is particularly important in forecasting.

Randomly splitting time-series observations can place future information in the training dataset while earlier observations are used for testing.

This creates an unrealistic evaluation.

## 4. Training and Testing

A predictive model must be evaluated using observations that were not used to estimate its parameters.

The project uses chronological holdout validation.

The dataset contains 24 monthly observations.

| Dataset partition | Observations |
|---|---:|
| Training | 20 |
| Testing | 4 |
| Total | 24 |

The first 20 observations estimate the regression coefficients.

The last four observations evaluate the model.

The process is:

Historical observations
→ Training observations
→ Regression estimation
→ Holdout observations
→ Prediction comparison
→ Model evaluation

The holdout dataset represents information that was unavailable during model training.

### 4.1 Data Leakage

Data leakage occurs when information unavailable at the prediction time influences model training or evaluation.

Examples include:

- Using future actual demand as a training predictor.
- Calculating preprocessing parameters using the complete dataset before splitting.
- Including information recorded after the outcome being predicted.
- Randomly splitting temporally dependent observations.

Chronological splitting reduces the risk of temporal leakage in this example.

More advanced systems should use rolling-origin or expanding-window validation to evaluate multiple forecasting periods.

## 5. Model Evaluation Metrics

A prediction is not necessarily useful because it produces a numerical output.

Its accuracy must be evaluated against actual observations.

The implementations calculate three common metrics.

### 5.1 Mean Absolute Error

MAE measures the average absolute difference between actual and predicted values.

\[
MAE=\frac{1}{n}\sum_{i=1}^{n}|Y_i-\hat Y_i|
\]

Interpretation:

- Lower MAE indicates smaller average prediction errors.
- MAE uses the same measurement unit as the target.
- It is relatively easy to interpret.
- It does not disproportionately penalize large errors through squaring.

### 5.2 Root Mean Squared Error

RMSE calculates the square root of average squared prediction errors.

\[
RMSE=
\sqrt{
\frac{1}{n}
\sum_{i=1}^{n}(Y_i-\hat Y_i)^2
}
\]

Interpretation:

- Lower RMSE indicates better predictive performance.
- Large errors receive greater weight.
- RMSE is expressed in the target variable's measurement unit.

RMSE is useful when substantial forecasting errors have a higher operational cost.

### 5.3 Mean Absolute Percentage Error

MAPE expresses average absolute prediction error as a percentage of actual values.

\[
MAPE=
\frac{100}{n}
\sum_{i=1}^{n}
\left|
\frac{Y_i-\hat Y_i}{Y_i}
\right|
\]

Interpretation:

- Lower MAPE indicates smaller relative errors.
- MAPE provides a percentage-based measure.
- Zero actual values make the individual percentage error undefined.
- Very small actual values can produce disproportionately large percentages.

The implementations exclude zero actual values from the MAPE calculation.

A production system should also consider alternatives such as WAPE or symmetric MAPE when zero or near-zero observations are common.

### 5.4 Comparing Evaluation Metrics

| Metric | Measures | Main consideration |
|---|---|---|
| MAE | Average absolute error | Easy interpretation |
| RMSE | Squared-error penalty | Sensitive to large errors |
| MAPE | Relative percentage error | Undefined for zero actual values |

No single metric is sufficient for every business problem.

The appropriate metric depends on the operational cost of prediction errors.

## 6. Forecasting and Prediction Intervals

A forecast estimates an outcome for a period not yet observed.

The implementations calculate six future demand estimates after the historical observations.

Each forecast includes:

- Period number.
- Predicted value.
- Lower prediction bound.
- Upper prediction bound.

The approximate interval is:

\[
\hat Y \pm 1.96\sigma_e
\]

Where \(\sigma_e\) represents the estimated standard deviation of training residuals.

The lower bound is restricted to zero because negative product demand is invalid in this example.

These intervals are illustrative approximations rather than fully calibrated statistical prediction intervals.

They do not account for every source of uncertainty, including coefficient uncertainty, changing variance, seasonality, structural changes, or autocorrelation.

A more rigorous prediction interval would incorporate parameter uncertainty and the prediction horizon.

## 7. Python Implementation

The Python implementation provides a reusable statistical forecasting engine.

### Main Components

| Component | Responsibility |
|---|---|
| Observation | Represents an individual historical measurement |
| Prediction | Represents a forecast and its bounds |
| RegressionModel | Stores estimated model parameters |
| Evaluation | Stores model performance metrics |
| PredictiveAnalytics | Handles training, prediction, and evaluation |
| chronological_split | Separates training and testing observations |

### Important Mechanisms

The implementation uses:

- Dataclasses for structured observations and results.
- An enumeration for model lifecycle states.
- Lists for historical and prediction records.
- Statistics-library operations for calculating regression parameters.
- Exceptions for invalid datasets and model operations.
- CSV file handling for forecast export.
- Assertions for basic correctness checks.

The model separates statistical calculations from dataset preparation.

This allows training, evaluation, prediction, and export to be tested independently.

The generated output is stored in `predictive_forecasts.csv`.

### Performance

For \(n\) historical observations:

- Dataset validation: \(O(n)\).
- Model training: \(O(n)\).
- Prediction: \(O(1)\) per period.
- Evaluation: \(O(n)\).
- Forecast generation: \(O(h)\), where \(h\) is the forecast horizon.

The implementation uses constant additional space per prediction, excluding the input and output collections.

## 8. JavaScript Implementation

The JavaScript implementation demonstrates an event-driven predictive analytics architecture.

It uses Node.js standard-library features to separate dataset validation, model training, evaluation, governance, and forecasting.

### Main Components

| Component | Responsibility |
|---|---|
| Dataset | Validates and stores immutable historical observations |
| LinearRegression | Estimates regression coefficients |
| ModelEvaluator | Calculates prediction metrics |
| ForecastEngine | Coordinates model execution |
| ModelState | Represents the model lifecycle |
| EventEmitter | Publishes workflow events |

### Event-Driven Execution

The forecasting engine emits events when important operations occur.

The principal events are:

- `trainingStarted`
- `trainingCompleted`
- `trainingFailed`
- `forecastGenerated`

Event-driven execution separates the forecasting process from logging and monitoring.

Other application components can subscribe to these events without changing the regression implementation.

### Asynchronous Operations

The forecast export function uses asynchronous file handling.

The application waits for file-writing operations to finish before terminating.

This supports integration into Node.js services that perform multiple I/O operations.

### Model Deployment Gate

The engine uses a configurable maximum MAPE threshold.

A model is classified as deployable only when it satisfies the configured evaluation policy.

The application prevents forecast generation when the model is rejected.

This separates numerical prediction from operational authorization.

The generated output is stored in `javascript_forecasts.csv`.

## 9. C++17 Implementation

The C++17 implementation emphasizes computational efficiency, explicit state management, and domain separation.

### Main Components

| Component | Responsibility |
|---|---|
| Dataset | Validates and splits historical observations |
| RegressionModel | Trains and executes predictions |
| ModelEvaluator | Calculates evaluation metrics |
| ReviewPolicy | Stores quality thresholds |
| GovernanceEngine | Determines model approval |
| ForecastService | Coordinates the complete workflow |

### Design Decisions

The implementation uses:

- Structures for observations, metrics, and forecasts.
- Enumerations for model states.
- STL vectors for numerical datasets.
- Standard algorithms and numerical operations.
- Exceptions for invalid inputs and failed model operations.
- Separate policy and model-evaluation classes.

The governance engine does not calculate regression parameters.

It evaluates an already trained and tested model against explicit quality requirements.

This distinction makes the system easier to maintain and extend.

### State Management

The model progresses through:

`Untrained → Trained → Evaluated → Approved/Rejected`

Only an approved model can generate future forecasts.

This prevents unvalidated models from being used by the forecasting service.

### Performance Considerations

The regression implementation processes observations using sequential loops.

It avoids unnecessary data copying during model evaluation.

For \(n\) observations and \(h\) forecasts:

- Validation: \(O(n)\).
- Training: \(O(n)\).
- Evaluation: \(O(n)\).
- Forecast generation: \(O(h)\).

The implementation does not require third-party numerical libraries.

## 10. Java 17 Implementation

The Java implementation models predictive analytics as an enterprise forecasting service.

Its architecture emphasizes immutable records, service separation, validation, and policy-based approval.

### Domain Types

| Type | Purpose |
|---|---|
| Observation | Historical measurement |
| Forecast | Predicted outcome and interval |
| Metrics | Model evaluation results |
| ModelCoefficients | Estimated regression parameters |
| ModelPolicy | Forecasting quality requirements |
| ModelStatus | Lifecycle state |
| ForecastType | Validation or future forecast |

Java records provide concise immutable representations of domain data.

### Service Architecture

The implementation separates responsibilities across several services.

**LinearRegressionModel**

Estimates the intercept, slope, residual standard deviation, and future predictions.

**EvaluationService**

Calculates MAE, RMSE, and MAPE from holdout observations.

**GovernanceService**

Determines whether the model satisfies configured training and accuracy requirements.

**ForecastService**

Coordinates training, evaluation, approval, and future forecast generation.

### Enterprise Model Governance

Model approval is treated as an explicit operational decision.

A model must satisfy:

1. Minimum training-data requirements.
2. Valid evaluation results.
3. Maximum permitted MAPE.
4. Maximum permitted RMSE.

A rejected model cannot generate future forecasts.

This design separates model execution from model authorization.

### State Transitions

`CREATED → TRAINED → EVALUATED → APPROVED/REJECTED`

The service prevents repeated execution of the same workflow instance.

The implementation also validates the forecast horizon to prevent excessively large requests.

## 11. PostgreSQL Implementation

The PostgreSQL implementation models predictive analytics as a relational workflow.

It stores historical observations, model configurations, training results, and generated forecasts.

### Database Architecture

| Database object | Purpose |
|---|---|
| `historical_observations` | Stores actual historical measurements |
| `model_runs` | Records training and evaluation executions |
| `forecast_results` | Stores validation and future predictions |
| `model_policies` | Stores model approval requirements |
| `observation_quality_report` | Provides historical data-quality statistics |

### 11.1 Historical Observation Management

The historical observations table uses:

- A generated primary key.
- A series identifier.
- A chronological period number.
- An observation date.
- A numerical outcome.

Unique constraints prevent duplicate period measurements within a series.

Check constraints prevent negative periods and negative demand values.

### 11.2 Model Run Management

Each model run stores:

- Algorithm name.
- Model version.
- Training sample size.
- Training period boundaries.
- Regression intercept.
- Regression slope.
- Residual standard deviation.
- MAE.
- RMSE.
- MAPE.
- Model approval status.

Persisting these values creates an audit record of model execution.

### 11.3 Regression Training

The `train_linear_forecast` function uses PostgreSQL statistical aggregate functions:

- `REGR_INTERCEPT`
- `REGR_SLOPE`

These functions calculate the ordinary least squares regression parameters.

A window function separates the most recent observations from the training dataset.

The training process calculates coefficients using earlier observations only.

The excluded observations are used to calculate holdout evaluation metrics.

The function stores the model results and validation forecasts.

### 11.4 Future Forecast Generation

The `generate_future_forecasts` procedure retrieves the approved model parameters.

It checks model status before generating future predictions.

PostgreSQL's `generate_series` function creates the forecast period sequence.

The procedure stores future predictions separately from validation predictions.

This distinction preserves the difference between historical model evaluation and actual future forecasting.

### 11.5 Database Integrity

The database enforces:

- Primary-key uniqueness.
- Referential integrity.
- Unique series-period combinations.
- Nonnegative observation values.
- Valid prediction intervals.
- Permitted model statuses.
- Valid forecast types.

The indexes support historical-series retrieval, model-run reporting, and forecast lookups.

### 11.6 Reporting

The SQL script demonstrates:

- Historical data-quality reporting.
- Model performance reporting.
- Forecast retrieval.
- Actual-versus-predicted comparison.
- Forecast aggregation.
- Model deployment eligibility evaluation.
- Invalid-data rejection.

The complete workflow executes inside a database transaction.

A failure in model training or forecast generation prevents partial workflow results from being committed.

## 12. Relationship Between Predictive Analytics Components

The five implementations demonstrate different architectural perspectives on the same forecasting problem.

| Stage | Python | JavaScript | C++17 | Java 17 | PostgreSQL |
|---|---|---|---|---|---|
| Data validation | Dataclasses and exceptions | Dataset class | Dataset class | Dataset service | Constraints |
| Training | Regression engine | Regression class | Regression model | Predictive model | Regression function |
| Evaluation | Evaluation method | Evaluator class | Evaluator class | Evaluation service | SQL aggregates |
| Governance | Model status | Deployment threshold | Governance engine | Governance service | Model policy |
| Forecasting | Prediction method | Event-driven engine | Forecast service | Forecast service | Stored procedure |
| Persistence | CSV | CSV | Standard output | Standard output | Relational tables |

The languages implement different engineering approaches rather than sharing one identical architecture.

## 13. Important Distinctions

### Predictive Analytics vs Descriptive Analytics

Descriptive analytics explains what happened.

Predictive analytics estimates what may happen.

For example:

- Descriptive: Monthly demand increased from 120 to 262 units.
- Predictive: Estimated demand for a future month is approximately 270 units.

### Predictive Analytics vs Diagnostic Analytics

Diagnostic analytics investigates why an outcome occurred.

Predictive analytics estimates the likelihood or magnitude of a future outcome.

Historical correlations may help prediction, but they do not automatically establish causation.

### Predictive Analytics vs Prescriptive Analytics

Predictive analytics estimates future outcomes.

Prescriptive analytics evaluates possible actions and identifies decisions that may improve outcomes.

For example:

- Predictive: Estimate next month's product demand.
- Prescriptive: Determine the inventory quantity that minimizes stockouts and holding costs.

### Prediction vs Forecasting

Prediction is a broad term for estimating an unknown outcome.

Forecasting generally refers to estimating outcomes over future time periods, often using historical temporal patterns.

The project focuses on time-based forecasting.

## 14. Model Limitations

The implemented regression model is intentionally simple.

Its limitations include:

- It assumes a linear relationship between period and demand.
- It does not model seasonality.
- It does not include external explanatory variables.
- It does not explicitly model autocorrelation.
- It can be affected by structural changes.
- Its prediction intervals use a simplified residual-based approximation.
- Its performance thresholds are illustrative rather than universally applicable.
- It does not automatically retrain when new observations arrive.

A rising historical trend does not guarantee that future demand will continue increasing.

Unexpected economic changes, supply disruptions, changing customer preferences, and pricing decisions may invalidate historical relationships.

The model must therefore be evaluated against current evidence before operational use.

## 15. Production Considerations

A production predictive analytics system requires controls beyond the mathematical forecasting algorithm.

### Data Governance

- Maintain data provenance.
- Validate source reliability.
- Record observation timestamps.
- Define missing-data handling policies.
- Restrict unauthorized dataset modification.
- Protect confidential business information.

### Model Governance

- Record model versions.
- Maintain reproducible training datasets.
- Store evaluation metrics.
- Define approval thresholds.
- Record deployment decisions.
- Monitor prediction errors.
- Establish model retirement criteria.

### Monitoring

After deployment, compare actual outcomes with previous predictions.

Monitor:

- MAE changes.
- RMSE changes.
- MAPE changes.
- Prediction bias.
- Data distribution changes.
- Missing or delayed observations.
- Unexpected changes in forecast accuracy.

### Model Drift

Model drift occurs when the predictive relationship changes over time.

Two important forms are:

**Data drift:** The distribution of input variables changes.

**Concept drift:** The relationship between predictors and the target outcome changes.

For example, an increase in product demand may initially be explained by historical growth. A change in pricing or market conditions may later invalidate that relationship.

Monitoring helps identify when retraining or model replacement should be considered.

### Security and Reliability

Production implementations should include:

- Authentication and role-based access.
- Database least-privilege permissions.
- Input validation.
- Secure storage of historical data.
- Auditable model execution.
- Controlled model deployment.
- Transactional persistence.
- Error logging.
- Backup and recovery procedures.

Model predictions should be treated as estimates, not guaranteed future outcomes.

## 16. Technical Execution Requirements

| Implementation | Runtime | Dependencies |
|---|---|---|
| Python | Python 3.10+ | Standard library |
| JavaScript | Node.js 18+ | Standard library |
| C++17 | C++17 compiler | Standard library |
| Java | Java 17 | Standard library |
| PostgreSQL | PostgreSQL 14+ | PostgreSQL database |

### Python

The script trains and evaluates a regression model, generates six forecasts, and exports `predictive_forecasts.csv`.

### JavaScript

The Node.js application uses an event-driven training workflow and exports `javascript_forecasts.csv`.

### C++17

Compile with a C++17-compatible compiler. The application validates data, trains a regression model, evaluates governance requirements, and generates forecasts when approved.

### Java 17

Compile the standalone `PredictiveAnalytics.java` source file and execute its main class.

### PostgreSQL

Execute the SQL script using a PostgreSQL database account with permission to create schemas, tables, functions, and procedures.

The SQL script creates the `predictive_analytics` schema and its associated database objects.

## 17. Educational and Technical Outcomes

The implementations demonstrate the complete relationship between historical data, statistical estimation, evaluation, governance, and forecasting.

The central technical distinction is that producing a prediction and establishing that a model is suitable for operational use are separate responsibilities.

A predictive analytics workflow must establish:

1. Whether the historical data is valid.
2. Whether the model can estimate a meaningful relationship.
3. Whether predictions perform adequately on unseen observations.
4. Whether the model satisfies defined quality requirements.
5. Whether forecast uncertainty is communicated appropriately.
6. Whether actual future outcomes are monitored against predictions.

The resulting architecture connects statistical modelling with software engineering, database management, model evaluation, and operational governance.
