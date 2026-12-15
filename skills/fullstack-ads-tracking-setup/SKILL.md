---
name: fullstack-ads-tracking-setup
description: Universal, dynamic end-to-end playbook for setting up Meta Pixel, GA4, GTM Web, Server-Side GTM (sGTM), Meta Conversions API (CAPI) with deduplication, and a Cold-Start Paid Ads Plan for any website (SaaS/CRM/POS/HRM, E-Commerce, Lead-Gen, or Digital Products) across Laravel, Next.js, or custom stacks.
---

# Full-Stack Ads, GTM, sGTM, GA4 & Meta CAPI Setup Skill

Use this skill whenever onboarding **any new website** for paid advertising — from live browser & codebase audit to clean `dataLayer` instrumentation, `sgtm.<DOMAIN>` server-side provisioning, GTM Web & Server container setup, Meta Pixel + CAPI deduplication, and a tailored Cold-Start Paid Ads & Budget Plan.

> **Zero-Hardcode Rule:** Never hardcode personal domains, server IPs, container IDs, pixel IDs, or credentials. Always resolve `<DOMAIN>`, `<SGTM_DOMAIN>`, `<VPS_IP>`, `<PROD_PORT>`, `<PREVIEW_PORT>`, `<GTM_WEB_ID>`, `<GTM_SERVER_ID>`, `<GA4_ID>`, `<PIXEL_ID>`, `<CURRENCY>`, and `<BUSINESS_MODEL>` dynamically for each project.

---

## Step 0: Project Intake & Dynamic Vertical Selection

Before writing code or configuring containers, determine:
1. **Site & Infra Parameters:**
   - `<DOMAIN>` (e.g., `example.com`), `<SGTM_DOMAIN>` (`sgtm.<DOMAIN>`)
   - `<VPS_HOST>` / `<VPS_IP>`, Reverse Proxy (`OpenLiteSpeed` / `Nginx`), DNS (`Cloudflare`)
   - `<CURRENCY>` (ISO 4217, e.g., `USD`, `BDT`, `EUR`)
   - `<STACK>` (`Laravel` / `Next.js` / `WordPress` / `Custom SPA`)
2. **Business Model Archetype** (select the matching tracking & ads blueprint):
   - **Model A — SaaS / Subscription Software** (POS, CRM, HRM, ERP, B2B SaaS):
     - Funnel: `page_view` → `begin_checkout` (plan click) → `start_trial` / `complete_registration` → `add_payment_info` → `onboarding_complete` (first product/sale/workspace action) → `purchase` (new subscription or trial-to-paid upgrade).
   - **Model B — E-Commerce / D2C / Multi-Vendor Store**:
     - Funnel: `page_view` → `view_item_list` → `view_item` → `add_to_cart` → `begin_checkout` → `add_payment_info` → `purchase` (with `items[]`, `content_ids`, `num_items`, `transaction_id`, `value`).
   - **Model C — Lead Generation / B2B Services / Agency / Real Estate**:
     - Funnel: `page_view` → `view_content` (pricing/service) → `generate_lead` (`Lead` on form/WhatsApp/call) → `schedule` (`Schedule` booking) → offline/CRM `qualified_lead` / `purchase`.
   - **Model D — Digital Products / Courses / Memberships**:
     - Funnel: `page_view` → `view_item` → `begin_checkout` → `purchase` → `course_enrolled` / `member_activated`.

---

## Phase 1: Browser & Codebase Audit (Clean Slate First)

1. **Live Browser Funnel Walkthrough:**
   - Visit `/`, pricing/catalog, signup/checkout, login, and post-login dashboard in a browser.
   - Inspect network calls for existing `gtm.js`, `gtag.js`, `fbevents.js`, `facebook.com/tr`, and premature triggers (e.g., firing `StartTrial` or `Purchase` on button click before form submission/payment).
2. **Codebase Layout Inventory:**
   - Locate **every** user-facing layout (`web`, `auth`/`login`, `checkout`/`blank`, `dashboard`/`app`). Ensure GTM is loaded across **all** of them so returning users, trial users, and upgrade checkouts are never blind spots.
