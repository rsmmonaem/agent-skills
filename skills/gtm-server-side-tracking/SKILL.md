---
name: gtm-server-side-tracking
description: Comprehensive playbook for setting up end-to-end Google Tag Manager Server-Side Tracking (sGTM), Meta Conversions API (CAPI), GA4 Server destinations, Docker VPS deployment, CyberPanel/OpenLiteSpeed reverse proxies, and event deduplication.
---

# GTM Server-Side Tracking & Meta CAPI Setup Playbook

This skill provides an autonomous, production-tested guide for provisioning, configuring, debugging, and verifying end-to-end **Google Tag Manager Server-Side Tracking (sGTM)** with **Meta Conversions API (CAPI)**, **GA4 Server-side forwarding**, and **Event Deduplication**.

---

## 1. Architecture Overview

```
[Client Browser]
      │
      ├── (1) Meta Pixel Tag ───────────────> [Meta Events Manager] (Browser Event with event_id)
      │
      └── (2) Google Tag (GA4) ─────────────> [sGTM Reverse Proxy / Docker on VPS]
               (server_container_url:               │  (Port 8080)
                https://sgtm.domain.com)            ├── GA4 Client claims hit
                                                    │
                                                    ├── Meta CAPI Tag ───> [Meta Graph API] (Server Event with same event_id)
                                                    │
                                                    └── GA4 Server Tag ──> [Google Analytics 4 Endpoint]
```

### Deduplication Principle
1. Browser fires Meta Pixel event with parameter: `eventID: "{{dlv-event-id}}"`.
2. Browser sends GA4 hit containing `event_id: "{{dlv-event-id}}"`.
3. sGTM GA4 Client extracts `event_id` into Event Data variable `{{ed - event_id}}`.
4. sGTM Meta CAPI Tag passes `{{ed - event_id}}` as `event_id` to Meta Graph API.
5. Meta matches incoming hits by `event_name` + `event_id` within 48 hours and marks them as **Deduplicated**.

---

## 2. Infrastructure Setup (VPS + Docker + OpenLiteSpeed / CyberPanel)

### A. Subdomain & Cloudflare DNS
- Add an `A` record in DNS:
  - **Type:** `A`
  - **Name:** `sgtm` (e.g. `sgtm.yourdomain.com`)
  - **IP:** VPS IPv4
  - **Proxy:** `Proxied` (Orange Cloud)

### B. Child Domain & SSL in CyberPanel
1. In CyberPanel: `Websites` > `Create Child Domain` under the parent site.
2. Domain: `sgtm.yourdomain.com`, Path: `/home/parentdomain.com/public_html/sgtm.yourdomain.com`.
3. Issue Let's Encrypt SSL for the child domain: `CyberPanel` > `SSL` > `Manage SSL`.

### C. Dual-Tier sGTM Deployment (Production + Preview on Single VPS)
> **CRITICAL ARCHITECTURAL FACT:**
> Google's sGTM Docker image operates in two distinct modes:
> 1. **Production Mode (`RUN_AS_PREVIEW_SERVER` not set):** Handles production hits (`/g/collect`), runs triggers, and dispatches to Meta CAPI & GA4. It rejects `/gtm/debug` with `400 Bad Request`.
> 2. **Preview Mode (`RUN_AS_PREVIEW_SERVER=true`):** Handles Tag Assistant `/gtm/debug` sessions and debug cookies. It rejects production hits with `404 Not Found`.
>
> **The Solution for a Single VPS:**
> Run two lightweight containers on the same VPS, and let OpenLiteSpeed route `/gtm/` to the preview container and all other traffic (`/`) to the production container.

1. **Run Production Container (Port 8080):**
```bash
docker run -d \
  --name gtm-server \
  --restart always \
  -p 8080:8080 \
  -e CONTAINER_CONFIG="<BASE64_CONTAINER_CONFIG_STRING>" \
  gcr.io/cloud-tagging-10302018/gtm-cloud-image:stable
```

