-- 15_act.sql
-- Phase: Act. Numbers behind the three recommendations in docs/06_act.md.
-- Source: cyclistic.trips_seg, the view from 10_segment.sql. "Commute-like" means a weekday ride
-- that starts at 7-9 a.m. or 4-6 p.m. and lasts 20 minutes or less.


-- 1. Who makes the commute-like rides, month by month?
-- If casual riders start buying the membership, their share here should go down.
-- This is the baseline to compare with after the launch.
-- Result: casual riders make 24.8% of commute-like rides in the year (438,220 of 1,764,800);
--   the lowest share is in January (14.3%), the highest in July (29.1%); April 21.8%, May 25.6%.
-- Conclusion: the share depends on the season, so compare a month only with the same month a year earlier.
-- WITH TOTALS adds one more row with the whole year. ClickHouse prints 1970-01-01 there instead of a month.
SELECT
    ride_month,
    countIf(member_casual = 'casual') AS casual_rides,
    count() AS commute_like_rides,
    round(casual_rides / commute_like_rides * 100, 1) AS casual_pct
FROM cyclistic.trips_seg
WHERE is_commute
GROUP BY ride_month
WITH TOTALS
ORDER BY ride_month;


-- 2. Why start in April?
-- Result: 18,301 commute-like casual rides in March and 31,944 in April, 1.7 times more.
--   April-October gives 373,607 of 438,220 rides, 85.3% of the year.
-- Conclusion: in April the number of such rides jumps, and almost the whole season is still ahead.
SELECT
    countIf(toMonth(started_at) = 3) AS march,
    countIf(toMonth(started_at) = 4) AS april,
    round(april / march, 1) AS growth,
    countIf(toMonth(started_at) BETWEEN 4 AND 10) AS april_october,
    count() AS whole_year,
    round(april_october / whole_year * 100, 1) AS april_october_pct
FROM cyclistic.trips_seg
WHERE is_commute
  AND member_casual = 'casual';


-- 3. How often must a person ride to pay off the membership within one season (until October 31)?
-- 46 rides are needed (11_economics.sql).
-- Result: buying on April 1 leaves 30.6 weeks, 1.5 rides a week or 7 rides a month;
--         buying on July 1 leaves 17.6 weeks, 2.6 rides a week.
-- Conclusion: the later the offer, the harder it is to pay it off in the same season.
SELECT
    start_day,
    round(dateDiff('day', start_day, toDate('2027-11-01')) / 7, 1) AS weeks_left,
    round(46 / (dateDiff('day', start_day, toDate('2027-11-01')) / 7), 1) AS rides_a_week,
    ceil(46 / dateDiff('month', start_day, toDate('2027-11-01'))) AS rides_a_month
FROM
(
    SELECT arrayJoin([toDate('2027-04-01'), toDate('2027-07-01')]) AS start_day
);


-- 4. Will there be enough people for the pilot? The data has rides, not people, so only the ceiling is known:
-- all April rides divided by 7 rides per person.
-- Result: at most 4,563 people, while the pilot needs 2 x 3,826 = 7,652 (growth from 2% to 3%)
--   or 2 x 1,141 = 2,282 (growth from 2% to 4%), see docs/05_share.md.
-- Conclusion: probably not enough. Count the people by customer ID before the launch;
--   if there are few, lower the threshold or look for a bigger effect.
SELECT
    count() AS april_rides,
    floor(april_rides / 7) AS people_at_most
FROM cyclistic.trips_seg
WHERE is_commute
  AND member_casual = 'casual'
  AND toMonth(started_at) = 4;


-- 5. Who could be next: casual riders at weekends
-- Prices from 11_economics.sql: casual $1 + $0.20 (classic) or $0.44 (e-bike) per minute;
-- members $0 for the first 45 minutes on a classic bike, $0.20 per minute on an e-bike. Minutes are rounded up.
-- Result: 813,384 weekend rides (220,269 classic, 593,115 e-bike), almost twice as many as commute-like ones.
--   A median ride pays off the membership after 32 rides on a classic bike and 38 on an e-bike:
--   16 and 19 weekends with two rides each, and the season from April to October has about 30.
-- Conclusion: people who ride every weekend would benefit too, but the data cannot separate them from tourists.
SELECT
    rideable_type,
    count() AS weekend_rides,
    round(medianExact(ride_length_min), 1) AS median_min,
    ceil(medianExact(ride_length_min)) AS paid_minutes,
    round(1 + paid_minutes * if(rideable_type = 'classic_bike', 0.20, 0.44), 2) AS casual_usd,
    round(paid_minutes * if(rideable_type = 'classic_bike', 0, 0.20), 2) AS member_usd,
    ceil(143.90 / (casual_usd - member_usd)) AS rides_to_pay_off
FROM cyclistic.trips_seg
WHERE member_casual = 'casual'
  AND day_of_week >= 6
GROUP BY rideable_type
ORDER BY rideable_type;
