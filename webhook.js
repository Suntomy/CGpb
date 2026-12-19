import { createClient } from "@supabase/supabase-js";
import { verifyOpayCallback } from "../../lib/opay.js";
const admin = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_SERVICE_ROLE_KEY);
export default async function handler(req, res) {
  if (req.method !== "POST") return res.status(405).end();
  try {
    // Fails closed until the provider's current signature scheme is validated.
    if (!verifyOpayCallback(req.body)) return res.status(401).json({ error: "Invalid/unverified provider callback" });
    // After signature validation, call a single atomic SQL function that locks
    // the pending intent, verifies amount/currency/reference and posts a balanced journal.
    return res.status(501).json({ error: "Ledger posting must be enabled after provider certification" });
  } catch (e) {
    console.error("OPay webhook rejected:", e.message);
    return res.status(503).json({ error: "Webhook processing is not enabled" });
  }
}