# ARTÉRA — Launch starter (Vercel + Supabase)

This is a low-cost MVP starter. It includes a luxury editorial storefront, real Supabase-backed seller accounts, seller listing submissions, image upload, a pending-review workflow, and an admin approval queue.

## What is and is not live
- The storefront only displays listings with `status = approved`.
- Sellers can create accounts, sign in, submit listings and see their own submission status.
- New listings default to `pending`.
- An admin can approve or reject pending listings.
- Seller contact email is not automatically public. The seller must add it to their profile via a future account-settings screen / Supabase table update before the public contact link appears.
- No checkout, escrow, commission collection, shipping, identity verification, authenticity verification, or legal compliance workflow is included yet.
- Do not use sample/fabricated objects as real inventory. Only publish objects the seller is legally entitled to sell and has permission to photograph/list.

## 1. Create Supabase project
1. Go to https://supabase.com/ and create a free project.
2. Open **SQL Editor**, create a new query, paste all of `supabase-schema.sql`, and run it.
3. Go to **Project Settings → API** (or **Data API**) and copy:
   - Project URL
   - `anon` / publishable public key
   Never use the `service_role` secret key in browser code.

## 2. Configure the website
1. Open `index.html` in a text editor.
2. Near the end of the file, find:
   `const SUPABASE_URL = window.ARTERA_SUPABASE_URL || "";`
   `const SUPABASE_ANON_KEY = window.ARTERA_SUPABASE_ANON_KEY || "";`
3. Replace the empty strings with your Supabase Project URL and anon/publishable key.
4. Save the file. The anon key is designed for browser use; Row Level Security in the SQL script protects the database.

## 3. Deploy to Vercel free hosting
1. Create an account at https://vercel.com/ .
2. Create a GitHub account at https://github.com/ if you do not have one.
3. Create a new GitHub repository named `artera`.
4. Upload `index.html` and `supabase-schema.sql` to the repository (the SQL file is for reference; Vercel serves the HTML).
5. In Vercel, choose **Add New → Project**, import the `artera` repository and deploy. Framework preset: **Other**; build command: leave empty; output directory: `.`.
6. Vercel will give you a URL similar to `artera-yourname.vercel.app`. You can use that free address.

## 4. Set Supabase authentication URL
In Supabase go to **Authentication → URL Configuration**:
- Site URL: your Vercel URL, e.g. `https://artera-yourname.vercel.app`
- Add the same URL to Redirect URLs.
- Save.

## 5. Make your account the admin
1. Create your own seller account from the deployed site.
2. In Supabase open **Authentication → Users**, copy your user UUID.
3. In SQL Editor run:
   `update public.profiles set role = 'admin' where id = 'PASTE-YOUR-USER-UUID-HERE';`
4. Sign out and sign in again. Your seller dashboard will show the admin review queue.

## 6. Seller contact email (manual initial setup)
The seller contact email is deliberately not exposed by default. If a seller explicitly agrees to make an email public, an admin can set it:
`update public.profiles set public_contact_email = 'seller@example.com' where id = 'SELLER-USER-UUID';`
Do not publish private email addresses without consent. A dedicated seller profile/contact settings page should be added before public launch.

## 7. Google indexing
1. Verify the deployed domain in https://search.google.com/search-console/
2. Submit the homepage URL for indexing.
3. Google indexing is not instant and cannot be guaranteed. Add unique, accurate title/description text and useful object pages as the catalogue grows.

## Security / production checklist
Before accepting real payments or representing this as a fully verified antiques marketplace:
- Add seller identity/business verification and moderation procedures.
- Verify title/ownership, provenance, authenticity, sanctions/export/import restrictions, cultural property rules and applicable consumer law.
- Add a privacy policy, terms, seller agreement, returns/disputes policy and cookie/privacy notices as applicable.
- Add secure payment processing (e.g. Stripe Connect or another marketplace provider) only after legal/business review.
- Add seller contact preferences UI, rate limits, image moderation, reporting, audit logs, backups and admin recovery.
- Consider a proper framework/server-rendered product pages for stronger SEO; this starter is a static MVP and its listing catalogue is client-rendered.
