ALTER TABLE public.player_level_attempts
  ADD COLUMN IF NOT EXISTS errors integer
    CHECK (errors IS NULL OR errors >= 0),
  ADD COLUMN IF NOT EXISTS duration_seconds integer
    CHECK (duration_seconds IS NULL OR duration_seconds >= 0);

CREATE OR REPLACE VIEW public.player_mission_best
WITH (security_invoker = true)
AS
SELECT DISTINCT ON (a.user_id, a.mission_level_id)
  a.user_id,
  m.code AS mission_code,
  ml.level_number,
  a.stars::smallint AS best_stars,
  a.points::integer AS best_points,
  a.errors::integer AS best_errors,
  a.duration_seconds::integer AS best_duration_seconds,
  COUNT(*) OVER (
    PARTITION BY a.user_id, a.mission_level_id
  )::integer AS attempts
FROM public.player_level_attempts a
JOIN public.mission_levels ml ON ml.id = a.mission_level_id
JOIN public.missions m ON m.id = ml.mission_id
ORDER BY
  a.user_id,
  a.mission_level_id,
  a.stars DESC,
  a.points DESC,
  a.attempted_at DESC,
  a.attempt_id DESC;
