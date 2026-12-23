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
const object = (v: unknown): v is Record<string, unknown> =>
  typeof v === "object" && v !== null && !Array.isArray(v);
const textField = (v: unknown, max: number): v is string =>
  typeof v === "string" && v.trim().length > 0 && v.trim().length <= max;

function validateSave(s: Record<string, unknown>): boolean {
  const allowed = new Set(["truck_state", "settings", "route_state", "playtime_seconds", "ui_preferences"]);
  if (Object.keys(s).some(k => !allowed.has(k))) return false;
  if (s.playtime_seconds !== undefined &&
    (!Number.isInteger(s.playtime_seconds) || Number(s.playtime_seconds) < 0 || Number(s.playtime_seconds) > 100000000)) return false;

  if (s.truck_state !== undefined) {
    if (!object(s.truck_state) || Object.keys(s.truck_state).some(k => !["truck_id", "paint_id", "camera_mode"].includes(k))) return false;
    if (s.truck_state.truck_id !== undefined && !textField(s.truck_state.truck_id, 40)) return false;
    if (s.truck_state.paint_id !== undefined && !textField(s.truck_state.paint_id, 32)) return false;
    if (s.truck_state.camera_mode !== undefined &&
      (!Number.isInteger(s.truck_state.camera_mode) || Number(s.truck_state.camera_mode) < 0 || Number(s.truck_state.camera_mode) > 2)) return false;
  }
  if (s.route_state !== undefined) {
    if (!object(s.route_state) || Object.keys(s.route_state).some(k => !["route_id", "checkpoint"].includes(k))) return false;
    if (s.route_state.route_id !== undefined && s.route_state.route_id !== "starter_route") return false;
    if (s.route_state.checkpoint !== undefined &&
      (!Number.isInteger(s.route_state.checkpoint) || Number(s.route_state.checkpoint) < 0 || Number(s.route_state.checkpoint) > 10000)) return false;
  }
  if (s.settings !== undefined) {
    if (!object(s.settings) || Object.keys(s.settings).some(k => !["master_volume", "music_volume", "sfx_volume", "sensitivity", "graphics_quality"].includes(k))) return false;
    for (const k of ["master_volume", "music_volume", "sfx_volume"]) {
      const v = s.settings[k];
      if (v !== undefined && (typeof v !== "number" || !Number.isFinite(v) || v < 0 || v > 1)) return false;
    }
    if (s.settings.sensitivity !== undefined &&
      (typeof s.settings.sensitivity !== "number" || s.settings.sensitivity < 0.1 || s.settings.sensitivity > 3)) return false;
    if (s.settings.graphics_quality !== undefined && !["low", "medium", "high"].includes(String(s.settings.graphics_quality))) return false;
  }
  if (s.ui_preferences !== undefined) {
    if (!object(s.ui_preferences) || Object.keys(s.ui_preferences).some(k => !["hud_scale", "language"].includes(k))) return false;
    if (s.ui_preferences.hud_scale !== undefined &&
      (typeof s.ui_preferences.hud_scale !== "number" || s.ui_preferences.hud_scale < 0.7 || s.ui_preferences.hud_scale > 1.4)) return false;
    if (s.ui_preferences.language !== undefined && !["es", "en"].includes(String(s.ui_preferences.language))) return false;
  }
  return true;
}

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
    p_user_id: session.user.id, p_bucket: "game-save", p_max_requests: 60, p_window_seconds: 60,
  });
  if (limitError) return respond(503, { error: "rate_limit_unavailable" });
  if (allowed !== true) return respond(429, { error: "rate_limit_exceeded" });

  let rawBody: string;
  try { rawBody = await req.text(); } catch { return respond(400, { error: "invalid_body" }); }
  if (new TextEncoder().encode(rawBody).length > 40000) return respond(413, { error: "payload_too_large" });
  let body: unknown;
  try { body = JSON.parse(rawBody); } catch { return respond(400, { error: "invalid_json" }); }
  if (!object(body)) return respond(400, { error: "invalid_payload" });

  if (body.action === "create_profile") {
    const localId = body.local_profile_id, driver = body.driver_name;
    const company = body.company_name, gender = body.gender, truck = body.preferred_truck;
    if (!textField(localId, 64) || !/^[a-zA-Z0-9_-]+$/.test(localId)
      || !textField(driver, 40) || !textField(company, 60)
      || !["Hombre", "Mujer", "Sin especificar"].includes(String(gender))
      || truck !== "alexor_daycab") return respond(400, { error: "invalid_profile_fields" });
    const { data: existingProfile, error: existingError } = await admin.from("player_profiles")
      .select("id").eq("user_id", session.user.id).eq("local_profile_id", localId).maybeSingle();
    if (existingError) return respond(503, { error: "profile_lookup_failed" });
    if (!existingProfile) {
      const { count, error: countError } = await admin.from("player_profiles")
        .select("id", { count: "exact", head: true }).eq("user_id", session.user.id);
      if (countError) return respond(503, { error: "profile_limit_check_failed" });
      if ((count ?? 0) >= 3) return respond(409, { error: "profile_limit_reached" });
    }
    const { data, error } = await admin.from("player_profiles").upsert({
      user_id: session.user.id, local_profile_id: localId, driver_name: driver.trim(),
      gender, company_name: company.trim(), preferred_truck: "alexor_daycab",
    }, { onConflict: "user_id,local_profile_id" })
      .select("id,local_profile_id,driver_name,gender,company_name,preferred_truck,level,xp,money,fuel_level,created_at").single();
    if (error) return respond(400, { error: "profile_save_failed" });
    return respond(200, { profile: data });
  }

  if (body.action === "save") {
    const profileId = body.profile_id, save = body.save_data;
    if (typeof profileId !== "string" || !/^[0-9a-f-]{36}$/i.test(profileId) || !object(save))
      return respond(400, { error: "invalid_save_fields" });
    if (!validateSave(save)) return respond(400, { error: "save_contains_invalid_or_forbidden_fields" });
    if (new TextEncoder().encode(JSON.stringify(save)).length > 24000)
      return respond(413, { error: "save_too_large" });
    const { data: profile, error: profileError } = await admin.from("player_profiles")
      .select("id").eq("id", profileId).eq("user_id", session.user.id).maybeSingle();
    if (profileError || !profile) return respond(404, { error: "profile_not_found" });

    const truckId = isObject(save.truck_state) ? save.truck_state.truck_id : undefined;
    if (typeof truckId === "string" && truckId !== "alexor_daycab") {
      const { data: ownedTruck, error: truckError } = await admin.from("player_vehicles")
        .select("vehicle_key").eq("user_id", session.user.id)
        .eq("profile_id", profileId).eq("vehicle_key", truckId).maybeSingle();
      if (truckError) return respond(503, { error: "vehicle_ownership_check_failed" });
      if (!ownedTruck) return respond(403, { error: "truck_not_owned" });
    }
    const { error } = await admin.from("player_saves").upsert({
      user_id: session.user.id, profile_id: profileId, save_slot: "main",
      save_data: save, save_version: 1, updated_at: new Date().toISOString(),
    }, { onConflict: "user_id,profile_id,save_slot" });
    if (error) return respond(400, { error: "save_failed" });
    return respond(200, { saved: true });
  }

  if (body.action === "load") {
    const profileId = body.profile_id;
    if (typeof profileId !== "string" || !/^[0-9a-f-]{36}$/i.test(profileId))
      return respond(400, { error: "invalid_profile_id" });
    const { data, error } = await admin.from("player_saves").select("save_data,save_version,updated_at")
      .eq("profile_id", profileId).eq("user_id", session.user.id).maybeSingle();
    if (error) return respond(400, { error: "load_failed" });
    return data ? respond(200, { found: true, ...data }) : respond(200, { found: false, save_data: {} });
  }
  return respond(400, { error: "unsupported_action" });
});