3. **Clean Slate Rule:**
   - Remove all legacy hardcoded `gtag.js`, `fbq(...)`, `GTM-*`, placeholder IDs (`G-XXXXXXXXXX`, test Pixel IDs), and un-deduplicated backend CAPI calls.
   - Clear stale DB marketing options, `.env` tokens, and framework caches before deploying the new unified GTM setup.

---

## Phase 2: Dynamic `dataLayer` & Funnel Instrumentation

### A. Unified `event_id` & `dataLayer` Helper
Add a shared `gtm-head` and `gtm-body` partial/component across **all** layouts:
- Generate unique `event_id` per action: `<PREFIX>_<eventName>_<Date.now()>_<rand6>`.
- Expose `window.trackAppEvent(eventName, params)` that attaches `event_id` (if not already present) and pushes to `window.dataLayer`.
- **SSR / Laravel Post-Redirect Pattern:** Never fire conversion events in JS right before `location.href = redirect` (navigation aborts async beacons). Instead, queue `session()->push('gtm_events', [...])` in the backend controller and flush `session()->pull('gtm_events')` into `window.dataLayer` inside `gtm-head` on the destination page.
- **React / Next.js Infinite Loop Guard:** Always guard `view_item` / `view_content` `useEffect` hooks with a `useRef` ID lock so state re-renders never fire duplicate `dataLayer` events.

### B. Canonical Event Contract by Business Model

| `dataLayer` Event | Meta Event | Model A (SaaS) | Model B (E-Com) | Model C (Lead Gen) | Required Parameters |
|---|---|---|---|---|---|
| `page_view` | `PageView` | All pages | All pages | All pages | `page_name`, `route_name`, `event_id` |
| `view_item` | `ViewContent` | Plan details | Product page | Service/Offer page | `items[]` / `content_ids`, `value`, `currency`, `event_id` |
| `add_to_cart` | `AddToCart` | — | Add to cart | — | `items[]`, `content_ids`, `value`, `currency`, `event_id` |
| `begin_checkout` | `InitiateCheckout` | Plan `"Buy Now"` / `"Start Trial"` click | Checkout page / drawer | — | `plan_id`/`items[]`, `value`, `currency`, `event_id` |
| `start_trial` | `StartTrial` | Confirmed free trial signup | — | Free audit/trial | `plan_id`, `plan_name`, `trial_days`, `value`, `currency`, `user_data`, `event_id` |
| `complete_registration` | `CompleteRegistration` | Confirmed paid signup | Account created | Portal signup | `plan_id`, `value`, `currency`, `user_data`, `event_id` |
| `generate_lead` | `Lead` | Demo/Contact form | Inquiry | Form / WhatsApp / Call | `lead_type`, `value`, `currency`, `user_data`, `event_id` |
| `add_payment_info` | `AddPaymentInfo` | Payment gateway page | Payment step | Deposit step | `value`, `currency`, `event_id` |
| `onboarding_complete` | `Custom: TrialOnboarded` | First core action *(guarded once via `localStorage`)* | — | Onboarding call | `account_id`, `milestone`, `event_id` |
| `purchase` | `Purchase` | Paid plan / Trial upgrade | Order confirmed | Deal closed | `transaction_id`, `value`, `currency`, `items[]`/`plan_id`, `is_trial_upgrade`, `user_data`, `event_id` |

- Always attach `user_data` (`phone`, `email`, `external_id`) on registration, lead, and purchase events for Meta **Advanced Matching** (target EMQ ≥ 7.0).
- If the app has phone signup/OTP, validate international numbers with E.164 (`^\+?[1-9]\d{6,14}$`), keep SMS gateway settings editable in Admin UI, and allow skipping OTP for free trials if desired.

---

## Phase 3: Server-Side GTM (`sgtm.<DOMAIN>`) Provisioning

1. **DNS (Cloudflare):** Add `A` record `sgtm` → `<VPS_IP>`, **Proxied** (Orange Cloud).
2. **Free Port Discovery:** Run `ss -tulpn` / `pm2 list` on the VPS and pick two unused ports for `<PROD_PORT>` and `<PREVIEW_PORT>` (e.g., `8085` / `8086`).
3. **Dual-Tier sGTM Deployment (PM2 or Docker):**
   - Production: `PORT=<PROD_PORT> CONTAINER_CONFIG='<BASE64>'`
   - Preview: `PORT=<PREVIEW_PORT> RUN_AS_PREVIEW_SERVER=true CONTAINER_CONFIG='<BASE64>'`
   - Persist with `pm2 save` (or `--restart always` in Docker).
