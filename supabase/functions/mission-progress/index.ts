const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const missionCodes = new Set([
  "biologia",
  "ingenieria_industrial",
  "ingenieria_civil",
  "ingenieria_mecatronica",
  "sistemas",
  "gastronomia",
  "admin_cafeteria",
  "admin_cuentas",
  "admin_presupuesto",
]);

type MissionLevel = {
  id: number;
  level_number: number;
  max_stars: number;
  max_points: number | null;
};

function jsonResponse(status: number, data: Record<string, unknown>): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (request: Request): Promise<Response> => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return jsonResponse(405, { error: "Método no permitido." });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !anonKey || !serviceKey) {
    console.error("Falta configurar la URL o las claves del proyecto Supabase.");
    return jsonResponse(500, { error: "El endpoint no está configurado." });
  }

  const authorization = request.headers.get("Authorization");
  const tokenMatch = authorization?.match(/^Bearer\s+(.+)$/i);
  if (!tokenMatch) {
    return jsonResponse(401, { error: "Se requiere una sesión autenticada." });
  }

  let input: Record<string, unknown>;
  try {
    const body: unknown = await request.json();
    if (typeof body !== "object" || body === null || Array.isArray(body)) {
      return jsonResponse(400, { error: "El cuerpo de la solicitud debe ser un objeto JSON." });
    }
    input = body as Record<string, unknown>;
  } catch {
    return jsonResponse(400, { error: "El cuerpo de la solicitud no contiene JSON válido." });
  }

  let userResponse: Response;
  try {
    userResponse = await fetch(`${supabaseUrl}/auth/v1/user`, {
      headers: {
        apikey: anonKey,
        Authorization: `Bearer ${tokenMatch[1]}`,
      },
    });
  } catch (error) {
    console.error("No se pudo validar la sesión:", error);
    return jsonResponse(502, { error: "No se pudo validar la sesión con Supabase." });
  }
  if (!userResponse.ok) {
    return jsonResponse(401, { error: "La sesión no es válida o expiró." });
  }

  const user: unknown = await userResponse.json();
  if (typeof user !== "object" || user === null || !("id" in user) || typeof user.id !== "string") {
    return jsonResponse(401, { error: "Supabase devolvió una identidad inválida." });
  }
  const userId = user.id;

  const action = input.action;
  const restHeaders = {
    apikey: serviceKey,
    Authorization: `Bearer ${serviceKey}`,
    "Content-Type": "application/json",
  };

  if (action === "save_state") {
    const mapCode = input.map_code;
    const positionX = input.position_x;
    const positionY = input.position_y;
    if (
      typeof mapCode !== "string" ||
      typeof positionX !== "number" ||
      !Number.isFinite(positionX) ||
      Math.abs(positionX) > 1_000_000 ||
      typeof positionY !== "number" ||
      !Number.isFinite(positionY) ||
      Math.abs(positionY) > 1_000_000
    ) {
      return jsonResponse(400, { error: "El mapa o la posición del jugador no son válidos." });
    }

    const mapUrl = new URL(`${supabaseUrl}/rest/v1/maps`);
    mapUrl.search = new URLSearchParams({
      select: "id",
      code: `eq.${mapCode}`,
    }).toString();
    let mapResponse: Response;
    try {
      mapResponse = await fetch(mapUrl, { headers: restHeaders });
    } catch (error) {
      console.error("No se pudo consultar el mapa del jugador:", error);
      return jsonResponse(502, { error: "No se pudo consultar el mapa del jugador." });
    }
    if (!mapResponse.ok) {
      console.error("Error al consultar el mapa:", await mapResponse.text());
      return jsonResponse(502, { error: "No se pudo consultar el mapa del jugador." });
    }
    const maps: unknown = await mapResponse.json();
    if (!Array.isArray(maps) || maps.length !== 1 || !Number.isInteger(maps[0].id)) {
      return jsonResponse(404, { error: "El mapa no está registrado en Supabase." });
    }

    const stateUrl = new URL(`${supabaseUrl}/rest/v1/player_state`);
    stateUrl.searchParams.set("on_conflict", "user_id");
    let stateResponse: Response;
    try {
      stateResponse = await fetch(stateUrl, {
        method: "POST",
        headers: {
          ...restHeaders,
          Prefer: "resolution=merge-duplicates,return=minimal",
        },
        body: JSON.stringify({
          user_id: userId,
          map_id: maps[0].id,
          position_x: positionX,
          position_y: positionY,
        }),
      });
    } catch (error) {
      console.error("No se pudo guardar el estado del jugador:", error);
      return jsonResponse(502, { error: "No se pudo guardar el estado del jugador." });
    }
    if (!stateResponse.ok) {
      console.error("Error al guardar el estado:", await stateResponse.text());
      return jsonResponse(502, { error: "No se pudo guardar el estado del jugador." });
    }
    return jsonResponse(200, { ok: true });
  }

  if (action === "heartbeat") {
    let heartbeatResponse: Response;
    try {
      heartbeatResponse = await fetch(
        `${supabaseUrl}/rest/v1/rpc/add_player_playtime_heartbeat`,
        {
          method: "POST",
          headers: restHeaders,
          body: JSON.stringify({ p_user_id: userId }),
        },
      );
    } catch (error) {
      console.error("No se pudo registrar el tiempo de juego:", error);
      return jsonResponse(502, { error: "No se pudo registrar el tiempo de juego." });
    }
    if (!heartbeatResponse.ok) {
      console.error("Error al registrar tiempo de juego:", await heartbeatResponse.text());
      return jsonResponse(502, { error: "No se pudo registrar el tiempo de juego." });
    }
    return jsonResponse(200, { ok: true });
  }

  const missionCode = input.mission_code;
  const levelNumber = input.level_number;
  if (
    (action !== "record" && action !== "reset") ||
    typeof missionCode !== "string" ||
    !missionCodes.has(missionCode)
  ) {
    return jsonResponse(400, { error: "La misión o acción solicitada no es válida." });
  }

  const missionUrl = new URL(`${supabaseUrl}/rest/v1/missions`);
  missionUrl.search = new URLSearchParams({
    select: "id",
    code: `eq.${missionCode}`,
    is_active: "eq.true",
  }).toString();

  let missionResponse: Response;
  try {
    missionResponse = await fetch(missionUrl, { headers: restHeaders });
  } catch (error) {
    console.error("No se pudo consultar el catálogo de misiones:", error);
    return jsonResponse(502, { error: "No se pudo consultar el catálogo de misiones." });
  }
  if (!missionResponse.ok) {
    console.error("Error al consultar misiones:", await missionResponse.text());
    return jsonResponse(502, { error: "No se pudo consultar el catálogo de misiones." });
  }
  const missions: unknown = await missionResponse.json();
  if (!Array.isArray(missions) || missions.length !== 1 || typeof missions[0].id !== "number") {
    return jsonResponse(404, { error: "La misión no está registrada en Supabase." });
  }
  const missionId = missions[0].id as number;

  const levelsUrl = new URL(`${supabaseUrl}/rest/v1/mission_levels`);
  levelsUrl.search = new URLSearchParams({
    select: "id,level_number,max_stars,max_points",
    mission_id: `eq.${missionId}`,
  }).toString();

  let levelsResponse: Response;
  try {
    levelsResponse = await fetch(levelsUrl, { headers: restHeaders });
  } catch (error) {
    console.error("No se pudieron consultar los niveles:", error);
    return jsonResponse(502, { error: "No se pudieron consultar los niveles de la misión." });
  }
  if (!levelsResponse.ok) {
    console.error("Error al consultar niveles:", await levelsResponse.text());
    return jsonResponse(502, { error: "No se pudieron consultar los niveles de la misión." });
  }
  const levels: unknown = await levelsResponse.json();
  if (!Array.isArray(levels)) {
    return jsonResponse(502, { error: "Supabase devolvió niveles en un formato inválido." });
  }

  const userFilter = `user_id=eq.${userId}`;
  if (action === "reset") {
    const levelIds = levels
      .filter((level: MissionLevel) => Number.isInteger(level.id))
      .map((level: MissionLevel) => level.id);
    if (levelIds.length === 0) {
      return jsonResponse(200, { ok: true, deleted: 0 });
    }

    const deleteUrl = new URL(`${supabaseUrl}/rest/v1/player_level_attempts`);
    deleteUrl.search = new URLSearchParams({
      user_id: `eq.${userId}`,
      mission_level_id: `in.(${levelIds.join(",")})`,
    }).toString();
    let deleteResponse: Response;
    try {
      deleteResponse = await fetch(deleteUrl, {
        method: "DELETE",
        headers: restHeaders,
      });
    } catch (error) {
      console.error("No se pudo reiniciar el progreso:", error);
      return jsonResponse(502, { error: "No se pudo reiniciar el progreso en Supabase." });
    }
    if (!deleteResponse.ok) {
      console.error("Error al reiniciar progreso:", await deleteResponse.text());
      return jsonResponse(502, { error: "No se pudo reiniciar el progreso en Supabase." });
    }
    return jsonResponse(200, { ok: true });
  }

  if (!Number.isInteger(levelNumber)) {
    return jsonResponse(400, { error: "El nivel debe ser un número entero." });
  }
  const level = levels.find(
    (row: MissionLevel) => row.level_number === levelNumber,
  ) as MissionLevel | undefined;
  if (!level) {
    return jsonResponse(404, { error: "El nivel no está registrado para esta misión." });
  }

  const stars = input.stars;
  const points = input.points;
  const errors = input.errors ?? null;
  const durationSeconds = input.duration_seconds ?? null;
  if (
    !Number.isInteger(stars) ||
    (stars as number) < 0 ||
    (stars as number) > level.max_stars ||
    !Number.isSafeInteger(points) ||
    (points as number) < 0 ||
    (level.max_points !== null && (points as number) > level.max_points) ||
    (errors !== null && (!Number.isSafeInteger(errors) || (errors as number) < 0)) ||
    (durationSeconds !== null &&
      (!Number.isSafeInteger(durationSeconds) || (durationSeconds as number) < 0))
  ) {
    return jsonResponse(400, { error: "El resultado no cumple los límites del nivel." });
  }

  let insertResponse: Response;
  try {
    insertResponse = await fetch(
      `${supabaseUrl}/rest/v1/rpc/record_mission_result_and_award_credit`,
      {
        method: "POST",
        headers: restHeaders,
        body: JSON.stringify({
          p_user_id: userId,
          p_mission_level_id: level.id,
          p_stars: stars,
          p_points: points,
          p_errors: errors,
          p_duration_seconds: durationSeconds,
        }),
      },
    );
  } catch (error) {
    console.error("No se pudo guardar el resultado:", error);
    return jsonResponse(502, { error: "No se pudo guardar el resultado en Supabase." });
  }
  if (!insertResponse.ok) {
    console.error("Error al guardar resultado y acreditar créditos:", await insertResponse.text());
    return jsonResponse(502, { error: "No se pudo guardar el resultado en Supabase." });
  }

  const savedRows: unknown = await insertResponse.json();
  return jsonResponse(200, { ok: true, result: savedRows });
});
