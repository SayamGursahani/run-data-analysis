-- Public per-run table for Tableau Public. Same logic as 02_pace_trend,
-- but exact dates are replaced by the Monday of each run's week (UTC),
-- so the published data doesn't reveal which day each run happened.
WITH pace_runs AS (
    SELECT run_number,
           date(run_datetime_utc) AS run_date,
           distance_mi,
           pace_sec_per_mi
    FROM runs
    WHERE is_short_run = 0
),
rolling AS (
    SELECT run_number,
           run_date,
           distance_mi,
           pace_sec_per_mi,
           AVG(pace_sec_per_mi) OVER w AS roll_sec,
           COUNT(*) OVER w AS runs_in_window,
           FIRST_VALUE(run_date) OVER w AS window_start_date
    FROM pace_runs
    WINDOW w AS (ORDER BY run_number ROWS BETWEEN 4 PRECEDING AND CURRENT ROW)
)
SELECT run_number,
       date(run_date, '-6 days', 'weekday 1') AS week_start,
       ROUND(distance_mi, 2) AS distance_mi,
       ROUND(pace_sec_per_mi / 60, 2) AS pace_min_per_mi,
       printf('%d:%02d',
              CAST(ROUND(pace_sec_per_mi) AS INT) / 60,
              CAST(ROUND(pace_sec_per_mi) AS INT) % 60) AS pace_mmss,
       CASE WHEN runs_in_window = 5
            THEN ROUND(roll_sec / 60, 2) END AS rolling_5_pace_min_per_mi,
       CASE WHEN runs_in_window = 5
            THEN ROUND((julianday(run_date) - julianday(window_start_date)) / 7.0, 1)
       END AS window_span_weeks
FROM rolling
ORDER BY run_number;