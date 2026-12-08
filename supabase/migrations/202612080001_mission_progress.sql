-- Mission catalog and per-player result data for the Godot client.
ALTER TABLE public.player_level_attempts
  ADD COLUMN IF NOT EXISTS errors integer CHECK (errors IS NULL OR errors >= 0),
  ADD COLUMN IF NOT EXISTS duration_seconds integer
    CHECK (duration_seconds IS NULL OR duration_seconds >= 0);

INSERT INTO public.missions (code, name, is_active)
VALUES
  ('biologia', 'Biología', true),
  ('ingenieria_industrial', 'Ingeniería Industrial', true),
  ('ingenieria_civil', 'Ingeniería Civil', true),
  ('ingenieria_mecatronica', 'Ingeniería Mecatrónica', true),
  ('sistemas', 'Sistemas', true),
  ('gastronomia', 'Gastronomía', true),
  ('admin_cafeteria', 'Administración: Cafetería', true),
  ('admin_cuentas', 'Administración: Cuentas', true),
  ('admin_presupuesto', 'Administración: Presupuesto', true)
ON CONFLICT (code) DO UPDATE
SET name = EXCLUDED.name, is_active = true;

WITH mission_config (code, level_count) AS (
  VALUES
    ('biologia', 3),
    ('ingenieria_industrial', 3),
    ('ingenieria_civil', 3),
    ('ingenieria_mecatronica', 3),
    ('sistemas', 3),
    ('gastronomia', 5),
    ('admin_cafeteria', 3),
    ('admin_cuentas', 3),
    ('admin_presupuesto', 3)
)
INSERT INTO public.mission_levels
  (mission_id, level_number, max_stars, max_points)
SELECT m.id, n.level_number, 3,
  CASE
    WHEN m.code LIKE 'admin_%' THEN
      CASE n.level_number WHEN 1 THEN 100 WHEN 2 THEN 150 ELSE 200 END
    ELSE NULL
  END
FROM mission_config c
JOIN public.missions m ON m.code = c.code
CROSS JOIN LATERAL generate_series(1, c.level_count) AS n(level_number)
ON CONFLICT (mission_id, level_number) DO UPDATE
SET max_stars = EXCLUDED.max_stars,
    max_points = EXCLUDED.max_points;

CREATE OR REPLACE VIEW public.player_mission_best
WITH (security_invoker = true)
AS
SELECT
  a.user_id,
  m.code AS mission_code,
  ml.level_number,
  MAX(a.stars)::smallint AS best_stars,
  MAX(a.points)::integer AS best_points,
  MIN(a.errors)::integer AS best_errors,
  MIN(a.duration_seconds)::integer AS best_duration_seconds,
  COUNT(*)::integer AS attempts
FROM public.player_level_attempts a
JOIN public.mission_levels ml ON ml.id = a.mission_level_id
JOIN public.missions m ON m.id = ml.mission_id
GROUP BY a.user_id, m.code, ml.level_number;

GRANT SELECT ON public.player_mission_best TO authenticated;
GRANT SELECT ON public.missions, public.mission_levels TO service_role;
GRANT SELECT, INSERT, DELETE ON public.player_level_attempts TO service_role;

DO $$
DECLARE
  attempts_sequence text;
BEGIN
  attempts_sequence := pg_get_serial_sequence(
    'public.player_level_attempts',
    'attempt_id'
  );
  IF attempts_sequence IS NOT NULL THEN
    EXECUTE format(
      'GRANT USAGE, SELECT ON SEQUENCE %s TO service_role',
      attempts_sequence
    );
  END IF;
END;
$$;

-- Ensure every authenticated account has the profile row required by the
-- player-owned progress tables.
CREATE OR REPLACE FUNCTION public.ensure_profile_for_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  base_username text;
  candidate_username text;
BEGIN
  base_username := NULLIF(btrim(NEW.raw_user_meta_data ->> 'username'), '');
  IF base_username IS NULL THEN
    base_username := NULLIF(split_part(COALESCE(NEW.email, ''), '@', 1), '');
  END IF;
  IF base_username IS NULL THEN
    base_username := 'player';
  END IF;
  IF char_length(base_username) < 3 THEN
    base_username := base_username || '_player';
  END IF;

  candidate_username := left(base_username, 32);
  IF EXISTS (
    SELECT 1
    FROM public.profiles p
    WHERE lower(p.username) = lower(candidate_username)
      AND p.id <> NEW.id
  ) THEN
    candidate_username :=
      left(base_username, 20) || '_' ||
      left(replace(NEW.id::text, '-', ''), 10);
  END IF;

  INSERT INTO public.profiles (id, username, display_name, avatar_url)
  VALUES (
    NEW.id,
    candidate_username,
    COALESCE(
      NEW.raw_user_meta_data ->> 'full_name',
      NEW.raw_user_meta_data ->> 'name'
    ),
    COALESCE(NEW.raw_user_meta_data ->> 'avatar_url', '')
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
EXCEPTION WHEN unique_violation THEN
  INSERT INTO public.profiles (id, username, display_name, avatar_url)
  VALUES (
    NEW.id,
    left(base_username, 20) || '_' || left(replace(NEW.id::text, '-', ''), 10),
    COALESCE(
      NEW.raw_user_meta_data ->> 'full_name',
      NEW.raw_user_meta_data ->> 'name'
    ),
    COALESCE(NEW.raw_user_meta_data ->> 'avatar_url', '')
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP TRIGGER IF EXISTS ensure_profile_after_auth_signup ON auth.users;
CREATE TRIGGER ensure_profile_after_auth_signup
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.ensure_profile_for_auth_user();

-- Backfill accounts created before the signup trigger was installed.
INSERT INTO public.profiles (id, username, display_name)
SELECT
  u.id,
  left(
    COALESCE(NULLIF(btrim(u.raw_user_meta_data ->> 'username'), ''), 'player'),
    20
  ) || '_' || left(replace(u.id::text, '-', ''), 10),
  NULLIF(u.raw_user_meta_data ->> 'full_name', '')
FROM auth.users u
LEFT JOIN public.profiles p ON p.id = u.id
WHERE p.id IS NULL
ON CONFLICT (id) DO NOTHING;
