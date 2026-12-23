-- 09_where.sql
-- Phase: Analyze, block A3. Where members and casual riders start their rides.
-- Table: cyclistic.trips_clean.
--
-- Stations are used instead of coordinates: rides without a station have coordinates rounded
-- to 2 decimals (about 1 km), so they cannot be placed on a map precisely.


-- 1. Share of rides that start at a station
-- Result: members 80.4%, casual 79.7%.
-- Conclusion: the gap is only 0.7 percentage points, so rides without a station drop out of both
--   groups equally and comparing stations is fair. About 20% of rides are not covered.
SELECT
    member_casual,
    round(countIf(start_station_name IS NOT NULL) / count() * 100, 1) AS with_station_pct
FROM cyclistic.trips_clean
GROUP BY member_casual;


-- 2. Top 10 start stations of casual riders (share of casual rides with a known station)
-- Result: Navy Pier 49,967 (2.90%), DuSable Lake Shore Dr & Monroe St 28,232 (1.64%),
--   Michigan Ave & Oak St 1.20%, Millennium Park 0.99%, DuSable Lake Shore Dr & North Blvd 0.97%,
--   Shedd Aquarium 0.94%, Theater on the Lake 0.87%, Dusable Harbor 0.80%, Field Museum 0.60%,
--   Montrose Harbor 0.59%.
-- Conclusion: lakefront, museums, parks and the pier - places for leisure and tourists.
SELECT
    start_station_name,
    count() AS rides,
    round(count() / sum(count()) OVER () * 100, 2) AS pct
FROM cyclistic.trips_clean
WHERE member_casual = 'casual' AND start_station_name IS NOT NULL
GROUP BY start_station_name
ORDER BY rides DESC
LIMIT 10;


-- 3. Top 10 start stations of members
-- Result: Canal St & Madison St 22,852 (0.72%) ... Wells St & Huron St 16,999 (0.53%).
-- Conclusion: the Loop and River North business districts and streets next to the commuter
--   train stations; no single dominant station.
SELECT
    start_station_name,
    count() AS rides,
    round(count() / sum(count()) OVER () * 100, 2) AS pct
FROM cyclistic.trips_clean
WHERE member_casual = 'member' AND start_station_name IS NOT NULL
GROUP BY start_station_name
ORDER BY rides DESC
LIMIT 10;


-- 4. Concentration: share of each group's rides that start at its top 10 / top 20 stations
-- row_number() numbers stations inside each group by number of rides.
-- Result: casual top 10 = 11.5%, top 20 = 16.7%; members top 10 = 6.2%, top 20 = 11.1%.
-- Conclusion: casual riders gather at few places (their top 10 gives more than the members' top 20):
--   ten stations give about one casual ride in nine. Members are spread across the city.
SELECT
    member_casual,
    round(sumIf(rides, rn <= 10) / sum(rides) * 100, 1) AS top10_pct,
    round(sumIf(rides, rn <= 20) / sum(rides) * 100, 1) AS top20_pct
FROM
(
    SELECT
        member_casual,
        start_station_name,
        count() AS rides,
        row_number() OVER (PARTITION BY member_casual ORDER BY count() DESC) AS rn
    FROM cyclistic.trips_clean
    WHERE start_station_name IS NOT NULL
    GROUP BY member_casual, start_station_name
)
GROUP BY member_casual;


-- 5. Stations in the top 20 of both groups
-- Two lists of 20 stations: c for casual riders, m for members. INNER JOIN keeps only the stations
-- that are in both lists and puts the numbers of the two groups side by side.
-- Result: 6 of 20 - Navy Pier (1st for casual riders, 13th for members), Wells St & Concord Ln (13th, 6th),
--   Clark St & Armitage Ave (15th, 18th), Clark St & Lincoln Ave (17th, 20th), Wells St & Elm St (18th, 7th),
--   Wells St & Hubbard St (20th, 9th).
-- Conclusion: 14 of 20 top stations differ - the two groups mostly ride in different places.
--   Navy Pier is the only common station in the casual top 10.
WITH
    c AS (
        SELECT
            start_station_name,
            count() AS rides,
            row_number() OVER (ORDER BY count() DESC) AS place
        FROM cyclistic.trips_clean
        WHERE member_casual = 'casual' AND start_station_name IS NOT NULL
        GROUP BY start_station_name
        ORDER BY rides DESC
        LIMIT 20
    ),
    m AS (
        SELECT
            start_station_name,
            count() AS rides,
            row_number() OVER (ORDER BY count() DESC) AS place
        FROM cyclistic.trips_clean
        WHERE member_casual = 'member' AND start_station_name IS NOT NULL
        GROUP BY start_station_name
        ORDER BY rides DESC
        LIMIT 20
    )
SELECT
    c.start_station_name AS station,
    c.place AS casual_place,
    m.place AS member_place,
    c.rides AS casual_rides,
    m.rides AS member_rides
FROM c
INNER JOIN m ON c.start_station_name = m.start_station_name
ORDER BY casual_place;


-- 6. Stations with the highest casual share (only stations with at least 5,000 rides,
--    otherwise small stations give noisy percentages)
-- Result: Shedd Aquarium 81.8%, Field Museum 81.0%, DuSable Lake Shore Dr & Monroe St 78.4%,
--   DuSable Lake Shore Dr & Balbo Dr 76.1%, Navy Pier 75.8% (65,922 rides), Adler Planetarium 72.2%,
--   Dusable Harbor 71.7%, McCormick Place 70.9%, Millennium Park 66.7%, North Ave Beach 66.5%.
-- Conclusion: at these stations 2 of 3 to 4 of 5 riders are casual, so an ad there is seen mostly
--   by the target audience. Navy Pier combines the largest volume with a high casual share.
SELECT
    start_station_name,
    count() AS rides,
    round(countIf(member_casual = 'casual') / count() * 100, 1) AS casual_pct
FROM cyclistic.trips_clean
WHERE start_station_name IS NOT NULL
GROUP BY start_station_name
HAVING rides >= 5000
ORDER BY casual_pct DESC
LIMIT 10;
