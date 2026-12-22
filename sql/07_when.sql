-- 07_when.sql
-- Phase: Analyze, block A1. When do members and casual riders ride: months, weekdays, hours.
-- Table: cyclistic.trips_clean (see 06_clean.sql).
--
-- Hypotheses from docs/01_ask.md:
--   H1: casual riders ride more in summer and at weekends.
--   H2: members have two weekday peaks, morning and evening (commuting).
--
-- Members make 1.8 times more rides than casual riders, so absolute counts are higher for members
-- almost everywhere. Two kinds of percentages are used:
--   1) casual share of all rides in a period - who rides in that period;
--   2) share of a group's own rides that falls into a period - how each group spreads its rides.
--      This is the fair comparison between groups of different size.


-- 1. Rider mix by month (casual share of all rides)
-- Result: casual share is highest in July (40.8%) and lowest in January (17.9%), about 2.3 times apart.
--   From May to October casual riders make 35-41% of rides, from December to February 18-20%.
SELECT
    ride_month,
    countIf(member_casual = 'member') AS members,
    countIf(member_casual = 'casual') AS casuals,
    round(casuals / (members + casuals) * 100, 1) AS casual_pct
FROM cyclistic.trips_clean
GROUP BY ride_month
ORDER BY ride_month;


-- 2. Seasonality inside each group (share of the group's own rides)
-- Result: summer (Jun-Aug) - members 36.7%, casual 45.3%; winter (Dec-Feb) - members 9.5%, casual 4.2%.
--   Summer vs winter: casual riders 10.7 times, members 3.9 times.
-- Conclusion: casual riding depends on the season much more strongly. H1 (summer) confirmed.
SELECT
    member_casual,
    round(countIf(toMonth(started_at) IN (6, 7, 8)) / count() * 100, 1)  AS summer_pct,
    round(countIf(toMonth(started_at) IN (12, 1, 2)) / count() * 100, 1) AS winter_pct
FROM cyclistic.trips_clean
GROUP BY member_casual;


-- 3. Rider mix by day of week (1 = Monday ... 7 = Sunday)
-- Result: casual share is highest on Saturday (47.2%) and Sunday (45.3%), then Friday (36.5%);
--   Tuesday to Thursday 28-30%.
-- Note: by total rides Saturday is the busiest day (983,069) and Sunday the quietest (770,876):
--   on Sunday member rides drop sharply.
SELECT
    day_of_week,
    countIf(member_casual = 'member') AS members,
    countIf(member_casual = 'casual') AS casuals,
    round(casuals / (members + casuals) * 100, 1) AS casual_pct
FROM cyclistic.trips_clean
GROUP BY day_of_week
ORDER BY day_of_week;


-- 4. Weekends inside each group
-- Baseline: if every day were equal, weekends would get 2 of 7 days = 28.6% of rides.
-- Result: casual 37.6% (above the baseline), members 23.7% (below: members ride more on weekdays).
-- Conclusion: H1 (weekends) confirmed.
SELECT
    member_casual,
    round(countIf(day_of_week >= 6) / count() * 100, 1) AS weekend_pct
FROM cyclistic.trips_clean
GROUP BY member_casual;


-- 5. Weekday hours: share of each group's weekday rides by start hour
-- sum(countIf(...)) OVER () is a window function: the group's weekday total over all hours.
-- Result:
--   members: two peaks, 8:00 (8.5%) and 17:00 (11.8%); at 7-8 a.m. 15.2% of their weekday rides.
--   casual:  a strong evening peak at 17:00 (10.8%, almost like members) and only a small morning
--            bump at 8:00 (4.4%, half of members); more rides at midday (11-15) and late evening (21-23).
-- Conclusion: H2 confirmed for members. The casual evening peak suggests that part of casual
--   weekday rides look like trips home from work: a lead for the "future members" segment (block A4).
SELECT
    start_hour,
    round(countIf(member_casual = 'member') / sum(countIf(member_casual = 'member')) OVER () * 100, 1) AS member_pct,
    round(countIf(member_casual = 'casual') / sum(countIf(member_casual = 'casual')) OVER () * 100, 1) AS casual_pct
FROM cyclistic.trips_clean
WHERE day_of_week <= 5
GROUP BY start_hour
ORDER BY start_hour;
