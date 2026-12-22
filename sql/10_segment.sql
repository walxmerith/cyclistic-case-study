-- 10_segment.sql
-- Phase: Analyze, block A4. The "future members" segment: casual rides that look like commuting.
-- Hypothesis H3: part of casual riders already ride like members.
--
-- We see rides, not people, so the segment is defined on rides. A ride looks like commuting if:
--   - it is on a weekday (A1: members ride mostly on weekdays);
--   - it starts at 7-9 a.m. or 4-6 p.m. (A1: member peaks at 8:00 and 17:00);
--   - it lasts 20 minutes or less (A2: 90% of member rides are shorter than 23 minutes).
-- This is an approximation: a tourist can also ride at 8 a.m.


-- 0. View with the segment flag: the rule lives in one place
CREATE VIEW cyclistic.trips_seg AS
SELECT
    *,
    (day_of_week <= 5 AND start_hour IN (7, 8, 9, 16, 17, 18) AND ride_length_min <= 20) AS is_commute
FROM cyclistic.trips_clean;


-- 1. Share of commute-like rides in each group
-- Result: casual 438,220 of 2,161,671 rides (20.3%); members 1,326,580 of 3,967,498 (33.4%).
-- Conclusion: one casual ride in five looks like commuting. Even for members it is only one in three
--   (the rule is strict), so casual riders reach 61% of the member level.
SELECT
    member_casual,
    count() AS rides,
    countIf(is_commute) AS commute_like,
    round(commute_like / rides * 100, 1) AS commute_pct
FROM cyclistic.trips_seg
GROUP BY member_casual;


-- 2. Casual riders by month
-- Result: highest share in January (29.8%, but only 7,120 rides);
--   most rides in July (67,357, share 19.5%). April: 31,944 rides, share 25.2%.
-- Conclusion: in winter there are far fewer leisure rides, so the share rises while the volume
--   is tiny. Share and count peak in different months.
SELECT
    ride_month,
    count() AS casual_rides,
    countIf(is_commute) AS commute_like,
    round(commute_like / casual_rides * 100, 1) AS commute_pct
FROM cyclistic.trips_seg
WHERE member_casual = 'casual'
GROUP BY ride_month
ORDER BY ride_month;


-- 3. Casual rides in winter vs summer
-- multiIf works like nested IF: winter = Dec-Feb, summer = Jun-Aug, other months = other.
-- Result: winter - median 7.7 min, 73.8% on weekdays, 28.2% commute-like (91,035 rides);
--         summer - median 12.0 min, 61.8% on weekdays, 18.9% commute-like (978,197 rides).
-- Conclusion: winter casual rides look like member rides: short, on weekdays, at rush hours.
--   There are fewer tourists in winter, so these are probably locals (no rider ID to check it).
SELECT
    multiIf(toMonth(ride_month) IN (12, 1, 2), 'winter', toMonth(ride_month) IN (6, 7, 8), 'summer', 'other') AS season,
    count() AS rides,
    round(medianExact(ride_length_min), 1) AS median_min,
    round(countIf(day_of_week <= 5) / count() * 100, 1) AS weekday_pct,
    round(countIf(is_commute) / count() * 100, 1) AS commute_pct
FROM cyclistic.trips_seg
WHERE member_casual = 'casual'
GROUP BY season
ORDER BY season;


-- 4. Where commute-like casual rides start
-- Result: Navy Pier 4,502, Wells St & Hubbard St 2,616, Canal St & Madison St 2,566,
--   DuSable Lake Shore Dr & Monroe St 2,313, Clinton St & Washington Blvd 2 (2,299),
--   Kingsbury St & Kinzie St 1 (2,197), Wells St & Huron St 2,140, Wells St & Elm St 2,120,
--   Michigan Ave & Oak St 2,116, Clinton St & Madison St 2,099.
-- Conclusion: 8 of these 10 stations are in the members' top 20 (A3): seven in or near the business
--   district, plus Navy Pier. Commuting casual riders use the same popular stations as members.
SELECT
    start_station_name,
    count() AS rides
FROM cyclistic.trips_seg
WHERE member_casual = 'casual' AND is_commute AND start_station_name IS NOT NULL
GROUP BY start_station_name
ORDER BY rides DESC
LIMIT 10;
