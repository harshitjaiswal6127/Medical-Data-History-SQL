-- Project: Medical Data History (PRSQL-02)
-- Step 01: Database connection and table verification

USE project_medical_data_history;

SELECT DATABASE() AS active_database;

SHOW TABLES;

-- Step 02.1: Check MySQL version and access permissions

SELECT VERSION() AS mysql_version;

SHOW GRANTS;

-- Step 02.2: Inspect table structure and data types

DESCRIBE patients;

DESCRIBE admissions;

DESCRIBE doctors;

DESCRIBE province_names;

-- Step 02.3: Count records across all tables

SELECT 'patients' AS table_name,
       COUNT(*) AS total_records
FROM patients

UNION ALL

SELECT 'admissions',
       COUNT(*)
FROM admissions

UNION ALL

SELECT 'doctors',
       COUNT(*)
FROM doctors

UNION ALL

SELECT 'province_names',
       COUNT(*)
FROM province_names;

-- Step 03.1A: Check missing values in patients table

SELECT
    COUNT(*) - COUNT(first_name) AS missing_first_name,
    COUNT(*) - COUNT(last_name) AS missing_last_name,
    COUNT(*) - COUNT(gender) AS missing_gender,
    COUNT(*) - COUNT(birth_date) AS missing_birth_date,
    COUNT(*) - COUNT(city) AS missing_city,
    COUNT(*) - COUNT(province_id) AS missing_province_id,
    COUNT(*) - COUNT(allergies) AS missing_allergies,
    COUNT(*) - COUNT(height) AS missing_height,
    COUNT(*) - COUNT(weight) AS missing_weight
FROM patients;

-- Step 03.1B: Check missing values in admissions table

SELECT
    COUNT(*) - COUNT(discharge_date) AS missing_discharge_date,
    COUNT(*) - COUNT(diagnosis) AS missing_diagnosis,
    COUNT(*) - COUNT(attending_doctor_id) AS missing_doctor_id
FROM admissions;

-- Step 03.1C: Check missing values in doctors table

SELECT
    COUNT(*) - COUNT(first_name) AS missing_first_name,
    COUNT(*) - COUNT(last_name) AS missing_last_name,
    COUNT(*) - COUNT(specialty) AS missing_specialty
FROM doctors;

-- Data Quality Finding:
-- 2059 out of 4530 patients have NULL allergy values (45.45%).
-- No NULL values were found in other audited columns.
-- Original NULL values will be preserved in the source database.

-- Step 03.2A: Check blank values in patients table

SELECT
    SUM(CASE WHEN TRIM(first_name) = '' THEN 1 ELSE 0 END) AS blank_first_name,
    SUM(CASE WHEN TRIM(last_name) = '' THEN 1 ELSE 0 END) AS blank_last_name,
    SUM(CASE WHEN TRIM(gender) = '' THEN 1 ELSE 0 END) AS blank_gender,
    SUM(CASE WHEN TRIM(city) = '' THEN 1 ELSE 0 END) AS blank_city,
    SUM(CASE WHEN TRIM(province_id) = '' THEN 1 ELSE 0 END) AS blank_province_id,
    SUM(CASE WHEN TRIM(allergies) = '' THEN 1 ELSE 0 END) AS blank_allergies
FROM patients;

-- Step 03.2B: Check blank diagnosis values

SELECT
    SUM(CASE WHEN TRIM(diagnosis) = '' THEN 1 ELSE 0 END) AS blank_diagnosis
FROM admissions;

-- Step 03.2C: Check blank values in doctors table

SELECT
    SUM(CASE WHEN TRIM(first_name) = '' THEN 1 ELSE 0 END) AS blank_first_name,
    SUM(CASE WHEN TRIM(last_name) = '' THEN 1 ELSE 0 END) AS blank_last_name,
    SUM(CASE WHEN TRIM(specialty) = '' THEN 1 ELSE 0 END) AS blank_specialty
FROM doctors;

-- Step 03.2D: Check blank province reference values

SELECT
    SUM(CASE WHEN TRIM(province_id) = '' THEN 1 ELSE 0 END) AS blank_province_id,
    SUM(CASE WHEN TRIM(province_name) = '' THEN 1 ELSE 0 END) AS blank_province_name
FROM province_names;

-- Data Quality Finding:
-- No empty or space-only values were found
-- in the 12 audited text columns across all four tables.
-- No blank-value treatment is required.

-- Step 03.3A: Validate patient height and weight

