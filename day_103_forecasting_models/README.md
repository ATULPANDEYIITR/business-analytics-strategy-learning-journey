# Forecasting Models: Moving Averages, Exponential Smoothing and Forecasting

## 1. Project Overview

This project implements statistical time-series forecasting models using five independent technologies:

1. Python 3
2. JavaScript (Node.js)
3. C++17
4. Java 17
5. PostgreSQL

The objective is to estimate future numerical values using historical observations.

Applications include:

- Sales forecasting
- Demand prediction
- Inventory management
- Financial time-series analysis
- Business performance forecasting
- Production planning
- Resource allocation
- Operational forecasting

Each implementation independently solves the same forecasting problem.

## 2. Problem Definition

Given a historical time series:

    Y = [y1, y2, y3, ..., yn]

Estimate future observations:

    F = [f(n+1), f(n+2), ..., f(n+h)]

Where:

- Y represents historical observations.
- n represents the number of observations.
- h represents the forecast horizon.
- F represents predicted future values.

The project implements four forecasting approaches.

## 3. Forecasting Algorithms

### 3.1 Simple Moving Average

The Simple Moving Average calculates the arithmetic mean of the latest k observations.

Formula:

    SMA = (y(n-k+1) + ... + yn) / k

Where:

- k is the moving average window.
- yn is the most recent observation.

Characteristics:

- Simple implementation.
- Reduces short-term fluctuations.
- Gives equal importance to observations within the window.
- Does not explicitly model trends.
- Performs poorly when the underlying series changes rapidly.

### 3.2 Weighted Moving Average

Weighted Moving Average assigns different weights to observations.

Formula:

    WMA = Σ(wi × yi) / Σ(wi)

The implementations assign larger weights to more recent observations.

For example, a three-period window uses:

    Weights = [1, 2, 3]

The most recent observation receives the highest weight.

Characteristics:

- More responsive to recent changes.
- Allows customizable observation importance.
- Requires appropriate weight selection.
- Does not explicitly estimate long-term trends.

### 3.3 Simple Exponential Smoothing

Simple Exponential Smoothing uses a smoothing parameter to update the estimated level.

Formula:

    Lt = αYt + (1 - α)L(t-1)

Where:

- Lt is the updated level.
- Yt is the actual observation.
- α is the smoothing parameter.
- L(t-1) is the previous estimated level.

The forecast is:

    F(t+h) = Lt

For every future forecast horizon h.

Parameter:

    0 < α ≤ 1

Interpretation:

- Higher alpha: greater importance to recent observations.
- Lower alpha: stronger smoothing of historical fluctuations.

SES is suitable for time series without a systematic trend or seasonality.

### 3.4 Holt's Linear Trend Method

Holt's method extends exponential smoothing by estimating both level and trend.

Level equation:

    Lt = αYt + (1 - α)(L(t-1) + T(t-1))

Trend equation:

    Tt = β(Lt - L(t-1)) + (1 - β)T(t-1)

Forecast equation:

    F(t+h) = Lt + hTt

Where:

- Lt represents the estimated level.
- Tt represents the estimated trend.
- α represents the level smoothing parameter.
- β represents the trend smoothing parameter.
- h represents the forecast horizon.

Parameter ranges:

    0 < α ≤ 1

    0 ≤ β ≤ 1

Holt's method is appropriate for time series with a trend but without modeled seasonality.

## 4. Forecast Accuracy Metrics

The project implements four commonly used forecasting metrics.

### 4.1 Mean Absolute Error

    MAE = Σ|Actual - Predicted| / n

Measures the average absolute forecasting error.

Lower values indicate better accuracy.

### 4.2 Mean Squared Error

    MSE = Σ(Actual - Predicted)² / n

Penalizes larger forecasting errors more heavily.

### 4.3 Root Mean Squared Error

    RMSE = √MSE

Expresses the error in the original measurement units.

