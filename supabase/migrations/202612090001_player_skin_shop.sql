CREATE TABLE public.skin_catalog (
  skin_code text PRIMARY KEY CHECK (
    skin_code IN (
      'tesh',
      'administracion',
      'biologia',
      'civil',
      'gastronomia',
      'industrial',
      'mecatronica',
      'sistemas'
    )
  ),
  display_name text NOT NULL,
  price integer NOT NULL CHECK (price >= 0),
  purchasable boolean NOT NULL,
  sort_order smallint NOT NULL UNIQUE,
  CHECK (
    (skin_code = 'tesh' AND price = 0 AND NOT purchasable)
    OR (skin_code <> 'tesh' AND price > 0)
  )
);

INSERT INTO public.skin_catalog
  (skin_code, display_name, price, purchasable, sort_order)
VALUES
  ('tesh', 'TESH SAFI', 0, false, 0),
  ('administracion', 'Administración', 700, true, 1),
  ('biologia', 'Biología', 900, true, 2),
  ('civil', 'Ingeniería Civil', 1100, true, 3),
  ('gastronomia', 'Gastronomía', 1300, true, 4),
  ('industrial', 'Ingeniería Industrial', 1500, false, 5),
  ('mecatronica', 'Ingeniería Mecatrónica', 1700, true, 6),
  ('sistemas', 'Sistemas', 1900, true, 7);

WITH score_caps (mission_code, level_number, max_points) AS (
  VALUES
    ('biologia', 1, 645),
    ('biologia', 2, 560),
    ('biologia', 3, 460),
    ('ingenieria_industrial', 1, 550),
    ('ingenieria_industrial', 2, 600),
    ('ingenieria_industrial', 3, 675),
    ('ingenieria_civil', 1, 400),
    ('ingenieria_civil', 2, 500),
    ('ingenieria_civil', 3, 500),
    ('ingenieria_mecatronica', 1, 500),
    ('ingenieria_mecatronica', 2, 400),
    ('ingenieria_mecatronica', 3, 600),
    ('sistemas', 1, 400),
    ('sistemas', 2, 400),
    ('sistemas', 3, 400),
    ('gastronomia', 1, 480),
    ('gastronomia', 2, 960),
    ('gastronomia', 3, 960),
    ('gastronomia', 4, 1120),
    ('gastronomia', 5, 1280),
    ('admin_cafeteria', 1, 100),
    ('admin_cafeteria', 2, 150),
    ('admin_cafeteria', 3, 200),
    ('admin_cuentas', 1, 100),
    ('admin_cuentas', 2, 150),
    ('admin_cuentas', 3, 200),
    ('admin_presupuesto', 1, 100),
    ('admin_presupuesto', 2, 150),
    ('admin_presupuesto', 3, 200)
)
UPDATE public.mission_levels AS ml
SET max_points = score_caps.max_points
FROM score_caps
JOIN public.missions AS mission ON mission.code = score_caps.mission_code
WHERE ml.mission_id = mission.id
  AND ml.level_number = score_caps.level_number;

CREATE TABLE public.player_owned_skins (
  user_id uuid NOT NULL REFERENCES public.profiles (id) ON DELETE CASCADE,
  skin_code text NOT NULL REFERENCES public.skin_catalog (skin_code),
  purchased_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, skin_code),
  CHECK (skin_code <> 'tesh')
);