4. **Reverse Proxy Multi-Context Routing (OpenLiteSpeed / Nginx):**
   - Route `/gtm/` → `http://127.0.0.1:<PREVIEW_PORT>`
   - Route `/` → `http://127.0.0.1:<PROD_PORT>`
   - **CRITICAL CORS Rule:** Prevent duplicate `access-control-allow-origin: https://<DOMAIN>, https://<DOMAIN>` headers (which cause browser `CORS: MultipleAllowOriginValues` errors on `/g/collect`):
     - In **OpenLiteSpeed** `context /`:
       ```
       extraHeaders            <<<END_extraHeaders
         unset Access-Control-Allow-Origin
         set Access-Control-Allow-Origin https://<DOMAIN>
       END_extraHeaders
       ```
     - In **Nginx**: `proxy_hide_header Access-Control-Allow-Origin;` if upstream already sets it.
5. **SSL Certificate:** Issue Let's Encrypt SSL for `sgtm.<DOMAIN>` and restart the web server.

---

## Phase 4: GTM Web & Server Container Configuration

### A. Web Container (`<GTM_WEB_ID>`)
1. **Variables:**
   - Data Layer Variables (`dlv`): `dlv - event_id`, `dlv - value`, `dlv - currency`, `dlv - transaction_id`, `dlv - items`, `dlv - plan_id`, `dlv - plan_name`, `dlv - user_data.phone`, `dlv - user_data.email`, `dlv - user_data.external_id`.
   - Constants: `const - sGTM Server URL` (`https://sgtm.<DOMAIN>`), `const - GA4 Measurement ID` (`<GA4_ID>`), `const - Meta Pixel ID` (`<PIXEL_ID>`).
