# Star Battle — Research Report

> I read `masonomara/StarbattleMobile` (11 branches) and `masonomara/star-battle` (4 branches), ran the engine, and audited the shipped puzzle packs. The goal: learn how v1 works, what it does well, and where its complexity came from, so v2 can serve **UX** (players), **DX** (the developer) and **AX** (coding agents) better.
> Read on 2026-11-19 at `StarbattleMobile@2e92aff` (main, 2026-06-24), `star-battle@4e2d60c` (main, 2026-05-17) and `solution-first@021e39e` (2026-05-24).

---

## 0. Summary

Two repos make one product. `star-battle` is the **engine**: a solver that uses only deductions a person can make (42 rules across 11 levels), a random board generator, and a sieve that keeps the boards the solver can finish. `StarbattleMobile` is the **app**, bare React Native 0.84. It downloads packs from Supabase Storage, syncs progress through PowerSync, sells Premium through Adapty, and runs daily, weekly and monthly streaks.

**Strengths**
- **The engine's core idea.** A board that a logic-only solver can finish has one solution and needs no guessing. Each deduction is a named rule, so the solve trace can serve as a hint. All 90 puzzles I generated and brute-force checked had exactly one solution.
- **The interaction model.** Tap cycles empty → ✕ → ★. Drag paints ✕ (iOS). Auto-✕, undo/redo, pinch-zoom, Skia rendering with graph-coloured regions, haptics, 6 palettes, English and Spanish.
- **Operational care.** Telemetry tied to named funnels (`BASELINE.md`), Maestro flows, CI, atomic file writes.

**Failures**
1. **Hints ship as data.** `daily.json` is 13.6 MB, nearly all pre-computed solve steps. Moving it across the JS bridge froze the UI (one comment measures ~28 s), and a week of June commits went to streaming, chunked reads and ETag caches. The hints replay the solver's path from an empty grid, so they ignore the player's board.
2. **Streak content is flawed.** Every weekly and monthly puzzle, and 193 of 342 dailies, uses a fallback solution in which each row's stars sit two columns right of the row above. Packs hold duplicates from a resume bug. The daily pack has 342 puzzles, not 365.
3. **First launch needs the network.** Saving progress and downloading packs require a Supabase user, and anonymous sign-in requires a connection. Offline, only the tutorial works.
4. **Puzzle IDs are positional.** Regenerating, reordering or extending a pack moves saved progress onto a different board.
5. **Difficulty saturates.** Calibrated on 10×10, it scores every weekly, monthly and nearly every 14×14 puzzle at 100.
6. **The engine CLI has bugs.** `--seed` is ignored, negative seeds don't survive decoding, and rule timings always print zero.
7. **Agent docs have drifted.** `CLAUDE.md` contains false statements, the memory file dates from May, and the engine repo gitignores its own `CLAUDE.md`.

---

## 1. Inventory

### 1.1 Repos and branches

| Repo | Branch | State | Contents |
|---|---|---|---|
| star-battle | `main` | 2026-05-17 | TypeScript engine: solver, 42 rules, generator, worker-thread sieve, CLI |
| | `rust` | main +18 | Engine ported to one Rust file (`crates/dlx/src/lib.rs`, 2,610 lines), compiled to WASM with `wasm-pack`; TS files become wrappers |
| | `append-mode` | rust +2 | `--output` library files, `.state` resume bookmark, pass/fail tracking |
| | `solution-first` | append +6 (latest, 05-24) | Inverse generation (stars first, regions grown around them), `--backtrack`, `converter.ts` to pack JSON, `puzzles-*.sbn`, 12 pack JSONs (~24 MB) |
| StarbattleMobile | `main` | 2026-06-24 | Shipped app, v1.0 build 6 |
| | `payments` | **+3, unmerged** (06-30) | Fix for App Review 2.1(b), which rejected the error shown on a cancelled purchase; adds an Adapty fallback paywall. Main still has the bug |
| | `feature/custom-icons` | +5, 158 behind | Theme-aware icons, WIP on the old `src/components` layout. Dead |
| | 7 others | merged | `payments-final`, `fix-apple-signin-nonce`, `google-play-launch`, `library-screen`, `stylepoints`, `feature/star-count`, `performance/colored-regions` |

