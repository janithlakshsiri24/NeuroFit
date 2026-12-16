# UIUX_BRIEF.md — Clean Minimal Mobile UI (Backend-Driven)

**Audience:** AI coding agent (Cursor / Claude Code) + the developer.

**Goal:** Analyze the existing app backend first, then design and build a clean, minimal, mobile-first UI in the style of the reference image.

**Style reference:** 3 phone screens — Profile, Home, My Trips. White canvas, black cards, one orange accent, big friendly rounded shapes, floating bottom nav.

**Reference is STYLE ONLY.** Do not copy its domain (ride booking), names, copy, or data. Domain comes from the backend.

## 0. How to use this file

1. Read the whole file before touching code.
2. Work strictly in phases. Each phase ends with a CHECKPOINT. At a checkpoint: stop, summarize, wait for the developer's approval.
3. Follow Section 1 (Prompt Rules) and Section 2 (Loop Rules) in every phase. They are mandatory, not suggestions.
4. Keep two living files in the repo root:
   - `BACKEND_ANALYSIS.md` — output of Phase 1
   - `PROGRESS.md` — append-only log written after every loop

| Phase | Name | Output | Gate |
|---|---|---|---|
| 1 | Backend Analysis (read-only) | `BACKEND_ANALYSIS.md` | Developer approves |
| 2 | Design System Foundation | tokens + theme + base components | Developer approves |
| 3 | Screen Build (one screen per loop) | working screens bound to real API | Per-screen approval |
| 4 | States, Polish, Accessibility | all states + a11y pass | Developer approves |
| 5 | Final Verification | checklist + report | Done |

## 1. Prompt Engineering Rules (MUST follow)

These apply to how you read instructions, how you write your own sub-prompts/plans, and how the developer should prompt you.

### 1.1 Rules for the agent

1. **Role → Context → Task → Constraints → Output → Acceptance.** Restate each task in this shape (briefly) before starting.
2. **No silent assumptions.** If something is missing (stack, endpoint, field), write it as `ASSUMPTION: …` in `PROGRESS.md` and continue only if it is low-risk and reversible. If it is high-risk, stop and ask.
3. Ask at most one blocking question at a time, with 2–4 concrete options and a recommended default.
4. Ground every claim in the repo. Cite file paths and line ranges for anything you say about the backend. Never invent endpoints, fields, enums, or response shapes.
5. Positive, specific instructions. Prefer "use radius.lg (24) for cards" over "don't make cards sharp".
6. One task per prompt/loop. Never batch "build all screens". One screen or one component at a time.
7. Use delimiters for structure: fenced blocks for code, tables for specs, `<task>` / `<constraints>` / `<done>` style tags in sub-prompts.
8. Show, don't describe: when a format matters (types, JSON, tokens), give a concrete example.
9. **Output contract:** every loop ends with a short report in this exact shape:

   ```text
   DONE:      what was built (files)
   VERIFIED:  what was run/checked and the result
   RISKS:     anything uncertain
   NEXT:      the single next step
   ```

10. Don't pad. No filler, no restating this file back. Short, factual, checkable.

### 1.2 Prompt template the developer can reuse (paste into Cursor)

```text
<role>Senior mobile UI engineer</role>
<context>Read @UIUX_BRIEF.md and @BACKEND_ANALYSIS.md first.</context>
<task>Build the [SCREEN NAME] screen.</task>
<constraints>
- Use only tokens from the design system (no hard-coded colors/sizes).
- Bind to real endpoints listed in BACKEND_ANALYSIS.md.
- Touch only files needed for this screen.
</constraints>
<output>Code + the DONE/VERIFIED/RISKS/NEXT report.</output>
<done>Screen renders with real data, all 4 states handled, lint + typecheck clean.</done>
```

### 1.3 Ready-to-paste phase prompts

**Phase 1**

```text
Follow @UIUX_BRIEF.md Phase 1. Read-only. Analyze the backend and the existing frontend code. Produce BACKEND_ANALYSIS.md exactly as specified. Do not modify any source file. Stop at CHECKPOINT 1.
```

**Phase 2**

```text
Follow @UIUX_BRIEF.md Phase 2 using @BACKEND_ANALYSIS.md. Implement tokens, theme, and the base components in the detected stack. Stop at CHECKPOINT 2.
```

**Phase 3 (repeat per screen)**

```text
Follow @UIUX_BRIEF.md Phase 3. Build ONLY: <screen>. Use the loop rules.
Stop at the per-screen checkpoint.
```

