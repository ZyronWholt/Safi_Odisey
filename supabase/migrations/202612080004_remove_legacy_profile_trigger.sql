-- Keep profile creation on one auth.users trigger to avoid duplicate inserts.
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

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
