# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
npm run dev              # Vite dev server at localhost:5173
npm run electron         # Vite + Electron together (desktop dev)
npm run build            # Production web build → dist/
npm run build:pages      # Web build + prepare cloudflare-pages/
npm run build:appimage   # Linux AppImage
npm run build:win        # Windows NSIS installer
npm run preview          # Preview production build locally
```

No test suite is configured for the web app. The only required check before any change is `npm run build` passing. Manual smoke test covers: intro → start, A/B turn switching, timer end, non-negative scoring, question randomization, and audio transitions.

## Architecture

**Single-file game logic:** All game phases, state machines, timers, turn progression, scoring, and every game component live in `src/App.jsx`. There is no router, no Redux, no separate component files.

**Session state machine:** The `data` state holds the entire session. `phase` drives what renders:
- `"intro"` → `IntroScreen`
- `"playing"` → one of `BalloonGame`, `WormGame`, `BridgeGame`, `JarGame`, `PuzzleGame` (based on `activeGame.id`)
- `"balloonTransition"` → `BalloonTransitionScreen`
- `"puzzleSetup"` → `PuzzleSetupScreen`
- `"winner"` → `WinnerScreen`

All mutations go through `persistSession()` which normalizes via `normalizeSession()` and saves to localStorage (`"dijital-kahramanlar-session"`) or Electron's `window.appAPI`.

**Session schema** is versioned (`schemaVersion` in `defaultSession.json`). If the stored version doesn't match, the session resets to defaults. When changing session shape, bump `schemaVersion` in `src/data/defaultSession.json`.

**Question banks:** Imported as static JSON at the top of `App.jsx`:
- `questions.json` → balloon (true/false per group A/B)
- `wormQuestions.json` → worm (flat list, split by index parity or first/second 25)
- `bridgeQuestions.json` → bridge fill-in-the-blank (grouped by A/B)
- `jarQuestions.json` → jar multiple-choice (grouped by A/B)

Custom questions added via Settings are stored in `session.settings.customQuestions` and merged with bank questions at render time inside `getQuestionsForGroup()`.

**Two teams, sequential turns:** Each game round: A plays → B plays → advance to next game (or transition). `activeGroup` alternates A→B, and after B finishes, `activeGameIndex` increments. The game order is defined by the `games` array in `defaultSession.json`.

**Puzzle images** come from `PUZZLE_IMAGE_POOLS` (per-team static imports) merged with any `settings.customPuzzles` data URLs.

**Audio** uses raw `Audio` objects (no Web Audio API). Three looping tracks switch based on phase/timer: `gameplay-loop`, `tension-loop` (last 15s), `winner-loop`. Audio unlocks on first pointer/key interaction.

**Developer mode:** Toggled in Settings. Shows `DeveloperQuickNav` (fixed overlay) with direct phase-jump buttons — useful for testing specific screens without playing through the full sequence.

## Key Patterns

- `clone(value)` = `JSON.parse(JSON.stringify(value))` — used before every session mutation
- `normalizeSession()` / `normalizeGroup()` / `normalizeQuestion()` — always run on load and before save to sanitize external/stored data
- `pickRandomQuestionWithoutRepeat()` — tracks asked IDs in turn state, resets when exhausted
- CSS uses pixel-art design system: `.pixel-button` with `clip-path` octagon shape, `--ink`, `--fg`, `--bg`, `--button`, `--button-dark` CSS vars. Reuse existing button modifier classes (`.true-answer-button`, `.small-button`, `.tiny-button`) before adding new ones.
- Pointer events (not mouse/touch) used throughout for cross-device drag support with `setPointerCapture`.
- `JarGame` uses global `window.addEventListener("pointermove/pointerup")` instead of element-level capture — required because the hook element moves during drag, which breaks element-level capture. Mutable refs (`draggingRef`, `caughtPaperIdRef`, `activeQuestionRef`) are used inside these handlers to avoid stale closures.

## Mobile Game (`godot/`)

The phone and tablet game, published by Noirlang and built with Godot 4.8 (see `godot/README.md`, in Turkish). Single player, for small children: no teams, no winner, no fixed order. The child turns the Digital Planet and opens any of the 14 games at any time. It is independent of the web app: `npm run build` does not touch it, and its texts in `godot/data/` are its own (written for small children), **not** copies of `src/data/*.json`. The earlier two-team Godot version for smart boards is commit `75d1676`.

- Open `godot/project.godot` in Godot 4.8. The whole project uses the `gl_compatibility` renderer, landscape, base size 1920x1080 with `canvas_items/expand`.
- Autoloads: `Quality` (graphics level, volumes, break time), `Assets` (models, shared toy materials), `Progress` (stars, level per game, hats, stickers; saved to `user://ilerleme.json`), `Sound` (music, effects, vibration), `Voice` (narrator), `Fingers` (turns many touches into one lead finger, sent on as emulated mouse events; it replaces the engine's own emulation).
- `scripts/screens/main.gd` owns the flow: `go(place)` with `planet`, `wardrobe`, `album`, `break` or a game id. It swaps screens only while `TransitionLayer` covers the view, so an empty background is never visible.
- Every game extends `Level` (`scripts/games/level.gd`): ready card, countdown, play, result, all in one persistent 3D world. Override `setup`, `build_world`, `go_to_play_view`, `start_play`, `stop_play`, `tick`, `ambient`, `press`/`drag`/`release`, `key_down`, `hint_spot`; do not override `_ready`/`_process`. Games that are dragged or steered set `follows_finger = true` in `setup`, so a thumb resting on the screen edge does not disturb them; tap games get `press` from every finger. The hint hand appears at `hint_spot()` after `patience` seconds without a touch, counted only while the narrator is silent and `hint_spot()` is not null; give games whose hint reveals the answer a longer `patience`, and do not let the hand cover a text.
- Worm and maze are steered only with `Joystick` (`scripts/ui/joystick.gd`, bottom left; gauges sit bottom right). It listens to touches itself, so these games do not set `follows_finger`.
- The first time a game is opened, `Tutorial` runs the steps in `scripts/core/how_to.gd`, drawn by `HowToStage`, before the ready card (`Progress.knows/learn`). Every game needs at least two steps, each with a `<game>_how_<n>` line and voice.
- Report progress with `gain()` and `miss()`. There is no losing and no negative score: `gain()` fills the star road, and a full road ends the game. Difficulty is `skill` (1–5), chosen by `Progress` from earlier results.
- Delayed callbacks go through `Level.after()` and must check `playing()`, because the world lives on during the result.
- Nothing may jump or stutter. Move the camera only with `cam.glide()`, `cam.follow()` or `frame_hero()`; let things appear and leave with `Toy.pop_in/pop_out` and `Toyland.grow/shrink`. Special materials created during play are listed in `later_paints()`, so `Warmup` compiles them behind the curtain. Icons and cards come from `Assets.picture(name)`, which keeps them loaded.
- Phones run at `Quality` level medium, where the engine simplifies meshes. Put a model with a face or one seen close up in `Assets.DETAILED`, or it looks angular. Hanging cloth uses the `drape` material and steep glossy bodies `shine` (neither receives shadows, whose edges would look torn). Props must stand on the ground; the smoke test reports floating ones.
- Fonts are distance fields with every Turkish letter prepared at import (`art_src/build_fonts.py`); a new character must be added there.
- A new game needs entries in `scripts/core/game_info.gd` (`ORDER`, `INFO`, `create()`), steps in `scripts/core/how_to.gd`, three tips in `data/tips.json` and a `<game>_intro` line in `data/lines.json`.
- The players cannot read yet. Every instruction, question and tip needs a voice file `assets/voice/<key>.ogg`, touch targets are at least 140 px (corner buttons 124) and text at least 44 px at base size. Wrap edge UI in `Safe.fit()` for notches.
- No ads, purchases, accounts, network access or personal data. Keep it that way.
- Keep the games original. The maze game `maze` ("Virüs Avı") must not imitate an existing maze game: the antivirus shield comes down by parachute at a random crossing, weak viruses turn pale and shrink, a caught virus flies to the quarantine station in a bubble. No power-ups in the corners, no enemies turning blue, no eyes running home.
- All models, images, music and sounds are generated by the scripts in `godot/art_src/`; edit those and rebuild instead of editing the outputs.
- After adding a `class_name` script or rebuilding an asset, run `godot --headless --path godot --import` once.

Checks (both must report 0 problems):

```bash
godot --headless --path godot --fixed-fps 30 -s res://tests/smoke.gd   # plays all games by itself; after "--": part=flow|games games=… levels=… seed=… screen=1024x768
godot --headless --path godot -s res://tests/content.gd                # every text has its voice, icon and sticker
```

`godot/tests/ci.sh` runs both side by side. `.github/workflows/android.yml` runs it on every push that changes `godot/`, then builds the APK and publishes it as a GitHub release; `version/code` comes from the run number.

## Web Site (`site/`)

Plain HTML and CSS intro page in Turkish, no external requests; it also opens from disk by double click. `uc-boyut/sahne.js` (three.js) makes Bit hop from game to game while the page scrolls; every `data-ada` span gets the island of that game and every `data-durak` element is a stop for Bit. Without WebGL the page falls back to a plain card grid. `uc-boyut/three.js` and `uc-boyut/modeller.js` are generated: change the scripts in `site/araclar/` and run `npm i && npm run uret` there.
