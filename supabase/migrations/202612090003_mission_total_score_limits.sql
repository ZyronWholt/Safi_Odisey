-- Final scores also include up to three points per remaining second and
-- 100 points per remaining life. Administration has no such bonuses.
WITH score_caps (mission_code, level_number, max_points) AS (
  VALUES
    ('biologia', 1, 1845),
    ('biologia', 2, 1700),
    ('biologia', 3, 1660),
    ('ingenieria_industrial', 1, 1630),
    ('ingenieria_industrial', 2, 1680),
    ('ingenieria_industrial', 3, 1815),
    ('ingenieria_mecatronica', 1, 1520),
    ('ingenieria_mecatronica', 2, 1360),
    ('ingenieria_mecatronica', 3, 1800),
    ('sistemas', 1, 1240),
    ('sistemas', 2, 1360),
    ('sistemas', 3, 1420),
    ('gastronomia', 1, 1680),
    ('gastronomia', 2, 2340),
    ('gastronomia', 3, 2520),
    ('gastronomia', 4, 2680),
    ('gastronomia', 5, 2840)
)
UPDATE public.mission_levels AS level
SET max_points = score_caps.max_points
FROM score_caps
JOIN public.missions AS mission ON mission.code = score_caps.mission_code
WHERE level.mission_id = mission.id
  AND level.level_number = score_caps.level_number;