2. **GA4 Tags:**
   - `Google Tag - GA4 Base` (`Initialization - All Pages`):
     - Configuration settings: `server_container_url = {{const - sGTM Server URL}}`, **`send_page_view = false`** (prevents un-ID'd auto `page_view` from bypassing `event_id`).
     - Shared event settings: `event_id = {{dlv - event_id}}`.
   - `GA4 Event - page_view` (`CE - page_view`) + `GA4 Event` tags for every active funnel trigger, passing `event_id`, `value`, `currency`, `transaction_id`, and `items` (for E-Com) or `plan_id`/`plan_name` (for SaaS).
3. **Meta Pixel Tags (Community Template by `meta` / `facebookarchive`):**
   - Create tags matching the active Business Model (`PageView`, `ViewContent`, `AddToCart`, `InitiateCheckout`, `StartTrial`, `CompleteRegistration`, `Lead`, `AddPaymentInfo`, `TrialOnboarded`, `Purchase`).
   - **Golden Rule:** Every single Meta Pixel tag MUST map **Event ID** = `{{dlv - event_id}}` and enable **Advanced Matching** (`ph`, `em`, `external_id`).

### B. Server Container (`<GTM_SERVER_ID>`)
1. **Container Settings:** Add Server Container URL `https://sgtm.<DOMAIN>`.
2. **Variables:**
   - Constants: `const - Meta Pixel ID`, `const - Meta CAPI Access Token`, `const - Meta Test Event Code`, `const - GA4 Measurement ID`.
   - Event Data (`ed`): `ed - event_id`, `ed - event_name`, `ed - value`, `ed - currency`, `ed - transaction_id`, `ed - items`.
   - Lookup Table (`lt - Meta Event Name`, Input `{{Event Name}}`, Default `{{Event Name}}`): map non-standard GA4 names (`start_trial` → `StartTrial`, `complete_registration` → `CompleteRegistration`, `onboarding_complete` → `TrialOnboarded`, `generate_lead` → `Lead`).
3. **Transformation (`Augment event`):**
   - `Transform - Meta CAPI Event Mapping`: set `event_name` = `{{lt - Meta Event Name}}`, scoped **only** to `Meta CAPI - All Events` (keeps GA4 server tags receiving original GA4 event names).
4. **Triggers & Tags:**
   - `Trigger - All GA4 Events` (`.*` regex) → `GA4 - All Events (Server)`.
   - `Trigger - Meta CAPI Events` (regex whitelist of your funnel events, e.g., `^(page_view|view_item|add_to_cart|begin_checkout|start_trial|complete_registration|generate_lead|add_payment_info|onboarding_complete|purchase)$`) → `Meta CAPI - All Events` (`facebookincubator` Conversions API Tag, Action Source `website`). *Whitelist filtering prevents `user_engagement`/`scroll` noise from hitting Meta CAPI.*

---

## Phase 5: Meta Events Manager & End-to-End QA

1. **Meta Dataset / Pixel Setup:**
   - Ensure Business Portfolio **Admin/Developer** role + **2FA enabled** before generating CAPI Access Token.
   - Enable **Automatic website matching (Automatic Advanced Matching)**.
2. **Verification Checks:**
   - `curl -i https://sgtm.<DOMAIN>/healthz` → `HTTP/2 200 ok`.
   - `curl -i -H "Origin: https://<DOMAIN>" "https://sgtm.<DOMAIN>/g/collect?v=2&tid=<GA4_ID>&cid=1.1&en=page_view&richsstsse="` → **single** `access-control-allow-origin: https://<DOMAIN>` and `set-cookie: FPID=...; HttpOnly; Secure`.
   - Live browser audit across `/`, `/login`, `/plans` (or product/checkout): **0 console/CORS errors**, matching `event_id` across `sgtm.<DOMAIN>/g/collect` and `facebook.com/tr/`.
   - Meta **Test Events**: confirm **Browser (`Processed`)** + **Server (`Deduplicated`)** with identical `Event ID`.
3. **Production Cutover:**
   - Reset `const - Meta Test Event Code` to **Undefined Value** in the Server Container and **Publish**!

---

## Phase 6: Dynamic Cold-Start Paid Ads & Budget Plan

Apply the **Cold-Start Evidence Contract**: treat new accounts/pixels as cold-start until **50+ primary conversions/week** exit the learning phase.

### 1. Campaign Architecture by Business Model
| Stage | SaaS / Subscription (POS, CRM, HRM) | E-Commerce / D2C | Lead Gen / B2B Services |
|---|---|---|---|
| **Stage 1: Prospecting (Volume & Learning)** | Optimize for **`StartTrial`** (or `Lead`). 3–5 creative angles: pain-point hook, free trial/price hook, product UI demo, social proof. | Optimize for **`Purchase`** (or `AddToCart` if AOV is high & budget is small). Broad + Advantage+ Shopping / Catalog DPA. | Optimize for **`Lead`** (Landing Page vs Instant Form split test). Qualifying questions to filter junk leads. |
| **Stage 2: Warm Retargeting** | **Aud 1:** `InitiateCheckout` (14d) excl. `StartTrial`/`Purchase`.<br>**Aud 2:** `StartTrial` (7–14d) excl. `Purchase` (upgrade nudge). | **Aud 1:** `ViewContent`/`AddToCart` (14d) excl. `Purchase` (DPA dynamic retargeting).<br>**Aud 2:** `InitiateCheckout` (7d) excl. `Purchase`. | **Aud 1:** `ViewContent` (14d) excl. `Lead`.<br>**Aud 2:** `Lead` (30d) excl. `Schedule`/`Purchase` (case studies & testimonials). |
| **Stage 3: Scale** | Optimize for **`Purchase`** + 1%–2% Lookalikes from `Purchase` & `TrialOnboarded`. | Scale winning creative hooks + 1%–3% Lookalikes from high-LTV `Purchase` & repeat buyers. | Optimize for **CRM `QualifiedLead` / `Purchase`** + 1% Lookalikes from closed deals. |

### 2. Unit Economics & Guardrails
- **SaaS Trial CPA Ceiling (1-month payback):** `Max Trial CPA = Target Plan Price × Trial-to-Paid Rate`
- **E-Commerce Break-Even ROAS:** `Break-Even ROAS = 1 / Gross Margin %`
- **Lead Gen Max CPL:** `Max CPL = Target Deal Value × Close Rate × Target Marketing %`
- **Creative & Frequency Guardrails:** Rotate creatives when prospecting frequency > `3.0` or an ad set spends `2×` target CPA with zero conversions. Never judge creative performance during pixel cold-start before sufficient click/impression volume.
