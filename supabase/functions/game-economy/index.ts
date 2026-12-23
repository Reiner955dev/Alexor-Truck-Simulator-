import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const headers = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
  "Cache-Control": "no-store",
};
const respond = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), { status, headers });
const isObject = (v: unknown): v is Record<string, unknown> =>
  typeof v === "object" && v !== null && !Array.isArray(v);

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers });
  if (req.method !== "POST") return respond(405, { error: "method_not_allowed" });
  const auth = req.headers.get("Authorization") ?? "";
  const token = auth.startsWith("Bearer ") ? auth.slice(7) : "";
  if (!token) return respond(401, { error: "authentication_required" });

  const url = Deno.env.get("SUPABASE_URL");
  const anon = Deno.env.get("SUPABASE_ANON_KEY");
  const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !anon || !service) return respond(503, { error: "server_configuration_unavailable" });
  const authClient = createClient(url, anon, { auth: { persistSession: false, autoRefreshToken: false } });
  const { data: session, error: authError } = await authClient.auth.getUser(token);
  if (authError || !session.user) return respond(401, { error: "invalid_session" });

  const admin = createClient(url, service, { auth: { persistSession: false, autoRefreshToken: false } });
  const { data: allowed, error: limitError } = await admin.rpc("consume_api_rate_limit", {
    p_user_id: session.user.id, p_bucket: "game-economy", p_max_requests: 20, p_window_seconds: 60,
  });
  if (limitError) return respond(503, { error: "rate_limit_unavailable" });
  if (allowed !== true) return respond(429, { error: "rate_limit_exceeded" });

  let rawBody: string;
  try { rawBody = await req.text(); } catch { return respond(400, { error: "invalid_body" }); }
  if (new TextEncoder().encode(rawBody).length > 8000) return respond(413, { error: "payload_too_large" });
  let body: unknown;
  try { body = JSON.parse(rawBody); } catch { return respond(400, { error: "invalid_json" }); }
  if (!isObject(body) || !isObject(body.payload)) return respond(400, { error: "invalid_payload" });
  const profileId = body.profile_id, requestId = body.request_id, action = body.action;
  const actions = ["buy_truck", "hire_driver", "buy_garage", "refuel", "start_delivery", "complete_delivery"];
  if (typeof profileId !== "string" || !/^[0-9a-f-]{36}$/i.test(profileId)
    || typeof requestId !== "string" || !/^[0-9a-f-]{36}$/i.test(requestId)
    || !actions.includes(String(action))) return respond(400, { error: "invalid_transaction_fields" });

  const payload = body.payload;
  if (action === "buy_truck" && (Object.keys(payload).length !== 1 ||
    !["long_haul", "heavy_duty"].includes(String(payload.truck_id)))) return respond(400, { error: "invalid_truck_purchase" });
  if (action === "hire_driver" && (Object.keys(payload).length !== 1 ||
    typeof payload.driver_name !== "string" || payload.driver_name.trim().length < 2 ||
    payload.driver_name.trim().length > 40)) return respond(400, { error: "invalid_driver" });
  if (action === "buy_garage" && (Object.keys(payload).length !== 1 ||
    !["Portland", "Sacramento", "Los Angeles", "San Francisco", "Las Vegas"].includes(String(payload.city))))
    return respond(400, { error: "invalid_garage_city" });
  if (action === "refuel" && (Object.keys(payload).length !== 1 ||
    typeof payload.liters !== "number" || !Number.isFinite(payload.liters) ||
    payload.liters <= 0 || payload.liters > 100)) return respond(400, { error: "invalid_fuel_amount" });
  if (action === "start_delivery" && (Object.keys(payload).length !== 1 ||
    !["lumber_seattle_portland", "container_tacoma_olympia", "materials_everett_vancouver"].includes(String(payload.offer_key))))
    return respond(400, { error: "invalid_delivery_offer" });
  if (action === "complete_delivery" && (Object.keys(payload).length !== 1 ||
    typeof payload.mission_id !== "string" || !/^[0-9a-f-]{36}$/i.test(payload.mission_id)))
    return respond(400, { error: "invalid_mission_id" });

  const { data, error } = await admin.rpc("apply_game_transaction", {
    p_user_id: session.user.id, p_profile_id: profileId,
    p_request_id: requestId, p_action: action, p_payload: payload,
  });
  if (error) return respond(503, { error: "transaction_service_unavailable" });
  if (!isObject(data)) return respond(500, { error: "invalid_transaction_response" });
  if (data.ok === true && action === "refuel") {
    const { data: profile } = await admin.from("player_profiles").select("fuel_level")
      .eq("id", profileId).eq("user_id", session.user.id).maybeSingle();
    if (profile) data.fuel_level = profile.fuel_level;
  }
  const status = data.ok === true ? 200 :
    data.error === "profile_not_found" || data.error === "mission_not_found" ? 404 :
    data.error === "insufficient_funds" || data.error === "mission_already_active" ? 409 :
    data.error === "mission_too_fast" ? 425 : 400;
  return respond(status, data);
});