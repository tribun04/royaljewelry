# Royal Jewelry

Royal Jewelry is an existing React/Vite storefront with an Express/Prisma API scaffold. The cream and gold storefront remains in `src`; the API and relational model live in `server`.

## Local development

1. Install frontend dependencies from the project root with `npm install`.
2. Start the frontend using `npm run dev`.
3. In `server`, install dependencies with `npm install`.
4. Copy `server/.env.example` to `server/.env`. Set a long random `JWT_SECRET` (the API refuses to start with the placeholder; generate one with `node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"`); the SQLite `DATABASE_URL` works for local development.
5. Initialize the local schema using `npm run db:push`, then generate Prisma Client with `npm run db:generate`.
6. Seed the starter catalog with `npm run db:seed`.
7. Start the API using `npm run dev` inside `server`. The default API URL is `http://localhost:4000/api`; override it in the frontend with `VITE_API_URL` if needed.

For PostgreSQL, change the Prisma datasource provider and `DATABASE_URL`, then create and deploy Prisma migrations for the target database. Do not deploy SQLite as the production database.

## Free-tier deployment preparation

The Cloud Run container serves the Vite frontend and Express API from one origin. Production uses the PostgreSQL schema at `server/prisma/schema.postgresql.prisma`; local development keeps using SQLite. `cloudbuild.yaml` builds and pushes the container to Artifact Registry in `europe-west3`.

To deploy, create a Google Cloud project with billing enabled, a Neon PostgreSQL database, and an Artifact Registry Docker repository named `royal-jewelry` in `europe-west3`. Create Secret Manager entries for `DATABASE_URL` (Neon's pooled connection string), `DIRECT_URL` (Neon's direct connection string), `JWT_SECRET` (a new random secret, at least 32 characters), and `SMTP_PASSWORD` (the Gmail App Password). Give the Cloud Run service account access to those secrets. Build and push with `gcloud builds submit --config cloudbuild.yaml`; `_VITE_GOOGLE_CLIENT_ID` is blank by default. Deploy the image to Cloud Run and map the four secrets above to their matching runtime environment variables. Set `GOOGLE_CLIENT_ID`, `FRONTEND_URL`, `SMTP_HOST=smtp.gmail.com`, `SMTP_PORT=465`, `SMTP_USER=beeromeo666@gmail.com`, and `EMAIL_FROM="Royal Jewelry <beeromeo666@gmail.com>"`. For the initial deploy, use an HTTPS placeholder for `FRONTEND_URL`; after deployment, replace it with the Cloud Run service URL. Add that URL as an authorized Google OAuth origin, then rebuild with the Web Client ID and set the same value for runtime `GOOGLE_CLIENT_ID`. The container runs the PostgreSQL migration before starting the API. Create the first admin with a one-off Cloud Run Job using the same image and database secrets, command `node`, arguments `prisma/create-admin.js`, and `ADMIN_EMAIL` / `ADMIN_PASSWORD` secrets.

Google Cloud Run and Neon have free usage tiers, but Cloud Run requires a billing account and usage beyond free quotas can be charged. Set a billing budget before deploying. Free hosting is suitable for a low-traffic preview; it does not provide production uptime or backups by itself.

## Admin setup

Set `ADMIN_EMAIL` and `ADMIN_PASSWORD` (at least 14 characters) in `server/.env`, then run `npm run admin:create` in `server`. Admin login is verified against the `AdminUser` table and admin API routes require an expiring signed token. Never commit `.env` files.

## Current integration status

**Done**
- Storefront: products loaded exclusively from the database through the API (no browser catalog fallback), cart/wishlist selections in browser storage, product pages (lookup by id, slug or SKU), stock and discount display, new-arrivals / best-sellers / offers pages, FAQ, shipping, returns, privacy, terms and a working contact form.
- Customer accounts: register, login, Google sign-in, Apple sign-in, account page with order history. Social identity tokens are verified by the API and linked to customer records; signed-in customers get their orders linked and checkout prefilled; guest checkout still works.
- The announcement strip is editable from the admin panel in English, German, and French; its text is stored in the `StoreSetting` table.
- Contact form submissions are saved to the database and can be viewed and marked as read in the admin panel.
  - Checkout: server verifies prices, computes shipping, and reserves stock atomically (no overselling), cash on delivery. Order tracking by order number + phone.
- Order tracking: delivery status timeline and OpenStreetMap destination map; the admin API accepts shipment coordinates for a future courier integration. Live courier GPS requires a provider.
- Product customization: the Shop page and necklace/pendant pages let customers choose chain length, material, pendant style, describe a custom model, and add an optional reference-image URL. These choices are retained through cart, checkout, and order history. The displayed product price remains the base price.
- Admin (`/admin`): login, overview stats, product create/edit/deactivate with stock and discount prices, order list with status updates and tracking numbers (cancel/refund restores stock; delivered COD orders are marked paid), customer list. All admin actions are audit-logged.
- SEO: the API serves `/sitemap.xml` with storefront pages, active products, and published blog posts, plus `/robots.txt` with crawl rules. `FRONTEND_URL` supplies the canonical storefront origin used in sitemap links.

**Still needs business input / credentials**
- Google and Apple OAuth client IDs must be configured before social sign-in is available. Set `VITE_GOOGLE_CLIENT_ID` and `VITE_APPLE_CLIENT_ID` in the frontend environment and matching `GOOGLE_CLIENT_ID` / `APPLE_CLIENT_ID` in `server/.env`. Register the storefront origin in Google Cloud; configure the verified HTTPS website domain and return URL for the Apple Services ID.
- Paysera card checkout and bank transfer are implemented but require merchant credentials and bank account details in `server/.env` before they appear as enabled options. Cash on delivery remains available. Email can use Gmail SMTP or Resend. For Gmail, set `SMTP_HOST=smtp.gmail.com`, `SMTP_PORT=465`, `SMTP_USER`, `SMTP_PASSWORD` (a Google App Password), and `EMAIL_FROM`, plus `FRONTEND_URL` and `JWT_SECRET`. Google requires 2-Step Verification to create an App Password; do not use or commit the regular account password. See [Google's App Password instructions](https://support.google.com/accounts/answer/185833). Resend remains available as a fallback when Gmail SMTP is not configured. Image uploads (admin uses image URLs), coupons, and courier integrations still need setup. Legal pages contain placeholders that the business must complete before going live.
- Configure PostgreSQL and deploy its schema before production. The included Prisma schema currently targets SQLite for local development.

## Configuration

Required for the API: `DATABASE_URL`, `JWT_SECRET`, and `FRONTEND_URL`. For production, route public `/sitemap.xml` and `/robots.txt` requests on the storefront domain to the API endpoints so search engines can discover them at the site root. Use PostgreSQL, HTTPS, a restricted CORS origin, and deployment-managed secrets. Paysera credentials, SMTP credentials, image storage, and courier credentials are provider-specific and must be supplied by the business before those integrations can be activated.

For card payments, set `PAYMENT_PROVIDER=paysera`, the Paysera project ID/password, `API_PUBLIC_URL`, and `PAYSERA_TEST_MODE` in `server/.env`; configure `${API_PUBLIC_URL}/api/orders/paysera/callback` as the public callback URL in Paysera. Keep test mode on for development and turn it off before live production payments. For bank transfers, set `BANK_NAME`, `BANK_ACCOUNT_NAME`, and `BANK_IBAN` (optional `BANK_BIC`). The admin Orders view can then confirm a received bank transfer.