### 1.2 Timeline

- **02-11** App repo created with the sieve copied in. Specs plan Cloudflare Workers, D1, R2, BetterAuth and RevenueCat.
- **Feb–May** Engine matures: rules collapsed, PCG32 tried and reverted, worker threads, shared tiling cache.
- **05-16 → 05-24** Rust/WASM port, then inverse generation, then the converter.
- **05-18** App rebuilt on Supabase, PowerSync and Adapty. Cloudflare dropped.
- **05-22** Sieve and bundled packs deleted from the app. Packs become remote-only.
- **06-04 → 06-11** Hint performance: deferred hints, disk cache, chunked reads, streaming, `fetch(file://)`.
- **06-17 → 06-24** UI polish, payments, telemetry, Maestro, CI, and fixes for App Review 2.1(a) (Apple Sign-In nonce) and 5.1.1(v) (anonymous IAP).
- **06-26** Apple rejects build 6 under 2.1(b). The fix lands on `payments` on 06-30. No commits since.

### 1.3 Size

| | Lines | Notes |
|---|---|---|
| Engine `src/` (TS, non-test) | ~3,290 | 26 rule files; ~4% comments |
| Engine tests | 1,488 | L1, L3 and L4 only |
| Engine Rust | 2,610 | One file holds everything |
| App `src/` + `App.tsx` | ~12,300 | 74 files; ~13% comments; 26 `NOTE/DEBT/ARCH/RISK/TODO` |
| App tests | 67 | 3 files; `App.test.tsx` calls itself vacuous |

---

## 2. The puzzle

Star Battle ("Two Not Touch" at 2★) splits an N×N grid into N regions. The player places K stars in every row, column and region, and no two stars may touch, even diagonally. The product spec (`docs/specs/00-eight-element-framework.md`) targets **mastery seekers**: tiered difficulty, hints that teach, and the certainty that each puzzle is solvable.

| Pack | Board | Count |
|---|---|---|
| 5×5, 6×6, 8×8 (normal, hard) | 1★ | 60 each |
| 10×10 (normal, hard) | 2★ | 60 each |
| 14×14 (normal, hard) | 3★ | 60 each; 14×14-hard has 39 |
| Daily | 17×17 / 4★ | 365 planned, 342 shipped |
| Weekly | 21×21 / 5★ | 52 |
| Monthly | 25×25 / 6★ | 12 |

The daily is a 17×17 4-star board rated 61–100: the opposite of the small, quick NYT or LinkedIn daily.

---

## 3. The engine (`star-battle`)

### 3.1 Architecture

```
generator ──► Board{grid:number[][], stars}
                 │
sieve ───────────┼──► solve(board) ──► SolverResult{cells, cycles, maxLevel} | null
 (loop/workers)  │         │
                 │         └─ loop: status → first rule (L1→L11) that changes cells → applyDelta → repeat
                 └──► computeDifficulty → Puzzle → encodePuzzleString (SBN)
```

- **Types** (`helpers/types.ts`): `CellState = unknown|star|marked`, `Board`, `SolverResult`, `Puzzle`, `Tile`, `TilingResult`.
- **`BoardAnalysis`** (`helpers/boardAnalysis.ts`) holds per-region unknowns and stars needed, row and column counts, and unknown lists. `applyDelta` updates it incrementally. It caches tilings by cell set and counting flow by axis.
- **Solver loop** (`solver.ts`): each cycle checks status, applies the first rule that changes anything, and restarts from L1. It never backtracks.
- **Rules** (`rules/index.ts`) form an ordered array of `{rule, level, name}`. Each rule is `(board, cells, analysis) => changed` and mutates `cells`.

### 3.2 Rules (42 entries, 11 levels)

