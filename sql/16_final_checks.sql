-- 16_final_checks.sql
-- Phase: Act, final check before closing the project.
-- Source: cyclistic.trips_seg (see 10_segment.sql).
--
-- The main recommendation rests on one rule: a weekday, a start at 7-9 a.m. or 4-6 p.m., 20 minutes or less.
-- Queries 1-6 check this rule. Queries 7-8 check another conclusion: casual rides are longer.


-- 1. Weekend check
-- Idea: hardly anyone commutes at weekends. If the rule finds trips to work, the same hours and the same
--   length should give far fewer rides on Saturday and Sunday.
-- The period has 260 weekdays and 105 weekend days, so I compare rides per day, not totals.
-- Result: members - 5,102 rides on a weekday and 2,359 on a weekend day (ratio 2.16);
--         casual  - 1,685 rides on a weekday and 1,527 on a weekend day (ratio 1.10).
-- Conclusion: for members the rule works. For casual riders it also catches short leisure rides
--   that start at the same hours.
SELECT
    member_casual,
    uniqExactIf(toDate(started_at), day_of_week <= 5) AS weekdays,
    uniqExactIf(toDate(started_at), day_of_week >= 6) AS weekend_days,
    round(countIf(day_of_week <= 5) / weekdays) AS rides_per_weekday,
    round(countIf(day_of_week >= 6) / weekend_days) AS rides_per_weekend_day,
    round((countIf(day_of_week <= 5) / weekdays) / (countIf(day_of_week >= 6) / weekend_days), 2) AS ratio
FROM cyclistic.trips_seg
WHERE start_hour IN (7, 8, 9, 16, 17, 18) AND ride_length_min <= 20
GROUP BY member_casual;


-- 2. The same check, morning and evening separately
-- Result: casual  - morning 499 and 387 rides a day (1.29), evening 1,187 and 1,140 (1.04);
--         members - morning 2,056 and 762 (2.70), evening 3,047 and 1,597 (1.91).
-- Conclusion: casual riders look like commuters mostly in the morning. In the evening
--   weekdays and weekends are almost the same.
SELECT
    member_casual,
    if(start_hour < 12, 'morning', 'evening') AS part_of_day,
    round(countIf(day_of_week <= 5) / 260) AS rides_per_weekday,
    round(countIf(day_of_week >= 6) / 105) AS rides_per_weekend_day,
    round((countIf(day_of_week <= 5) / 260) / (countIf(day_of_week >= 6) / 105), 2) AS ratio
FROM cyclistic.trips_seg
WHERE start_hour IN (7, 8, 9, 16, 17, 18) AND ride_length_min <= 20
GROUP BY member_casual, part_of_day
ORDER BY member_casual, part_of_day DESC;


-- 3. How many of the 438,220 rides are really linked to a working day? Two estimates
-- Low estimate:  on a weekday people ride for pleasure as much as on a weekend day.
--   Then only the difference is left: 1,685 - 1,527 = 158 rides a day.
-- High estimate: from 10 a.m. to 4 p.m. casual riders make half as many short rides on a weekday
--   as on a weekend day (1,148 and 2,271). If it is the same at rush hours, about 770 of 1,685 rides
--   are for pleasure, and the other 910 or so are linked to a working day.
-- Result: from 41,113 to 237,427 rides a year, that is 9.4% to 54.2% of the segment.
-- Conclusion: 438 thousand is not the number of trips to work, only a tenth to a half of them are linked
--   to a working day. So the pilot has to choose people by the number of rides a month, not by a single ride.
WITH per_day AS
(
    SELECT
        countIf(start_hour IN (7, 8, 9, 16, 17, 18) AND day_of_week <= 5) / 260 AS rush_weekday,
        countIf(start_hour IN (7, 8, 9, 16, 17, 18) AND day_of_week >= 6) / 105 AS rush_weekend,
        countIf(start_hour BETWEEN 10 AND 15 AND day_of_week <= 5) / 260 AS midday_weekday,
        countIf(start_hour BETWEEN 10 AND 15 AND day_of_week >= 6) / 105 AS midday_weekend
    FROM cyclistic.trips_seg
    WHERE member_casual = 'casual' AND ride_length_min <= 20
)
SELECT
    round(midday_weekday) AS midday_weekday_rides,
    round(midday_weekend) AS midday_weekend_rides,
    round((rush_weekday - rush_weekend) * 260) AS low_rides,
    round((rush_weekday - rush_weekend * midday_weekday / midday_weekend) * 260) AS high_rides,
    round((rush_weekday - rush_weekend) / rush_weekday * 100, 1) AS low_pct,
    round((rush_weekday - rush_weekend * midday_weekday / midday_weekend) / rush_weekday * 100, 1) AS high_pct
FROM per_day;


