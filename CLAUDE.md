# belay — learning-first AI IDE (VS Code fork)

A minimal-divergence fork for early-career developers: AI capability is
gated by demonstrated skill (see docs/strategy in the platform repo).

## The two-layer rule (never break this)
1. Patch files (VSCodium-style, in patches/) ONLY for: branding,
   product.json (gallery/update/telemetry endpoints, builtInExtensions),
   and small UI lockdowns. Nothing else touches core.
2. ALL product features live in bundled built-in extensions under
   extensions/ (mentor panel, leveling, tracks browser, review flow).
If a feature seems to need a core patch, stop and challenge the design.

## Fork discipline
- Upstream pin: microsoft/vscode tag 1.128.0 (see upstream/stable.json).
  Rebase quarterly, scheduled just after upstream Electron-bump releases;
  security point releases cherry-picked between rebases.
- The in-tree MIT AI stack (extensions/copilot) is wrapped, never
  forked-and-drifted. Our models arrive via LanguageModelChatProvider /
  custom endpoint pointed at the platform gateway.
- Never reference Microsoft marketplace endpoints or MS trademarks.
  Gallery = our curated self-hosted registry only.
- Enforcement lives in shipped OS policy files + server capability
  tokens. Local state is never trusted.

## Working agreements
- Write an ADR in docs/adr/ for every irreversible decision.
- Keep patches small and named; re-roll with dev/ scripts on rebase.
- Test = build + launch the app locally; CI does full 3-OS builds.

## Build quickstart
- CI (the build farm): every push runs .github/workflows/build.yml —
  a 3-OS matrix producing unsigned archives as Actions artifacts.
  Never run a full build in a remote/web sandbox.
- Local (the Mac): `./get_repo.sh && ./dev/build.sh` for an incremental
  build you can actually launch. OS_NAME/VSCODE_ARCH are auto-detected.
- Pipeline shape (adapted from VSCodium, MIT):
  `upstream/stable.json` (pin) → `get_repo.sh` (shallow fetch) →
  `prepare_vscode.sh` (product.json transform + patch series + npm ci +
  telemetry scrub) → `build.sh` (stock gulp min task per OS).
