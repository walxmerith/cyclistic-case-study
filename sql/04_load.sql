-- 04_load.sql
-- Phase: Process, block C1. Load the raw CSV files into a persistent ClickHouse table.
--
-- Why: until now every query read 1.3 GB of CSV text from disk (5-7 sec per query),
-- and everything we created disappeared after exit.
--
-- How to start ClickHouse from now on (in Ubuntu):
--   cd ~/clickhouse
--   ./clickhouse local --path ~/clickhouse/db
-- --path keeps databases and tables between sessions. The folder is inside Linux,
-- because reading the Windows disk (/mnt/c) from Linux is slower.
--
-- Layers:
--   trips_raw   - exact copy of the CSV files, with all their problems (this file)
--   trips_clean - cleaned data, built from trips_raw in block C3
-- If the cleaning has a mistake, trips_clean is rebuilt from trips_raw.


-- 1. Database
CREATE DATABASE IF NOT EXISTS cyclistic;


-- 2. Raw table with an explicit schema
-- * Nullable only where values are really missing (checked in advance):
--   stations (about 1.3 million rides) and end coordinates (5,303 rides).
-- * DateTime64(3): the data has milliseconds, nanoseconds are not needed.
-- * LowCardinality(String): text with few distinct values (bike type, rider type, file name).
-- * ORDER BY started_at: rows are stored sorted by start time,
--   so queries filtered by dates read only the needed part.
CREATE TABLE cyclistic.trips_raw
(
    ride_id            String,
    rideable_type      LowCardinality(String),
    started_at         DateTime64(3),
    ended_at           DateTime64(3),
    start_station_name Nullable(String),
    start_station_id   Nullable(String),
    end_station_name   Nullable(String),
    end_station_id     Nullable(String),
    start_lat          Float64,
    start_lng          Float64,
    end_lat            Nullable(Float64),
    end_lng            Nullable(Float64),
    member_casual      LowCardinality(String),
    source_file        LowCardinality(String)
)
ENGINE = MergeTree
ORDER BY started_at;


-- 3. Load all 12 CSV files
-- Result: 6,294,451 rows loaded in 14.9 sec (done once).
INSERT INTO cyclistic.trips_raw
SELECT
    ride_id, rideable_type, started_at, ended_at,
    start_station_name, start_station_id, end_station_name, end_station_id,
    start_lat, start_lng, end_lat, end_lng,
    member_casual, _file
FROM file('/mnt/c/Users/Admin/Documents/GitHub/cyclistic-case-study/data/raw/*.csv', CSVWithNames);


-- 4. Check: every row is loaded
-- Result: 6,294,451, the same as in the CSV files.
SELECT count() FROM cyclistic.trips_raw;


-- 5. Speed: the same "rides per month" query as in 01_explore.sql
-- Result: identical monthly numbers (13 rows, October 2025 still there: this is the raw layer).
--   CSV through file():  6.8 sec, read 1.30 GB
--   MergeTree table:     0.14 sec, read 50 MB
--   About 48 times faster, 26 times less data read.
-- Why:
--   1) no text parsing: the table stores binary values, not CSV text;
--   2) columnar storage: the query needs only started_at, so only that column is read;
--   3) compression: less data to read from disk.
SELECT toStartOfMonth(started_at) AS month, count() AS rides
FROM cyclistic.trips_raw
GROUP BY month
ORDER BY month;


-- 6. Storage size
-- Result: 212.8 MiB on disk, 981.7 MiB uncompressed.
--   The 12 CSV files take about 1.2 GB, so the table is about 5.6 times smaller than the CSV.
SELECT
    formatReadableSize(sum(data_compressed_bytes))   AS on_disk,
    formatReadableSize(sum(data_uncompressed_bytes)) AS uncompressed
FROM system.parts
WHERE database = 'cyclistic' AND table = 'trips_raw' AND active;
