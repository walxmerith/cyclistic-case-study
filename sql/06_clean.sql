-- 06_clean.sql
-- Phase: Process, block C3. Build the clean table from the raw one.
-- trips_raw stays untouched; if the cleaning has a mistake, trips_clean is dropped and rebuilt.
-- Cleaning rules and their reasons: docs/03_process.md


-- 1. Clean table
-- Rules:
--   1) duplicate ride_id -> keep one copy                    (LIMIT 1 BY ride_id)
--   2) ride started outside 2025-11-01 .. 2026-10-31        (WHERE on started_at)
--   3) duration <= 0 (clock change on 2 Nov 2025)           (covered by rule 4)
--   4) duration < 60 sec, measured in milliseconds          (false starts)
--   5) duration > 24 hours                                  (unreturned bikes)
--   6) no end coordinates                                   (unreturned bikes)
--   7) rides without a station are KEPT (normal for e-bikes)
-- New columns:
--   ride_length_min - ride duration in minutes (ride_length from the case packet)
--   day_of_week     - 1 = Monday ... 7 = Sunday (ISO). NOTE: Excel WEEKDAY used in the case packet
--                     starts with 1 = Sunday.
--   start_hour      - hour of the start, 0-23
--   ride_month      - first day of the ride's month
-- Result: 6,129,169 rows, built in 10.4 sec.
CREATE TABLE cyclistic.trips_clean
ENGINE = MergeTree
ORDER BY started_at
AS
SELECT
    ride_id, rideable_type, started_at, ended_at,
    start_station_name, start_station_id, end_station_name, end_station_id,
    start_lat, start_lng, end_lat, end_lng,
    member_casual,
    round(dateDiff('millisecond', started_at, ended_at) / 60000, 2) AS ride_length_min,
    toDayOfWeek(started_at)     AS day_of_week,
    toHour(started_at)          AS start_hour,
    toStartOfMonth(started_at)  AS ride_month
FROM cyclistic.trips_raw
WHERE started_at >= '2025-11-01' AND started_at < '2026-11-01'
  AND dateDiff('millisecond', started_at, ended_at) >= 60000
  AND dateDiff('millisecond', started_at, ended_at) <= 86400000
  AND end_lat IS NOT NULL
LIMIT 1 BY ride_id;


-- 2. How many rows are left and removed
-- Result: 6,129,169 left, 165,282 removed (2.63%).
SELECT
    count()                                          AS clean_rows,
    6294451 - count()                                AS removed,
    round((6294451 - count()) / 6294451 * 100, 2)    AS removed_pct
FROM cyclistic.trips_clean;


-- 3. Verify every rule worked
-- Result: min_len 1, max_len 1439.72 (24 h = 1440 min),
--   first_ride 2025-11-01 00:00:08, last_ride 2026-10-31 23:59:45,
--   ids_unique 1 (no duplicates), no_end_coords 0.
SELECT
    min(ride_length_min)            AS min_len,
    max(ride_length_min)            AS max_len,
    min(started_at)                 AS first_ride,
    max(started_at)                 AS last_ride,
    uniqExact(ride_id) = count()    AS ids_unique,
    countIf(end_lat IS NULL)        AS no_end_coords
FROM cyclistic.trips_clean;


-- 4. Rides by rider type after cleaning
-- Result: member 3,967,498 (64.7%), casual 2,161,671 (35.3%).
-- Before cleaning: member 64.4%, casual 35.6%.
-- Cleaning removed 3.5% of casual rides and 2.2% of member rides, almost all of it
--   false starts on e-bikes: casual riders return the bike right away more often. To explore in A2.
-- sum(count()) OVER () is a window function: the total over all result rows,
--   without collapsing them, so each group can be divided by the total.
SELECT
    member_casual,
    count() AS rides,
    round(count() / sum(count()) OVER () * 100, 1) AS pct
FROM cyclistic.trips_clean
GROUP BY member_casual;
