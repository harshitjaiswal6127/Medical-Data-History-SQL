
# Medical Data History – SQL Analysis

## Project Overview

This project was completed as part of the DataMites Data Analytics Internship (PRSQL-02). It focuses on analyzing healthcare data using MySQL to explore patient demographics, medical history, hospital admissions, diagnoses, and doctor information.

## Tools Used

- MySQL
- MySQL Workbench
- SQL

## Database Structure

The project uses four relational tables:

- patients
- admissions
- doctors
- province_names

## Project Objectives

- Analyze patient demographics and medical records.
- Explore hospital admissions and diagnosis patterns.
- Identify missing values, duplicates, and data inconsistencies.
- Analyze relationships between patients, doctors, and provinces.
- Solve 34 SQL-based analytical questions.

## SQL Concepts Used

- SELECT, WHERE and ORDER BY
- GROUP BY and HAVING
- INNER JOIN and LEFT JOIN
- Aggregate functions
- Subqueries
- CASE WHEN
- UNION ALL
- String and date functions
- COALESCE and NULL handling
- Conditional aggregation

## Key Findings

- The dataset contains 4,530 patient records.
- 2,059 patients (45.45%) have missing allergy information.
- 62 admission records have invalid discharge date sequences.
- No duplicates were detected in the tested fields.
- No unmatched patient, doctor, or province references were identified.

## Data Quality and Limitations

The database was accessed using read-only permissions. Data quality checks and logical transformations were performed without modifying the original records.

Missing allergy information should not be interpreted as confirmed absence of allergies. Invalid admission durations were identified for exclusion from length-of-stay analysis.

## Project Files

- [Medical Data History SQL Script](Medical_Data_History_Sql.sql)

The original database and patient-level data are not included in this repository.

## Conclusion

This project helped me strengthen my SQL skills, understand relational databases, perform data quality assessments, and solve healthcare-related analytical problems.

## Author

Harshit Jaiswal

B.Sc. Data Science and Artificial Intelligence

Aspiring Data Analyst
