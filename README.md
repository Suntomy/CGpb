# Global Pilgrim Universal Platform

Owner attribution: **Olawale Abdul-Ganiyu Adeshina**

This is a responsive front-end starter and backend foundation for Global Pilgrim Bank, Trade, Mining, Exchange, Wallet, Terminal and customer support.

## Included
- Cover/landing page with Login and Register entry points.
- Customer workspace and separate administrator navigation (admin access is intentionally not self-granted).
- Bank, trading, mining, exchange, wallet, defensive technology terminal and support views.
- Vercel serverless OPay payment-intent scaffold.
- Supabase/PostgreSQL immutable double-entry ledger foundation.
- Environment-variable template; no API secrets in browser code.

## Important status
The browser interface is a preview until Supabase Auth, database policies, email/SMS providers, OPay merchant approval, licensed banking/payment partners, broker APIs, custody providers and market-data licences are configured and tested. It does not move money or execute trades in its current form.

The OPay webhook intentionally fails closed. Confirm the current OPay API and webhook-signature contract with OPay before enabling it. Never credit a customer from a browser redirect or an unverified callback.

The ledger stores financial events as balanced debit/credit lines. Do not add a mutable `balance = balance + amount` wallet table. Derive balances from posted journal lines or maintain a separately reconciled cache that is never the source of truth. Corrections must use reversing journal entries.

## Run locally
1. Install Node.js LTS and Git.
2. Extract this folder.
3. Run `npm install`.
4. Copy `.env.example` to `.env.local` and fill server-side credentials.
5. Run `npm run dev` (Vercel CLI local development).

You can also open `index.html` directly for the front-end preview; authentication is local-only in that mode.

## Deploy to Vercel
1. Push the project to a private GitHub repository.
2. Import the repository into Vercel.
3. Add environment variables in Vercel Project Settings. Keep service-role and private keys server-side only.
4. Deploy to a domain you control and enable HTTPS.
5. Apply the SQL migration in `supabase/migrations/` to a new Supabase project.
6. Configure Supabase Auth, RLS policies, email templates, storage policies, admin MFA and audit logging.
7. Complete provider onboarding and test in sandbox before requesting live activation.

## Required before real-money launch
- Legal entity and regulatory permissions appropriate to each banking, payments, exchange, custody and investment activity.
- OPay merchant approval and confirmed current API contract.
- Licensed bank/payment partner for account numbers, transfers, cards, ATM and settlement.
- KYC/AML, sanctions screening, privacy and consumer-protection controls.
- Independent ledger, webhook, security and penetration testing.
- Broker approval, market-data licensing and server-side trade risk controls.
- Audited mining consensus and independently verifiable rewards for native PGC.
- Key custody using a qualified MPC/HSM provider; never store seed phrases or private keys in plain text.

## Safety boundary
The security terminal is for authorised defensive monitoring and diagnostics. It does not contain exploit, sabotage, device-damage, credential theft or unauthorised interception features. Satellite video and broadcast reception require compatible hardware and licensed data sources. No guaranteed trading or mining income is represented.
