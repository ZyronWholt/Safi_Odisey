-- Civil's final score includes the base score, time bonus and remaining lives.
WITH score_caps (level_number, max_points) AS (
  VALUES
    (1, 1480), -- 400 + 260 * 3 + 3 * 100
    (2, 1700), -- 500 + 300 * 3 + 3 * 100
    (3, 1760)  -- 500 + 320 * 3 + 3 * 100
)
UPDATE public.mission_levels AS level
SET max_points = score_caps.max_points
FROM score_caps
JOIN public.missions AS mission ON mission.code = 'ingenieria_civil'
WHERE level.mission_id = mission.id
  AND level.level_number = score_caps.level_number;
