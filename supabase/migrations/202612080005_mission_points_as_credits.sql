CREATE TABLE IF NOT EXISTS public.player_mission_credit_awards (
  user_id uuid NOT NULL REFERENCES public.profiles (id) ON DELETE CASCADE,
  mission_level_id bigint NOT NULL REFERENCES public.mission_levels (id),
  source_attempt_id bigint REFERENCES public.player_level_attempts (attempt_id) ON DELETE SET NULL,
  credits bigint NOT NULL CHECK (credits >= 0),
  awarded_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, mission_level_id),
  UNIQUE (source_attempt_id)
);

ALTER TABLE public.player_mission_credit_awards ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.player_mission_credit_awards FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.record_mission_result_and_award_credit(
  p_user_id uuid,
  p_mission_level_id bigint,
  p_stars smallint,
  p_points integer,
  p_errors integer DEFAULT NULL,
  p_duration_seconds integer DEFAULT NULL
)
RETURNS TABLE (saved_attempt_id bigint, credits_awarded bigint)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_attempt_id bigint;
  v_credits_awarded bigint := 0;
BEGIN
  INSERT INTO public.player_level_attempts (
    user_id,
    mission_level_id,
    stars,
    points,
    errors,
    duration_seconds
  )
  VALUES (
    p_user_id,
    p_mission_level_id,
    p_stars,
    p_points,
    p_errors,
    p_duration_seconds
  )
  RETURNING attempt_id INTO v_attempt_id;

  INSERT INTO public.player_mission_credit_awards (
    user_id,
    mission_level_id,
    source_attempt_id,
    credits
  )
  VALUES (p_user_id, p_mission_level_id, v_attempt_id, p_points)
  ON CONFLICT (user_id, mission_level_id) DO NOTHING;

  IF FOUND THEN
    v_credits_awarded := p_points;
    INSERT INTO public.player_wallets AS wallet (user_id, coins)
    VALUES (p_user_id, p_points)
    ON CONFLICT (user_id) DO UPDATE
    SET coins = wallet.coins + EXCLUDED.coins;
  END IF;

  RETURN QUERY SELECT v_attempt_id, v_credits_awarded;
END;
$$;

REVOKE ALL ON FUNCTION public.record_mission_result_and_award_credit(
  uuid, bigint, smallint, integer, integer, integer
) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.record_mission_result_and_award_credit(
  uuid, bigint, smallint, integer, integer, integer
) TO service_role;

WITH first_attempt AS (
  SELECT DISTINCT ON (a.user_id, a.mission_level_id)
    a.user_id,
    a.mission_level_id,
    a.attempt_id,
    a.points::bigint AS credits
  FROM public.player_level_attempts a
  ORDER BY a.user_id, a.mission_level_id, a.attempted_at, a.attempt_id
),
inserted_awards AS (
  INSERT INTO public.player_mission_credit_awards (
    user_id,
    mission_level_id,
    source_attempt_id,
    credits
  )
  SELECT
    user_id,
    mission_level_id,
    attempt_id,
    credits
  FROM first_attempt
  ON CONFLICT (user_id, mission_level_id) DO NOTHING
  RETURNING user_id, credits
),
credits_by_player AS (
  SELECT user_id, SUM(credits)::bigint AS credits
  FROM inserted_awards
  GROUP BY user_id
)
INSERT INTO public.player_wallets AS wallet (user_id, coins)
SELECT user_id, credits
FROM credits_by_player
ON CONFLICT (user_id) DO UPDATE
SET coins = wallet.coins + EXCLUDED.coins;