CREATE TABLE public.player_equipped_skins (
  user_id uuid PRIMARY KEY REFERENCES public.profiles (id) ON DELETE CASCADE,
  skin_code text NOT NULL REFERENCES public.skin_catalog (skin_code),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.skin_catalog ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.player_owned_skins ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.player_equipped_skins ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.skin_catalog FROM PUBLIC, anon, authenticated;
REVOKE ALL ON public.player_owned_skins FROM PUBLIC, anon, authenticated;
REVOKE ALL ON public.player_equipped_skins FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.get_player_skin_state()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_equipped_skin text;
  v_owned_skins jsonb;
  v_catalog jsonb;
  v_credits bigint;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Se requiere una sesión autenticada.';
  END IF;

  SELECT skin_code
  INTO v_equipped_skin
  FROM public.player_equipped_skins
  WHERE user_id = v_user_id;

  SELECT COALESCE(jsonb_agg(owned.skin_code ORDER BY owned.skin_code), '[]'::jsonb)
  INTO v_owned_skins
  FROM (
    SELECT 'tesh'::text AS skin_code
    UNION
    SELECT skin_code
    FROM public.player_owned_skins
    WHERE user_id = v_user_id
  ) AS owned;

  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'skin_code', skin_code,
        'display_name', display_name,
        'price', price,
        'purchasable', purchasable
      )
      ORDER BY sort_order
    ),
    '[]'::jsonb
  )
  INTO v_catalog
  FROM public.skin_catalog;

  SELECT COALESCE(coins, 0)
  INTO v_credits
  FROM public.player_wallets
  WHERE user_id = v_user_id;

  RETURN jsonb_build_object(
    'equipped_skin', COALESCE(v_equipped_skin, 'tesh'),
    'owned_skins', v_owned_skins,
    'catalog', v_catalog,
    'credits', COALESCE(v_credits, 0)
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.purchase_player_skin(p_skin_code text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_price integer;
  v_balance bigint;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Se requiere una sesión autenticada.';
  END IF;

  SELECT price
  INTO v_price
  FROM public.skin_catalog
  WHERE skin_code = p_skin_code AND purchasable;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Esta skin no está disponible para compra.';
  END IF;

  INSERT INTO public.player_wallets (user_id, coins)
  VALUES (v_user_id, 0)
  ON CONFLICT (user_id) DO NOTHING;

  SELECT coins
  INTO v_balance
  FROM public.player_wallets
  WHERE user_id = v_user_id
  FOR UPDATE;

  IF EXISTS (
    SELECT 1
    FROM public.player_owned_skins
    WHERE user_id = v_user_id AND skin_code = p_skin_code
  ) THEN
    RAISE EXCEPTION 'Ya tienes esta skin.';
  END IF;

  IF v_balance < v_price THEN
    RAISE EXCEPTION 'No tienes créditos suficientes para comprar esta skin.';
  END IF;

  UPDATE public.player_wallets
  SET coins = coins - v_price
  WHERE user_id = v_user_id;

  INSERT INTO public.player_owned_skins (user_id, skin_code)
  VALUES (v_user_id, p_skin_code);

  RETURN public.get_player_skin_state();
END;
$$;

CREATE OR REPLACE FUNCTION public.equip_player_skin(p_skin_code text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Se requiere una sesión autenticada.';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.skin_catalog
    WHERE skin_code = p_skin_code
  ) THEN
    RAISE EXCEPTION 'La skin seleccionada no existe.';
  END IF;

  IF p_skin_code <> 'tesh' AND NOT EXISTS (
    SELECT 1
    FROM public.player_owned_skins
    WHERE user_id = v_user_id AND skin_code = p_skin_code
  ) THEN
    RAISE EXCEPTION 'No has comprado esta skin.';
  END IF;

  INSERT INTO public.player_equipped_skins (user_id, skin_code, updated_at)
  VALUES (v_user_id, p_skin_code, statement_timestamp())
  ON CONFLICT (user_id) DO UPDATE
  SET skin_code = EXCLUDED.skin_code,
      updated_at = EXCLUDED.updated_at;

  RETURN public.get_player_skin_state();
END;
$$;

REVOKE ALL ON FUNCTION public.get_player_skin_state() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.purchase_player_skin(text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.equip_player_skin(text) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.get_player_skin_state() TO authenticated;
GRANT EXECUTE ON FUNCTION public.purchase_player_skin(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.equip_player_skin(text) TO authenticated;
