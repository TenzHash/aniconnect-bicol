// Sends an FCM push to every device of the notification's recipient.
// Triggered by a Database Webhook on INSERT into public.notifications.
//
// Secrets (supabase secrets set ...):
//   FIREBASE_SERVICE_ACCOUNT  full JSON of a Firebase service account key
//   WEBHOOK_SECRET            any long random string; also set as the x-webhook-secret header on the webhook
// SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are provided automatically inside Edge Functions
// (the service-role key stays on the server and is never put in the app).
import { createClient } from "npm:@supabase/supabase-js@2";
import { importPKCS8, SignJWT } from "npm:jose@5";

const sa = JSON.parse(Deno.env.get("FIREBASE_SERVICE_ACCOUNT")!);
const webhookSecret = Deno.env.get("WEBHOOK_SECRET")!;
const admin = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
);

async function googleAccessToken(): Promise<string> {
  const key = await importPKCS8(sa.private_key, "RS256");
  const now = Math.floor(Date.now() / 1000);
  const assertion = await new SignJWT({
    scope: "https://www.googleapis.com/auth/firebase.messaging",
  })
    .setProtectedHeader({ alg: "RS256", typ: "JWT" })
    .setIssuer(sa.client_email)
    .setSubject(sa.client_email)
    .setAudience("https://oauth2.googleapis.com/token")
    .setIssuedAt(now)
    .setExpirationTime(now + 3600)
    .sign(key);

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  const json = await res.json();
  if (!res.ok) throw new Error(`Google auth failed: ${JSON.stringify(json)}`);
  return json.access_token as string;
}

Deno.serve(async (req) => {
  if (req.headers.get("x-webhook-secret") !== webhookSecret) {
    return new Response("forbidden", { status: 403 });
  }
  const payload = await req.json();
  const rec = payload?.record;
  if (!rec?.user_id) return new Response("no record", { status: 400 });

  const { data: tokens, error } = await admin
    .from("device_tokens")
    .select("token")
    .eq("user_id", rec.user_id);
  if (error) return new Response(error.message, { status: 500 });
  if (!tokens?.length) return new Response("no devices");

  const accessToken = await googleAccessToken();
  for (const { token } of tokens) {
    const res = await fetch(
      `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`,
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          message: {
            token,
            notification: { title: rec.title, body: rec.message },
            data: { order_id: String(rec.order_id ?? "") },
          },
        }),
      },
    );
    if (!res.ok) {
      const text = await res.text();
      // Remove tokens for uninstalled apps; keep everything else for retry.
      if (res.status === 404 || text.includes("UNREGISTERED")) {
        await admin.from("device_tokens").delete().eq("token", token);
      } else {
        console.error("FCM error", res.status, text);
      }
    }
  }
  return new Response("ok");
});
