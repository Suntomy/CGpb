import { createClient } from "@supabase/supabase-js";
import { createOpayPayment, generateReference } from "../../lib/opay.js";
const admin = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_SERVICE_ROLE_KEY);
export default async function handler(req, res) {
  if (req.method !== "POST") return res.status(405).json({ error: "Method not allowed" });
  try {
    const token = req.headers.authorization?.replace(/^Bearer\\s+/i, "");
    if (!token) return res.status(401).json({ error: "Login required" });
    const authClient = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_ANON_KEY,
      { global: { headers: { Authorization: `Bearer ${token}` } } });
    const { data: auth, error: authError } = await authClient.auth.getUser();
    if (authError || !auth.user) return res.status(401).json({ error: "Invalid session" });
    const { amountNaira } = req.body || {};
    if (!Number.isSafeInteger(amountNaira) || amountNaira < 100 || amountNaira > 1000000)
      return res.status(400).json({ error: "Enter a valid amount in whole naira" });
    const reference = generateReference();
    const amountKobo = amountNaira * 100;
    const { error } = await admin.from("gpb_payment_intents").insert({
      reference, user_id: auth.user.id, provider: "OPAY",
      amount_minor: amountKobo, currency: "NGN", status: "PENDING"
    });
    if (error) throw error;
    const payment = await createOpayPayment({ reference, amountKobo, user: {
      id: auth.user.id, name: auth.user.user_metadata?.full_name || "GPB Customer", email: auth.user.email
    }});
    await admin.from("gpb_payment_intents").update({
      provider_order_id: payment.orderNo, checkout_url: payment.cashierUrl
    }).eq("reference", reference);
    return res.status(200).json({ success: true, reference, status: "PENDING", cashierUrl: payment.cashierUrl });
  } catch (e) {
    console.error("OPay create error:", e.message);
    return res.status(500).json({ error: "Unable to create payment request" });
  }
}