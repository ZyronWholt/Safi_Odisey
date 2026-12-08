const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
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

  let identityResponse: Response;
  try {
    identityResponse = await fetch(`${supabaseUrl}/auth/v1/user`, {
      headers: {
        apikey: anonKey,
        Authorization: `Bearer ${tokenMatch[1]}`,
      },
    });
  } catch (error) {
    console.error("No se pudo validar la sesión para eliminar la cuenta:", error);
    return jsonResponse(502, { error: "No se pudo validar la sesión con Supabase." });
  }
  if (!identityResponse.ok) {
    return jsonResponse(401, { error: "La sesión no es válida o expiró." });
  }

  let identity: unknown;
  try {
    identity = await identityResponse.json();
  } catch (error) {
    console.error("Supabase devolvió una identidad no válida:", error);
    return jsonResponse(502, { error: "Supabase devolvió una identidad no válida." });
  }
  if (
    typeof identity !== "object" ||
    identity === null ||
    !("id" in identity) ||
    typeof identity.id !== "string"
  ) {
    return jsonResponse(401, { error: "La sesión no contiene una identidad válida." });
  }

  let deletionResponse: Response;
  try {
    deletionResponse = await fetch(
      `${supabaseUrl}/auth/v1/admin/users/${encodeURIComponent(identity.id)}`,
      {
        method: "DELETE",
        headers: {
          apikey: serviceKey,
          Authorization: `Bearer ${serviceKey}`,
        },
      },
    );
  } catch (error) {
    console.error("No se pudo solicitar la eliminación de la cuenta:", error);
    return jsonResponse(502, { error: "No se pudo contactar con Supabase para eliminar la cuenta." });
  }
  if (!deletionResponse.ok) {
    console.error("Supabase rechazó la eliminación de la cuenta. HTTP:", deletionResponse.status);
    return jsonResponse(502, { error: "Supabase no pudo eliminar la cuenta." });
  }

  return jsonResponse(200, { ok: true });
});