## 2. Loop Engineering Rules (MUST follow)

### 2.1 The Build Loop (one pass = one small slice)

```text
┌─► 1. UNDERSTAND  read the slice spec + related backend/code
│   2. PLAN        list files to touch + acceptance checks (max 5 bullets)
│   3. IMPLEMENT   smallest change that satisfies the slice
│   4. VERIFY      run lint + typecheck + tests + app; compare to tokens/spec
│   5. REFLECT     did it meet every acceptance check? any regressions?
└── 6. LOG         append to PROGRESS.md, then either loop again or CHECKPOINT
```

### 2.2 Hard rules

1. **Slice size:** one component or one screen per loop. If a slice needs more than ~5 files, split it.
2. Verify before claiming done. "Done" requires evidence: command output, a screenshot, or a test result. Never say "should work".
3. **Fix-attempt cap:** max 3 fix attempts for the same failure. Each attempt must use a different hypothesis. After 3, stop, write what was tried, and ask the developer.
4. No blind retry loops. Never re-run the same failing command hoping for a different result.
5. **Stop conditions (any one → stop and report):**
   - Acceptance checks all pass.
   - Fix-attempt cap reached.
   - The next step needs a decision that belongs to the developer.
   - The change would touch backend contracts, auth, payments, or the database (out of scope — report instead).
6. No scope creep. If you notice an unrelated issue, log it under RISKS / BACKLOG in `PROGRESS.md`. Do not fix it in this loop.
7. Do not break working code. Run the existing test/build before and after. If something that passed now fails, revert your change and investigate.
8. Small, reversible steps. Prefer additive changes. Keep each loop committable on its own (suggested commit message: `ui(<screen>): <what>`).
9. **Context hygiene:** at the start of each loop, re-read `PROGRESS.md` and the relevant spec section instead of relying on memory.
10. **Checkpoint gates are blocking.** Never start the next phase without explicit developer approval.

### 2.3 `PROGRESS.md` entry format (append-only)

```markdown
## [Loop N] <slice name> — <date>
Phase: <n>   Status: DONE | BLOCKED | PARTIAL
Files: <list>
Verified: <commands/screenshots + results>
Assumptions: <ASSUMPTION: …>
Risks/Backlog: <…>
Next: <single step>
```

### 2.4 Definition of Done (per loop)

- [ ] Acceptance checks met
- [ ] Lint + typecheck + tests pass
- [ ] Uses design tokens only (no magic numbers/colors)
- [ ] Loading / empty / error / success states exist (screens)
- [ ] Touch targets ≥ 44×44 pt, contrast rules met (Section 6)
- [ ] `PROGRESS.md` updated

## 3. PHASE 1 — Backend Analysis (READ-ONLY)

**Rule:** do not edit any file in this phase except creating `BACKEND_ANALYSIS.md`.

### 3.1 What to inspect

1. Stack detection: mobile framework (Flutter / React Native / Expo / native / PWA), state management, navigation lib, HTTP client, existing theme/styling system.
2. Backend surface: framework, base URL/env config, API style (REST / GraphQL / tRPC / Firebase / Supabase).
3. Auth: method (JWT, session, OAuth), token storage, refresh flow, roles/permissions.
4. Data model: entities, fields, types, enums, relations (from schema/migrations/models).
5. Endpoints: method, path, auth required, request body, response shape, pagination, filters, error format.
6. Real-time / background: websockets, SSE, push notifications, polling.
7. Business rules that affect UI: limits, statuses, state machines, validation rules, currencies, units, date formats.
8. Existing UI: screens already built, reusable components, current navigation map.

### 3.2 Required output: `BACKEND_ANALYSIS.md`

Use exactly these sections:

```markdown
# BACKEND_ANALYSIS
## 1. Stack summary            (frontend + backend, versions, key libs)
## 2. Auth & roles             (flow, token handling, role matrix)
## 3. Entities                 (table: entity | key fields | relations | statuses)
## 4. Endpoint inventory       (table: method | path | auth | purpose | response summary)
## 5. Error & pagination shape (one canonical example each)
## 6. Real-time / push         (or "none")
## 7. Business rules for UI    (limits, statuses, formats)
## 8. Existing UI inventory    (screens, components, navigation)
## 9. Entity → Screen map      (see 3.3)
## 10. Gaps & questions        (missing endpoints, unclear fields, risks)
```

