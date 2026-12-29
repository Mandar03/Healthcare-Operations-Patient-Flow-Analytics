
# Healthcare Operations & Patient Flow Analytics

## Project Overview

This project analyzes healthcare operations and patient flow using SQL Server, Python, and Power BI. It focuses on appointment outcomes, patient waiting times, hospital performance, department-level operations, and bed occupancy.

The goal is to transform operational data into actionable insights that can help healthcare administrators identify inefficiencies, monitor capacity, and support data-driven decisions.

## Business Objectives

- Analyze appointment outcomes, including completed, no-show, and cancelled appointments.
- Compare operational performance across hospitals and departments.
- Evaluate patient waiting times and identify areas requiring improvement.
- Monitor bed occupancy and available capacity.
- Develop interactive Power BI dashboards for operational reporting.

## Tools & Technologies

- SQL Server: Data querying, validation, aggregation, and analytical views.
- Python: Data analysis, validation, transformation, and CSV exports.
- Pandas and NumPy: Data manipulation and analysis.
- Power BI: Interactive dashboards, KPI reporting, and data visualization.
- DAX and Power Query: Measures, calculations, and data preparation.

## Project Structure

```text
Healthcare-Operations-Patient-Flow-Analytics/
├── README.md
├── .gitignore
├── sql/
│   └── healthcare_operations_patient_flow_analytics.sql
├── python/
│   ├── Healthcare_Analytics_Python_Code.ipynb
│   └── README.md
├── powerbi/
│   ├── Healthcare Operations & Patient Flow Analytics Power BI Dashboard.pbix
│   └── README.md
├── Data Process/
│   └── seven processed CSV files
└── Dashboard Screenshots/
    └── three dashboard screenshots
```

## Project Workflow

1. SQL analysis: Examine appointment records, validate data, and analyze hospital and department performance.
2. Python analysis: Perform data validation, calculate bed occupancy metrics, and export analytical datasets.
3. Power BI development: Build interactive reports using the processed CSV files.
4. Business insights: Evaluate appointment outcomes, waiting times, hospital performance, and capacity utilization.

## Key Results

The following results are based on the project's current analytical outputs.

| KPI | Result |
|---|---:|
| Total appointments | 20,000 |
| Completed appointments | 15,627 |
| No-show appointments | 2,357 |
| Cancelled appointments | 2,016 |
| Valid completed visits | 15,602 |
| Average patient waiting time | Approximately 28 minutes |
| Average daily bed occupancy | 70.88% |
| Peak daily bed occupancy | 80.75% |
| Days with occupancy at or above 85% | 0 |

Metric note: The no-show rate is calculated as no-show appointments divided by total appointments excluding cancelled appointments. The bed occupancy threshold is 85%.

## Power BI Dashboards

The report contains three pages:

### 1. Hospital Overview
- Appointment volume and outcomes.
- Hospital-level performance comparisons.
- Patient waiting-time KPIs.
- No-show and cancellation analysis.

### 2. Department Performance
- Appointment outcomes by department.
- Department-level no-show rates.
- Average patient waiting times.
- Identification of departments requiring operational attention.

### 3. Bed Occupancy & Capacity
- Daily bed occupancy trends.
- Average and peak occupancy.
- Hospital and department capacity analysis.
- Monitoring against the 85% high-occupancy threshold.

Dashboard screenshots will be available in the `screenshots/` folder.

## Key Insights

- Cardiology recorded an average waiting time of approximately 34.10 minutes, while Neurology recorded approximately 33.65 minutes.
- Overall average daily bed occupancy was 70.88%, with a peak of 80.75%.
- No days reached the defined 85% high-occupancy threshold in the daily occupancy summary.
- Appointment attendance and waiting-time patterns can help prioritize operational improvements.

## Recommendations

- Investigate the causes of longer waiting times in Cardiology and Neurology.
- Monitor no-show patterns and evaluate appointment reminder strategies.
- Review occupancy trends at individual hospital and department levels.
- Use consistent KPI definitions when comparing operational performance.
- Continue monitoring data quality before using the metrics for operational decisions.

## Data & Limitations

The repository includes processed analytical CSV files and project code. Original source data should only be published when it is permitted and contains no confidential or identifiable patient information.

Results depend on the available data, validation rules, and KPI definitions. The reported metrics describe this dataset and should not be interpreted as benchmarks for all healthcare facilities.

## Author

Mandar Patil

Data Analytics | SQL | Python | Power BI | Business Intelligence
