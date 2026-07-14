# Patch series

**Currently empty — and that's the point.** Everything session-1 needed
(naming, endpoint removal, telemetry scrub) is done in the product.json
overlay and `prepare_vscode.sh`, which survive rebases for free. Every patch
in this directory is rebase debt; it has to earn its place.

## Policy (the two-layer rule)

Patches are ONLY for:

1. **Branding** that can't be expressed via `product.json` or a build-time sed
2. **product.json-adjacent build behavior** (endpoints, builtInExtensions)
3. **Small UI lockdowns** (hiding surfaces the capability model forbids)

Product features NEVER live here — they are bundled built-in extensions.
If a feature seems to need a core patch, stop and challenge the design.

## Conventions (inherited from VSCodium)

- Named `NN-scope-description.patch`, applied in lexical order by
  `prepare_vscode.sh` (root series first, then `patches/<os_name>/`).
- Use `!!APP_NAME!!`, `!!APP_NAME_LC!!`, `!!BINARY_NAME!!`, `!!GH_REPO_PATH!!`,
  `!!ORG_NAME!!`, `!!RELEASE_VERSION!!` placeholders instead of literal naming —
  `utils.sh:apply_patch` substitutes them, so renames never re-roll the series.
- Create/update with `dev/patch.sh <name>`; re-roll everything after an
  upstream bump with `dev/update_patches.sh`.
- Keep each patch single-purpose and small; write an ADR when a patch encodes
  an irreversible decision.

## Likely first residents (when they're actually needed)

- Curated-gallery wiring beyond `extensionsGallery` (when the self-hosted
  registry ships)
- Update-flow rewiring to our own update API (when auto-update ships)
- Capability-model UI lockdowns that policy files can't express (only if the
  policy layer proves too weak — see the enforcement ADR when it exists)
