-- =====================================================
-- Ideals Sales Funnel Analysis
-- Step 2: Data cleaning (clean views, raw data untouched)
-- =====================================================

-- 1. Clean leads: month, funnel flags, deduplication
--    Rule for conflicting duplicates: keep the record
--    with the most advanced status
--    (Won > Lost > Abandoned > Unqualified)
CREATE VIEW leads_clean AS
SELECT *
FROM (
  SELECT
    id,
    owner_by,
    status,
    trial,
    substr(lead_date_create, 7, 4) || '-' ||
    substr(lead_date_create, 4, 2) AS month,
    CASE WHEN status <> 'Unqualified' THEN 1 ELSE 0 END AS is_qualified,
    CASE WHEN status = 'Won' THEN 1 ELSE 0 END AS is_won,
    CASE WHEN status <> 'Unqualified' AND trial = 'Yes'
         THEN 1 ELSE 0 END AS qualified_trial,
    ROW_NUMBER() OVER (
      PARTITION BY id
      ORDER BY CASE status
                 WHEN 'Won' THEN 1
                 WHEN 'Lost' THEN 2
                 WHEN 'Abandoned' THEN 3
                 ELSE 4
               END
    ) AS rn
  FROM leads
)
WHERE rn = 1;

-- 2. Control totals after cleaning
--    Result: 3,210 leads, 1,958 qualified, 885 won,
--    1,028 qualified trials
SELECT COUNT(*),
       SUM(is_qualified),
       SUM(is_won),
       SUM(qualified_trial)
FROM leads_clean;

-- 3. Clean demos: AE name from email, typo fix, size in MB
CREATE VIEW demos_clean AS
SELECT
  host,
  REPLACE(LOWER(SUBSTR(host, 1, INSTR(host, '@') - 1)),
          'lisaa', 'lisa') AS ae,
  CASE
    WHEN video_recording LIKE '%KB'
      THEN CAST(REPLACE(video_recording, ' KB', '') AS REAL) / 1024
    ELSE CAST(REPLACE(video_recording, ' MB', '') AS REAL)
  END AS size_mb
FROM demos;

-- 4. Valid demos: recordings of at least 30 MB
--    Result: 416 valid out of 666
SELECT COUNT(*) AS all_demos,
       SUM(CASE WHEN size_mb >= 30 THEN 1 ELSE 0 END) AS valid_demos
FROM demos_clean;

-- 5. Check AE names after the fix
--    Result: 9 AEs (one AE has no demos)
SELECT ae, COUNT(*) AS cnt
FROM demos_clean
GROUP BY ae;