2. **Run Preview Container (Port 8082):**
```bash
docker run -d \
  --name gtm-preview \
  --restart always \
  -p 8082:8080 \
  -e CONTAINER_CONFIG="<BASE64_CONTAINER_CONFIG_STRING>" \
  -e RUN_AS_PREVIEW_SERVER=true \
  gcr.io/cloud-tagging-10302018/gtm-cloud-image:stable
```

3. **OpenLiteSpeed Multi-Context Routing:**
In `/usr/local/lsws/conf/vhosts/sgtm.yourdomain.com/vhost.conf`:
```
context /gtm/ {
  type                    proxy
  handler                 sgtmPreviewProxy
  address                 http://127.0.0.1:8082
  maxConns                100
  initTimeout             60
  retryTimeout            0
}

extprocessor sgtmPreviewProxy {
  type                    proxy
  address                 127.0.0.1:8082
  maxConns                100
  initTimeout             60
  retryTimeout            0
}

context / {
  type                    proxy
  handler                 sgtmDockerProxy
  address                 http://127.0.0.1:8080
  maxConns                100
  initTimeout             60
  retryTimeout            0
}

extprocessor sgtmDockerProxy {
  type                    proxy
  address                 127.0.0.1:8080
  maxConns                100
  initTimeout             60
  retryTimeout            0
}
```
Reload OpenLiteSpeed:
```bash
systemctl restart lsws
```

Verify health check:
```bash
curl https://sgtm.yourdomain.com/healthz
# Expected output: ok (HTTP 200)
```

---

## 3. Server Container Configuration (`GTM-XXXXXXX`)

### A. Container Settings
In GTM Server Container > **Admin** > **Container Settings**:
- Add URL: `https://sgtm.yourdomain.com`

### B. Community Template Gallery
- Install **Conversions API Tag** by `facebookincubator`.

### C. Variables Required
1. **Constants:**
   - `const - Meta Pixel ID` (e.g. `996111553309299`)
   - `const - Meta CAPI Access Token` (`EAA...`)
   - `const - Meta Test Event Code` (e.g. `TEST12345` during testing, empty string in production)
   - `const - GA4 Measurement ID` (e.g. `G-L3L8NXP12D`)
2. **Event Data Variables (`type: "ed"`):**
   - `ed - event_id` (Key Path: `event_id`)
   - `ed - event_name` (Key Path: `event_name`)
   - `ed - client_id` (Key Path: `client_id`)
   - `ed - currency` (Key Path: `currency`)
   - `ed - value` (Key Path: `value`)
   - `ed - items` (Key Path: `items`)
   - `ed - customer_email` (Key Path: `customer_email`)
   - `ed - customer_phone` (Key Path: `customer_phone`)
   - `ed - customer_name` (Key Path: `customer_name`)
   - `ed - delivery_area` (Key Path: `delivery_area`)
   - `ed - page_location` (Key Path: `page_location`)
   - `ed - page_referrer` (Key Path: `page_referrer`)

### D. Triggers
- `Trigger - All GA4 Events`: Custom Event trigger with event name `.*` (Regex match enabled).

### E. Tags
1. **Meta CAPI - All Events:**
   - **Type:** `Conversions API Tag` (`facebookincubator`)
   - **Pixel ID:** `{{const - Meta Pixel ID}}`
   - **API Access Token:** `{{const - Meta CAPI Access Token}}`
   - **Test Event Code:** `{{const - Meta Test Event Code}}`
   - **Action Source:** `website`
   - **Trigger:** `Trigger - All GA4 Events`
2. **GA4 - All Events (Server):**
   - **Type:** `Google Analytics: GA4` (`gaaw_server`)
   - **Measurement ID:** `{{const - GA4 Measurement ID}}`
   - **Parameters to Include:** `All`
   - **Trigger:** `Trigger - All GA4 Events`

### F. Publish
Publish the server container workspace as a new version.

---

## 4. Web Container Connection (`GTM-YYYYYYY`)

