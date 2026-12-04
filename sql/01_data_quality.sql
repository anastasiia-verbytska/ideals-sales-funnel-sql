-- =====================================================
-- Ideals Sales Funnel Analysis
-- Step 1: Data quality checks
-- Data: leads (3,217 rows) and demos (666 rows),
--       January–June 2019, SQLite
-- =====================================================

-- 1. Row counts: compare with the source file
--    Finding: import first added the header as a data row
--    (3,218); re-imported -> 3,217 leads, 666 demos
SELECT COUNT(*) FROM leads;
SELECT COUNT(*) FROM demos;

-- 2. Duplicate lead IDs
--    Finding: 7 duplicate rows across 6 IDs
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT id) AS unique_ids
FROM leads;

SELECT id, COUNT(*) AS cnt
FROM leads
GROUP BY id
HAVING COUNT(*) > 1;

-- 2a. Are duplicates identical or conflicting?
--     Finding: duplicates differ in status and trial
SELECT id,
       COUNT(*)               AS copies,
       COUNT(DISTINCT status) AS statuses,
       COUNT(DISTINCT trial)  AS trials
FROM leads
GROUP BY id
HAVING COUNT(*) > 1;

-- 3. Empty region or country
--    Finding: 167 leads; values are empty strings, not NULL
SELECT COUNT(*)
FROM leads
WHERE region IS NULL OR region = ''
   OR country IS NULL OR country = '';

-- 4. Status and account executive values
--    Finding: 4 statuses (Won, Lost, Abandoned, Unqualified),
--    10 account executives, no empty values
SELECT status, COUNT(*) AS cnt
FROM leads
GROUP BY status
ORDER BY cnt DESC;

SELECT owner_by, COUNT(*) AS cnt
FROM leads
GROUP BY owner_by
ORDER BY cnt DESC;

-- 5. Match account executives between leads and demos
--    Finding: one email has a typo (extra letter),
--    one account executive has no demos at all
SELECT DISTINCT owner_by
FROM leads
WHERE LOWER(owner_by) NOT IN (
    SELECT DISTINCT LOWER(SUBSTR(host, 1, INSTR(host, '@') - 1))
    FROM demos
);

SELECT DISTINCT LOWER(SUBSTR(host, 1, INSTR(host, '@') - 1)) AS name
FROM demos
WHERE LOWER(SUBSTR(host, 1, INSTR(host, '@') - 1)) NOT IN (
    SELECT DISTINCT LOWER(owner_by) FROM leads
);

-- 6. Recording size units
--    Finding: 593 records in MB, 73 in KB -> convert to MB
SELECT COUNT(*)
FROM demos
WHERE video_recording LIKE '%KB';

-- 7. Leads by month: all dates within the period?
--    Finding: 6 months, 01–06.2019; total matches 3,217
SELECT substr(lead_date_create, 7, 4) || '-' ||
       substr(lead_date_create, 4, 2) AS month,
       COUNT(*) AS cnt
FROM leads
GROUP BY month
ORDER BY month;

-- 8. Share of unqualified leads by account executive
--    Finding: varies widely between AEs, so conversion
--    is not directly comparable across the team
WITH unqualified_count AS (
    SELECT owner_by,
           COUNT(*) AS leads,
           SUM(CASE WHEN status = 'Unqualified' THEN 1 ELSE 0 END) AS unqualified
    FROM leads
    GROUP BY owner_by
)
SELECT *,
       ROUND(CAST(unqualified * 100 AS NUMERIC) / NULLIF(leads, 0), 1)
           AS unqualified_pct
FROM unqualified_count
ORDER BY unqualified_pct DESC;