| L | Family | Rules | Idea |
|---|---|---|---|
| 1 | Star Neighbors | 1 | Mark the 8 cells around each star |
| 2 | Forced Placements | row, col, region | Unknowns = stars needed → all stars |
| 3 | Trivial Marks | row, col, region | Full unit → mark the rest |
| 4 | Tiling Enumeration | forced row/col/region, adjacency, overhang | A 2×2 tile holds ≤1 star. The fewest tiles covering a unit's unknowns give its capacity; if capacity = stars needed, each tile holds one star |
| 5 | Counting | row, col | Dinic max-flow from lines to regions; a Dulmage–Mendelsohn split finds tight line sets and marks stars outside them |
| 6 | Tiling Pairs | forced/adjacency/overhang × row/col | Tiling across two adjacent lines |
| 7 | Tiling Counting | mark/forced × row/col, grouped 2–4 lines | Each region's minimum contribution = needed − outside capacity; a tight sum forces marks or stars |
| 8 | Direct Hypotheticals | row, col, region count | Assume a star, mark its neighbours, test whether a unit runs out of cells |
| 9 | Tiling Hypotheticals | row, col, region capacity | Same test against tiling capacity |
| 10 | Counting Hypotheticals | row, col | Same test against counting flow |
| 11 | Propagated Hypotheticals | 8 variants | Assume a star, cascade placements and marks, test every violation |

Supporting algorithms:
- **DLX** (`helpers/dlx.ts`): Dancing Links. A unit's unknowns are primary columns (covered once); outside cells are secondary (covered at most once). Only minimum covers survive.
- **Tiling** (`helpers/tiling.ts`): candidate 2×2 anchors solved by DLX. With no exact cover, it falls back to `capacity = cells.length`.
- **Hypotheticals** (`helpers/hypotheticals.ts`): `propagateHypothetical` cascades through `scanBoard` for up to `size × stars` rounds.

**One tiling suffices.** Commit `5534688` added `if (solution.length >= minLen) return`, which prunes equal-length covers, so `computeTiling` returns one minimum tiling where several exist (a 3-cell run returns 1 of 2). The deductions stay sound: under a tight bound, every tile in any minimum tiling holds exactly one star. `PRODUCTION_RULES.md` and the old `research.md` still say "in every tiling", and an agent trusting them could "fix" correct code.

### 3.3 Generator, sieve, difficulty, notation

- **Generator** (`generator.ts`): an LCG (`Math.imul(s,1103515245)+12345`); PCG32 was tried in `8ae70b1` and reverted. It places N seed cells, grows regions to `2·stars−1` cells, then fills from a random frontier.
- **Sieve**: generate, solve, keep boards in the difficulty range. `sieveParallel` partitions seeds per worker (`base + i + attempt·W`). Workers load TypeScript through `sieve.worker.bootstrap.mjs`.
- **Difficulty** (`helpers/difficulty.ts`): `raw = maxLevel·4 + cycles/4`, mapped from [20, 60] to 1–100, calibrated on 1,000 KrazyDad 10×10 puzzles.
- **SBN** (`helpers/notation.ts`): `{N}x{K}.{N² region letters}.s{seed}d{diff}l{level}c{cycles}v1`. Letters A–Z cap N at 26.

### 3.4 Measurements (TS engine, single thread)

| Board | Puzzles | Attempts | Yield | Time | Unique | Difficulty | maxLevel |
|---|---|---|---|---|---|---|---|
| 6×6 / 1★ | 30 | 465 | 6.5% | 1.1 s | 30/30 | 1–46, half ≤2 | L3:5 L4:10 L5:11 L6:1 L8:3 |
| 8×8 / 1★ | 30 | 3,040 | 1.0% | 16.6 s | 30/30 | 1–77, median ~17 | L3:3 L4:1 L5:18 L6:4 L8:2 L10:1 L11:1 |
| 10×10 / 2★ | 30 | 15,052 | 0.2% | 73.8 s | 30/30 | 24–95 | L5:4 L6:11 L8:3 L9:3 L10:2 L11:7 |

The solver takes ~5 ms per 10×10 attempt. Random generation produced no 10×10 board below difficulty 24, and 7 of 30 needed L11. A designed difficulty curve requires steering generation.

### 3.5 Later branches

