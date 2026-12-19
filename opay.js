// OPay adapter scaffold. Confirm the exact current API contract and
// signature algorithm with OPay merchant technical support before enabling live mode.
import crypto from "node:crypto";
export const OPAY_URL = process.env.OPAY_MODE === "live"
  ? "https://liveapi.opaycheckout.com"
  : "https://testapi.opaycheckout.com";
export function generateReference() {
  return "GPB" + Date.now() + crypto.randomBytes(5).toString("hex").toUpperCase();
}
export async function createOpayPayment({ reference, amountKobo, user }) {
  if (!process.env.OPAY_MERCHANT_ID || !process.env.OPAY_PUBLIC_KEY || !process.env.APP_URL) {
    throw new Error("OPay merchant configuration is incomplete");
  }
  const payload = {
    country: "NG", reference,
    amount: { total: amountKobo, currency: "NGN" },
    returnUrl: `${process.env.APP_URL}/deposit/success`,
    cancelUrl: `${process.env.APP_URL}/deposit/cancel`,
    callbackUrl: `${process.env.APP_URL}/api/opay/webhook`,
    expireAt: 30,
    userInfo: { userId: user.id, userName: user.name, userEmail: user.email },
    product: { name: "Global Pilgrim deposit", description: "Customer wallet funding" }
  };
  const response = await fetch(`${OPAY_URL}/api/v1/international/cashier/create`, {
    method: "POST",
    headers: { "Content-Type": "application/json",
      "Authorization": `Bearer ${process.env.OPAY_PUBLIC_KEY}`,
      "MerchantId": process.env.OPAY_MERCHANT_ID },
    body: JSON.stringify(payload)
  });
  const result = await response.json();
  if (!response.ok || result.code !== "00000") throw new Error("OPay payment creation failed");
  return result.data;
}
// Do not enable live crediting until OPay confirms its current webhook signing
// specification and the implementation has passed provider test vectors.
export function verifyOpayCallback(_callback) {
  throw new Error("Webhook verification is intentionally disabled pending OPay specification validation");
}