### 3.3 Entity → Screen map (this drives the whole UI)

Map backend data to the reference layout patterns. Fill this table honestly from the real backend:

| Reference pattern | Purpose | Bind to (real entity/endpoint) |
|---|---|---|
| Profile screen | identity, membership/plan badge, usage stats, settings list | user/profile + aggregates |
| Home screen | greeting, one smart suggestion card, primary CTA, 2 quick stats | primary workflow + summary |
| History/List screen | filter chips + list of cards + "view all" | main transactional entity (orders/bookings/tasks/etc.) |
| Bottom nav (5 slots) | Home, 2 domain tabs, center action, Profile | top domain areas + primary create action |

Decide the 5 nav slots from backend importance:

```text
[Home] [Domain A] [ + Primary action ] [Domain B / Activity] [Profile]
```

### 3.4 CHECKPOINT 1

Stop. Present: stack found, entity→screen map, top 5 gaps/questions. Wait for approval.

## 4. PHASE 2 — Design System Foundation

Implement in the detected stack's idiom (RN StyleSheet/theme object, Flutter ThemeData + extensions, Tailwind/NativeWind config, etc.). Tokens are the single source of truth.

### 4.1 Design principles (from the reference)

1. One accent color. Orange is the only chromatic color. Everything else is black, white, or soft gray.
2. Big type, few words. Large display headings, short labels, lots of white space.
3. Rounded everything. Cards 24, chips/buttons fully pill-shaped.
4. Contrast through surface. Dark (black) cards on white create hierarchy instead of borders or heavy shadows.
5. One primary action per screen, shown in the accent color.
6. Calm density. Max ~3 content blocks visible per screen section; group with spacing, not lines.

### 4.2 Color tokens

```json
{
  "color": {
    "bg":            "#FFFFFF",
    "canvas":        "#FAFAF9",
    "surface":       "#F5F5F4",
    "surfaceDark":   "#111111",
    "surfaceDark2":  "#1C1C1C",
    "border":        "#EDEDEB",
    "ink":           "#111111",
    "inkMuted":      "#6B6B6B",
    "inkSubtle":     "#9A9A9A",
    "inkOnDark":     "#FFFFFF",
    "inkOnDarkMuted":"#B5B5B5",
    "accent":        "#E8701A",
    "accentTint":    "#FDEBDD",
    "accentText":    "#B8500E",
    "success":       "#1E8E5A",
    "danger":        "#D93025"
  }
}
```

**Notes**

- `accent` = fills, icons, progress bars, large/bold text.
- `accentText` = small orange text on white (e.g. category labels) — passes 4.5:1.
- `inkSubtle` = decorative/disabled only, never for required information.
- Optional dark mode: invert bg↔surfaceDark, keep the same accent. Build only if asked.

### 4.3 Typography

**Font:** a clean geometric sans — Inter (default) or Satoshi / General Sans / Plus Jakarta Sans. One family, weights 400 / 500 / 600 / 700.

| Token | Size / Line | Weight | Tracking | Use |
|---|---|---|---|---|
| display | 40 / 42 | 600 | -1.5% | Home greeting, screen hero titles ("My Trips") |
| title1 | 28 / 32 | 600 | -1% | Profile name |
| title2 | 20 / 26 | 600 | -0.5% | Section titles |
| body | 16 / 24 | 400–500 | 0 | List titles, row titles |
| bodyStrong | 16 / 24 | 600 | 0 | Prices, emphasized values |
| caption | 13 / 18 | 400–500 | 0 | Meta, subtitles, timestamps |
| label | 12 / 16 | 600 | +2% | Category labels (accentText) |
| statNumber | 28 / 32 | 700 | -1% | Numbers on dark stats card |

**Rules:** support OS font scaling up to 130% without clipping; never use more than 3 sizes in one card.

### 4.4 Spacing, radius, elevation

```json
{
  "space":  { "1":4, "2":8, "3":12, "4":16, "5":20, "6":24, "8":32, "10":40 },
  "radius": { "sm":12, "md":16, "lg":24, "xl":28, "pill":999 },
  "screenPaddingX": 20,
  "sectionGap": 24,
  "cardPadding": 16,
  "elevation": {
    "card":  "0 8 24 rgba(0,0,0,0.06)",
    "float": "0 12 32 rgba(0,0,0,0.10)"
  }
}
```

Cards on white use surface fill with no border and no or very soft shadow. The floating nav uses float.

### 4.5 Icons & motion