-- 4. Where does the rule work best? The top 10 stations of the segment, weekday against weekend
-- Result: Clinton St & Washington Blvd 2 - 8.8 rides on a weekday and 1.2 on a weekend day (ratio 7.09),
--   Canal St & Madison St 3.02, Kingsbury St & Kinzie St 1 2.36, Clinton St & Madison St 2.13,
--   Wells St & Hubbard St 2.08. Navy Pier 0.62 and DuSable Lake Shore Dr & Monroe St 0.51: more at weekends.
-- Conclusion: next to the train stations and in the business district these rides do look like commuting,
--   at the lake they are leisure rides. If the company needs ads at stations, start with Clinton St and Canal St.
SELECT
    start_station_name,
    countIf(day_of_week <= 5) AS weekday_rides,
    round(countIf(day_of_week <= 5) / 260, 1) AS rides_per_weekday,
    round(countIf(day_of_week >= 6) / 105, 1) AS rides_per_weekend_day,
    round((countIf(day_of_week <= 5) / 260) / (countIf(day_of_week >= 6) / 105), 2) AS ratio
FROM cyclistic.trips_seg
WHERE member_casual = 'casual' AND start_station_name IS NOT NULL
  AND start_hour IN (7, 8, 9, 16, 17, 18) AND ride_length_min <= 20
GROUP BY start_station_name
ORDER BY weekday_rides DESC
LIMIT 10;


-- 5. What if the limits of the rule were different?
-- CROSS JOIN checks every ride against every version of the rule.
-- Result (casual / member): as in the analysis 20.3% / 33.4%; up to 15 minutes 17.5 / 29.5;
--   up to 30 minutes 22.8 / 36.7; narrow hours 13.9 / 24.5; wide hours 24.8 / 39.8.
-- Conclusion: the share depends on the limits (14-25%), but casual riders always reach 57-62%
--   of the member level. So 20.3% is an estimate, and the comparison of the two groups is stable.
SELECT
    rule,
    round(countIf(member_casual = 'casual' AND fits) / countIf(member_casual = 'casual') * 100, 1) AS casual_pct,
    round(countIf(member_casual = 'member' AND fits) / countIf(member_casual = 'member') * 100, 1) AS member_pct,
    round(countIf(member_casual = 'casual' AND fits) / countIf(member_casual = 'casual')
        / (countIf(member_casual = 'member' AND fits) / countIf(member_casual = 'member')) * 100) AS casual_to_member_pct
FROM
(
    SELECT
        member_casual,
        rule,
        day_of_week <= 5 AND has(hours, start_hour) AND ride_length_min <= max_minutes AS fits
    FROM cyclistic.trips_seg
    CROSS JOIN
    (
        SELECT '1. as in the analysis' AS rule, [7, 8, 9, 16, 17, 18] AS hours, 20 AS max_minutes
        UNION ALL SELECT '2. up to 15 minutes', [7, 8, 9, 16, 17, 18], 15
        UNION ALL SELECT '3. up to 30 minutes', [7, 8, 9, 16, 17, 18], 30
        UNION ALL SELECT '4. narrow hours: 7-8, 16-17', [7, 8, 16, 17], 20
        UNION ALL SELECT '5. wide hours: 6-9, 16-19', [6, 7, 8, 9, 16, 17, 18, 19], 20
    ) AS rules
)
GROUP BY rule
ORDER BY rule;


-- 6. Public holidays on weekdays
-- The rule treats them as working days. The period has 11 US federal holidays on a weekday
--   (4 July 2026 is a Saturday, so the day off is Friday, 3 July).
-- Result: casual  - 16,112 commute-like rides on holidays, without them the share is 19.5% instead of 20.3%;
--         members - 29,477 rides, 32.7% instead of 33.4%.
-- Conclusion: holidays change almost nothing.
SELECT
    member_casual,
    countIf(is_commute AND toDate(started_at) IN (
        '2025-11-11', '2025-11-27', '2025-12-25', '2026-01-01', '2026-01-19', '2026-02-16',
        '2026-05-25', '2026-06-19', '2026-07-03', '2026-09-07', '2026-10-12')) AS holiday_rides,
    round((countIf(is_commute) - holiday_rides) / count() * 100, 1) AS share_without_holidays
FROM cyclistic.trips_seg
GROUP BY member_casual;


-- 7. Are casual rides longer all year round? Medians by month
-- Result: June 12.3 and 9.5 minutes, December 7.7 and 7.5, January 7.1 and 7.2.
-- Conclusion: the difference belongs to the warm season. In winter both groups ride for about the same time.
SELECT
    ride_month,
    round(medianExactIf(ride_length_min, member_casual = 'casual'), 1) AS casual_median,
    round(medianExactIf(ride_length_min, member_casual = 'member'), 1) AS member_median
FROM cyclistic.trips_seg
GROUP BY ride_month
ORDER BY ride_month;


-- 8. The same by day. Rides on one day are not independent (one person, one weather), so the confidence
--    interval in the notebook is too narrow. Counting days is a simpler and stricter check.
-- Result: casual rides are longer on 299 days of 365. Of the other 66 days, 62 fall in November - March.
-- Conclusion: the difference is real, but it is not there every day.
SELECT
    count() AS days,
    countIf(casual_median > member_median) AS days_casual_longer,
    countIf(casual_median <= member_median) AS other_days,
    countIf(casual_median <= member_median AND toMonth(day) IN (11, 12, 1, 2, 3)) AS other_days_nov_march
FROM
(
    SELECT
        toDate(started_at) AS day,
        medianExactIf(ride_length_min, member_casual = 'casual') AS casual_median,
        medianExactIf(ride_length_min, member_casual = 'member') AS member_median
    FROM cyclistic.trips_seg
    GROUP BY day
);
