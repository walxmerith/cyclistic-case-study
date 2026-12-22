-- 14_distance_routes.sql
-- Phase: Analyze, blocks A2 and A3. Straight-line distance and popular routes:
-- two metrics that were planned in docs/01_ask.md.
--
-- All queries use rides with two known and different stations: 3,973,388 of 6,129,169.
--   - without a station the coordinates are rounded to about 1 km, too rough for a median of 1.7 km;
--   - round trips have a distance close to zero.
-- geoDistance(lon1, lat1, lon2, lat2) returns meters in a straight line, so the real path is longer.


-- 1. Do casual riders ride farther?
-- Result: median 1.79 km (casual) and 1.63 km (members), +10%; mean 2.39 and 2.24 km, +7%.
--         Median time on the same rides: 11.8 and 8.6 min, +36%.
-- Conclusion: only a little farther. Time grows much more than distance, so casual riders are slower.
SELECT
    member_casual,
    count() AS rides,
    round(medianExact(geoDistance(start_lng, start_lat, end_lng, end_lat)) / 1000, 2) AS median_km,
    round(avg(geoDistance(start_lng, start_lat, end_lng, end_lat)) / 1000, 2) AS avg_km,
    round(medianExact(ride_length_min), 1) AS median_min
FROM cyclistic.trips_clean
WHERE start_station_name IS NOT NULL
  AND end_station_name IS NOT NULL
  AND start_station_name != end_station_name
GROUP BY member_casual
ORDER BY member_casual;


-- 2. Distance, time and speed on the same rides, separately for each bike type
-- (e-bikes are faster, and casual riders take them more often).
-- Result: classic bike: casual 1.74 km, 15.3 min, 8.2 km/h; members 1.42 km, 9.1 min, 10.3 km/h.
--         e-bike:       casual 1.82 km, 10.3 min, 12.1 km/h; members 1.82 km, 8.3 min, 14.2 km/h.
-- Conclusion: on an e-bike both groups cover the same distance, casual riders just need more time.
--   The data does not show why: a slower pace, stops or a detour all look the same here.
SELECT
    rideable_type,
    member_casual,
    count() AS rides,
    round(medianExact(geoDistance(start_lng, start_lat, end_lng, end_lat)) / 1000, 2) AS median_km,
    round(medianExact(ride_length_min), 1) AS median_min,
    round(medianExact(geoDistance(start_lng, start_lat, end_lng, end_lat) / 1000 / (ride_length_min / 60)), 1) AS median_kmh
FROM cyclistic.trips_clean
WHERE start_station_name IS NOT NULL
  AND end_station_name IS NOT NULL
  AND start_station_name != end_station_name
GROUP BY rideable_type, member_casual
ORDER BY rideable_type, member_casual;


-- 3. Top 5 routes of each group and how far from the center they start
-- The center is State St & Madison St, the zero point of Chicago street numbers.
-- LIMIT 5 BY keeps five rows per group; in PostgreSQL or BigQuery use ROW_NUMBER().
-- Result, casual:  DuSable Lake Shore Dr & Monroe St -> Navy Pier 4,158; back 2,270;
--                  Shedd Aquarium -> Navy Pier 1,828; Navy Pier -> Millennium Park 1,774;
--                  Navy Pier -> Theater on the Lake 1,751. All start within 2 km of the center.
-- Result, members: Ellis Ave & 60th St -> Ellis Ave & 55th St 2,915; back 2,839;
--                  Ellis Ave & 60th St -> University Ave & 57th St 2,365; back 2,273;
--                  Blackstone Ave & 59th St -> University Ave & 57th St 1,536.
--                  All start 10-11 km south of the center.
-- Conclusion: casual routes confirm the stations from 09_where.sql. The top member routes are a surprise:
--   they are around the University of Chicago, not in the business district.
SELECT
    member_casual,
    start_station_name,
    end_station_name,
    count() AS rides,
    round(geoDistance(medianExact(start_lng), medianExact(start_lat), -87.6278, 41.8819) / 1000, 1) AS km_from_center
