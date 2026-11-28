# 𝝖ꪱ๋𝘴ჩꪱ๋ — setup

This project contains a front-end website and a Supabase SQL schema. It supports:
- Two separate email/password accounts
- Private couple-member allowlist enforced by Row Level Security
- Meo and Yoru daily moods with the supplied six OC expressions each
- Shared notes
- Kiss and heart activity counters
- Shared photo album uploads
- Chat messages with optional image attachments
- Realtime refreshes across logged-in browsers

## 1) Create the Supabase project
Create a project at https://supabase.com. In Project Settings → API, copy:
- Project URL
- `anon` / publishable public key

Open `index.html` and replace:
- `PASTE_SUPABASE_PROJECT_URL`
- `PASTE_SUPABASE_ANON_KEY`

Never paste a `service_role` or secret key into browser code.

## 2) Create database and private image storage
Open Supabase → SQL Editor, paste all of `schema.sql`, and run it.

The SQL creates the tables, row-level security policies, a private `couple-images` storage bucket, and realtime publication entries.

## 3) Create both accounts
Open the site, create your email/password account, then create the second person's account on their device. If email confirmation is enabled, each person must confirm their email before signing in.

## 4) Allowlist exactly two accounts
In Supabase → Authentication → Users, copy each user's UUID. In SQL Editor run this, replacing the example UUIDs and display names:

```sql
insert into public.couple_members (user_id, display_name)
values
  ('FIRST-USER-UUID-HERE', 'Meo'),
  ('SECOND-USER-UUID-HERE', 'Yoru');
```

Do not share the UUIDs publicly. Only add the two intended accounts. The app will show the signed-in account UUID if it is not allowlisted.

## 5) Host the website
For a quick local test, run a local static server in the folder (for example `python -m http.server 8000`) and open `http://localhost:8000`.

For access from both phones, deploy `index.html` to a static host that supports HTTPS (for example GitHub Pages, Netlify, or Cloudflare Pages). Keep `schema.sql` private; it is setup code, not a public web page.

## Notes and limitations
- This is a starter implementation, not a professionally audited product. Do not store highly sensitive information here.
- Photo uploads are limited to 8 MB and image types (JPEG/PNG/WebP/GIF).
- Image uploads use a private Storage bucket. The app generates short-lived signed URLs for viewing uploaded images; links expire after one hour and are refreshed when the app reloads. Do not make the bucket public.
- Configure Supabase Auth → URL Configuration with your deployed site URL and local test URL. Use a strong, unique password for each account.
- The heart and kiss buttons create activity events; the counters are totals, not push notifications. Real push notifications would need a separate service and explicit device permission.
- No background tracking: the site only updates while opened/connected. It does not secretly monitor either person.
