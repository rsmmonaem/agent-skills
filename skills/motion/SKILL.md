---
name: motion
description: "Expert guide and best practices for creating smooth animations, micro-interactions, scroll reveals, and fluid transitions in web design, HTML, React, and Next.js using the modern Motion library (formerly Framer Motion: npm install motion). Use whenever creating or modifying UI components, landing pages, transitions, scroll animations, gestures, or any web design."
---

# Web Design & UI Motion Guidelines (Motion / Framer Motion)

Use the modern **Motion** library (`npm install motion`, formerly known as Framer Motion) across all web design, HTML, React, and Next.js projects to make interfaces feel alive, responsive, polished, and delight users with smooth micro-interactions.

---

## 1. Installation & Imports

### For React / Next.js
Install the package:
```bash
npm install motion
```

Import modern Motion in React:
```tsx
// Modern Motion (v11/v12+)
import { motion, AnimatePresence, useScroll, useTransform, useSpring } from "motion/react";

// In Next.js App Router Client Components
"use client";
import { motion, AnimatePresence } from "motion/react";
```
*(Note: `import { motion } from "framer-motion"` is also backward-compatible if legacy projects already use it).*

### For Vanilla HTML / JavaScript / Vite / Astro
In bundled apps:
```bash
npm install motion
```
```js
import { animate, scroll, inView, timeline, stagger } from "motion";
```

In standalone HTML files (via CDN):
```html
<script type="module">
  import { animate, scroll, inView, timeline, stagger } from "https://cdn.jsdelivr.net/npm/motion@latest/+esm";
</script>
```

---

## 2. Core UI Design Patterns

### A. Entrance & Mount Animations
Bring elements onto the screen smoothly rather than popping abruptly.

**React:**
```tsx
<motion.div
  initial={{ opacity: 0, y: 16 }}
  animate={{ opacity: 1, y: 0 }}
  transition={{ duration: 0.4, ease: [0.16, 1, 0.3, 1] }}
>
  Content
</motion.div>
```

**Vanilla HTML/JS:**
```js
animate(".fade-up", 
  { opacity: [0, 1], transform: ["translateY(16px)", "translateY(0px)"] },
  { duration: 0.4, easing: [0.16, 1, 0.3, 1] }
);
```

### B. Micro-Interactions (Hover, Tap, Focus)
Always add physical tactile feedback to clickable elements (buttons, cards, links).

**React:**
```tsx
<motion.button
  whileHover={{ scale: 1.02, y: -1 }}
  whileTap={{ scale: 0.98 }}
  transition={{ type: "spring", stiffness: 400, damping: 17 }}
  className="px-4 py-2 bg-blue-600 text-white rounded-lg shadow-md"
>
  Click Me
</motion.button>
```

### C. Staggered Lists & Grids
Sequentially reveal lists, feature cards, or navigation menus.

**React (Variants):**
```tsx
const container = {
  hidden: { opacity: 0 },
  show: {
    opacity: 1,
    transition: {
      staggerChildren: 0.08,
      delayChildren: 0.1,
    },
  },
};

const item = {
  hidden: { opacity: 0, y: 12 },
  show: { opacity: 1, y: 0, transition: { duration: 0.3, ease: "easeOut" } },
};

export function FeatureList({ items }) {
  return (
    <motion.div variants={container} initial="hidden" animate="show" className="grid grid-cols-3 gap-4">
      {items.map((text, idx) => (
        <motion.div key={idx} variants={item} className="p-4 border rounded-xl">
          {text}
        </motion.div>
      ))}
    </motion.div>
  );
}
```

**Vanilla HTML/JS:**
```js
animate(".card", 
  { opacity: [0, 1], transform: ["translateY(20px)", "translateY(0px)"] },
  { delay: stagger(0.08), duration: 0.4, easing: "ease-out" }
);
```

### D. Scroll Reveals & In-View Animations
Trigger animations naturally as the user scrolls down the page.

**React:**
```tsx
<motion.div
  initial={{ opacity: 0, y: 30 }}
  whileInView={{ opacity: 1, y: 0 }}
  viewport={{ once: true, margin: "-50px" }}
  transition={{ duration: 0.5, ease: "easeOut" }}
>
  Section Content
</motion.div>
```

**Vanilla HTML/JS:**
```js
inView(".reveal-section", (info) => {
  animate(info.target, { opacity: [0, 1], transform: ["translateY(30px)", "none"] }, { duration: 0.5 });
});
```

### E. Smooth Exit & Layout Transitions
Never allow elements to abruptly vanish when removed from the DOM.

**React AnimatePresence:**
```tsx
import { AnimatePresence, motion } from "motion/react";

<AnimatePresence mode="wait">
  {isOpen && (
    <motion.div
      key="modal"
      initial={{ opacity: 0, scale: 0.95 }}
      animate={{ opacity: 1, scale: 1 }}
      exit={{ opacity: 0, scale: 0.95 }}
      transition={{ duration: 0.2 }}
      className="modal"
    >
      Modal Content
    </motion.div>
  )}
</AnimatePresence>
```

**Shared Layout Animations (`layout` / `layoutId`):**
Use `layoutId` for tabs, active indicators, floating pills, and card expansions:
```tsx
{tabs.map((tab) => (
  <button key={tab.id} onClick={() => setActive(tab.id)} className="relative px-3 py-1.5">
    {tab.label}
    {active === tab.id && (
      <motion.div
        layoutId="active-pill"
        className="absolute inset-0 bg-primary/10 rounded-full -z-10"
        transition={{ type: "spring", bounce: 0.2, duration: 0.6 }}
      />
    )}
  </button>
))}
```

---

## 3. Motion Design Principles & Golden Rules

1. **Prioritize 60fps / 120fps (Composite Properties Only)**:
   - Always animate `transform` (`x`, `y`, `scale`, `rotate`) and `opacity`.
   - Never animate `top`, `left`, `margin`, `width`, or `height` unless using Motion's hardware-accelerated `layout` prop.
2. **Spring Physics for Interactive Elements**:
   - For buttons, drawers, modals, gestures: use spring curves `{ type: "spring", stiffness: 350, damping: 25 }` for an organic, responsive feel.
   - For simple page reveals: use smooth cubic beziers like `[0.16, 1, 0.3, 1]` or `"easeOut"`.
3. **Keep Timings Snappy**:
   - Micro-interactions (hover, active): `100ms - 200ms`
   - Modals, popovers, dropdowns: `150ms - 250ms`
   - Page transitions, large reveals: `300ms - 500ms`
4. **Respect Accessibility (`prefers-reduced-motion`)**:
   - Use `useReducedMotion()` from `motion/react` to gracefully degrade or disable motion for users sensitive to animations.
