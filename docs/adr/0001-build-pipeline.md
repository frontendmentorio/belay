# 0001 — Adopt a VSCodium-style pinned-fork pipeline, zero patches, CI as the only build farm

- **Status:** accepted
- **Date:** 2026-07-10
- **Deciders:** Matt (via kickoff docs), session 1

## Context

Belay is a minimal-divergence VS Code fork (see the platform repo's
`docs/strategy/2026-07-learning-ide-fork-logistics.md` — the blueprint this
repo implements). The fork tax stays small only if divergence is disciplined:
VSCodium sustains a fork with ~2 maintainers because it is a *build-script
repo*, not a source fork. Cursor's months-behind drift is the cautionary
opposite. Constraints from the blueprint: never reference Microsoft
marketplace/update/telemetry endpoints or trademarks; patches only for
branding/endpoints/lockdowns; all product features arrive later as bundled
extensions; full builds are too heavy for dev sandboxes and need a GUI to
verify.

## Decision

1. **Upstream pin: `microsoft/vscode` tag `1.128.0`** (commit `fc3def67…`),
   recorded solely in `upstream/stable.json`. Rationale: newest stable tag at
   kickoff (2026-07-10); anything ≥1.122 carries the no-sign-in custom
   model endpoint provider the AI layer depends on. `get_repo.sh` has **no
   update-API fallback** — unlike VSCodium, we never consult
   `update.code.visualstudio.com` for version discovery.
2. **Zero patches at v0.** Naming/endpoints are handled by a `product.json`
   overlay plus `prepare_vscode.sh` transforms, which rebase for free. The
   patch machinery (ordered series, `!!PLACEHOLDER!!` substitution, `dev/`
   re-roll scripts) is wired and tested by CI, but the series is empty until
   a patch earns its place (`patches/README.md` is the policy).
3. **Endpoint stance** (verified against the pinned source, not assumed):
   - `extensionsGallery` is **absent** → no marketplace of any kind; the
     Extensions view shows built-ins only. Bonus verified in
     `build/lib/builtInExtensions.ts`: with no gallery service URL the build
     fetches the 3 `builtInExtensions` (js-debug family) from **their GitHub
     release assets**, not from any Microsoft gallery — so the *build* is
     also marketplace-free with zero patches. The curated self-hosted
     registry (coder/code-marketplace per blueprint §2) is a later decision.
   - `updateUrl` absent → no update checks. Self-hosted update API comes
     with release engineering, not now.
   - No telemetry keys in product.json, plus `undo_telemetry.sh` rewrites
     any `*.data.microsoft.com` reference in sources/dependencies to
     `0.0.0.0`. `prepare_vscode.sh` hard-fails if a Microsoft service
     endpoint survives the product.json transform.
   - `defaultChatAgent`, `agentsTelemetryAppName`, `voiceWsUrl` are deleted
     from upstream's product.json (GitHub Copilot service wiring, telemetry
     app id, Azure voice endpoint).
   - Deliberately **kept** (documented, revisit later):
     `electronArtifactFeed`/`nodejsArtifactFeed` (build-time binary mirrors —
     not product runtime endpoints; supply-chain independence is a later
     concern), `webviewContentExternalBaseUrlTemplate` (vscode-cdn.net; used
     by web-serving scenarios we don't ship; VSCodium keeps it too),
     `trustedExtensionAuthAccess`/`sessionsWindowAllowedExtensions` (inert
     allowlists for extensions we don't ship).
4. **Keep the in-tree `extensions/copilot` sources** — the MIT AI layer we
   inherit (contra VSCodium, which deletes it by patch). **Known blocker
   found during this decision:** upstream's `build/lib/extensions.ts` lists
   `'copilot'` in `excludedExtensions`, so the stock packaged build does
   **not** ship it regardless of product.json. Activating it is exactly
   spike items 2–3 (local session): expect a small build-lib patch (removing
   the exclusion) plus product.json enablement flags — both inside the
   two-layer rule.
5. **Stock gulp tasks** (`vscode-<platform>-<arch>-min`). VSCodium's
   prepack/packing split needs their build patch; we don't carry it.
6. **CI is the only build farm.** `.github/workflows/build.yml`: a cheap
   sanity job, then a 3-OS matrix (`ubuntu-22.04`/x64, `macos-14`/arm64,
   `windows-2022`/x64, `fail-fast: false`) producing unsigned archives as
   Actions artifacts (7-day retention). Free on a public repo. Full builds
   never run in dev sandboxes (no GUI, too heavy); local machines run
   incremental builds via `dev/build.sh` / upstream's `scripts/code.sh`.
7. **Naming placeholders** (rename-before-launch is cheap, per kickoff §0):
   app `Belay`/`belay`, data folder `.belay`, bundle id `dev.belay.BelayIDE`
   (placeholder — domain not owned), url protocol `belay`, freshly generated
   win32 GUIDs (never VSCodium's or Microsoft's). Icons stay upstream's
   MIT-licensed Code - OSS assets until Belay branding exists; the shipped
   `LICENSE.txt` inside builds remains upstream's MIT text (the compiled
   code is Code - OSS).

## Consequences

- Quarterly rebases stay cheap by construction: bump `upstream/stable.json`,
  re-run CI, re-roll an (empty) patch series.
- No marketplace until the curated registry ships — acceptable: the beta
  product bundles its extension set as built-ins.
- The AI-enablement spike has a concrete, known first obstacle
  (`excludedExtensions`) instead of an unknown — budgeted in the 12-vs-16
  week decision.
- Unsigned artifacts warn on macOS/Windows — expected until signing
  (Azure Artifact Signing via the Ltd + Apple Developer ID) lands.
- **CI outcome (updated end of session 1):** see §"Session-1 result" below.

## Session-1 result

**Definition of done met: push → CI → downloadable unsigned artifact**
(`Belay-linux-x64`, ~330 MB tar.gz-in-zip, sha256-digested, 7-day
retention), reproduced across consecutive runs. Full build ≈ 10 min/OS on
free runners — upstream's esbuild/tsgo pipeline is far faster than the
40–60 min budgeted.

Iteration history (all fixes config/env-level; **patch series still empty**):

1. **Run 1** — all three OS jobs failed ~6 min in:
   `extensions/copilot/.esbuild.mts` hard-requires `VSCODE_QUALITY` in CI
   (package.json version/pre-release stamping). Fix: export
   `VSCODE_QUALITY=stable` in `build.sh` (stable ⇒ `VSCODE_PUBLISH_COUNTER`
   not needed).
2. **Run 2** — **linux-x64 GREEN**, first artifact produced.
   darwin failed at `prepareBuiltInCopilotRipgrepShim` (see blocker below);
   windows failed at the AppxManifest step: `gulpfile.vscode.ts` reads
   `product.win32ContextMenu[arch].clsid` unguarded and the key doesn't
   exist in the OSS product.json. Fix: fresh context-menu CLSIDs in the
   overlay.
3. **Run 3** — linux green again. Windows cleared the CLSID step **and the
   copilot SDK shim materialized on win32** (proving the SDK gap is
   darwin-only), then failed on `spawn signtool.exe ENOENT`:
   `patchWin32DependenciesTask` strips existing Authenticode signatures
   from Electron's prebuilt binaries before rcedit re-stamps them (no
   actual signing) and signtool isn't on bash's PATH on the runner. Fix:
   put the Windows SDK signtool dir on `GITHUB_PATH` for the win32 job.
