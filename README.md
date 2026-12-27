# THRIFTRIOO — marketplace frontend + Supabase backend foundation

The existing storefront design and demo flows are preserved. This version adds Supabase Auth sign-in, a PostgreSQL schema with Row Level Security, and a live Admin workspace for account moderation, product moderation, order status updates, homepage banners, categories and admin audit history.

## 1. Install and run

```bash
npm install
cp .env.example .env.local
npm run dev
```

On Windows PowerShell, copy the environment template with:

```powershell
Copy-Item .env.example .env.local
```

## 2. Create Supabase project

1. Create a project at https://supabase.com and choose a strong database password.
2. Open **Project Settings → API** (or API Keys) and copy the Project URL and the public anon/publishable key.
3. Paste those two values into `.env.local` as `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY`.
4. In Supabase **SQL Editor**, run the complete file `supabase/migrations/202612230001_initial_marketplace.sql`.
5. In **Authentication → Users**, create your own account (or enable the signup method you intend to offer). Use a strong unique password.
6. In SQL Editor, promote only your own verified account to admin. Replace the email with the exact account email you just created:

```sql
update public.profiles
set role = 'admin'
where email = 'YOUR-ADMIN-EMAIL@example.com';
```

7. Restart Vite after editing `.env.local`, then sign in through the storefront. The account menu will show **Admin workspace** only for the database-confirmed admin role.

## Security notes

- The browser receives only the Supabase public anon/publishable key. Never put a `service_role` or secret key in any `VITE_` variable or frontend file.
- PostgreSQL Row Level Security is enabled on all included tables. Admin permissions are checked in the database, not trusted from browser state.
- A database trigger prevents ordinary users from changing their own role or suspension flag.
- Create/promote the first admin only from the trusted Supabase SQL Editor. Do not expose admin creation in public signup.
- Keep backups and enable Supabase point-in-time recovery appropriate to your plan before production.

## What is connected now

- Supabase email/password authentication and session restore.
- Admin-only live data dashboard for profiles, products, orders, banners, categories and audit logs.
- Admin actions: suspend/reactivate non-admin accounts, change product moderation status, update order status, create/activate/deactivate/delete banners, create/activate/deactivate categories.
- Admin changes to core managed records are written to the audit log where supported.

## Still not production-integrated

The existing shopper cart/checkout, seller listing workflow, payment collection, refunds, split seller orders, courier quotes/labels/AWB/tracking webhooks, payouts, OTP/SMS, email delivery, KYC, returns workflow, customer support tickets, rewards and analytics remain demo or planned workflows. Do not accept real payments or promise live shipping based on this prototype. Payment and courier integrations need server-side Edge Functions/API routes, verified webhook signatures, provider credentials and operational testing.

The existing local demo member mode remains available for design preview. Demo data is not synchronized to Supabase.


## Coupon system update
Run `supabase/migrations/202612230002_coupons.sql` once in Supabase SQL Editor after the initial marketplace migration. Admin Dashboard → Coupons lets admins create, activate/deactivate and delete coupon codes. Cart coupon validation reads active coupon rules from Supabase. For production checkout, enforce discount validation and usage-count updates again in a trusted server-side checkout function before collecting payment; browser-side checks alone are not payment security.

## December rebuild additions
- THRIFTRIOO logo asset is stored at `public/thriftrioo-logo.webp`.
- Login and sign-up are available from the header. Sign-up supports buyer/seller account selection and an optional referral code.
- Seller Centre requires seller sign-in; seller workspace is displayed without storefront header/footer navigation.
- Referral attribution and login activity require applying `supabase/migrations/202612240002_referrals.sql` in Supabase SQL Editor after the existing migrations.
- Keep your existing `.env.local` file in the project root. Never upload it publicly.

### Apply referral migration
Open Supabase Dashboard → SQL Editor → New query, paste the complete contents of `supabase/migrations/202612240002_referrals.sql`, and run it once. This adds referral codes to profiles, attributes valid referral sign-ups, and records referred-user sign-ins. Referral rewards/payouts are not automatically issued by this tracking migration.
