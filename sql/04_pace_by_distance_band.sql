-- Question 3: Does distance affect my pace?
-- Average pace by distance band. Excludes short runs (< 1 mile).
-- Bands follow where the runs naturally cluster: 1-1.5, 1.5-2.5, 2.5+ miles.
WITH banded AS (
    SELECT distance_mi,
           pace_sec_per_mi,
           CASE
               WHEN distance_mi < 1.5 THEN 1
               WHEN distance_mi < 2.5 THEN 2
               ELSE 3
           END AS band_order,
           CASE
               WHEN distance_mi < 1.5 THEN '1 to 1.5 mi'
               WHEN distance_mi < 2.5 THEN '1.5 to 2.5 mi'
               ELSE '2.5+ mi'
           END AS distance_band
    FROM runs
    WHERE is_short_run = 0
)
SELECT distance_band,
       COUNT(*) AS runs,
       ROUND(AVG(distance_mi), 2) AS avg_distance_mi,
       ROUND(AVG(pace_sec_per_mi) / 60, 2) AS avg_pace_min_per_mi,
       printf('%d:%02d /mi',
              CAST(ROUND(AVG(pace_sec_per_mi)) AS INT) / 60,
              CAST(ROUND(AVG(pace_sec_per_mi)) AS INT) % 60) AS avg_pace_mmss,
       ROUND(MIN(pace_sec_per_mi) / 60, 2) AS fastest_pace_min_per_mi,
       ROUND(MAX(pace_sec_per_mi) / 60, 2) AS slowest_pace_min_per_mi
FROM banded
GROUP BY band_order, distance_band
ORDER BY band_order;