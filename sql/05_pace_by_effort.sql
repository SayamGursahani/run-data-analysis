-- Question 4: How does perceived effort relate to pace and distance?
-- Excludes short runs (< 1 mile). Ratings are grouped into three buckets;
-- runs without a rating appear as their own "Not rated" row.
WITH bucketed AS (
    SELECT distance_mi,
           pace_sec_per_mi,
           CASE
               WHEN perceived_exertion IS NULL THEN 4
               WHEN perceived_exertion <= 6 THEN 1
               WHEN perceived_exertion <= 8 THEN 2
               ELSE 3
           END AS bucket_order,
           CASE
               WHEN perceived_exertion IS NULL THEN 'Not rated'
               WHEN perceived_exertion <= 6 THEN 'Easy (up to 6)'
               WHEN perceived_exertion <= 8 THEN 'Moderate (7-8)'
               ELSE 'Hard (9-10)'
           END AS effort_bucket
    FROM runs
    WHERE is_short_run = 0
)
SELECT effort_bucket,
       COUNT(*) AS runs,
       ROUND(AVG(distance_mi), 2) AS avg_distance_mi,
       ROUND(AVG(pace_sec_per_mi) / 60, 2) AS avg_pace_min_per_mi,
       printf('%d:%02d /mi',
              CAST(ROUND(AVG(pace_sec_per_mi)) AS INT) / 60,
              CAST(ROUND(AVG(pace_sec_per_mi)) AS INT) % 60) AS avg_pace_mmss,
       ROUND(MIN(pace_sec_per_mi) / 60, 2) AS fastest_pace_min_per_mi,
       ROUND(MAX(pace_sec_per_mi) / 60, 2) AS slowest_pace_min_per_mi
FROM bucketed
GROUP BY bucket_order, effort_bucket
ORDER BY bucket_order;