- **Rust port**: `lib.rs` exposes `solve_board`, `solve_board_steps`, `has_unique_solution`, `layout_with_seed` and `layout_inverse`. The tiling cache now keys on grid size. Hypothetical rules collect, then mark; TS marks inside the loop. Rule names changed ("Forced Rows" → "Forced Row"). `pkg/` is gitignored and the TS rules are deleted, so a fresh clone runs nothing without Rust and `wasm-pack`.
- **Inverse generation** (`layout_inverse`): backtracks a star solution row by row (cap `size²·5000`), grows each region by BFS around exactly K stars, then fills. When backtracking hits the cap, `generate_stars_structured` places stars at `(offset + 2·row + k·gap) mod N`: a fixed diagonal stripe (§4).
- **`--backtrack`** accepts boards the solver can't finish if `has_unique_solution` reports them unique, rating them `maxLevel=12`, difficulty ≈70. That breaks the no-guessing promise, and the check returns "unique" when it hits its iteration cap after one solution. The converter drops these boards, so none reached packs.
- **Resume**: the README promises no repeated seeds. Several `.state` files (`puzzles-10x2`, `puzzles-6x1`) kept `attempts: 0`, so re-runs replayed the same seeds and appended duplicates. Nothing deduplicates.
- **Converter** (`src/converter.ts`): SBN → `solveWithSteps` → `{sbn, solution, hints[]}`, sorted by difficulty, written as pretty-printed **v1** JSON with inline hints. The app requires **v2** with separate `{id}-hints.json` files. The script that converts them, `split-hints.js`, exists in neither repo.

### 3.6 Defects

| # | Defect | Evidence | Impact |
|---|---|---|---|
| E1 | `--seed` never reaches `sieve` or `generate` | `cli.ts` uses it only in the banner | Generation isn't reproducible |
| E2 | Negative seeds lost on decode | Encoder writes `s-303225614`; decoder matches `([sdlcv])(\d+)`; 4 of 5 puzzles decoded `seed: undefined` | Half the puzzles can't be traced |
| E3 | Rule timings always 0.00 s | `ruleTiming` is never written | Benchmarks mislead |
| E4 | Docs say L10 propagates; code doesn't | `hypotheticalLoop(…, false, …)`; Rust `simple_hyp_state` | Rule and hint text would be wrong |
| E5 | Docs say "every tiling"; code uses one | §3.2 | Invites unsound "fixes" |
| E6 | Parallel sieve overshoots `count` | Puzzles arrive during the 50 ms before `finish` | Minor |
| E7 | Workers report every 100,000 attempts | `PROGRESS_BATCH = 100000`; the commit says 10,000 | Progress stalls; stop lags |
| E8 | Tiling cache grows without bound | One `Map` per worker lifetime | Memory climbs over millions of attempts |
| E9 | Resume duplicates | `.state` `attempts:0`; identical seeds 2–4× | Duplicates ship (§4) |
| E10 | Uniqueness check can false-positive | Iteration cap still returns `count==1` | Only with `--backtrack` |
| E11 | Difficulty ignores board size | `cycles/4` grows with N² | Every 21×21 and 25×25 board scores 100 |

Tests on main cover L1, L3 and L4. `solution-first` adds `solver.test.ts` for the WASM API. Nothing tests L5–L11, counting, hypotheticals or notation directly.

---

## 4. Content audit

I parsed every pack JSON on `solution-first`. The live Supabase bucket may hold reprocessed v2 files built from these.

| Pack | Board | n | Duplicates | Difficulty (median) | Steps / puzzle | Committed / minified / SBN-only | Shift-by-2 solutions |
|---|---|---|---|---|---|---|---|
| 5x5-normal | 5/1 | 60 | 0 | 1–41 (8) | 12 | 208 KB / 59 / 3 | 26* |
| 6x6-normal | 6/1 | 60 | **21** | 1–10 (2) | 15 | 272 / 74 / 4 | 0 |
| 6x6-hard | 6/1 | 60 | **22** | 10–63 (13) | 16 | 281 / 78 / 4 | 0 |
| 8x8-normal | 8/1 | 60 | 0 | 1–14 (13) | 19 | 415 / 101 / 6 | 0 |
| 8x8-hard | 8/1 | 60 | 0 | 14–74 (16) | 22 | 441 / 113 / 6 | 0 |
| 10x10-normal | 10/2 | 60 | **27** | 16–40 (35) | 42 | 768 / 206 / 8 | 0 |
| 10x10-hard | 10/2 | 60 | **27** | 40–63 (53) | 47 | 816 / 228 / 8 | 0 |
| 14x14-normal | 14/3 | 60 | 0 | 55–100 (96) | 92 | 1.6 MB / 454 / 13 | 0 |
| 14x14-hard | 14/3 | **39** | 0 | 100–100 | 96 | 1.1 MB / 306 / 9 | 0 |
| daily | 17/4 | **342** | **46** | 61–100 (100) | 135 | **13.6 MB** / 3.8 MB / 109 KB | **193** |
| weekly | 21/5 | 52 | 2 | 100–100 | 201 | 3.1 MB / 879 / 24 | **52** |
| monthly | 25/6 | 12 | 2 | 100–100 | 288 | 1.0 MB / 291 / 7 | **12** |

