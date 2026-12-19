-- 12_marts.sql
-- Phase: Share, block S1. Data marts for the Power BI dashboard.
-- Source: cyclistic.trips_seg (see 10_segment.sql). Output: data/powerbi/*.csv.
--
-- Why marts instead of 6 million raw rows:
--   - a .pbix with all rides could exceed GitHub's 100 MB file limit;
--   - a dashboard on pre-aggregated tables is fast;
--   - in companies BI tools usually read prepared marts, not raw data.
-- Each mart is grouped exactly for the charts it feeds. Checks: the sum of rides in
-- mart_rides and mart_duration is 6,129,169; in mart_stations 4,913,064 (rides with a start station).


-- 1. mart_rides: rides by month, weekday, hour, rider type, bike type and segment (9,503 rows)
SELECT
    ride_month, day_of_week, start_hour, member_casual, rideable_type, is_commute,
    count() AS rides,
    round(sum(ride_length_min), 2) AS total_minutes
FROM cyclistic.trips_seg
GROUP BY ride_month, day_of_week, start_hour, member_casual, rideable_type, is_commute
ORDER BY ride_month, day_of_week, start_hour
INTO OUTFILE '/mnt/c/Users/Admin/Documents/GitHub/cyclistic-case-study/data/powerbi/mart_rides.csv'
FORMAT CSVWithNames;


-- 2. mart_duration: ride length distribution in 1-minute bins, 60 = 60 minutes or more (240 rows)
SELECT
    member_casual, rideable_type,
    least(toUInt16(floor(ride_length_min)), 60) AS minute_bin,
    count() AS rides
FROM cyclistic.trips_seg
GROUP BY member_casual, rideable_type, minute_bin
ORDER BY member_casual, rideable_type, minute_bin
INTO OUTFILE '/mnt/c/Users/Admin/Documents/GitHub/cyclistic-case-study/data/powerbi/mart_duration.csv'
FORMAT CSVWithNames;


-- 3. mart_medians: medians cannot be combined from parts, so they are calculated in advance (6 rows)
SELECT * FROM
(
    SELECT member_casual, 'all' AS rideable_type, count() AS rides,
           round(medianExact(ride_length_min), 1) AS median_min
    FROM cyclistic.trips_seg
    GROUP BY member_casual
    UNION ALL
    SELECT member_casual, toString(rideable_type) AS rideable_type, count() AS rides,
           round(medianExact(ride_length_min), 1) AS median_min
    FROM cyclistic.trips_seg
    GROUP BY member_casual, rideable_type
)
ORDER BY member_casual, rideable_type
INTO OUTFILE '/mnt/c/Users/Admin/Documents/GitHub/cyclistic-case-study/data/powerbi/mart_medians.csv'
FORMAT CSVWithNames;


-- 4. mart_stations: rides by start station, rider type and segment (6,883 rows)
SELECT
    start_station_name, member_casual, is_commute,
    count() AS rides
FROM cyclistic.trips_seg
WHERE start_station_name IS NOT NULL
GROUP BY start_station_name, member_casual, is_commute
ORDER BY rides DESC
INTO OUTFILE '/mnt/c/Users/Admin/Documents/GitHub/cyclistic-case-study/data/powerbi/mart_stations.csv'
FORMAT CSVWithNames;
