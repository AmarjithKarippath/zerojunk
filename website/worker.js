// ZeroJunk website Worker.
// Serves the static site, the app analytics API (/api/v1/*, server/api.js), the private
// admin dashboard (/admin, server/admin.js) and POST /api/waitlist, storing sign-ups in the
// ZEROJUNKWAITING KV namespace (key = email, value = JSON with the sign-up time and source).
// Until the KV namespace is set up in wrangler.jsonc, the endpoint answers 503 and the
// page falls back to an email link, so the site still works.

import { handleApi } from "./server/api.js";
import { handleAdmin } from "./server/admin.js";

const GOOGLE_VERIFY = "/google72991cbb1fbc8b4e.html";
const EMAIL = /^[^\s@]{1,64}@[^\s@]{1,190}\.[^\s@]{2,24}$/;

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === "/api/waitlist") return waitlist(request, env);
    if (url.pathname.startsWith("/api/v1/")) return handleApi(request, env, url.pathname);
    if (url.pathname === "/admin" || url.pathname.startsWith("/admin/")) return handleAdmin(request, env, url.pathname);
    // Google Search Console ownership file. Served as-is at its exact address: the assets
    // layer would otherwise redirect "/file.html" to "/file", and the check needs a 200.
    if (url.pathname === GOOGLE_VERIFY) {
      return new Response(`google-site-verification: ${GOOGLE_VERIFY.slice(1)}`, {
        headers: { "Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-store" },
      });
    }
    return env.ASSETS.fetch(request);
  },
};

async function waitlist(request, env) {
  if (request.method !== "POST") return json({ error: "Use POST." }, 405, { Allow: "POST" });

  const wantsJson = (request.headers.get("Accept") || "").includes("application/json");
  let email = "", trap = "", source = "website";
  try {
    const type = request.headers.get("Content-Type") || "";
    if (type.includes("application/json")) {
      const body = await request.json();
      email = String(body.email || ""); trap = String(body.company || ""); source = String(body.source || source);
    } else {
      const form = await request.formData();
      email = String(form.get("email") || ""); trap = String(form.get("company") || ""); source = String(form.get("source") || source);
    }
  } catch {
    return reply(wantsJson, 400, "invalid");
  }

  email = email.trim().toLowerCase();
  // Bots fill the hidden "company" field; pretend it worked.
  if (trap) return reply(wantsJson, 200, "joined");
  if (!EMAIL.test(email)) return reply(wantsJson, 400, "invalid");
  if (!env.ZEROJUNKWAITING) return reply(wantsJson, 503, "unavailable");

  const existing = await env.ZEROJUNKWAITING.get(email);
  if (!existing) {
    await env.ZEROJUNKWAITING.put(email, JSON.stringify({
      joinedAt: new Date().toISOString(),
      source: source.slice(0, 40),
      list: "ios-launch",
    }));
  }
  return reply(wantsJson, 200, "joined");
}

function reply(wantsJson, status, result) {
  if (wantsJson) return json({ result }, status);
  // A plain form post without JavaScript: go back to the page with a message.
  return new Response(null, { status: 303, headers: { Location: `/?waitlist=${result}#waitlist` } });
}

function json(data, status = 200, headers = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", "Cache-Control": "no-store", ...headers },
  });
}
