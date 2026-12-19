-- 11_economics.sql
-- Phase: Analyze, block A5. Inputs for the membership break-even calculator.
-- Table/view: cyclistic.trips_seg (see 10_segment.sql). is_commute: 1 = commute-like ride, 0 = other.
-- The calculator itself is in Google Sheets (link in README) and excel/membership_calculator.xlsx.


-- 1. Profile of casual rides: commute-like vs other
-- Result: commute-like (1) - 438,220 rides, e-bike 81.8%, median 8.3 min;
--         other (0)        - 1,723,451 rides, e-bike 73.8%, median 12.4 min.
-- Conclusion: a commuting casual rider mostly takes an e-bike, the most expensive option per minute
--   for casual riders ($0.44 vs $0.20 on a classic bike).
SELECT
    is_commute,
    count() AS rides,
    round(countIf(rideable_type = 'electric_bike') / count() * 100, 1) AS ebike_pct,
    round(medianExact(ride_length_min), 1) AS median_min
FROM cyclistic.trips_seg
WHERE member_casual = 'casual'
GROUP BY is_commute;


-- 2. Median ride length by segment and bike type: the four calculator scenarios
-- Result: commute e-bike 8.1 min, commute classic 9.5 min, leisure e-bike 11.0 min, leisure classic 18.1 min.
SELECT
    is_commute,
    rideable_type,
    round(medianExact(ride_length_min), 1) AS median_min
FROM cyclistic.trips_seg
WHERE member_casual = 'casual'
GROUP BY is_commute, rideable_type
ORDER BY is_commute, rideable_type;