- **Icons:** single outline set (Lucide / Phosphor Regular / Material Symbols Rounded), stroke 1.75–2, size 20–24. Do not mix sets.
- **Motion:** 150–250 ms, ease-out. Press = scale 0.97. Tab change = icon color + tint-circle fade. Lists: subtle fade/slide-in (max 8 px). Respect "reduce motion".

### 4.6 Base components to build in Phase 2

Build each as a reusable, token-only component with documented props.

| Component | Spec (from reference) |
|---|---|
| Screen | white bg, horizontal padding 20, safe-area aware, scroll container, bottom inset for the floating nav |
| Text variants | the 8 typography tokens above |
| Avatar | circle 72 (profile) / 40 (home header), accent-tint background ring, image fallback = initials |
| IconButton | 44×44 min, circle, optional notification dot (8 px accent, top-right) |
| PillButton | height 48–56, fully rounded; variants: accent (accent bg, ink text), dark (black bg, white text), ghost (surface bg) |
| Chip | pill, height 40; active = black bg + white text, inactive = surface bg + ink text |
| Badge (membership) | accent pill with small leading icon + label |
| SurfaceCard | surface fill, radius 24, padding 16 |
| DarkStatsCard | surfaceDark, radius 24, 3 stats separated by thin vertical dividers; the 3rd stat value in accent; bottom progress bar (accent fill on surfaceDark2 track) + caption row ("limit 72%" left, "Edit" right) |
| StatTile | two variants side by side: light (surface) and dark (surfaceDark, accent value + icon) |
| ListRow | leading icon in a 44 rounded-square/circle outline, title (body) + subtitle (caption muted), trailing chevron; full-width card style, radius 20 |
| TripCard / ItemCard | surface card radius 24: top label (accentText), middle A → B title (body 600) with right-aligned bodyStrong value, bottom caption meta (e.g. "Today · 09:14") |
| HeroCtaCard | accent bg, radius 24, title (body 600, ink) + caption below, trailing black circle 44 with white arrow |
| MapPreviewCard | surfaceDark card radius 28 with subtle line-art grid, accent pin, dotted accent route, floating white pill button ("Confirm") bottom-right |
| FloatingTabBar | see 4.7 |
| SkeletonBlock | surface-colored shimmer for loading |
| EmptyState / ErrorState | icon + one-line title + one-line help + single PillButton |

### 4.7 Floating bottom navigation (signature element)

- Floating pill container, white, radius 28, height 72, margin 16 from sides/bottom, float shadow, sits above the safe-area inset.
- 5 slots: [Home] [Tab] [ + ] [Tab] [Profile].
- Center slot: black circle 56 with white "+" — the primary create action. It never shows a "selected" state.
- Selected tab (two accepted looks from the reference, pick ONE and use it everywhere):
  - (A) icon + label in accent, with a soft accentTint circle behind the icon, or
  - (B) a filled accent rounded-square pill with white icon + label.
- Default to (A) for a calmer look.
- Unselected: icon + label in ink at 70% opacity. Label 11–12 px.
- Screen content must have bottom padding ≥ nav height + 24 so nothing hides behind it.

### 4.8 CHECKPOINT 2

Stop. Show: tokens file, theme wiring, a single "Design Gallery" screen/story rendering every base component. Wait for approval.

## 5. PHASE 3 — Screen Blueprints (one screen per loop)

Build in this order: Profile → Home → History/List → remaining screens from the entity→screen map. All data comes from real endpoints in `BACKEND_ANALYSIS.md`. Use placeholders below only as layout guidance — replace with real fields.

### 5.1 Profile screen

```text
[Avatar 72 + accent-tint ring]                         [Bell + dot]
Name (title1)
Secondary line (caption, inkMuted) — e.g. phone/email
[Plan/Membership Badge (accent)]            [Upgrade — dark PillButton]
[DarkStatsCard: stat1 | stat2 | stat3(accent)  + progress + caption/Edit]
"Settings" (title2)
[ListRow: icon · Title · subtitle · chevron]
[ListRow: …]
                      (FloatingTabBar — Profile selected)
```

