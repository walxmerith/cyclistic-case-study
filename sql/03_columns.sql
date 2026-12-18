-- 03_columns.sql
-- Phase: Prepare, block P1. What is inside the data: column types, real rows, categories.
-- Uses the view `trips` from 01_explore.sql (SELECT *, _file FROM file(...)).


-- 1. Columns and their types
-- Result: 13 columns from the CSV + the service column _file.
--   started_at, ended_at          -> Nullable(DateTime64(9))  dates were read as dates, not text
--   start_lat ... end_lng         -> Nullable(Float64)        numbers
--   all other columns             -> Nullable(String)         text
--   _file                         -> LowCardinality(String)   text with few distinct values
-- Notes:
-- * DateTime64(9) stores time to the nanosecond; the data itself has milliseconds.
-- * All columns are Nullable because ClickHouse allows missing values in every column
--   when it reads a CSV. Which columns really have gaps is checked in block C2.

DESCRIBE trips;


-- 2. Three real rows
-- Result: all three are electric bikes ridden by casual riders, with no start or end station.
-- Findings:
-- * Coordinates have only 2 decimals at both start and end (41.94, -87.67).
--   2 decimals of latitude is about 1 km, so for rides without a station the exact place is unknown.
--   This supports the side finding from 02_duplicates.sql: without a station, coordinates are rounded.
-- * Row 1: a 6-minute ride, yet start and end coordinates are identical.
--   Identical rounded coordinates do NOT mean the bike did not move: it moved within the same ~1 km cell.
-- * Row 3: 12:20:48 -> 12:21:01, a 13-second ride. A false start, not a real trip.
--   Rides shorter than 1 minute will be checked and removed in block C2.

SELECT * FROM trips LIMIT 3 FORMAT Vertical;


-- 3. Are the categories clean?
-- Result: exactly 4 rows, no empty values, no typos.
--   electric_bike  member  2,831,881
--   electric_bike  casual  1,703,315
--   classic_bike   member  1,223,157
--   classic_bike   casual    536,098
-- Totals:
--   members 4,055,038 (64.4%), casual riders 2,239,413 (35.6%): members ride about 1.8 times more
--   electric 4,535,196 (72%), classic 1,759,255 (28%): about 2.6 times more electric rides
-- Notes:
-- * More rides does not mean more profit: the data has no revenue at all.
-- * More e-bike rides may reflect the fleet (how many e-bikes are available), not only preference.
-- * Preview for Analyze: e-bikes are 76% of casual rides and 70% of member rides.
--   To be checked properly in block A2.

SELECT rideable_type, member_casual, count() AS rides
FROM trips
GROUP BY rideable_type, member_casual
ORDER BY rides DESC;
