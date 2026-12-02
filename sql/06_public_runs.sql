-- Public per-run table for Tableau Public. Same logic as 02_pace_trend,
-- but exact dates are replaced by the Monday of each run's week (UTC),
-- so the published data doesn't reveal which day each run happened.
-- Distance bands and effort buckets are defined here so every chart
-- uses the same definitions as queries 04 and 05.
WITH pace_runs AS (
    SELECT run_number,
           date(run_datetime_utc) AS run_date,
           distance_mi,
           pace_sec_per_mi,
           perceived_exertion
    FROM runs
    WHERE is_short_run = 0
),
rolling AS (
    SELECT run_number,
           run_date,
           distance_mi,
           pace_sec_per_mi,
           perceived_exertion,
           AVG(pace_sec_per_mi) OVER w AS roll_sec,
           COUNT(*) OVER w AS runs_in_window,
           FIRST_VALUE(run_date) OVER w AS window_start_date
    FROM pace_runs
    WINDOW w AS (ORDER BY run_number ROWS BETWEEN 4 PRECEDING AND CURRENT ROW)
)
SELECT run_number,
       date(run_date, '-6 days', 'weekday 1') AS week_start,
       ROUND(distance_mi, 2) AS distance_mi,
       CASE
           WHEN distance_mi < 1.5 THEN '1 to 1.5 mi'
           WHEN distance_mi < 2.5 THEN '1.5 to 2.5 mi'
           ELSE '2.5+ mi'
       END AS distance_band,
       CASE
           WHEN distance_mi < 1.5 THEN 1
           WHEN distance_mi < 2.5 THEN 2
           ELSE 3
       END AS band_order,
       CASE
           WHEN perceived_exertion IS NULL THEN 'Not rated'
           WHEN perceived_exertion <= 6 THEN 'Easy (up to 6)'
           WHEN perceived_exertion <= 8 THEN 'Moderate (7-8)'
           ELSE 'Hard (9-10)'
       END AS effort_bucket,
       CASE
           WHEN perceived_exertion IS NULL THEN 4
           WHEN perceived_exertion <= 6 THEN 1
           WHEN perceived_exertion <= 8 THEN 2
           ELSE 3
       END AS effort_order,
       ROUND(pace_sec_per_mi / 60, 2) AS pace_min_per_mi,
       printf('%d:%02d /mi',
              CAST(ROUND(pace_sec_per_mi) AS INT) / 60,
              CAST(ROUND(pace_sec_per_mi) AS INT) % 60) AS pace_mmss,
       CASE WHEN runs_in_window = 5
            THEN ROUND(roll_sec / 60, 2) END AS rolling_5_pace_min_per_mi,
       CASE WHEN runs_in_window = 5
            THEN ROUND((julianday(run_date) - julianday(window_start_date)) / 7.0, 1)
       END AS window_span_weeks
FROM rolling
ORDER BY run_number;