-- 13_presentation.sql
-- Phase: Share, block S2. Extra numbers and checks for the presentation.
-- Source: cyclistic.trips_seg (see 10_segment.sql).
--
-- Why a separate file: while preparing the slides I checked the weak spots of my own conclusions.
-- Two of the checks changed the recommendations (queries 1 and 2).


-- 1. Are commute-like casual rides really about commuting? Morning vs evening
-- Result: casual 438,220 rides, 70.4% in the evening; members 1,326,580 rides, 59.7% in the evening.
-- Conclusion: for casual riders the segment leans to the evening, so part of it can be
--   an after-work ride for pleasure. This goes to the limitations, and the pilot has to check it.
SELECT
    member_casual,
    count() AS commute_like,
    round(countIf(start_hour >= 16) / count() * 100, 1) AS evening_pct
FROM cyclistic.trips_seg
WHERE is_commute
GROUP BY member_casual;


-- 2. Can we reach these riders with ads at a few stations?
-- row_number() gives each station its place by rides, sumIf adds up only the first ten.
-- Result: 1,613 start stations, 350,402 rides with a known start station, the top 10 give 7.1%.
-- Conclusion: the riders are spread all over the city. Station ads cannot be the main channel,
--   it is better to show the offer in the app.
SELECT
    count() AS stations,
    sum(rides) AS rides_with_station,
    round(sumIf(rides, place <= 10) / sum(rides) * 100, 1) AS top10_pct
FROM
(
    SELECT
        start_station_name,
        count() AS rides,
        row_number() OVER (ORDER BY count() DESC) AS place
    FROM cyclistic.trips_seg
    WHERE member_casual = 'casual' AND is_commute AND start_station_name IS NOT NULL
    GROUP BY start_station_name
);


-- 3. Is the break-even stable? Calculate the saving for every ride, not only for the median one
-- Prices since 11 March 2026 (docs/04_analyze.md, A5). ceil() rounds minutes up, as Divvy does.
-- Members: classic is free up to 45 minutes; e-bike $0.20 per minute, a 31-45 minute ride costs $6 at most.
-- Result: 438,220 rides, casual pays $4.75 on average, a member $1.53, saving $3.22, break-even 45 rides.
-- Conclusion: the median ride gave 46, all rides together give 45. The number is stable.
SELECT
    count() AS rides,
    round(avg(casual_price), 2) AS casual_pays,
    round(avg(member_price), 2) AS member_pays,
    round(avg(casual_price - member_price), 2) AS saving,
    ceil(143.9 / avg(casual_price - member_price)) AS break_even_rides
FROM
(
    SELECT
        ceil(ride_length_min) AS minutes,
        rideable_type = 'electric_bike' AS is_ebike,
        1 + minutes * if(is_ebike, 0.44, 0.20) AS casual_price,
        multiIf(
            is_ebike AND minutes > 30 AND minutes <= 45, least(minutes * 0.20, 6),
            is_ebike, minutes * 0.20,
            greatest(minutes - 45, 0) * 0.20
        ) AS member_price
    FROM cyclistic.trips_seg
    WHERE member_casual = 'casual' AND is_commute
);


-- 4. How similar are the two groups by ride length? Overlap of the distributions
-- Rides are grouped into 1-minute bins (60 = an hour or more). In every bin I take the smaller
-- of the two shares and add them up: 100% means identical groups, 0% means nothing in common.
-- Result: 87.4%.
-- Conclusion: the groups differ in when and where they ride much more than in how long they ride.
WITH
    (SELECT count() FROM cyclistic.trips_seg WHERE member_casual = 'casual') AS casual_total,
    (SELECT count() FROM cyclistic.trips_seg WHERE member_casual = 'member') AS member_total
SELECT round(sum(least(casual_share, member_share)) * 100, 1) AS overlap_pct
FROM
(
    SELECT
        least(floor(ride_length_min), 60) AS minute_bin,
        countIf(member_casual = 'casual') / casual_total AS casual_share,
        countIf(member_casual = 'member') / member_total AS member_share
    FROM cyclistic.trips_seg
    GROUP BY minute_bin
);


-- 5. The task statement (docs/01_ask.md) also planned a "not a round trip" condition for the segment.
-- The rule in 10_segment.sql does not have it. How much would it change?
-- Result: 9,601 of 438,220 rides (2.2%) start and end at the same station; without them the share is 19.8%.
-- Conclusion: the condition changes almost nothing, so the simpler rule with three conditions stays.
SELECT
    countIf(is_commute) AS commute_like,
    countIf(is_commute AND start_station_name = end_station_name) AS round_trips,
    round(round_trips / commute_like * 100, 1) AS round_trip_pct,
    round((commute_like - round_trips) / count() * 100, 1) AS share_without_them
FROM cyclistic.trips_seg
WHERE member_casual = 'casual';


-- 6. Split stations. At five intersections there are two docks 13-63 meters apart, and during the year
-- the operator added numbers to their names: "Kingsbury St & Kinzie St 1" and "Kingsbury St & Kinzie St 2".
-- In the data they are different stations, and 09_where.sql counts them separately.
-- Do the conclusions change if such a pair is one station?
-- replaceRegexpOne cuts the number off at the end of the name: \\1 keeps the word before it (St or Blvd).
-- Result, all rides:      the top 10 give casual 11.6% (separately 11.5%), members 7.4% (separately 6.2%);
--                         the members' first place is Kingsbury St & Kinzie St, 1.26%.
-- Result, is_commute = 1: the top 10 give casual 8.1% (separately 7.1%).
-- Conclusion: the numbers move a little, the conclusions stay the same.
SELECT
    member_casual,
    round(sumIf(rides, place <= 10) / sum(rides) * 100, 1) AS top10_pct,
    argMax(station, rides) AS top_station,
    round(max(rides) / sum(rides) * 100, 2) AS top_station_pct
FROM
(
    SELECT
        member_casual,
        replaceRegexpOne(start_station_name, '(St|Blvd) [12]$', '\\1') AS station,
        count() AS rides,
        row_number() OVER (PARTITION BY member_casual ORDER BY count() DESC) AS place
    FROM cyclistic.trips_seg
    WHERE start_station_name IS NOT NULL
    -- AND is_commute            -- uncomment to check only commute-like rides
    GROUP BY member_casual, station
)
GROUP BY member_casual;
