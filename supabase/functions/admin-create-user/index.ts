import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(status: number, body: Record<string, unknown>) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse(405, { error: "Method not allowed" });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (!supabaseUrl || !anonKey || !serviceRoleKey) {
      return jsonResponse(500, {
        error: "Missing Supabase environment variables",
      });
    }

    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return jsonResponse(401, { error: "Missing Authorization header" });
    }

    const userClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const adminClient = createClient(supabaseUrl, serviceRoleKey);

    const { data: userData, error: userErr } = await userClient.auth.getUser();
    if (userErr || !userData.user) {
      return jsonResponse(401, { error: "Invalid user token" });
    }

    const callerId = userData.user.id;
    const { data: callerProfile, error: callerProfileErr } = await userClient
      .from("profiles")
      .select("role")
      .eq("id", callerId)
      .single();

    if (callerProfileErr || !callerProfile) {
      return jsonResponse(403, { error: "Caller profile not found" });
    }

    if (callerProfile.role !== "admin") {
      return jsonResponse(403, { error: "Only admins can create users" });
    }

    const payload = await req.json();
    const name = String(payload?.name ?? "").trim();
    const email = String(payload?.email ?? "").trim().toLowerCase();
    const password = String(payload?.password ?? "");
    const universityId = String(payload?.universityId ?? "").trim();
    const role = String(payload?.role ?? "").trim();

    if (!name || !email || !password || !universityId || !role) {
      return jsonResponse(400, { error: "Missing required fields" });
    }

    if (!["student", "instructor", "admin"].includes(role)) {
      return jsonResponse(400, { error: "Invalid role" });
    }

    const { data: existingUni, error: existingUniErr } = await adminClient
      .from("profiles")
      .select("id")
      .eq("universityId", universityId)
      .maybeSingle();

    if (existingUniErr) {
      return jsonResponse(500, { error: existingUniErr.message });
    }
    if (existingUni) {
      return jsonResponse(409, { error: "University ID already exists" });
    }

    const { data: existingEmail, error: existingEmailErr } = await adminClient
      .from("profiles")
      .select("id")
      .eq("email", email)
      .maybeSingle();

    if (existingEmailErr) {
      return jsonResponse(500, { error: existingEmailErr.message });
    }
    if (existingEmail) {
      return jsonResponse(409, { error: "Email already exists" });
    }

    const { data: createdUser, error: createErr } =
      await adminClient.auth.admin.createUser({
        email,
        password,
        email_confirm: true,
      });

    if (createErr || !createdUser.user) {
      return jsonResponse(400, {
        error: createErr?.message ?? "Failed to create auth user",
      });
    }

    const userId = createdUser.user.id;
    const { error: profileErr } = await adminClient.from("profiles").insert({
      id: userId,
      universityId,
      name,
      email,
      role,
    });

    if (profileErr) {
      await adminClient.auth.admin.deleteUser(userId);
      return jsonResponse(500, { error: profileErr.message });
    }

    return jsonResponse(200, { id: userId });
  } catch (e) {
    const msg = e instanceof Error ? e.message : "Unknown error";
    return jsonResponse(500, { error: msg });
  }
});