\*On 5×5/1★ the shift-by-2 permutation is one of few legal ones, so these matches are coincidence.

- **Streak solutions repeat.** 52 weeklies share 17 distinct solutions, 12 monthlies share 9, and 342 dailies share 124. A player who spots the two-column step can skip the logic.
- **Duplicates cross packs.** 8 puzzles appear in both 6×6-normal and 6×6-hard, which cheats a paid ladder.
- **Normal and hard converge** on large boards, where both score 100.
- **Hints are the payload.** The year's dailies take 109 KB as SBN. Their minified hints take 3.5 MB, ~240 KB gzipped, ~280 KB in a plain binary encoding. The app forces `Accept-Encoding: identity` (`packFetcher.downloadToFile`) to protect its truncation check, so it downloads the full 3.5 MB.
- **The format doc disagrees with the engine.** `pack-format.md` gives "Forced Regions" level 1; the engine assigns level 2.

---

## 5. The app (`StarbattleMobile`)

### 5.1 Stack

Bare React Native 0.84, React 19.2, New Architecture, TypeScript, no Expo. Supabase: anonymous, Apple, Google and email auth; Storage bucket `packs`; Edge Functions; Postgres. PowerSync over op-sqlite. Adapty. MMKV for auth token, settings and ETags. Zustand. Skia. Reanimated 4, Gesture Handler 3 beta, Worklets. Nitro Haptics. React Navigation native-stack. i18next. react-native-fs, bootsplash, edge-to-edge, lucide.

### 5.2 Directory map

```
App.tsx                 composition root: Adapty, auth, settings, PowerSync, watches, foreground refresh, prefetch
src/navigation.tsx      native stack: Home, Library, Puzzle, ArchivePack, Tutorial, SettingsModal; ErrorBoundary per screen
src/types.ts            458 lines, every type (a house rule the store and query types already break)
src/features/puzzle/    PuzzleScreen, PuzzleCanvas, puzzleStore, puzzleLogic, useZoom, useDrawGesture, Toolbar, WinBanner, HeaderTimer, usePackData, tutorial/
src/features/library/   HomeScreen, LibraryScreen, ArchivePackScreen (958 lines), PackCard, StreakCard, PuzzleThumbnail, usePackPreviews, useCompletionData
src/features/settings/  SettingsModal; Gameplay, Appearance, Account sections
src/packs/              index, packFetcher, packStorage, packCache, prefetch
src/powersync/          AppSchema, Connector
src/shared/             stores (auth, entitlements, settings), lib (progress, payments, telemetry, streakDate, parsePuzzle, i18n, mmkv, config…), theme, ui
supabase/               9 migrations; edge functions adapty-webhook, migrate-anon-account
BASELINE.md, baselines/ metrics, funnels, SQL, scorecards
.maestro/               5 E2E flows
```

### 5.3 Startup

1. `index.js` loads polyfills and i18n, then registers `App`.
2. `App` starts the stall watchdog, activates Adapty and syncs entitlements, then `authStore.initialize()` restores the MMKV session or calls **`signInAnonymously()`, which needs the network**. Settings load, `db.connect(SupabaseConnector)` runs, and watches attach to `packs` and `user_entitlements`, with listeners for foreground and deep links.
3. The first route is `Tutorial` until `tutorialSeen`, then `Home`. The bootsplash hides one frame after `NavigationContainer.onReady`. `CLAUDE.md` still describes an 8 s timeout.
4. The packs watch calls `loadPackCatalog`, then `runTieredPrefetch`, which waits for interactions and auth and downloads 4 packs at a time (streak, then accessible, then preview-only) alongside `prefetchStreakHints`.