SELECT
    MIN(height) AS min_height_cm,
    MAX(height) AS max_height_cm,
    MIN(weight) AS min_weight_kg,
    MAX(weight) AS max_weight_kg,
    SUM(CASE WHEN height <= 0 THEN 1 ELSE 0 END) AS invalid_height,
    SUM(CASE WHEN weight <= 0 THEN 1 ELSE 0 END) AS invalid_weight
FROM patients;

-- Step 03.3B: Validate gender categories

SELECT
    gender,
    COUNT(*) AS patient_count
FROM patients
GROUP BY gender
ORDER BY patient_count DESC;

-- Step 03.3C: Validate patient birth dates

SELECT
    MIN(birth_date) AS earliest_birth_date,
    MAX(birth_date) AS latest_birth_date,
    SUM(CASE WHEN birth_date > CURDATE()
        THEN 1 ELSE 0 END) AS future_birth_dates,
    SUM(CASE WHEN YEAR(birth_date) = 0
        OR MONTH(birth_date) = 0
        OR DAY(birth_date) = 0
        THEN 1 ELSE 0 END) AS incomplete_birth_dates
FROM patients;

-- Step 03.3D: Validate admission and discharge dates

SELECT
    MIN(admission_date) AS first_admission_date,
    MAX(admission_date) AS last_admission_date,
    MIN(discharge_date) AS first_discharge_date,
    MAX(discharge_date) AS last_discharge_date,
    SUM(CASE WHEN discharge_date < admission_date
        THEN 1 ELSE 0 END) AS invalid_date_sequence,
    SUM(CASE WHEN admission_date > CURDATE()
        OR discharge_date > CURDATE()
        THEN 1 ELSE 0 END) AS future_date_records,
    SUM(CASE WHEN DATEDIFF(discharge_date, admission_date) IS NULL
        THEN 1 ELSE 0 END) AS invalid_date_calculation
FROM admissions;

-- Step 03.3E: Investigate invalid admission durations

SELECT
    YEAR(discharge_date) AS discharge_year,
    COUNT(*) AS invalid_records,
    MIN(DATEDIFF(discharge_date, admission_date)) AS min_stay_days,
    MAX(DATEDIFF(discharge_date, admission_date)) AS max_stay_days
FROM admissions
WHERE discharge_date < admission_date
GROUP BY YEAR(discharge_date)
ORDER BY discharge_year;

-- Data Quality Findings:
-- No zero or negative height and weight values found.
-- Gender categories contain M and F only.
-- No future or incomplete birth dates detected.
-- 62 admission records have invalid date sequences.
-- Invalid durations will be excluded from cleaned LOS analysis.
-- Original source records will remain unchanged.

-- Step 03.4A: Check unmatched patient references

SELECT
    COUNT(*) AS unmatched_patient_records
FROM admissions a
LEFT JOIN patients p
    ON a.patient_id = p.patient_id
WHERE p.patient_id IS NULL;

-- Step 03.4B: Check unmatched doctor references

SELECT
    COUNT(*) AS unmatched_doctor_records
FROM admissions a
LEFT JOIN doctors d
    ON a.attending_doctor_id = d.doctor_id
WHERE d.doctor_id IS NULL;

-- Step 03.4C: Check unmatched province references

SELECT
    COUNT(*) AS unmatched_province_records
FROM patients p
LEFT JOIN province_names pn
    ON p.province_id = pn.province_id
WHERE pn.province_id IS NULL;

-- Step 03.5A: Check duplicate patient IDs

SELECT
    patient_id,
    COUNT(*) AS duplicate_count
FROM patients
GROUP BY patient_id
HAVING COUNT(*) > 1;

-- Step 03.5B: Check duplicate doctor IDs

SELECT
    doctor_id,
    COUNT(*) AS duplicate_count
FROM doctors
GROUP BY doctor_id
HAVING COUNT(*) > 1;

-- Step 03.5C: Check duplicate province IDs

SELECT
    province_id,
    COUNT(*) AS duplicate_count
FROM province_names
GROUP BY province_id
HAVING COUNT(*) > 1;

-- Step 03.5D: Check identical admission records

SELECT
    patient_id,
    admission_date,
    discharge_date,
    diagnosis,
    attending_doctor_id,
    COUNT(*) AS duplicate_count
FROM admissions
GROUP BY
    patient_id,
    admission_date,
    discharge_date,
    diagnosis,
    attending_doctor_id