**Binding:** user profile endpoint + aggregate/stat endpoint. If the backend has no aggregate, mark as GAP (don't fake numbers).

### 5.2 Home screen

```text
[Greeting display, 2–3 lines: "Good morning, {firstName}"]        [Avatar 40]
"Today's suggestion" (caption, inkMuted)
[MapPreviewCard or SuggestionCard with inline pill action]
[HeroCtaCard: "Primary action" + caption status]
[StatTile light] [StatTile dark (accent value)]
                      (FloatingTabBar — Home selected)
```

- **Binding:** greeting uses profile name + local time (morning/afternoon/evening).
- **Suggestion** = the single most relevant "next best thing" from backend (upcoming/pending/recent item). If none, show EmptyState variant inside the card, not a blank space.

### 5.3 History / List screen

```text
[Title display: "My {Entities}"]
caption: "{n} items total"
[Chips: All | This month | Done | Canceled]  ← statuses from the real enum
[ItemCard] [ItemCard] [ItemCard]
[ListRow: "View all history" ›]
                      (FloatingTabBar — Activity selected)
```

**Rules:** filters map to backend query params (never client-filter large data); infinite scroll or "view all" per backend pagination; item label = category/type; right value = amount/count; meta = relative date.

### 5.4 Any additional screen

Compose it only from existing components and tokens. If a new component is needed, add it to the design system first (own loop), then use it.

### 5.5 Per-screen CHECKPOINT

After each screen: screenshot (light mode, 1 small + 1 large device), `PROGRESS.md` updated, stop and wait.

## 6. UX, States & Accessibility Rules

### 6.1 Every data-driven screen MUST implement 4 states

| State | Behavior |
|---|---|
| Loading | skeletons matching final layout (no spinners except button-level) |
| Empty | friendly one-liner + one primary action |
| Error | plain-language message, Retry button, keep cached data if available |
| Success | final UI |

Also handle: offline (banner + cached data), pull-to-refresh, token-expired → silent refresh → else route to login, optimistic updates only where the backend is idempotent.

### 6.2 Contrast & color rules (important)

- White text on accent (#E8701A) is ~3.1:1 → allowed for icons and large/bold text (≥ 18 pt or ≥ 14 pt bold) only.
- Normal-size text on an accent fill must be ink (#111111, ~7:1).
- Small orange text on white must use `accentText`, never `accent`.
- Muted text uses `inkMuted` (≥ 4.5:1). `inkSubtle` is decorative only.

### 6.3 Accessibility

- Touch targets ≥ 44×44 pt; spacing between targets ≥ 8.
- Every icon-only control has an accessibility label.
- Support dynamic type to 130%; no text truncation of critical values (prices, statuses).
- Don't rely on color alone: statuses also use text/icon.
- Respect "reduce motion" and screen-reader focus order.

### 6.4 Copy rules

Short, human, sentence case. Verbs for actions ("Book a ride" style → use the app's real verb). Numbers formatted with the backend's currency/unit/locale rules from Section 7 of `BACKEND_ANALYSIS.md`.

### 6.5 Responsiveness

- Design for 360–430 pt width first. Test on a small (≈360) and large (≈430) device.
- Tablets: center content, max width 480.

## 7. PHASE 4 — States, Polish, Accessibility

1. Add missing loading/empty/error/offline states.
2. Run an accessibility pass against Section 6.
3. Motion polish (press states, tab transitions, list entry).
4. Remove dead styles, hard-coded values, duplicate components.
5. **CHECKPOINT 4** — stop and wait for approval.

## 8. PHASE 5 — Final Verification Checklist

- [ ] `BACKEND_ANALYSIS.md` and `PROGRESS.md` are up to date
- [ ] No hard-coded colors, sizes, or fonts outside the tokens file
- [ ] All screens bound to real endpoints; no fake data left behind (or clearly flagged GAPs)
- [ ] 4 states on every data screen
- [ ] Floating nav consistent on all main screens, single selected-state style
- [ ] Contrast and touch-target rules pass
- [ ] Lint, typecheck, tests, and a release/production build all pass
- [ ] Final report in the DONE / VERIFIED / RISKS / NEXT format

## 9. Out of scope (do NOT do unless the developer explicitly asks)

- Changing backend code, database schema, API contracts, or auth logic
- Adding payments, analytics SDKs, or third-party services
- Adding a second accent color or gradients
- Redesigning navigation structure beyond the 5-slot floating bar
- Copying any text, names, avatars, or data from the reference image

## 10. Non-negotiables (summary)

1. Analyze the backend first; UI follows real data.
2. Clean, minimal, one orange accent, rounded, lots of white space.
3. One small slice per loop; verify before saying done; max 3 fix attempts.
4. Checkpoints are blocking.
5. No invented endpoints or data — log gaps instead.