### 4.4 Mean Absolute Percentage Error

    MAPE = (100/n) × Σ|Actual - Predicted| / |Actual|

MAPE expresses forecasting errors as percentages.

Observations with zero actual values are excluded from the MAPE calculation.

If all actual values are zero, MAPE is undefined.

## 5. Example Dataset

The project uses the following historical observations:

| Period | Actual Value |
|---|---:|
| 1 | 120 |
| 2 | 125 |
| 3 | 130 |
| 4 | 128 |
| 5 | 135 |
| 6 | 140 |
| 7 | 145 |
| 8 | 150 |
| 9 | 148 |
| 10 | 155 |

Default configuration:

| Parameter | Value |
|---|---:|
| Moving average window | 3 |
| Alpha | 0.3 |
| Beta | 0.2 |
| Forecast horizon | 3 |
| WMA weights | 1, 2, 3 |

## 6. Project Structure

    forecasting-models/
    |
    |-- forecasting.py
    |-- forecasting.js
    |-- forecasting.cpp
    |-- ForecastingModels.java
    |-- forecasting.sql
    |
    |-- README.md

Each implementation is independent and does not require another language implementation.

## 7. Execution Instructions

### 7.1 Python

Requirements:

- Python 3.9 or later.
- No external packages required.

Run:

    python forecasting.py

Custom dataset:

    python forecasting.py --data "[100,110,120,130,140]" --window 3 --alpha 0.4 --beta 0.2 --periods 5

Parameters:

- data: Historical observations in JSON format.
- window: Moving average window.
- alpha: Level smoothing parameter.
- beta: Trend smoothing parameter.
- periods: Number of future periods.

### 7.2 JavaScript

Requirements:

- Node.js 18 or later.
- No external packages required.

Run:

    node forecasting.js

Enter a JSON array when prompted, or press Enter to use the default dataset.

### 7.3 C++17

Requirements:

- GCC or Clang supporting C++17.

Compile:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic forecasting.cpp -o forecasting

Run:

    ./forecasting

Windows:

    forecasting.exe

### 7.4 Java 17

Requirements:

- Java Development Kit 17 or later.

Compile:

    javac ForecastingModels.java

Run:

    java ForecastingModels

### 7.5 PostgreSQL

Requirements:

- PostgreSQL 14 or later.
- Database creation and schema permissions.

Execute:

    psql -U postgres -d forecasting_db -f forecasting.sql

The script:

1. Creates the forecasting schema.
2. Creates historical observation storage.
3. Creates forecast result storage.
4. Creates database indexes.
5. Inserts example observations.
6. Defines forecasting functions.
7. Generates forecasts.
8. Stores the results.
9. Displays historical observations and forecasts.

The SQL script executes its operations within a transaction.

## 8. Input Validation and Error Handling

The implementations enforce the following validation rules:

- At least three historical observations are required.
- Observations must be finite numerical values.
- Moving average windows must be positive.
- Moving average windows cannot exceed the available observations.
- Alpha must be greater than zero and no greater than one.
- Beta must be between zero and one, inclusive.
- Forecast horizons must be between 1 and 10,000.
- Weighted moving average weights must be finite and non-negative.
- At least one weight must be positive.
- Accuracy evaluation requires matching non-empty arrays.
- Non-finite forecasts and invalid numerical inputs are rejected.

Additional considerations:

- Negative historical values are supported.
- Zero observations are supported.
- MAPE excludes zero-valued actual observations.
- Forecast overflow is checked in the implementations where explicitly calculated.

## 9. Complexity Analysis

Let:

- n = number of historical observations.
- k = moving average window.
- h = forecast horizon.

| Algorithm | Time Complexity | Auxiliary Space |
|---|---|---|
| Simple Moving Average | O(k) | O(1) |
| Weighted Moving Average | O(k) | O(1) |
| Simple Exponential Smoothing | O(n + h) | O(1) |
| Holt's Linear Method | O(n + h) | O(h) |
| Accuracy Metrics | O(n) | O(1) |