HAVING COUNT(*) > 1;

-- =====================================================
-- STEP 04: DATA CLEANING STRATEGY
-- =====================================================

-- 1. No duplicate records were detected in tested fields.

-- 2. No unmatched patient, doctor or province references
--    were found.

-- 3. A total of 2059 NULL allergy values were identified.
--    Logical replacement will be demonstrated using
--    COALESCE() due to read-only database access.

-- 4. A total of 62 invalid discharge date sequences
--    were identified, all with discharge year 1971.

-- 5. Invalid discharge sequences will be excluded
--    from length-of-stay calculations where applicable.

-- 6. Original source data will remain unchanged.

-- 7. Data quality assessment completed.


-- =====================================================
-- STEP 05: OFFICIAL PROJECT QUERIES
-- =====================================================

-- Q01: Retrieve first name, last name and gender
--      of male patients.

SELECT
    first_name,
    last_name,
    gender
FROM patients
WHERE gender = 'M';

-- Q02: Retrieve first and last names of patients
--      with NULL allergy values.

SELECT
    first_name,
    last_name
FROM patients
WHERE allergies IS NULL;

-- Q03: Retrieve first names starting with letter C.

SELECT
    first_name
FROM patients
WHERE first_name LIKE 'C%';

-- Q04: Retrieve patients weighing between
--      100 and 120 kg inclusive.

SELECT
    first_name,
    last_name
FROM patients
WHERE weight BETWEEN 100 AND 120;

-- Q05: Replace NULL allergy values with 'NKA'.

-- Original UPDATE solution (requires write permission):
-- UPDATE patients
-- SET allergies = 'NKA'
-- WHERE allergies IS NULL;

-- Read-only alternative using COALESCE:
-- Limitation: The database account has read-only access.
-- COALESCE replaces NULL values in query results
-- without permanently modifying the source table.
SELECT
    patient_id,
    first_name,
    last_name,
    COALESCE(allergies, 'NKA') AS allergies
FROM patients;

-- Q06: Combine first and last names into a full name.

SELECT
    CONCAT(first_name, ' ', last_name) AS full_name
FROM patients;

-- Q07: Retrieve patient names with full province names.

SELECT
    p.first_name,
    p.last_name,
    pn.province_name
FROM patients p
INNER JOIN province_names pn
    ON p.province_id = pn.province_id;
    
-- Q08: Count patients born in the year 2010.

SELECT
    COUNT(*) AS total_patients_born_2010
FROM patients
WHERE YEAR(birth_date) = 2010;

-- Q09: Retrieve patients with the maximum height.

SELECT
    first_name,
    last_name,
    height
FROM patients
WHERE height = (
    SELECT MAX(height)
    FROM patients
);

-- Q10: Retrieve records for specific patient IDs.

SELECT *
FROM patients
WHERE patient_id IN (1, 45, 534, 879, 1000);

-- Q11: Calculate the total number of admissions.

SELECT
    COUNT(*) AS total_admissions
FROM admissions;

-- Q12: Retrieve same-day admission and discharge records.

SELECT *
FROM admissions
WHERE admission_date = discharge_date;

-- Q13: Count total admissions for patient ID 579.

SELECT
    COUNT(*) AS total_admissions
FROM admissions
WHERE patient_id = 579;

-- Q14: Retrieve unique cities in province NS.

SELECT DISTINCT
    city
FROM patients
WHERE province_id = 'NS';

-- Q15: Retrieve patients with height above 160 cm
-- and weight above 70 kg.

SELECT
    first_name,
    last_name,
    birth_date
FROM patients
WHERE height > 160
    AND weight > 70;
    
-- Q16: Retrieve unique birth years in ascending order.

SELECT DISTINCT
    YEAR(birth_date) AS birth_year
FROM patients
ORDER BY birth_year ASC;

-- Q17: Retrieve first names occurring only once.

SELECT
    first_name
FROM patients
GROUP BY first_name
HAVING COUNT(*) = 1;

-- Q18: Retrieve patients whose first names start
-- and end with S and contain at least 6 characters.

SELECT
    patient_id,
    first_name
FROM patients
WHERE LOWER(first_name) LIKE 's%s'
    AND CHAR_LENGTH(first_name) >= 6;
    
-- Q19: Retrieve patients diagnosed with Dementia.

SELECT DISTINCT
    p.patient_id,
    p.first_name,
    p.last_name
FROM patients p
INNER JOIN admissions a
    ON p.patient_id = a.patient_id
