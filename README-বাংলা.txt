# ইউনিয়ন সেবা — টেপামধুপুর (Full Admin Customization)

## ফাইল
- index.html / style.css / app.js: Bangla responsive app + admin editor
- manifest.json / sw.js: PWA/offline shell
- supabase-config.js: Supabase URL + anon key config (খালি placeholder)
- supabase/schema.sql: JSON data store table
- Admin 12 management sections + Chairman/ONSS settings; add/edit/delete; localStorage persistence
- Excel voter import (SheetJS CDN), polling center ward mapping, voter ON/OFF toggle
- Empty state: “এখনো কোনো তথ্য যোগ করা হয়নি” and “অ্যাডমিন থেকে যোগ করুন”
- No prefilled sample records / fake data

## GitHub Pages
Extract ZIP, upload all root files and `supabase/` folder to repository root. Settings → Pages → deploy from main branch/root. Open the published URL.

## Supabase
1. Supabase project → SQL Editor → run `supabase/schema.sql`.
2. Edit `supabase-config.js`: project URL and anon/public key.
3. Data sync writes one JSON document with id `main` into `union_app_data`.
4. Never place service_role key in browser code.

## Important limitations / security
- LocalStorage works in that browser/device only; clear browser storage and data may be lost.
- Current admin demo PIN is `admin123` in app.js; change before demo use. This is NOT secure authentication.
- Supabase table policy here is a starter policy, not production-grade role/ward isolation. For public production deployment, implement Supabase Auth, admin/member roles, ward-level RLS, server-side validation and secure voter data permissions first.
- UI stores and edits configurable content locally; full multi-user Supabase load/merge, Auth-based role assignment, Excel allowance-list importer, image upload to Supabase Storage, multi-option live voting chart and "one vote per mobile" server enforcement need further integration. Image fields currently accept text/links; do not treat as secure upload.
- Voter import expects columns Name/Ward/Serial or Bangla নাম/ওয়ার্ড/সিরিয়াল. Display intentionally excludes sensitive fields.