4. **Run 4** (final for session 1) — linux green for the **third
   consecutive run**. Windows cleared signtool and the copilot SDK shim,
   then failed one step deeper in `patchWin32DependenciesTask`:
   `rcedit` version-stamps every `**/*.node` in the packaged app and
   cannot load a **darwin** native module
   (`extensions/copilot/node_modules/@anthropic-ai/claude-agent-sdk/`
   `vendor/audio-capture/x64-darwin/audio-capture.node`) that the copilot
   extension vendors for all platforms. Upstream already special-cases
   this class of problem (the glob ignores `@parcel/watcher`); the
   cross-platform vendor dirs of the agent SDKs aren't excluded in the
   OSS path at 1.128. Iteration stopped here deliberately — see below.

**Known blocker — darwin packaging, copilot SDK (spike item, local):**
`vscode-darwin-arm64-min` fails because the packaged app lacks
`extensions/copilot/node_modules/@github/copilot/sdk`, which
`prepareBuiltInCopilotRipgrepShim` requires (throws by design: built-in
packaging must guarantee the artifact). Mechanism, verified in upstream
source: the extension's `postinstall` (`script/postinstall.ts`)
materializes `sdk/` into `node_modules/@github/copilot/` from the
platform-specific `@github/copilot-{platform}-{arch}` optionalDependency;
`packageCopilotExtensionStream` then copies the extension's production
node_modules into the app. This works on linux and win32 in our CI —
darwin only loses it. First suspects to test on the Mac (minutes, not
40-min CI rounds): the osx-only `CXX=clang++ npm ci` branch in
`prepare_vscode.sh` (our sole platform-specific install difference,
inherited from VSCodium), then inspect
`vscode/extensions/copilot/node_modules/@github/copilot/` after a local
prepare and check what `getProductionDependencies('extensions/copilot')`
returns. Note: the `scripts/code.sh` dev loop does not package, so the
AI-enablement spike is not blocked — only full `-min` darwin builds are.

**Why iteration stopped at run 4:** all remaining failures (darwin SDK
materialization, win32 rcedit-on-darwin-natives) live in ONE subsystem —
packaging of the in-tree copilot extension — which spike items 2–3 own
outright, and which iterates in minutes locally vs ~20-minute CI rounds.
The spike should pick the unified fix: either make copilot packaging
correct on all platforms (preferred — likely a small `.moduleignore`
extension or platform-vendor pruning, possibly upstreamable), or the
VSCodium-style fallback of excluding the copilot extension from v0 shell
packages (one patch; reverses the moment the spike lands enablement).

Incidental finding for the rebrand backlog: `patchWin32DependenciesTask`
hardcodes `CompanyName: 'Microsoft Corporation'` into the rcedit stamp —
cosmetic, revisit with real branding.
