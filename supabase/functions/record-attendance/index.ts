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

function parseQrPayload(qrCode: string): {
  universityId: string;
  sessionId: string;
  scannedAt: Date;
} | null {
  const parts = qrCode.split("-");
  if (parts.length < 3) return null;

  const universityId = parts[0]?.trim();
  const timestampRaw = parts[parts.length - 1]?.trim();
  const sessionId = parts.slice(1, parts.length - 1).join("-").trim();

  if (!universityId || !sessionId || !timestampRaw) return null;

  // QR timestamp format from app:
  // yyyy:MM:dd:HH:mm:ss
  const t = timestampRaw.split(":");
  if (t.length != 6) return null;

  const year = Number(t[0]);
  const month = Number(t[1]);
  const day = Number(t[2]);
  const hour = Number(t[3]);
  const minute = Number(t[4]);
  const second = Number(t[5]);

  if (
    Number.isNaN(year) ||
    Number.isNaN(month) ||
    Number.isNaN(day) ||
    Number.isNaN(hour) ||
    Number.isNaN(minute) ||
    Number.isNaN(second)
  ) {
    return null;
  }

  const scannedAt = new Date(year, month - 1, day, hour, minute, second);
  if (Number.isNaN(scannedAt.getTime())) return null;

  return { universityId, sessionId, scannedAt };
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
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (!supabaseUrl || !serviceRoleKey) {
      return jsonResponse(500, {
        error: "Missing Supabase environment variables",
      });
    }

    const adminClient = createClient(supabaseUrl, serviceRoleKey);

    const payload = await req.json();
    const qrCode = String(payload?.qrCode ?? "").trim();
    if (!qrCode) {
      return jsonResponse(400, { error: "qrCode is required" });
    }

    const parsed = parseQrPayload(qrCode);
    if (!parsed) {
      return jsonResponse(400, { error: "Invalid QR format" });
    }

    const now = new Date();
    const ageMs = now.getTime() - parsed.scannedAt.getTime();
    if (ageMs < 0 || ageMs > 10000) {
      return jsonResponse(400, {
        error: "QR expired: scan must be within 10 seconds",
      });
    }

    const { data: student, error: studentErr } = await adminClient
      .from("profiles")
      .select("id, universityId, name, role")
      .eq("universityId", parsed.universityId)
      .maybeSingle();

    if (studentErr) return jsonResponse(500, { error: studentErr.message });
    if (!student) return jsonResponse(404, { error: "Student not found" });
    if (student.role !== "student") {
      return jsonResponse(400, { error: "QR does not belong to a student" });
    }

    const { data: session, error: sessionErr } = await adminClient
      .from("sessions")
      .select("id, groupId, attendance")
      .eq("id", parsed.sessionId)
      .maybeSingle();

    if (sessionErr) return jsonResponse(500, { error: sessionErr.message });
    if (!session) return jsonResponse(404, { error: "Session not found" });

    const groupId = session.groupId?.toString();
    if (!groupId) {
      return jsonResponse(400, { error: "Session has no group assigned" });
    }

    const { data: group, error: groupErr } = await adminClient
      .from("groups")
      .select("id, student_data")
      .eq("id", groupId)
      .maybeSingle();

    if (groupErr) return jsonResponse(500, { error: groupErr.message });
    if (!group) return jsonResponse(404, { error: "Group not found" });

    const students = Array.isArray(group.student_data) ? group.student_data : [];
    const isMember = students.some((s: Record<string, unknown>) => {
      const sid = s?.id?.toString?.();
      const uid = s?.universityId?.toString?.();
      return sid === student.id || uid === student.universityId;
    });

    if (!isMember) {
      return jsonResponse(403, {
        error: "Student is not a member of this session group",
      });
    }

    const attendanceMap =
      session.attendance && typeof session.attendance === "object"
        ? { ...(session.attendance as Record<string, unknown>) }
        : {};

    // Requirement: put the timestamp in attendance map for the student.
    attendanceMap[student.id.toString()] = now.toISOString();

    const { error: updateErr } = await adminClient
      .from("sessions")
      .update({ attendance: attendanceMap })
      .eq("id", session.id);

    if (updateErr) return jsonResponse(500, { error: updateErr.message });

    const { error: notifyErr } = await adminClient.from("notifications").insert({
      userId: student.id,
      title: "Attendance recorded",
      body: "Your attendance has been recorded successfully.",
      type: "success",
    });

    if (notifyErr) {
      return jsonResponse(500, { error: notifyErr.message });
    }

    return jsonResponse(200, {
      success: true,
      sessionId: session.id,
      studentId: student.id,
      attended: true,
    });
  } catch (e) {
    const message = e instanceof Error ? e.message : "Unknown error";
    return jsonResponse(500, { error: message });
  }
});

