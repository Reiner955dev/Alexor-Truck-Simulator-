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

  const length = Number(req.headers.get("content-length") ?? "0");
  if (length > 40000) return respond(413, { error: "payload_too_large" });
  let body: unknown;
  try { body = await req.json(); } catch { return respond(400, { error: "invalid_json" }); }
  if (!object(body)) return respond(400, { error: "invalid_payload" });

  if (body.action === "create_profile") {
    const localId = body.local_profile_id;
    const driver = body.driver_name;
    const company = body.company_name;
    const gender = body.gender;
    const truck = body.preferred_truck;
    if (!textField(localId, 64) || !/^[a-zA-Z0-9_-]+$/.test(localId)
      || !textField(driver, 40) || !textField(company, 60)
      || !["Hombre", "Mujer", "Sin especificar"].includes(String(gender))
      || !textField(truck, 40)) return respond(400, { error: "invalid_profile_fields" });
    const { data, error } = await admin.from("player_profiles").upsert({
      user_id: session.user.id, local_profile_id: localId, driver_name: driver.trim(),
      gender, company_name: company.trim(), preferred_truck: truck,
    }, { onConflict: "user_id,local_profile_id" })
      .select("id,local_profile_id,driver_name,gender,company_name,preferred_truck,level,xp,created_at").single();
    if (error) return respond(400, { error: "profile_save_failed" });
    return respond(200, { profile: data });
  }

  if (body.action === "save") {
    const profileId = body.profile_id;
    const save = body.save_data;
    if (typeof profileId !== "string" || !/^[0-9a-f-]{36}$/i.test(profileId) || !object(save))
      return respond(400, { error: "invalid_save_fields" });
    const permitted = new Set(["truck_state", "settings", "route_state", "playtime_seconds", "ui_preferences"]);
    if (Object.keys(save).some((key) => !permitted.has(key)))
      return respond(400, { error: "save_contains_forbidden_fields" });
    if (new TextEncoder().encode(JSON.stringify(save)).length > 24000)
      return respond(413, { error: "save_too_large" });
    if (save.playtime_seconds !== undefined && (!Number.isInteger(save.playtime_seconds)
      || Number(save.playtime_seconds) < 0 || Number(save.playtime_seconds) > 100000000))
      return respond(400, { error: "invalid_playtime" });

    const { data: profile, error: profileError } = await admin.from("player_profiles")
      .select("id").eq("id", profileId).eq("user_id", session.user.id).maybeSingle();
    if (profileError || !profile) return respond(404, { error: "profile_not_found" });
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