1. Open Web Container > **Tags**.
2. Locate the main **Google Tag** (or `GA4 Configuration` tag with Measurement ID `G-XXXXXXXXXX`).
3. Under **Configuration settings**:
   - Click **Add parameter**
   - **Configuration Parameter:** `server_container_url`
   - **Value:** `https://sgtm.yourdomain.com`
4. Save and **Publish** the Web Container.

---

## 5. Verification & Testing

### Test 1: Healthcheck
```bash
curl -I https://sgtm.yourdomain.com/healthz
# Returns HTTP 200 OK
```

### Test 2: Ingestion & 1st-Party Cookie FPID
```bash
curl -i -X POST "https://sgtm.yourdomain.com/g/collect?v=2&tid=G-XXXXXXXXXX&cid=12345.67890&en=page_view&ep.event_id=test_1" \
  -H "User-Agent: Mozilla/5.0" \
  -H "Referer: https://yourdomain.com/"
```
Expected response:
- `HTTP/2 200`
- `set-cookie: FPID=...; Domain=yourdomain.com; Path=/; Secure; HttpOnly`

### Test 3: Meta Events Manager
1. In Meta Events Manager > **Test Events**.
2. Trigger an event (e.g. PageView or Purchase) on the website.
3. Observe two entries for the same event:
   - Source 1: `Browser`
   - Source 2: `Server`
4. Both entries show identical `Event ID` and Meta automatically displays badge: **Deduplicated**.

---

## 6. Critical Lessons Learned & Anti-Mistake Checklist

### ⚠️ Rule 1: Meta Pixel Event ID Mapping in Web Container
- **The Mistake:** Using community template variables like `{{dlv-Event ID}}` (which generate client-side random timestamps) on Meta Pixel tags, while the frontend pushes `event_id` to dataLayer and GA4 forwards `{{dlv-event-id}}` to sGTM.
- **The Failure:** Meta receives two different IDs for the exact same action and flags: `⚠️ Deduplication issue: Some Conversions API events are missing deduplication keys`.
- **The Golden Rule:** In **ALL** Meta Pixel tags in the Web Container (`FB-viewcontent`, `FB-purchase`, `FB-initiatecheckout`, etc.), ALWAYS set:
  `More Settings > Event ID` = `{{dlv-event-id}}` (The Data Layer Variable reading `event_id`).

### ⚠️ Rule 2: React & Next.js Infinite Render Loop Safeguard
- **The Mistake:** Placing `trackViewItem` inside a `useEffect` whose dependencies include unmemoized objects (e.g. `productAttributes` or `selectedCustomAttrs`).
- **The Failure:** React state updates trigger `dataLayer.push({ event: 'view_item' })` -> GTM debug frame posts `Message` -> triggers re-render -> fires `trackViewItem` again in an infinite loop (e.g. 388+ times in Tag Assistant).
- **The Golden Rule:** Always guard `view_item` with a `useRef` product lock:
  ```tsx
  const trackedProductIdRef = useRef<string | number | null>(null);
  useEffect(() => {
    if (product?.id && trackedProductIdRef.current !== product.id) {
      trackedProductIdRef.current = product.id;
      trackViewItem(gaItem, price);
    }
  }, [product?.id]);
  ```

### ⚠️ Rule 3: Root URL HTTP 400 is Completely Normal
- Directly visiting `https://sgtm.domain.com/` returns `HTTP 400 Bad Request` because sGTM is an API engine without a default HTML landing page.
- The official healthcheck is `https://sgtm.domain.com/healthz` (returns `HTTP 200 ok`). Never mistake the root 400 for a broken server.

### ⚠️ Rule 4: "Multiple" in Meta Events Manager is Gold Standard
- The connection method **"Multiple"** in Meta Events Manager does NOT mean duplicate events. It means redundant delivery (Browser Pixel + Server CAPI), which is Meta's highest recommendation for signal resilience.

### ⚠️ Rule 5: Reverse Proxy Duplicate CORS Prevention
- If the sGTM container already injects `access-control-allow-origin: https://domain.com`, the reverse proxy (OpenLiteSpeed / Nginx) must NOT inject a second one. Always unset the reverse proxy's origin header to avoid `header contains multiple values`.