### 5.4 Data model (PowerSync ⇄ Postgres)

| Table | Key | Writer | Notes |
|---|---|---|---|
| `packs` | id | server | Catalog. `type` holds either a streak type or a library bundle name |
| `puzzle_progress` | `${userId}:${puzzleId}` | client | cells, auto_marks, time_ms, completed, completed_at |
| `streaks` | `${userId}:${type}` | client | current_count, best_count, last_completed_key |
| `user_entitlements` | user | server (Adapty webhook) | is_premium, owned_pack_ids |
| `streak_archive` | — | — | Synced, never read |

Migrations alter tables but never create them (except `perf_events`), and the PowerSync sync rules live outside the repo. The backend can't be rebuilt from source.

### 5.5 Playing a puzzle

- **Tap** (`puzzleStore.tapCell`): empty → ✕ → ★ → empty; erase mode clears.
- **Drag** (iOS): a 150 ms long press paints ✕ or erases, committed on release. Android disables it because it swallowed one-finger panning.
- **Auto-✕** (`computeAutoXForStar`): neighbours on by default; full rows, columns and regions off. Auto marks are tracked separately.
- **Errors** (`computeErrors`): adjacent stars and over-full units turn red.
- **Win** (`checkWin`): the star set equals the stored solution, safe only because every puzzle is unique.
- **Undo/redo**: diff lists plus auto-mark snapshots, capped at 50, locked after completion.
- **Hints** (`showHint`): load `{pack}-hints.json`, find the first solver step not yet on the board, draw it as translucent ghosts. The UI never reads `step.rule`, so no hint names its rule. Because the steps come from an empty-board solve, a hint can rest on cells the player hasn't deduced and can't address the player's mistakes.
- **Geometry**: `cellSize: 36`, zoom starting at 1, no fit-to-screen. A 5×5 board is 180 pt wide; the 17×17 daily is 612 pt on a ~390 pt phone and opens cropped. 36 pt falls short of Apple's 44 pt target.
- **Rendering**: a memoized Skia background (Welsh–Powell colouring across 9 hues, grid, borders) and a dynamic layer for stars, marks and ghosts. Marks and error stars share one red.
- **Accessibility**: the canvas exposes nothing to VoiceOver, and the whole app has 2 `accessibilityLabel`s, one dev-only.
- **Persistence**: timer with drift correction, paused in background; saves debounced 400 ms plus on `beforeRemove` and backgrounding.

### 5.6 Pack delivery

`src/packs/` runs ~900 lines. Disk holds `{id}.json`, `{id}_preview.json`, `{id}-hints.json`, and `.download` and `.bak` temp files; MMKV holds ETags.
- `prefetchPackFile` / `prefetchHintsFile`: ETag check, signed URL, download to temp, size check, atomic move with an iOS stash-and-swap fallback.
- `cachePackPreview` downloads and parses a whole unowned pack to save one puzzle. Paid content therefore sits on the device, guarded only by the client.
- `fetchPack` / `fetchHints`: disk, version check, evict and re-download if corrupt, network, then memory.
- Every foreground forces one ETag request per catalog entry; a comment counts 42.

The commits trace each fix back to the same multi-MB JSON: first-launch freeze, hint-open freeze, RN 0.84 file reads, streaming, gzip breaking the truncation guard, forced identity encoding.

### 5.7 Identity, sync, offline

- `saveProgress`, `loadProgress` and `recordStreak` return early without a user, and Storage downloads need a JWT. A first launch offline makes `signInAnonymously()` throw, leaving no packs and no saved progress. Once a session exists, offline play works.
- **Account upgrade**: drain the upload queue (≤30 s), exchange the provider token, merge progress and streaks in `migrate-anon-account`, clear, reconnect, await first sync. Sign-out wipes local data and creates a new anonymous user.
- **Entitlements** merge the server row (from the webhook) with the device receipt; honouring the receipt fixed 5.1.1(v). Without Premium, puzzles unlock in sequence (`index ≤ completedCount`).
- The webhook authenticates with a `?secret=` query parameter.

### 5.8 Streaks and archive

