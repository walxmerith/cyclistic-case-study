-- 08_how.sql
-- Phase: Analyze, block A2. How members and casual riders ride: duration, bike type, round trips.
-- Tables: cyclistic.trips_clean (queries 1-5), cyclistic.trips_raw (query 6).
--
-- Duration is skewed: a few very long rides pull the average up, so the median is the main metric.
-- In ClickHouse median() is approximate (reservoir sampling), so medianExact() / quantileExact() are used.


-- 1. Duration by group: average, median, 90th percentile (minutes)
-- Result: casual  - avg 18.0, median 11.1, p90 35.4 (2,161,671 rides)
--         members - avg 12.1, median  8.7, p90 23.4 (3,967,498 rides)
-- Conclusion: casual rides are about 28% longer by median (11.1 vs 8.7 min).
--   Average > median in both groups: most rides are short, the long tail pulls the average up.
--   The tail is longer for casual riders: 10% of their rides last more than 35 min (members: 23 min).
SELECT
    member_casual,
    count() AS rides,
    round(avg(ride_length_min), 1) AS avg_min,
    round(medianExact(ride_length_min), 1) AS median_min,
    round(quantileExact(0.9)(ride_length_min), 1) AS p90_min
FROM cyclistic.trips_clean
GROUP BY member_casual;


-- 2. Median duration on weekdays (weekend = 0) and at weekends (weekend = 1)
-- Result: casual 10.2 -> 12.8 min (+25%), members 8.5 -> 9.4 min (+11%).
-- Conclusion: casual rides get longer at weekends much more than member rides.
SELECT
    member_casual,
    day_of_week >= 6 AS weekend,
    round(medianExact(ride_length_min), 1) AS median_min
FROM cyclistic.trips_clean
GROUP BY member_casual, weekend
ORDER BY member_casual, weekend;


-- 3. Share of rides by duration band inside each group (%)
-- Result: members - <10 min 57.3, 10-30 min 37.3, 30-60 min 4.7, 60+ min 0.6
--         casual  - <10 min 44.9, 10-30 min 41.9, 30-60 min 9.3, 60+ min 3.8
-- Conclusion: share of rides of 30+ min - casual 13.2%, members 5.4% (2.5 times); 60+ min - 6 times.
SELECT
    member_casual,
    round(countIf(ride_length_min < 10) / count() * 100, 1) AS under_10,
    round(countIf(ride_length_min >= 10 AND ride_length_min < 30) / count() * 100, 1) AS m10_30,
    round(countIf(ride_length_min >= 30 AND ride_length_min < 60) / count() * 100, 1) AS m30_60,
    round(countIf(ride_length_min >= 60) / count() * 100, 1) AS over_60
FROM cyclistic.trips_clean
GROUP BY member_casual;


-- 4. Bike type: share inside each group and median duration
-- sum(count()) OVER (PARTITION BY member_casual) = total rides of the row's group.
-- Result: casual  - electric 75.4% (median 10.1 min), classic 24.6% (median 15.6 min)
--         members - electric 69.2% (median  8.5 min), classic 30.8% (median  9.2 min)
-- Conclusion: by share casual riders take e-bikes slightly more often (members have more e-bike rides
--   only in absolute numbers). On classic bikes casual rides are 5.5 min longer than on e-bikes;
--   for members the bike type barely changes duration.
SELECT
    member_casual,
    rideable_type,
    count() AS rides,
    round(count() / sum(count()) OVER (PARTITION BY member_casual) * 100, 1) AS pct,
    round(medianExact(ride_length_min), 1) AS median_min
FROM cyclistic.trips_clean
GROUP BY member_casual, rideable_type
ORDER BY member_casual, rideable_type;


-- 5. Round trips: start and end at the same station (only rides with both stations known)
-- Result: casual 7.4% of 1,429,776 rides, members 2.2% of 2,708,823 rides (3.3 times).
-- Limitation: rides without stations (e-bikes parked outside stations) are not covered.
SELECT
    member_casual,
    count() AS rides_with_stations,
    round(countIf(start_station_name = end_station_name) / count() * 100, 1) AS round_trip_pct
FROM cyclistic.trips_clean
WHERE start_station_name IS NOT NULL AND end_station_name IS NOT NULL
GROUP BY member_casual;


-- 6. False starts (rides shorter than 60 seconds) in the raw table
-- Result: classic bikes 0% for both groups; e-bikes - casual 4.31%, members 3.05% (1.4 times).
-- Divvy states that trips below 60 seconds were removed (divvybikes.com/system-data).
-- The data shows this filter worked only for classic bikes.
SELECT
    member_casual,
    rideable_type,
    round(countIf(dateDiff('millisecond', started_at, ended_at) < 60000) / count() * 100, 2) AS false_start_pct
FROM cyclistic.trips_raw
GROUP BY member_casual, rideable_type
ORDER BY member_casual, rideable_type;
