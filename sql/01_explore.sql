-- 01_explore.sql
-- Phase: Prepare. First look at the raw data: how many rides, how they are spread over months.
-- Tool: clickhouse local (ClickHouse 26.12), reading the CSV files directly with file().
-- Start it from the project folder: all paths in the queries are relative to it.
-- Data: Divvy trip data, 12 monthly files, Nov 2025 - Oct 2026, folder data/raw/ (not in the repo).
-- Analysis period: rides that STARTED between 2025-11-01 and 2026-10-31.


-- 0. A view over all 12 files, so later queries can use a short name.
--    Lives only while the clickhouse local session is open.
--    _file is listed explicitly: virtual columns are not included in SELECT *,
--    so without it queries on the view fail with "Unknown identifier _file".

CREATE OR REPLACE VIEW trips AS
SELECT *, _file
FROM file('data/raw/*.csv', CSVWithNames);


-- 1. Total number of rows in all files
-- Result: 6,294,451 rows.

SELECT count() FROM trips;


-- 2. Rows per file
-- Result: 12 files, from 137,787 (January 2026) to 869,051 (July 2026).
-- Findings:
-- * The January 2026 file is named 202501 inside the archive (provider's naming error),
--   so sorting by file name puts January before November 2025.
--   Lesson: group and sort by the dates inside the data, not by file names.

SELECT _file, count() AS rides
FROM trips
GROUP BY _file
ORDER BY _file;


-- 3. Rides per month, by ride start date
-- Result: 13 rows, not 12. The first row is 2025-10 with 128 rides.
-- Findings:
-- * Most Divvy files are split by ride END date, but the April and October 2026 files
--   are split by START date. The rule is inconsistent.
-- * A ride that started on 31 Oct 2025 and ended on 1 Nov 2025 sits in the November file,
--   but by start date it belongs to October 2025, outside our period. That is the 128 rides.
-- * The same effect moves a few rides between neighbouring months,
--   so the monthly counts differ slightly from the file counts.
-- Decision: a ride belongs to the month of its start (started_at),
--   because marketing cares about when people decide to ride.
--   The 128 rides from October 2025 are excluded at the cleaning step.
-- Elapsed: 6.8 sec, 1.30 GB read from CSV. Baseline for a later speed comparison.

SELECT toStartOfMonth(started_at) AS month, count() AS rides
FROM trips
GROUP BY month
ORDER BY month;


-- 4. Peak and lowest month, and how many times they differ
-- Result: peak 2026-07 (869,101 rides), lowest 2026-01 (137,782 rides), ratio 6.3.
-- Finding: strong seasonality, July has 6.3 times more rides than January.
--   August is almost equal to July (868,069): the peak lasts two months.

WITH monthly AS (
    SELECT toStartOfMonth(started_at) AS month, count() AS rides
    FROM trips
    WHERE started_at >= '2025-11-01' AND started_at < '2026-11-01'
    GROUP BY month
)
SELECT
    argMax(month, rides)            AS peak_month,
    max(rides)                      AS peak_rides,
    argMin(month, rides)            AS low_month,
    min(rides)                      AS low_rides,
    round(max(rides) / min(rides), 1) AS ratio
FROM monthly;


-- 5. October vs July
-- Hypothesis (from archive sizes on the download page): October had more rides than July,
--   because the October zip (37.7 MB) was bigger than the July zip (32.9 MB).
-- Result: July 869,101, October 768,705. October is 88.4% of July.
-- Conclusion: hypothesis rejected. The archive size depends on compression, not on the number of rows.

SELECT
    countIf(toMonth(started_at) = 7)  AS july,
    countIf(toMonth(started_at) = 10) AS october,
    round(october / july * 100, 1)    AS october_pct_of_july
FROM trips
WHERE started_at >= '2025-11-01' AND started_at < '2026-11-01';
