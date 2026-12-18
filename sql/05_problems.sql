-- 05_problems.sql
-- Phase: Process, block C2. Count the data problems before cleaning. Nothing is deleted here.
-- Table: cyclistic.trips_raw (see 04_load.sql).
-- New functions:
--   dateDiff('second', a, b)      - difference between two dates in seconds (ride duration)
--   dateDiff('millisecond', a, b) - the same in milliseconds
--   x IS NULL                     - the value is missing
--   86400 seconds = 24 hours


-- 1. Duration problems in one pass
-- Result: non_positive 29, under_1_min 159,035, over_24h 5,155, max_hours 26.0
SELECT
    countIf(dateDiff('second', started_at, ended_at) <= 0)     AS non_positive,
    countIf(dateDiff('second', started_at, ended_at) < 60)     AS under_1_min,
    countIf(dateDiff('second', started_at, ended_at) > 86400)  AS over_24h,
    max(dateDiff('second', started_at, ended_at)) / 3600       AS max_hours
FROM cyclistic.trips_raw;


-- 2. When did the negative rides happen?
-- Result: all on 2 November 2025, around 1-2 a.m.
-- Explanation: that night US clocks went back from 2:00 to 1:00, so the hour 1:00-2:00 happened twice.
--   A ride taken at 1:50 (first time) and returned at 1:10 (second time) ends "before" it starts.
--   The CSV stores local time without a time zone, so the data cannot tell the two hours apart.
-- Decision: remove these 29 rides.
SELECT started_at, ended_at, rideable_type, member_casual
FROM cyclistic.trips_raw
WHERE ended_at <= started_at
ORDER BY started_at
LIMIT 10;


-- 3. Rides shorter than 1 minute, by bike type
-- Result: classic 12, electric 159,023.
-- Finding: Divvy says it removes rides under 60 seconds (false starts), but in practice
--   it does so only for classic bikes. We remove them ourselves so the rule is the same for all bikes.
-- My first reading was "2-2.5 times more on e-bikes": wrong, it is 159,023 against 12.
SELECT
    rideable_type,
    countIf(dateDiff('second', started_at, ended_at) < 60) AS under_1_min,
    count() AS rides
FROM cyclistic.trips_raw
GROUP BY rideable_type;


-- 4. Seconds vs milliseconds
-- Result: by_seconds 159,035, by_milliseconds 159,672 (637 more).
-- Why: dateDiff('second') counts how many times the second on the clock changed, not the exact time.
--   A ride from 10:00:00.9 to 10:01:00.5 lasts 59.6 sec, but the second changes 60 times,
--   so the second-based count misses it.
-- Decision: durations for cleaning are computed in milliseconds.
SELECT
    countIf(dateDiff('second', started_at, ended_at) < 60)          AS by_seconds,
    countIf(dateDiff('millisecond', started_at, ended_at) < 60000)  AS by_milliseconds
FROM cyclistic.trips_raw;


-- 5. Rides longer than 24 hours and missing end coordinates
-- Result: classic - no_end_coords 5,303, over_24h 5,155, both 4,984; electric - all zeros.
-- Findings:
-- * 97% of rides longer than a day have no end coordinates: the bike was not returned
--   (lost, stolen or left). The ride stays open until the system closes it at about 25-26 hours,
--   which is why the maximum is 26 hours.
-- * Only classic bikes: a classic bike can be returned only to a dock, otherwise the ride does not close.
--   An e-bike can be locked anywhere, so its ride closes right away.
-- Decision (mine): remove rides longer than 24 hours and rides without end coordinates.
--   Our question is how people ride, not what happens to lost or stolen bikes.
SELECT
    rideable_type,
    countIf(end_lat IS NULL) AS no_end_coords,
    countIf(dateDiff('second', started_at, ended_at) > 86400) AS over_24h,
    countIf(end_lat IS NULL AND dateDiff('second', started_at, ended_at) > 86400) AS both
FROM cyclistic.trips_raw
GROUP BY rideable_type;


-- 6. Missing stations and rounded coordinates
-- Result: classic - 0 rides without a start station; electric - 1,301,806 without a start station,
--   and all 1,301,806 of them have coordinates with no more than 2 decimals.
-- How the check works: if rounding a number to 2 decimals does not change it,
--   it had no more than 2 decimals (41.94 -> 41.94), otherwise it was precise (41.92694 -> 41.93).
-- Findings:
-- * Only e-bikes can start or end outside a station: classic bikes need a dock.
-- * When there is no station, coordinates are always rounded to about 1 km (100%).
--   The hypothesis from 02_duplicates.sql is confirmed.
-- Decision: keep these rides (they are about a third of e-bike rides); use them for time and
--   duration analysis, but build maps only from stations.
SELECT
    rideable_type,
    count() AS rides,
    countIf(start_station_name IS NULL) AS no_start_station,
    countIf(start_station_name IS NULL AND round(start_lat, 2) = start_lat) AS no_station_rounded
FROM cyclistic.trips_raw
GROUP BY rideable_type;