- Keys use local time (`YYYY-MM-DD`, ISO `YYYY-Www`, `YYYY-MM`). Today's puzzle is `(days since 2026-04-16) mod pack.length`.
- `WinBanner` records the streak on a fresh completion when `isLastPuzzle` is true, a flag repurposed to mean "not archive".
- Opening the daily at 23:55 and finishing at 00:05 credits the new day and resets the streak. Changing `pack.length` reassigns every date, so saved `daily:<date>` cells load onto a different board. The code rejects a clock moved backward but accepts one moved forward.
- The Premium archive (`ArchivePackScreen`) applies the same modulo to `getPastDateKeys`.

### 5.9 Monetization

Premium (`sb_premium_599`, non-consumable) unlocks the archive and lifts sequential gating. The code supports per-pack products, but none are live. App Review rejected 2.1(a), the Apple Sign-In nonce (fixed), 5.1.1(v), forced registration for IAP (fixed), and 2.1(b), an error on cancel (fixed only on `payments`).

### 5.10 Telemetry and tests

- `telemetry.ts` batches release-build events to `perf_events`, tagged with premium status and owned-pack count.
- `BASELINE.md` maps missions to golden paths, funnels and segments. Its one scorecard (06-18; 8 users, 44 events, iOS only) caught a broken `app_start` metric, since fixed.
- CI runs typecheck, lint and Jest. The 3 Jest tests are trivial; `puzzleLogic`, `streakDate`, `parsePuzzle`, `progress` and entitlement merging have none. Maestro runs by hand.

### 5.11 Agent context

- `CLAUDE.md` defines a persona ("Hobbes"), a mission and two house rules. It cites `src/config.ts` (now `src/shared/lib/config.ts`), a `streaksStore` and `packs/split-hints.js` that don't exist, and a removed bootsplash timeout.
- `.claude/…/memory/project_alpha_status.md` (05-18) describes files since rewritten or deleted.
- Comments explain *why*, but many of them explain workarounds for the hint payload.
- The engine repo gitignores `CLAUDE.md` and `.claude`.

---

## 6. Root causes

1. **Derived data shipped instead of being derived on the device.** Hints, solutions, difficulty, previews and the archive calendar are all functions of the puzzle string. Shipping them produced the size, the freezes, the streaming, the caches. The solver is ~3k lines of dependency-free TS and solves a 10×10 in milliseconds; running it on the device would ground hints in the player's own board and cut the payload to ~100 bytes a puzzle.
2. **Local play required a server identity.** v1 built "offline-first" as sync-first with a local replica. Local progress needs no user id.
3. **Identity was positional.** `pack:index` and `date mod length` let content changes corrupt progress. A content-derived ID makes progress, deduplication and archives simple.
4. **Generation lacked invariants.** Nothing deduplicated, banned fallback patterns, calibrated difficulty per size, or verified the shipped packs.
5. **One developer ran too many surfaces.** Two engine languages, two repos, four backend services, two key-value stores and a file cache. Each boundary bred drift: v1 versus v2 packs, rule names, levels.
6. **Docs described the code without being checked against it.** `PRODUCTION_RULES.md`, `CLAUDE.md` and `pack-format.md` diverged because nothing enforced them.

Four questions would have caught each of these:
- Does `npm test` pass in a fresh clone with no network, Rust or secrets?
- Does an airplane-mode first launch reach a playable, savable puzzle?
- Does one command rebuild every shipped artifact from the repo?
- Does each fact live in one place that a test or type checks?

---

## 7. Method

- Cloned both repos with all branches. Read every source file in the TS engine and app `src/`, the Rust generator and uniqueness sections, and all docs, migrations and edge functions.
- Generated 30 puzzles each at 6×6/1, 8×8/1 and 10×10/2 with the TS engine and counted solutions with an independent brute-force backtracker.
- Reproduced the single-tiling behaviour through `computeTiling` and the negative-seed loss through an encode–decode round trip.
- Audited all 12 pack JSONs and every `puzzles-*.sbn` and `.state` file on `solution-first` for duplicates, seed reuse, difficulty, payload size and fallback patterns.
- Didn't build or run the app (no simulator), run Jest (no `node_modules`, installs blocked), build the WASM (no `wasm-pack`), or see the live Supabase bucket, PowerSync rules or Adapty config. Runtime claims rest on code, comments, commits and the 06-18 scorecard.