WHERE a.diagnosis = 'Dementia';

-- Q20: Sort patient first names by length
-- followed by alphabetical order.

SELECT
    first_name
FROM patients
ORDER BY
    CHAR_LENGTH(first_name) ASC,
    first_name ASC;
    
-- Q21: Calculate total male and female patients
-- using conditional aggregation.

SELECT
    SUM(CASE WHEN gender = 'M' THEN 1 ELSE 0 END) AS male_count,
    SUM(CASE WHEN gender = 'F' THEN 1 ELSE 0 END) AS female_count
FROM patients;

-- Q22: Duplicate requirement from project document.
-- Alternative solution using COUNT and CASE WHEN.

SELECT
    COUNT(CASE WHEN gender = 'M' THEN 1 END) AS male_count,
    COUNT(CASE WHEN gender = 'F' THEN 1 END) AS female_count
FROM patients;

-- Q23: Identify patients admitted multiple times
-- for the same diagnosis.

SELECT
    patient_id,
    diagnosis
FROM admissions
GROUP BY
    patient_id,
    diagnosis
HAVING COUNT(*) > 1;

-- Q24: Calculate city-wise patient count
-- and sort by count and city name.

SELECT
    city,
    COUNT(*) AS total_patients
FROM patients
GROUP BY city
ORDER BY
    total_patients DESC,
    city ASC;
    
-- Q25: Combine patients and doctors with their roles.

SELECT
    first_name,
    last_name,
    'Patient' AS role
FROM patients

UNION ALL

SELECT
    first_name,
    last_name,
    'Doctor' AS role
FROM doctors;

-- Q26: Rank allergies by frequency, excluding NULL values.

SELECT
    allergies,
    COUNT(*) AS total_patients
FROM patients
WHERE allergies IS NOT NULL
GROUP BY allergies
ORDER BY total_patients DESC;

-- Q27: Retrieve patients born during the 1970s.

SELECT
    first_name,
    last_name,
    birth_date
FROM patients
WHERE birth_date >= '1970-01-01'
    AND birth_date < '1980-01-01'
ORDER BY birth_date ASC;

-- Q28: Format patient names and sort by first name.

SELECT
    CONCAT(
        UPPER(last_name),
        ',',
        LOWER(first_name)
    ) AS full_name
FROM patients
ORDER BY first_name DESC;

-- Q29: Find provinces with total patient height of at least 7000.

SELECT
    province_id,
    SUM(height) AS total_height
FROM patients
GROUP BY province_id
HAVING SUM(height) >= 7000;

-- Q30: Calculate weight difference for patients named Maroni.

SELECT
    MAX(weight) - MIN(weight) AS weight_difference
FROM patients
WHERE last_name = 'Maroni';

-- Q31: Calculate admissions by day of the month.

SELECT
    DAY(admission_date) AS admission_day,
    COUNT(*) AS total_admissions
FROM admissions
WHERE admission_date IS NOT NULL
GROUP BY DAY(admission_date)
ORDER BY total_admissions DESC;

-- Q32: Group patients into 10 kg weight intervals.

SELECT
    FLOOR(weight / 10) * 10 AS weight_group,
    COUNT(*) AS total_patients
FROM patients
GROUP BY weight_group
ORDER BY weight_group DESC;

-- Q33: Classify patients using the BMI obesity threshold.
-- Convert height from centimeters to meters.
-- BMI = weight(kg) / height(m)^2.
-- Adult BMI threshold of 30 is assumed for this task.
-- This classification is not a clinical diagnosis
-- and is not suitable for assessing children.

SELECT
    patient_id,
    weight,
    height,
    CASE
        WHEN weight IS NULL
             OR height IS NULL
             OR height <= 0 THEN NULL
        WHEN weight / POWER(height / 100.0, 2) >= 30
            THEN 1
        ELSE 0
    END AS isObese
FROM patients;

-- Q34: Find epilepsy patients treated by doctors named Lisa.
-- Join attending_doctor_id with doctor_id directly
-- without renaming the original database column.
-- This preserves the source schema.
SELECT
    p.patient_id,
    p.first_name,
    p.last_name,
    d.specialty
FROM patients AS p
INNER JOIN admissions AS a
    ON p.patient_id = a.patient_id
INNER JOIN doctors AS d
    ON a.attending_doctor_id = d.doctor_id
WHERE a.diagnosis = 'Epilepsy'
    AND d.first_name = 'Lisa';
    

