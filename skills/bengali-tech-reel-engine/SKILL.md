---
name: bengali-tech-reel-engine
description: Autonomous engine to create high-retention 60-second vertical tech reels (9:16, 1080x1920) in Bengali with studio-grade voiceover, GSAP motion graphics, network architecture diagrams, and brand signatures using HyperFrames.
---

# Bengali Tech Reel Engine (FTLTD Production Standard)

Autonomous standard for generating 55–60 second vertical reels (9:16, 1080×1920 at 30fps) explaining complex software engineering, DevOps, and system design topics with Bengali voiceover, cinematic motion graphics, and zero broken ligatures.

## Standard Video Architecture (60.00s Timeline)

```
00:00 — 00:06  (06s) Scene 1: High-Stakes Hook (Overload / Dilemma / 100% CPU / Vibration)
00:06 — 00:20  (14s) Scene 2: Deep Dive Part 1 (Single Gateway / Reverse Proxy Flow / SSL & WAF)
00:20 — 00:36  (16s) Scene 3: Deep Dive Part 2 (Distributed Scale / Load Balancer Hub / 3 Nodes)
00:36 — 00:49  (13s) Scene 4: Architectural Comparison (Side-by-Side Breakdown & Checklists)
00:49 — 01:00  (11s) Scene 5: Outro & Cloud Pipeline (End-to-End Diagram + FTLTD Brand Signature)
```

## Typography & Ligature Safety Rules
1. Always declare `@font-face` for Bengali:
   ```css
   @font-face {
     font-family: 'Hind Siliguri';
     src: local('Hind Siliguri');
   }
   ```
2. Code & Metrics Font: `'JetBrains Mono', monospace`.
3. Safe Area: Keep all headlines, diagrams, and CTA pills strictly inside the 80% title-safe area (`top: 130px`, `bottom: 50px`, `padding: 60px`) to avoid overlap with Reels/Shorts UI elements.

## Deterministic Motion Rules
1. **Never use CSS transitions** (`transition: all ...` is banned by HyperFrames because it runs on the browser wall clock rather than the paused render timeline).
2. **Always drive animations via GSAP timeline** (`const tl = gsap.timeline({ paused: true });`).
3. **Prevent Dead Stretch:** Ensure elements have staggered micro-interactions (e.g. pulse, glow, led blink, counter update) every 2–3 seconds.
4. **Local Asset Isolation:** Never include external Google Fonts `<link>` or CDN `<script>` inside composition templates. Always serve GSAP from `assets/gsap.min.js`.

## Audio Pipeline & Voiceover Sync
1. Generate Bengali audio segments using Microsoft Edge TTS `bn-BD-PradeepNeural` or ElevenLabs.
2. Calculate exact delays to match each scene start time (Scene 1: 0.4s, Scene 2: 6.8s, Scene 3: 20.8s, Scene 4: 36.8s, Scene 5: 49.8s).
3. Pad and concatenate with FFmpeg into a master `voiceover.mp3` with exact length `60.000` seconds.
4. Mix a subtle background ambient cyber bed at `-22dB` to give broadcast-grade texture.

## Outro & Creator Branding
Every reel must feature the official brand signature:
- **Brand:** `FTLTD (Future TECH Limited)`
- **Creator:** `Rsm Monaem`
- **Series Pill:** `EPISODE #XX`
- **Action CTA:** Synchronized Bengali follow/subscribe callout.

## Validation & Render Commands
```bash
# 1. Lint, layout, and contrast check:
npx hyperframes check --json

# 2. Render to final 1080x1920 30fps MP4:
npx hyperframes render --output ./output.mp4 --fps 30
```