FROM cyclistic.trips_clean
WHERE start_station_name IS NOT NULL
  AND end_station_name IS NOT NULL
  AND start_station_name != end_station_name
GROUP BY member_casual, start_station_name, end_station_name
ORDER BY member_casual, rides DESC
LIMIT 5 BY member_casual;


-- 4. Is the finding from 09_where.sql still true: are the top member stations in the center?
-- Result: all ten are 1.0-3.4 km from the center; University Ave & 57th St (10.3 km) is number 11.
-- Conclusion: yes. Popular stations and popular routes answer different questions.
SELECT
    start_station_name,
    count() AS rides,
    round(geoDistance(medianExact(start_lng), medianExact(start_lat), -87.6278, 41.8819) / 1000, 1) AS km_from_center
FROM cyclistic.trips_clean
WHERE member_casual = 'member'
  AND start_station_name IS NOT NULL
GROUP BY start_station_name
ORDER BY rides DESC
LIMIT 11;


-- 5. Why are the top routes not in the center? Where members ride from two stations
-- Result: Canal St & Madison St: 555 destinations, the most popular one gets 5.0% of rides.
--         Ellis Ave & 60th St:   108 destinations, the most popular one gets 28.6% of rides.
-- Conclusion: from the center people leave in all directions, on campus they ride between the same few stations.
SELECT
    start_station_name,
    sum(rides) AS all_rides,
    count() AS destinations,
    argMax(end_station_name, rides) AS top_destination,
    round(max(rides) / sum(rides) * 100, 1) AS top_destination_pct
FROM
(
    SELECT
        start_station_name,
        end_station_name,
        count() AS rides
    FROM cyclistic.trips_clean
    WHERE member_casual = 'member'
      AND start_station_name IN ('Canal St & Madison St', 'Ellis Ave & 60th St')
      AND end_station_name IS NOT NULL
      AND start_station_name != end_station_name
    GROUP BY start_station_name, end_station_name
)
GROUP BY start_station_name
ORDER BY all_rides DESC;


-- 6. Who rides on the five campus routes? Check: do they empty out during the summer break?
-- Result: June-August gives 6.4% of rides on the five routes (766 of 11,928) and 36.2% of all other member rides.
-- Conclusion: it looks like students and staff of the university. The data has no names, so this is an assumption.
SELECT
    (start_station_name, end_station_name) IN (
        ('Ellis Ave & 60th St', 'Ellis Ave & 55th St'),
        ('Ellis Ave & 55th St', 'Ellis Ave & 60th St'),
        ('Ellis Ave & 60th St', 'University Ave & 57th St'),
        ('University Ave & 57th St', 'Ellis Ave & 60th St'),
        ('Blackstone Ave & 59th St', 'University Ave & 57th St')
    ) AS is_campus_route,
    count() AS rides,
    countIf(toMonth(started_at) IN (6, 7, 8)) AS summer_rides,
    round(summer_rides / rides * 100, 1) AS summer_pct
FROM cyclistic.trips_clean
WHERE member_casual = 'member'
  AND start_station_name IS NOT NULL
  AND end_station_name IS NOT NULL
  AND start_station_name != end_station_name
GROUP BY is_campus_route
ORDER BY is_campus_route DESC;


-- 7. Are popular routes a good channel for ads?
-- Result: the top 5 routes give 0.89% of casual rides (of 190,926 routes) and 0.45% of member rides (of 244,614).
-- Conclusion: no. Rides are spread over too many routes, the app reaches more people.
SELECT
    member_casual,
    count() AS routes,
    sum(rides) AS all_rides,
    round(sumIf(rides, place <= 5) / sum(rides) * 100, 2) AS top5_pct
FROM
(
    SELECT
        member_casual,
        count() AS rides,
        row_number() OVER (PARTITION BY member_casual ORDER BY count() DESC) AS place
    FROM cyclistic.trips_clean
    WHERE start_station_name IS NOT NULL
      AND end_station_name IS NOT NULL
      AND start_station_name != end_station_name
    GROUP BY member_casual, start_station_name, end_station_name
)
GROUP BY member_casual
ORDER BY member_casual;