The Python and JavaScript implementations also retain fitted-value arrays for exponential smoothing, requiring O(n) additional space.

The SQL implementation uses relational queries and database indexes to support efficient observation retrieval.

## 10. Model Comparison

| Model | Trend Support | Seasonality Support | Complexity |
|---|---|---|---|
| SMA | No | No | Low |
| WMA | No | No | Low |
| SES | No | No | Low |
| Holt Linear | Yes | No | Moderate |

Model selection should depend on the characteristics of the historical time series.

Recommended considerations:

- Use SMA for relatively stable observations.
- Use WMA when recent observations should receive more importance.
- Use SES for level-based series without a systematic trend.
- Use Holt's method when a trend is present.

None of these four implementations explicitly models seasonality.

For seasonal data, consider Holt-Winters exponential smoothing or seasonal ARIMA.

## 11. Technical Considerations

### Forecast Initialization

SES initializes its level using the first historical observation.

Holt's method initializes:

    L1 = y1

    T1 = y2 - y1

These are straightforward initialization methods. Alternative initialization procedures may improve accuracy for some datasets.

### Parameter Selection

The default alpha and beta values are demonstration parameters.

Production forecasting systems should select parameters using:

- Training and validation datasets.
- Rolling-origin evaluation.
- Grid search.
- Forecast error minimization.
- Domain-specific validation.

### Data Leakage Prevention

Historical observations must be divided chronologically.

Randomly shuffling time-series observations before model validation can produce misleading results.

### Forecast Evaluation

Model evaluation should use observations that were not used during model fitting.

In-sample fitted values alone are not sufficient to establish future forecasting performance.

### Seasonality

SMA, WMA, SES and basic Holt's linear method do not explicitly estimate seasonal components.

For seasonal forecasting, use an appropriate seasonal model.

### Database Security

The PostgreSQL implementation:

- Uses schema-qualified object names.
- Uses typed function parameters.
- Defines primary and unique keys.
- Applies numerical constraints.
- Uses database transactions.
- Avoids dynamic SQL execution.

Database users should receive only the permissions required to execute the forecasting operations.

## 12. Testing Recommendations

Test the implementations with:

1. Constant observations.
2. Increasing observations.
3. Decreasing observations.
4. Negative observations.
5. Zero observations.
6. Very small datasets.
7. Large historical datasets.
8. Different moving average windows.
9. Alpha equal to 1.
10. Beta equal to 0.
11. Invalid smoothing parameters.
12. Invalid forecast horizons.
13. Actual values containing zero during MAPE evaluation.
14. Extremely large numerical observations.

Expected behavior should be checked across all five implementations.

Small floating-point differences are acceptable because programming languages and database engines may use different numerical evaluation paths.

## 13. Limitations

- The models assume equally spaced historical observations.
- Missing observations are not automatically interpolated.
- No automatic hyperparameter optimization is implemented.
- No confidence intervals are calculated.
- No seasonal component is estimated.
- The examples use a single numerical time series.
- Forecast accuracy depends on historical data quality and the stability of the underlying process.

## 14. Future Extensions

Potential improvements include:

- Holt-Winters seasonal forecasting.
- ARIMA and SARIMA.
- Automatic alpha and beta optimization.
- Rolling-window cross-validation.
- Forecast confidence intervals.
- Prediction interval estimation.
- Automated model selection.
- Multivariate time-series forecasting.
- Forecast visualization.
- REST API integration.
- PostgreSQL scheduled forecasting.
- Production monitoring and forecast drift detection.

## 15. Conclusion

This project provides five independent technology implementations of four classical forecasting approaches.

It demonstrates how historical observations can be transformed into future estimates using moving averages, exponential smoothing and trend-based forecasting.

The implementations combine numerical computation, input validation, error handling, database persistence and forecasting evaluation in a reusable foundation for time-series analysis.
