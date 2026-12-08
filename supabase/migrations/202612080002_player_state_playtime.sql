CREATE TABLE IF NOT EXISTS public.player_playtime (
  user_id uuid PRIMARY KEY REFERENCES public.profiles (id) ON DELETE CASCADE,
  total_seconds bigint NOT NULL DEFAULT 0 CHECK (total_seconds >= 0),
  last_heartbeat_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.player_playtime ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.player_playtime FROM anon, authenticated;
DROP POLICY IF EXISTS player_playtime_select_own ON public.player_playtime;
CREATE POLICY player_playtime_select_own ON public.player_playtime
  FOR SELECT TO authenticated USING (user_id = auth.uid());

GRANT SELECT ON public.player_playtime TO authenticated;
GRANT INSERT, UPDATE ON public.player_playtime TO service_role;
REVOKE INSERT, UPDATE, DELETE ON public.player_state FROM authenticated;
GRANT SELECT ON public.player_state TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.player_state TO service_role;

CREATE OR REPLACE FUNCTION public.add_player_playtime_heartbeat(p_user_id uuid)
RETURNS bigint
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  updated_total bigint;
BEGIN
  IF p_user_id IS NULL THEN
    RAISE EXCEPTION 'A player id is required.';
  END IF;

  INSERT INTO public.player_playtime AS current_playtime
    (user_id, total_seconds, last_heartbeat_at, updated_at)
  VALUES (p_user_id, 0, statement_timestamp(), statement_timestamp())
  ON CONFLICT (user_id) DO UPDATE
  SET total_seconds = current_playtime.total_seconds + LEAST(
        15::bigint,
        GREATEST(
          0::bigint,
          CASE
            WHEN statement_timestamp() - current_playtime.last_heartbeat_at <= INTERVAL '15 seconds'
            THEN FLOOR(EXTRACT(EPOCH FROM (
              statement_timestamp() - current_playtime.last_heartbeat_at
            )))::bigint
            ELSE 0::bigint
          END
        )
      ),
      last_heartbeat_at = statement_timestamp(),
      updated_at = statement_timestamp()
  RETURNING total_seconds INTO updated_total;

  RETURN updated_total;
END;
$$;

REVOKE ALL ON FUNCTION public.add_player_playtime_heartbeat(uuid)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.add_player_playtime_heartbeat(uuid)
  TO service_role;

CREATE OR REPLACE VIEW public.player_dashboard
WITH (security_invoker = true)
AS
SELECT
  p.id AS user_id,
  p.username,
  p.display_name,
  p.avatar_url,
  COALESCE(px.experience, 0) AS experience,
  COALESCE((
    SELECT MAX(el.level)
    FROM public.experience_levels el
    WHERE el.min_experience <= COALESCE(px.experience, 0)
  ), 1) AS level,
  COALESCE(pw.coins, 0) AS coins,
  m.code AS current_map,
  ps.position_x,
  ps.position_y,
  COALESCE(stars.total_stars, 0) AS total_stars,
  COALESCE(pt.total_seconds, 0)::bigint AS total_playtime_seconds
FROM public.profiles p
LEFT JOIN public.player_experience px ON px.user_id = p.id
LEFT JOIN public.player_wallets pw ON pw.user_id = p.id
LEFT JOIN public.player_state ps ON ps.user_id = p.id
LEFT JOIN public.maps m ON m.id = ps.map_id
LEFT JOIN public.player_playtime pt ON pt.user_id = p.id
LEFT JOIN LATERAL (
  SELECT COALESCE(SUM(best.stars), 0)::bigint AS total_stars
  FROM (
    SELECT DISTINCT ON (a.mission_level_id) a.stars
    FROM public.player_level_attempts a
    WHERE a.user_id = p.id
    ORDER BY
      a.mission_level_id,
      a.stars DESC,
      a.points DESC,
      a.attempted_at DESC,
      a.attempt_id DESC
  ) best
) stars ON true;

GRANT SELECT ON public.player_dashboard TO authenticated;
