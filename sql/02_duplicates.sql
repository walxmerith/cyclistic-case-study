-- 02_duplicates.sql
-- Phase: Prepare. Integrity check: is ride_id unique?
-- ride_id is the trip's unique number. If one number appears twice, the same trip
-- is counted twice in every metric.
-- Uses the view `trips` from 01_explore.sql (it must include _file).

-- Hypothesis before running: duplicates appear only where two neighbouring files
-- use different split rules. The April 2026 file is split by ride START date,
-- the May 2026 file by ride END date, so a ride that starts on 30 April and ends
-- on 1 May lands in both files.


-- 1. Examples of ride_id that appear more than once
-- Result: each shown ride_id appears exactly 2 times.
-- Notes:
-- * HAVING filters groups AFTER grouping, WHERE filters rows BEFORE grouping.
-- * LIMIT only limits the output, not the work: ClickHouse still read all 6.29 million rows.
-- * Without ORDER BY the 10 rows are arbitrary.

SELECT ride_id, count() AS cnt
FROM trips
GROUP BY ride_id
HAVING count() > 1
LIMIT 10;


-- 2. How many ride_id are duplicated
-- Result: 35.
-- Lesson: my first attempt returned 10 because LIMIT 10 was left inside the CTE.
--   If a result equals the LIMIT value exactly, the output was probably cut.

WITH dups AS (
    SELECT ride_id, count() AS cnt
    FROM trips
    GROUP BY ride_id
    HAVING count() > 1
)
SELECT count() FROM dups;


-- 3. In which files the duplicates are
-- Result: 202604 - 35 rows, 202605 - 35 rows. No duplicates on other month boundaries.
-- Conclusion: hypothesis confirmed.
-- Note: Processed 12.59 million rows, twice the table. The subquery in IN (...) is a
--   separate full pass over the data, so this query took 8 sec instead of 5.

SELECT _file, count() AS rows
FROM trips
WHERE ride_id IN (
    SELECT ride_id
    FROM trips
    GROUP BY ride_id
    HAVING count() > 1
)
GROUP BY _file
ORDER BY _file;


-- 4. One duplicate in full
-- Result: two rows, identical in every column except _file.
--   Started 2026-04-30 23:46, ended 2026-05-01 00:04: exactly a ride across midnight.
-- Side finding: the start has no station (NULL) and its coordinates are rounded
--   (41.9, -87.63), while the end at a station has precise ones (41.92694, -87.64148).
--   To check in Process: are coordinates always rounded when there is no station?

SELECT *
FROM trips
WHERE ride_id = '03C5375398BE0649';


-- 5. Proof that ALL duplicate pairs are identical, not just one
-- Result: all_rows = 70, unique_rows = 35. Every pair collapses into one row,
--   so all 35 pairs are exact copies.
-- Note: aggregate functions accept at most 8 arguments when some columns can be NULL,
--   so the 13 columns are packed into one tuple.

SELECT
    count() AS all_rows,
    uniqExact(tuple(
        ride_id, rideable_type, started_at, ended_at,
        start_station_name, start_station_id, end_station_name, end_station_id,
        start_lat, start_lng, end_lat, end_lng, member_casual
    )) AS unique_rows
FROM trips
WHERE ride_id IN (
    SELECT ride_id
    FROM trips
    GROUP BY ride_id
    HAVING count() > 1
);


-- Decision for the cleaning step (Process):
-- keep one copy of each duplicated ride, remove the second one (35 rows).
-- Removing them is safe because the copies are identical.
