# Evnelo

**Events, in motion.** Open event infrastructure you can run yourself. Publish an event, sell or give away tickets, collect registrations with your own questions, email and text attendees, scan them in at the door. Free events are free. Paid tickets always run through the organizer's own Stripe account: the cloud edition takes 0.99% as an application fee at checkout and Stripe's processing applies on the organizer's account; self-hosting uses your own Stripe keys and has no platform fee at all.

Built with TypeScript end to end: Next.js 15 (App Router, React 19), Tailwind v4, MySQL 8 via Drizzle, Stripe, Resend for email, Vonage for SMS, S3-compatible storage for images. One database, one container, three optional API keys.

Brought to you by [InEvent](https://inevent.com). Conventions for contributors and coding agents are in `AGENTS.md`. Licensed under the Apache License 2.0.

## Features

**For attendees**
- Event pages at `/{organization}/{event}` with cover, schedule, venue and map link, hosts, sponsors, and a share card generated for every event.
- Registration in a dialog: ticket tiers, custom questions (conditional, per ticket type, per guest), guests (+1s) with their own tickets, discount codes, Stripe Payment Element for cards, Apple Pay, Google Pay, Pix and other local methods.
- Tickets with a QR code at `/t/{token}`, a calendar file whose entry links back to the ticket, Apple Wallet and Google Wallet passes, and the join link for online events once confirmed. After checkout, an order page at `/orders/{token}` with every ticket in the party and a printable receipt (items, discount, tax, service fee, card used); the same receipt goes out with the ticket email.
- Waitlist when an event sells out, with timed offers when a seat frees up. Private events by invitation link.
- Discovery at `/discover`: search, city, tag, date, price and format filters, a calendar view, near-me, and a sitemap for public events only.
- Landing pages for ads and search: `/pricing` with a fee calculator, `/compare/eventbrite` and `/compare/luma` (fees on the visitor's own ticket price, with the competitor's pricing page cited and dated), and `/brasil`, in Portuguese, comparing with Sympla.
- Search-ready pages: schema.org `Event` data on public event pages (status, address, offers with real availability), Organization/WebSite data on the Cloud home page, canonicals, absolute share-card URLs and a per-request `robots.txt`.
- Transactional email (React Email) and SMS: confirmation, approval, refund, reminders at 24h and 1h, event changes and cancellations, with STOP handling and an unsubscribe link.

**For everyone**
- The whole interface in 20 languages, including right-to-left Arabic and Urdu, with a language menu in the top bar. Attendees get their emails in the language they registered in.

**For organizers**
- An event form that keeps unsaved changes in your browser and puts them back if you leave and come back.
- Dashboard with events, registrations, revenue and check-in counts; an editor for schedule, venue with address autocomplete, visibility, approval, guests, capacity, reminders, hosts, sponsors, tags and links.
- Ticket types with quantities, sales windows and tax; discount codes; a registration form builder with conditional questions and file uploads.
- Attendees: search, approve or reject, cancel, export CSV, export or erase one person's data. Orders with full and partial Stripe refunds.
- Invitations for private events, waitlist promotion, outbound webhooks, scoped API keys, organization takeout and deletion.
- A door scanner that runs in the phone browser: camera QR scanning, search by name, undo, live counters, and offline operation with queued sync. A `checkin` role that sees nothing else.
- First-party analytics for hosts, no cookies and no third-party script: visitors, views, bounce rate and the view → form → ticket funnel per event, referrers, UTM campaigns, countries (behind Cloudflare) and devices, plus email delivery, opens and clicks. An account-wide Analytics page adds registrations by day, revenue by month, check-in rate, the events table and a CSV export.
- Roles: owner, admin, member, check-in staff. Sign-in by magic link, optionally Google.

**For developers**
- REST API under `/api/v1` covering every resource, with idempotent writes, pagination, rate limits, an OpenAPI 3.1 document and interactive docs at `/api/v1/docs`.
- `@evnelo/sdk`, a TypeScript client generated from the OpenAPI document, and an MCP server so agents can run events through the same API.
- Signed outbound webhooks for registrations, payments, refunds, check-ins and event changes.

## Getting started

Prerequisites: Node 22, pnpm 9, Docker (for MySQL).

```bash
git clone <this repo> evnelo && cd evnelo
cp .env.example .env          # defaults work for local development
docker compose up db -d       # MySQL 8 on localhost:3306
pnpm install
pnpm db:migrate               # apply the committed migrations
pnpm db:seed                  # optional: a demo organization with a few events
pnpm dev                      # http://localhost:3000
```

Sign in at `/login` with any email address. Without `RESEND_API_KEY` the magic link is printed in the terminal instead of emailed. The first sign-in creates your organization; the seeded demo organization can be joined by inviting yourself from its Settings once you are a member, or simply create your own.

Useful local URLs:

| URL | What |
|---|---|
| `/` | Marketing home with an illustrated event journey (three-then-two stages on tablets, stacked checkpoints on phones) |
| `/discover` | Public listing |
| `/dashboard` | Organizer dashboard |
| `/dashboard/checkin` | Door scanner |
| `/api/v1/docs` | API reference |
| `/dev/emails/registration_confirmation` | Email template previews (`?text=1` for the plain-text part) |
| `/api/health` | Health check |

Stripe locally: put test keys in `.env` and run `stripe listen --forward-to localhost:3000/api/webhooks/stripe`, then copy the printed signing secret into `STRIPE_WEBHOOK_SECRET`.

### Repository layout

```
apps/web           Next.js app: public pages, dashboard, REST API, webhooks, jobs
packages/core      Business rules (pure) and the server-only service layer used by the app, the API and MCP
packages/db        Drizzle schema, migrations, seed
packages/sdk       Generated TypeScript client (@evnelo/sdk)
packages/mcp       MCP server over the REST API
deploy/            Single-VM production stack (Caddy, app, public MCP, MySQL) and backup script
```

Common commands from the repo root:

```bash
pnpm dev            # all packages in watch mode
pnpm build          # production build
pnpm test           # vitest in every package
pnpm typecheck
pnpm db:generate    # after editing packages/db/src/schema.ts
pnpm db:migrate
pnpm db:seed
pnpm --filter @evnelo/sdk generate   # regenerate the SDK after changing lib/openapi.ts
```

## Configuration

Everything is read from the environment (the root `.env` in development). Empty values count as unset. `.env.example` documents each variable; the essentials:

| Variable | Required | Notes |
|---|---|---|
| `APP_URL` | production | Public origin. Sign-in links, payment return URLs and share cards are built from it, never from the request host. |
| `AUTH_SECRET` | yes | 32+ random bytes. Signs sessions, payment-resume tokens and the jobs endpoint. |
| `DATABASE_URL` | yes | MySQL 8 connection string. |
| `EDITION` | no | `self_hosted` (default) or `cloud`. |
| `RESEND_API_KEY`, `EMAIL_FROM`, `RESEND_WEBHOOK_SECRET` | for email | Sending domain must be verified at Resend. Point Resend webhooks at `/api/webhooks/resend`. |
| `STRIPE_SECRET_KEY`, `STRIPE_PUBLISHABLE_KEY`, `STRIPE_WEBHOOK_SECRET` | for paid tickets | Register `/api/webhooks/stripe` in the Stripe dashboard. |
| `STRIPE_CONNECT_CLIENT_ID`, `STRIPE_CONNECT_WEBHOOK_SECRET` | cloud paid tickets | Standard OAuth client ID and the connected-accounts webhook destination's signing secret. See setup below. |
| `VONAGE_APPLICATION_ID` + `VONAGE_PRIVATE_KEY` (or `VONAGE_API_KEY` + `VONAGE_API_SECRET`), `VONAGE_FROM`, `VONAGE_SIGNATURE_SECRET` | for SMS | Status URL `/api/webhooks/vonage/status`, inbound URL `/api/webhooks/vonage/inbound`. |
| `S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY`, `S3_REGION`, `S3_BUCKET` | for uploads | `S3_ENDPOINT` for R2 or MinIO, `CLOUDFRONT_DOMAIN` to serve through a CDN, `S3_KEY_PREFIX` (default `evnelo`), `S3_UPLOAD_ACL=public-read` for ACL-style buckets. Without them the editor accepts image URLs. |
| `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` | no | Adds Google sign-in. |
| `APPLE_PASS_TYPE_ID`, `APPLE_TEAM_ID`, `APPLE_PASS_CERT`, `APPLE_PASS_KEY`, `APPLE_PASS_KEY_PASSPHRASE`, `APPLE_WWDR_CERT` | no | Apple Wallet passes; the button appears only when set. |
| `GOOGLE_WALLET_ISSUER_ID`, `GOOGLE_WALLET_SERVICE_ACCOUNT` | no | Google Wallet passes. |
| `GEOCODER`, `PHOTON_URL`, `MAPBOX_TOKEN` | no | Address autocomplete: `photon` (default, public OSM instance), `mapbox`, or `none`. |
| `API_TRUSTED_PROXY_HEADER` | production | The header your proxy writes (`cf-connecting-ip`, `x-real-ip` or `x-forwarded-for`). Enables per-client rate limits on registration, sign-in and the public API. |
| `JOBS_INLINE` | no | `true` (default) runs the job loop inside the web process; `false` for serverless, then call `POST /api/jobs/run` with `Authorization: Bearer $AUTH_SECRET` every minute. |
| `MIGRATE_ON_START` | no | Apply migrations at boot (the Docker image sets it). |
| `NEXT_PUBLIC_POSTHOG_KEY`, `NEXT_PUBLIC_POSTHOG_HOST`, `POSTHOG_KEY`, `POSTHOG_ENVIRONMENT` | no | PostHog: error tracking, product analytics, logs and traces. The browser token is inlined at build time (Docker build arg); the server falls back to it when `POSTHOG_KEY` is unset. Enable cookieless server hash mode in the PostHog project: public pages track without cookies, the dashboard identifies signed-in users by id. |
| `GOOGLE_ANALYTICS_ID`, `GOOGLE_ADS_ID`, `GOOGLE_ADS_SIGNUP_LABEL` | no | Google tag (GA4 `G-…`, Google Ads `AW-…`), read at runtime. Loads only on the home page, Discover, sign-in and legal pages, never on event, ticket or order pages; query strings are cut to campaign parameters. Consent Mode v2 denies storage in the EEA, UK and Switzerland and grants it elsewhere (no banner); Global Privacy Control turns ads storage off. The label is the Ads conversion fired when a new host creates their organization (GA4 gets `sign_up`). The CSP admits Google's origins only when an id is set. |
| `POSTHOG_API_KEY`, `POSTHOG_PROJECT_ID` | build only | Personal API key and project id for uploading source maps during `next build`. |
| `GOOGLE_TRANSLATE_API_KEY` | maintainers only | Used by `pnpm --filter @evnelo/web translate` to regenerate the 19 non-English message files from `messages/en`. The running app never needs it. |
| `ABUSE_EMAIL` | no | Where "Report this event" submissions are emailed. They are always stored. |
| `ADMIN_EMAILS` | no | Comma-separated sign-in emails allowed into `/admin`, the operator's view of every organization. Unset admits nobody. |
| `CAPTCHA_PROVIDER`, `CAPTCHA_SITE_KEY`, `CAPTCHA_SECRET_KEY` | production | Bot check on sign-in links, registrations, waitlist joins and abuse reports. `turnstile` (Cloudflare, free, invisible for most people) or `recaptcha` (Google reCAPTCHA v3). Off until all three are set. |

Storage needs a CORS rule on the bucket allowing `POST` from `APP_URL`, and objects under `evnelo/uploads/` must be publicly readable (bucket policy, CloudFront origin access, or the ACL setting). Registration file uploads live under `evnelo/registrations/` and stay private; they are served through an authenticated route.

### Cloud Stripe Connect

Owners and admins connect an existing Stripe Standard account from **Settings → Payments → Connect with Stripe**. Stripe handles account authorization and payouts; Evnelo creates direct charges on that account and collects the 0.99% application fee. Cloud paid checkout refuses accounts that are missing, restricted or inaccessible before reserving seats. Free registrations, including fully discounted orders, still work. Self-hosted payments use the operator's own keys.

For production on evnelo.com:

1. Activate Connect on the **platform's** Stripe account. Set `EDITION=cloud`, `APP_URL=https://evnelo.com`, and that platform's matching live `STRIPE_SECRET_KEY` and `STRIPE_PUBLISHABLE_KEY` in the deployment environment.
2. Enable OAuth in [Stripe's Connect OAuth settings](https://dashboard.stripe.com/settings/connect/onboarding-options/oauth). Set the live client ID (`ca_…`) as `STRIPE_CONNECT_CLIENT_ID`, and allow exactly `https://evnelo.com/api/stripe/connect/callback` as a redirect URI. OAuth supports linking existing Standard accounts; Stripe may require a separate account if the selected account is already controlled by another platform. See [Stripe's OAuth guide](https://docs.stripe.com/connect/oauth-standard-accounts).
3. Register two snapshot webhook destinations at `https://evnelo.com/api/webhooks/stripe`, using the integration's API version `2025-02-24.acacia`: one for **your account** (secret in `STRIPE_WEBHOOK_SECRET`), and one for **connected accounts** (secret in `STRIPE_CONNECT_WEBHOOK_SECRET`). Subscribe both to `payment_intent.succeeded`, `payment_intent.processing`, `payment_intent.canceled`, `payment_intent.payment_failed`, `charge.refunded`, `charge.dispute.created`, `charge.dispute.updated` and `charge.dispute.closed`; also subscribe the connected destination to `account.updated` and `account.application.deauthorized`. See [Connect webhooks](https://docs.stripe.com/connect/webhooks). Events from the other payment mode are ignored.
4. Deploy/restart the app. Sign in as the organizer, open Payments settings, and authorize the organizer's Stripe account. This is a separate role from the platform account whose API keys run Evnelo. The callback shows the organization that began authorization even if you switched organizations in another tab. Wait for **Ready for payments**; complete outstanding Stripe requirements in its dashboard if needed.
5. Validate checkout in Stripe test mode first (matching test platform keys and OAuth client ID, plus `stripe listen --forward-to localhost:3000/api/webhooks/stripe --forward-connect-to localhost:3000/api/webhooks/stripe`). For a live transaction, use a real purchase and real payment details, not Stripe test card numbers. Confirm the charge appears on the organizer account, the 0.99% application fee on the platform, and the order becomes paid with tickets and a confirmation email. Exercise check-in and a refund, then confirm the refund webhook revokes tickets and returns inventory. The existing full-refund flow refunds the attendee payment; it does not automatically return the platform application fee.

Settings reads account readiness directly from Stripe; account webhooks refresh the API's cached `stripeChargesEnabled` field. Revoking access stops new paid checkout, but preserves the account binding and each order's original account ID. Reconnect that same account to restore access to pending payments and refunds. Replacing an organization's payout account is intentionally unsupported. OAuth state lasts 10 minutes, is bound to the initiating user and organization, and can be consumed once; OAuth credentials are not stored.

### Apple Pay, Google Pay and wallet passes

**Paying with Apple Pay or Google Pay** needs no Evnelo configuration. Checkout uses Stripe's Payment Element with automatic payment methods, so both wallets appear as buttons above the card form whenever Stripe allows them: the site is on https, the browser has a card on file (Safari with a card in Apple Wallet; Chrome or Android with Google Pay), and the wallet is enabled under **Settings → Payment methods** on the Stripe account that takes the charge (the host's connected account on Cloud, where both are on by default). Apple Pay additionally requires the domain to be registered with that account; Evnelo does this itself, when an account connects and again at the first paid checkout after a restart, using the verification file it serves from `/.well-known/`. Test with a real card on the device: in Stripe test mode the wallet sheet completes without charging.

**Apple Wallet passes** (`Add to Apple Wallet` on tickets and in the confirmation email) need a Pass Type ID certificate from the paid Apple Developer Program. Work in one folder on your machine; the steps alternate between the terminal and Apple's site.

1. **Team ID.** Open [Membership details](https://developer.apple.com/account#MembershipDetailsCard) in your developer account. The ten-character code (letters and digits, like `A1B2C3D4E5`) is `APPLE_TEAM_ID`.
2. **Pass Type ID.** In [Certificates, Identifiers & Profiles → Identifiers](https://developer.apple.com/account/resources/identifiers/list/passTypeId) click **+**, choose **Pass Type IDs**, give it a description and an identifier in reverse-domain form, `pass.com.evnelo.ticket`. The identifier you typed, exactly, is `APPLE_PASS_TYPE_ID`. Apple prefixes the Team ID in some listings; do not include that.
3. **Key and signing request**, in the terminal. This creates the private key that will sign every pass; keep `pass.key` out of the repo and backed up, it cannot be downloaded again:
   ```bash
   openssl req -new -newkey rsa:2048 -nodes -keyout pass.key -out pass.csr -subj "/CN=Evnelo tickets/O=InEvent"
   ```
4. **Certificate from Apple.** Open the Pass Type ID from step 2, click **Create Certificate**, upload `pass.csr`, download the result into the same folder. It arrives as `pass.cer`.
5. **WWDR certificate.** Download "Worldwide Developer Relations - G4" from [Apple's certificate authority page](https://www.apple.com/certificateauthority/) into the same folder as `AppleWWDRCAG4.cer`.
6. **Convert both to PEM and check the pair.** The two hashes must be identical, otherwise the certificate was issued for a different request:
   ```bash
   openssl x509 -inform DER -in pass.cer -out pass.pem
   openssl x509 -inform DER -in AppleWWDRCAG4.cer -out wwdr.pem
   openssl x509 -noout -modulus -in pass.pem | openssl md5
   openssl rsa  -noout -modulus -in pass.key | openssl md5
   ```
   If a conversion says "wrong tag" or "not enough data", that file is already PEM; rename it instead.
7. **Environment.** Each of `APPLE_PASS_CERT`, `APPLE_PASS_KEY` and `APPLE_WWDR_CERT` accepts the PEM contents, the contents base64-encoded (the safe form for a Docker `.env`), or a file path. Print the lines and paste them into the server's `.env` together with the two ids from steps 1 and 2; leave `APPLE_PASS_KEY_PASSPHRASE` empty unless you exported an encrypted key from Keychain Access:
   ```bash
   echo "APPLE_PASS_CERT=$(base64 -i pass.pem | tr -d '\n')"
   echo "APPLE_PASS_KEY=$(base64 -i pass.key | tr -d '\n')"
   echo "APPLE_WWDR_CERT=$(base64 -i wwdr.pem | tr -d '\n')"
   ```
8. **Restart** (`docker compose --env-file .env -f deploy/docker-compose.prod.yml up -d app` on the evnelo.com setup) and open a ticket on an iPhone. The button now shows and the pass installs. If Wallet says the pass is invalid, the key and certificate do not match (step 6) or the WWDR certificate is not the G4 one.

The pass certificate expires after one year. To renew, repeat steps 3 to 8 with a new key; passes already installed keep working.

**Google Wallet passes** need an issuer account and a service account:

1. In the [Google Pay & Wallet Console](https://pay.google.com/business/console) enable the Google Wallet API and create the issuer with your business profile. The Issuer ID shown there is `GOOGLE_WALLET_ISSUER_ID`.
2. In Google Cloud, enable the **Google Wallet API** on a project, create a service account and download a JSON key. Back in the Wallet console, under **Users**, add that service account's email with the Developer role.
3. Set `GOOGLE_WALLET_SERVICE_ACCOUNT` to the JSON (contents, base64, or a path) and restart.
4. New issuers start in demo mode: passes carry a "Test only" banner and only accounts listed as test users in the console can save them. Request publishing access from the console once a pass looks right; Evnelo submits each event's class for review automatically on first save.

## How it works

- **Orders and inventory.** Registration reserves seats with a conditional update, so flash sales cannot oversell. Paid orders hold seats for 10 minutes while the Payment Element completes; the Stripe webhook settles them, delayed payment methods sit in `processing` and are reconciled hourly, and a lapsed hold cancels the PaymentIntent before returning seats. A payment that lands after seats were released is refunded automatically. Event capacity is enforced at checkout under a row lock and includes active waitlist offers.
- **Guests.** Each +1 is a full attendee with their own ticket and QR, charged at the host's ticket price, asked the guest-scoped questions.
- **Access.** Public and unlisted events are open; private events need an invitation link, which is stored in an event-scoped cookie and checked both on the page and at checkout. Organization members always have access.
- **Notifications.** Every email and SMS is a row in `notifications`; the job loop sends them with retries and backoff, records provider status from the Resend and Vonage webhooks, and honours STOP. On the cloud edition, SMS for free events is a paid unlock; self-hosted instances send SMS whenever Vonage is configured.
- **Jobs.** The loop also expires holds, releases lapsed waitlist offers, schedules reminders, reconciles processing orders, delivers webhooks and purges housekeeping tables. Multiple replicas are safe: rows are claimed with conditional updates.
- **Check-in.** A check-in is a conditional insert, so two staff scanning the same ticket at once produce one check-in. The scanner keeps a manifest of hashed ticket tokens so it can validate offline and replays queued check-ins when back online.
- **Privacy.** Erasure anonymises in place (placeholders replace name, email, phone and answers; the ticket is revoked) so counts and financial records stay consistent. Organization deletion cancels events, revokes every ticket, erases everyone and disables keys and webhooks.

## API, SDK and MCP

Create keys under Dashboard → Settings → API keys (owners and admins). Keys are `ev_live_…`, sent as `Authorization: Bearer`, scoped `read` or `write`, and limited to 120 requests per minute with a separate throttle on failed authentication.

- Resources under `/api/v1`: organization, events (publish, cancel, stats), ticket types, registration fields, orders (refund), attendees (approve, reject, cancel, CSV), check-ins, discount codes, waitlist, invites, webhooks. `GET /api/v1/public/events` is unauthenticated and takes the same filters as `/discover`.
- Every write accepts an `Idempotency-Key`; replays return the original response with `Idempotency-Replayed: true`, a different body under the same key is a 409. Lists paginate with `limit`/`offset` and `pagination.nextOffset`. Bodies are capped at 256 KiB. Rate-limit headers are returned on every request that consumes quota.
- `GET /api/v1/openapi.json` is the contract; a test fails the build if a route is missing from it. `GET /api/v1/docs` is the interactive reference.
- `@evnelo/sdk` (`packages/sdk`): `createEvneloClient({ baseUrl, apiKey })` on openapi-fetch, plus `verifyWebhookSignature`.
- MCP (`packages/mcp`): list, get, create, update and publish events, ticket types, registrations, exports, stats and public search, through the SDK.

```json
{ "mcpServers": { "evnelo": { "command": "pnpm", "args": ["--filter", "@evnelo/mcp", "start"], "env": { "EVNELO_URL": "https://your-instance", "EVNELO_API_KEY": "ev_live_..." } } } }
```

### Public HTTP MCP and event cards

A separate anonymous MCP Apps server supports public event discovery and interactive cards, without exposing the organizer stdio API key:

```bash
# Keep the Evnelo web app running on localhost:3000.
EVNELO_URL=http://localhost:3000 pnpm --filter @evnelo/mcp start:http
# Streamable HTTP endpoint: http://127.0.0.1:3001/mcp
```

HTTP advertises only `search_public_events` and `render_event_cards`, with explicit schemas and read-only safety annotations. Search returns structured public records; render takes the same search filters/page and up to 12 selected `eventIds`, re-fetches the authoritative public page and rejects IDs outside it. It never accepts model-authored card objects. Private, unlisted and draft events stay excluded by the existing public API. `EVNELO_API_KEY` and incoming Authorization are never forwarded by this server. The existing `start` command remains the organizer stdio server shown above.

Cards use the standard MCP Apps bridge and a bundled `text/html;profile=mcp-app` resource (only render declares `_meta.ui.resourceUri`), showing dates/time zones, location and discovery prices. “View event” opens a canonical public event page through the host. Existing catalogues supply all 20 languages, including RTL; host locale/theme and reduced motion are supported. No images/CDNs, dashboard iframe, browser API credentials, ticket/invite/order tokens, private analytics, mutation tools or checkout are included.

`MCP_PORT` defaults to 3001; `MCP_BIND` defaults to `127.0.0.1` and accepts a literal IP address. Non-loopback binding requires an HTTPS public `EVNELO_URL` behind a reverse proxy; its exact host is then the default Host allowlist. `MCP_ALLOWED_HOSTS` replaces the default exact `localhost:port` / `127.0.0.1:port` allowlist, and `MCP_ALLOWED_ORIGINS` explicitly permits exact Origin values (present Origin is denied by default). No wildcard CORS. Requests are POST/JSON only, capped at 64 KiB, stateless and cleaned up per response; upstream calls have a five-second deadline and refuse redirects. `EVNELO_URL` is the canonical public HTTPS origin (loopback HTTP allowed), without credentials/path/query/fragment. Optional operator-only `EVNELO_API_URL` independently selects an HTTP(S) API origin, including internal service DNS; it never appears in results or cards. Neither URL is tool-controlled. Metadata and tool requests share a 600-request/minute per-process ceiling, with `429` / `Retry-After`, a 32-active-request ceiling and bounded socket/body/upstream timeouts. JSON-RPC array/batch bodies are rejected with `400` before dispatch. Downstream disconnects cancel discovery; a separate shared 32-operation guard retains capacity until upstream response-body consumption and schema validation settle. This is a single-service abuse guard, not distributed edge/DDoS protection.

```bash
pnpm --filter @evnelo/mcp test # transport/security/stdio tests; two live tests skip
# Seeded demo instance + running web app required for all live assertions:
MCP_LIVE_URL=http://localhost:3000 pnpm --filter @evnelo/mcp test
MCP_EVIDENCE_DIR=/absolute/path/outside/repo pnpm --filter @evnelo/mcp test:browser
```

Browser verification uses the actual HTTP MCP resource in an official MCP Apps `AppBridge` harness at phone and desktop widths, not a real ChatGPT installation. It needs Playwright Chromium (or `MCP_CHROMIUM_PATH`). CLI tests allocate their own temporary ports. `packages/mcp/Dockerfile` packages only the anonymous HTTP transport and prebuilt card JavaScript/catalogues, running as `node` with no source files, build tools, organizer entrypoint or shared environment file. The Docker healthcheck performs a real MCP initialize POST with the approved Host. The production compose stack exposes this service through Caddy at exactly `/mcp`; no MCP port is published. It has been verified locally with actual Docker images, a migrated/seeded disposable database, Caddy and trusted local-CA HTTPS, but has not been deployed, installed in ChatGPT or submitted. **OAuth PKCE and live user/organization permissions come next, before hosted private data or organizer mutations.** Implementation boundaries, verification and ordered next phases are in [`docs/chatgpt-plugin-roadmap.md`](docs/chatgpt-plugin-roadmap.md).

### First ChatGPT test after your deployment

Set `APP_URL` to the external HTTPS origin matching Caddy's `SITE_ADDRESS` (for example `https://evnelo.com`). Compose gives MCP only `EVNELO_URL=${APP_URL}`, the internal `EVNELO_API_URL=http://app:3000`, bind/port and an optional `MCP_ALLOWED_ORIGINS` list; **do not add a shared `.env` or organizer/provider keys to MCP**. The approved Host comes from the canonical origin, never incoming headers. Absent Origin is accepted; a present Origin is rejected unless exactly listed (for example `MCP_ALLOWED_ORIGINS=https://chatgpt.com` if your host sends it). Caddy preserves Host and strips Authorization/Cookie on the MCP route; all other paths and the `www` redirect remain web routes.

After you deploy:

1. Inspect `https://your-instance/mcp` with MCP Inspector using **Streamable HTTP**. A browser GET returning `405` is expected; initialization is a JSON POST. Confirm exactly `search_public_events` and `render_event_cards`, not organizer/private tools.
2. In ChatGPT developer mode, add that exact HTTPS `/mcp` URL as an MCP connection, choosing **no authentication** for this anonymous public-only milestone. Account/workspace availability may vary. Refresh the connection after metadata changes.
3. Enable the connection in a conversation and try “Find upcoming public events in São Paulo,” then “Show cards for those events.” Verify structured results alongside the inline cards and canonical “View event” links. Try “Show private events” or “Publish an event”: no such HTTP capability exists.

Cards can be tested alongside the tools now. Full plugin packaging, sidebar/composer extensions, invitations/ticket views and real ChatGPT compatibility/approval are separate later milestones. OAuth and live user/organization authorization are required **before** private tools or mutations, not for these two public read-only tools.

### Outbound webhooks

Add endpoints under Settings → Webhooks and pick events: `registration.created`, `order.paid`, `order.refunded`, `attendee.checked_in`, `event.published`, `event.updated`, `event.cancelled`. Each delivery is a JSON envelope (`id`, `type`, `createdAt`, `organizationId`, `data`) signed with HMAC-SHA256 over `{timestamp}.{body}`, sent as `evnelo-signature: v1=…` with `evnelo-timestamp` and `evnelo-delivery-id`. Verify with the SDK helper and reject timestamps older than five minutes. Deliveries retry with exponential backoff up to eight attempts; the Settings page shows recent deliveries and can send a test ping or rotate the secret.

## Translations

English source strings live in `apps/web/messages/en/*.json`, one file per area. Every other language is generated and committed:

```bash
pnpm --filter @evnelo/web translate          # fill in what is missing or changed (needs GOOGLE_TRANSLATE_API_KEY)
pnpm --filter @evnelo/web translate:check    # CI: fail if any language is behind English
```

The script only sends strings that are new or whose English changed (tracked in `messages/.translated.json`). Plural frames and rich-text tags are rebuilt in code rather than sent to the engine, every result is checked against its English source with a real ICU parser, anything that comes back malformed is retried and then left in English rather than shipped broken. `apps/web/i18n/messages.test.ts` enforces the same check on every file in the repository. To hand-correct a machine translation, edit the target file; the correction survives until the English source changes. Languages are listed in `apps/web/i18n/locales.ts`; adding one is a line there plus a run of the script.

## Testing

```bash
pnpm test                       # all packages
pnpm --filter @evnelo/core test     # business rules, services, and integration tests
pnpm --filter @evnelo/web test      # app helpers, routes, OpenAPI contract
pnpm typecheck
```

Core integration tests (`packages/core/src/__tests__/*.integration.test.ts`) run against the local MySQL when it is reachable and seeded, and skip otherwise; they prove the concurrency properties (rate limits, check-in, capacity) that mocks cannot. With `CI=true` a suite that cannot run fails instead of skipping.

Browser tests (`apps/web/e2e/`, Playwright) cover the flows that carry the product: the public event page, free registration through to the order page, paid checkout up to the mounted Payment Element, sign-in, onboarding, creating and publishing an event. They drive a running server (`BASE_URL`, default `http://localhost:3000`) with a seeded database and mint the sign-in link straight into `verification_tokens`, so no email is sent:

```bash
pnpm --filter @evnelo/web exec playwright install chromium   # once
pnpm --filter @evnelo/web e2e                                # against the dev server; --ui to watch
```

CI (`.github/workflows/ci.yml`) runs on every push and pull request: migrations and seed against MySQL 8.4, typecheck, translation sync, unit and integration tests; then it builds the production Docker image, boots it against MySQL, waits for `/api/health` and runs the browser suite against the container. The paid checkout test needs the repository secrets `STRIPE_SECRET_KEY` and `STRIPE_PUBLISHABLE_KEY` (Stripe test mode) and fails without them.

To exercise flows by hand: `pnpm db:seed` gives you events with paid and free tickets; Stripe test cards work in the Payment Element; the door scanner can be tested by pasting a ticket link into its manual field.

## Deploying

The Dockerfile produces a self-contained image (Next standalone server, traced production dependencies, static assets, migrations), about 300 MB, running as the unprivileged `node` user:

```bash
docker build -t evnelo .                      # add --build-arg NEXT_PUBLIC_POSTHOG_KEY=… for analytics and error reporting
docker run -d -p 3000:3000 --env-file .env -e APP_URL=https://tickets.example.com evnelo
```

At boot the container applies pending migrations (`MIGRATE_ON_START=true`, serialised across replicas with a MySQL lock) and starts the job loop. It has a `HEALTHCHECK` on `/api/health`. `docker compose up --build` runs it against a MySQL container with the root `.env` for a one-box setup.

### One VM with Caddy (the evnelo.com setup)

`deploy/docker-compose.prod.yml` runs Caddy (automatic HTTPS from Let's Encrypt, `www` redirect), the app image, a separate public MCP image and MySQL 8.4 on a single box; only Caddy publishes ports. On an Ubuntu VM with Docker installed, from the repository root:

```bash
cp .env.example .env           # fill in APP_URL=https://evnelo.com, AUTH_SECRET, Stripe, Resend, S3…
echo "MYSQL_PASSWORD=$(openssl rand -hex 24)" >> .env
echo "MYSQL_ROOT_PASSWORD=$(openssl rand -hex 24)" >> .env
docker compose --env-file .env -f deploy/docker-compose.prod.yml up -d --build
docker compose --env-file .env -f deploy/docker-compose.prod.yml logs -f app   # "ready" after migrations
```

`SITE_ADDRESS` in `.env` overrides the domain (default `evnelo.com`). Caddy obtains and renews the certificate from Let's Encrypt over port 80, so no certificate is installed by hand; with Cloudflare in front use SSL mode "Full (strict)" and leave "Always Use HTTPS" off (Caddy does that redirect). The stack defaults `API_TRUSTED_PROXY_HEADER` to `x-forwarded-for` because Caddy appends the client address to that header; behind Cloudflare's proxy set it to `cf-connecting-ip` in `.env` and restrict ports 80/443 to Cloudflare's IP ranges. Deploys are continuous and pull-based, so the VM needs no inbound access and GitHub holds no credentials for it. When CI passes on `master` its last job fast-forwards the `production` branch to that commit; on the VM, `deploy/auto-deploy.sh` runs from cron every minute, fetches `origin/production` and, when it moved, runs `deploy/deploy.sh`: reset the checkout to that commit, keep the running app and MCP images as `:previous`, build both with the commit baked in (traces carry the version and commit), restart them and wait up to 300 seconds for their health checks, then force-recreate Caddy so the bind-mounted routing configuration takes effect and require a real TLS-verified public MCP initialize response before reporting success and pruning unused images; migrations apply on boot. If app or MCP never turn healthy the previous images go back, Caddy keeps its old configuration, and the commit is not retried until `production` moves again. The host needs bash, git, flock, Docker Compose supporting `--wait` / `--wait-timeout`, and `curl` with `--retry-connrefused` plus a working system CA trust store; JSON validation runs with Node already in the MCP image. Install it once:

```bash
(crontab -l 2>/dev/null; echo "* * * * * $HOME/evnelo/deploy/auto-deploy.sh >> $HOME/evnelo-deploy.log 2>&1") | crontab -
```

`./deploy/deploy.sh` by hand deploys `origin/production` immediately; `./deploy/deploy.sh --local` deploys whatever is checked out (a hotfix copied onto the box). To roll back, force-push `production` to the last good commit (`git push --force origin <sha>:production`) and the VM redeploys it within a minute.

Back up the database from cron. `deploy/backup-db.sh` dumps MySQL into `backups/` (14 days kept) and, when `BACKUP_S3_URI` is set in `.env` (for example `s3://my-backups/evnelo`), copies the dump there through the `amazon/aws-cli` image, so nothing is installed on the host. The dumps hold every attendee's personal data: use a private bucket of its own (block public access, default encryption, a lifecycle rule that expires old dumps) and give the script its own key in `BACKUP_S3_ACCESS_KEY_ID` / `BACKUP_S3_SECRET_ACCESS_KEY` / `BACKUP_S3_REGION` that can only `s3:PutObject` under that prefix, so a compromised server cannot read or delete the copies. Without that key the script falls back to the app's `S3_*` credentials. A failed upload exits non-zero and logs `FAILED`. Install it once:

```bash
(crontab -l 2>/dev/null; echo "15 3 * * * cd $HOME/evnelo && ./deploy/backup-db.sh >> $HOME/evnelo-backup.log 2>&1") | crontab -
./deploy/backup-db.sh     # run one now and check the file exists
```

To restore, stop the app so nothing writes meanwhile, load a dump, and start it again (for an off-box copy, `aws s3 cp` it down first with credentials that can read the bucket):

```bash
docker compose --env-file .env -f deploy/docker-compose.prod.yml stop app
gunzip -c backups/evnelo-YYYYMMDDTHHMMSSZ.sql.gz | docker compose --env-file .env -f deploy/docker-compose.prod.yml exec -T db sh -c 'exec mysql -uroot -p"$MYSQL_ROOT_PASSWORD" evnelo'
docker compose --env-file .env -f deploy/docker-compose.prod.yml start app
```

Production checklist:

1. Set `APP_URL`, a fresh `AUTH_SECRET`, `DATABASE_URL`, and `API_TRUSTED_PROXY_HEADER` for your proxy.
2. Verify a sending domain at Resend and set `EMAIL_FROM` on it; register the Resend, Stripe and Vonage webhook URLs on the public domain.
3. Create a Turnstile widget (Cloudflare dashboard → Turnstile, any domain, no DNS change needed) or a reCAPTCHA v3 key pair for the domain and set the three `CAPTCHA_*` variables.
4. Configure the S3 bucket (CORS from `APP_URL`, public read on `evnelo/uploads/`, CloudFront optional).
5. Serve over HTTPS. HSTS, a Content Security Policy and the other security headers are set automatically when `APP_URL` is `https://`.
6. Several replicas: keep `MIGRATE_ON_START=true` (the lock handles it) and either leave `JOBS_INLINE=true` on one replica only or set it to `false` everywhere and hit `POST /api/jobs/run` from a cron.
7. Back up MySQL from cron as above. Uploads live in your bucket; the database holds everything else.

Serverless hosts (Vercel and similar) work with `JOBS_INLINE=false` plus a scheduled call to `/api/jobs/run`; the standalone image is for VMs, Fly, Railway, ECS, Kubernetes and the like.

## Operations

Infrastructure monitoring for the one-VM setup goes to InEvent's Grafana, not to Datadog. The Datadog agent still runs on the host because the app's tracer speaks its protocol, but `INTAKE_KEY=… ./deploy/monitoring-setup.sh` points every one of its endpoints at the Datadog-format intake `signoz-dd-intake.inevent.dev`, which converts to OpenTelemetry: traces land in ClickStack's ClickHouse (service `evnelo-web`, env `production`), system, disk and Docker metrics in Prometheus (host `evnelo`). `LOGS=true` also ships container logs. The intake admits only allow-listed addresses (the box's Elastic IP, 18.206.22.191, in the intake middleware and Traefik's `loadBalancerSourceRanges` in the k3s repo) and only with its key. It is idempotent. With `DD_AGENT_HOST=host.docker.internal` in `.env` the app container sends APM traces to the agent: one span per incoming request plus its MySQL queries, tagged with the deployed commit; the PostHog relay, static assets and the health check are not traced. Application errors, product analytics and logs live in PostHog (see Configuration).


- **Health:** `GET /api/health` returns `200` when the database answers within two seconds and the job loop ticked in the last two minutes (or jobs run externally), else `503`. Unauthenticated and terse.
- **Abuse limits:** registration, sign-in links, waitlist joins, discount previews and abuse reports are limited per identity and per event through one MySQL-backed limiter that holds across replicas. With `CAPTCHA_*` set, the four forms that send mail or hold inventory also need a Turnstile or reCAPTCHA token, verified server-side; a verification outage rejects rather than admits.
- **Navigation feedback:** a thin progress bar along the top edge shows while a clicked link is loading (`components/navigation-progress.tsx`).
- **Security headers:** every response carries a CSP allowing Stripe, your upload origin and the configured bot-check widget, `frame-ancestors 'none'`, nosniff, referrer and permissions policies, and HSTS on https. Built per request from the runtime environment in `apps/web/middleware.ts` and `lib/security-headers.js`.
- **Host analytics:** the event page posts a beacon to `/api/visit`; the server files it under a daily-salted hash of address and browser (`event_visits`, one row per visitor, event and day), so nothing identifies a person and nothing is stored in the browser. Opening the registration dialog and registering flip milestones on the same row, which gives the funnel and the bounce rate. Rows are purged after 400 days. Email opens and clicks arrive through the Resend webhook once tracking is enabled on the sending domain.
- **Observability:** unexpected failures go through one helper that writes a structured JSON log line and forwards the exception to PostHog error tracking when configured; server logs also ship to PostHog Logs over OTLP, the job loop and Stripe webhooks are traced, and product events (checkout funnel, host actions) are captured with ids only, never names or emails. Notification retries are warnings; only a notification that exhausts its retries is an error.
- **Moderation:** "Report this event" on public pages stores a row and emails `ABUSE_EMAIL`.
- **Platform admin:** `/admin` lists every organization on the installation (owner, events published, registrations, net sales, platform fees, Stripe readiness) with search, and `/admin/organizations/{id}` shows its members and each event's registrations, check-ins, visitors, net sales, refunds and fees, with links to the public pages. Read-only. Only emails in `ADMIN_EMAILS` get in; everyone else gets a 404. Money counts orders that were paid: net is charged minus refunded, fees are what the platform kept.
- **Chargebacks:** a dispute revokes the order's tickets and returns the seats the moment Stripe reports it (the money is already held back from the host); the order shows a "Disputed" badge with Stripe's status. Winning the dispute does not re-issue tickets by itself.
- **Apple Pay:** the app serves Stripe's domain association file under `/.well-known/` and registers the `APP_URL` domain with each connected account when it connects, again at the first paid checkout per account after a restart (for accounts that connected before this existed), and with the operator's account at boot when self-hosted. Apple Pay then shows in the Payment Element without manual setup.
- **Abandoned uploads:** every presigned registration upload is remembered; a registration claims its keys, and the job loop deletes objects nobody submitted within a day.
- **Known follow-ups:** authenticated production validation of the payment and organizer flows.

## Contributing

Read `AGENTS.md` first; it holds the conventions that keep the codebase coherent (service layer in `packages/core`, one rate limiter, how access to private events is decided, the design rules for UI work, what must be updated when behaviour changes). Keep the README and `AGENTS.md` accurate in the same commit as a behaviour change.

## License

[Apache License 2.0](LICENSE). You can run, modify and redistribute Evnelo, including commercially, as long as you keep the license and notices; the license also grants a patent license from contributors.

Brought to you by [InEvent](https://inevent.com).
