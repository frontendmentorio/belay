# belay

Build plumbing for a desktop editor based on [Code - OSS](https://github.com/microsoft/vscode)
(the MIT-licensed sources of Visual Studio Code), following the
[VSCodium](https://github.com/VSCodium/vscodium) pipeline pattern: clone upstream
at a pinned tag, apply a small ordered patch series and a `product.json` overlay,
build unsigned binaries in CI.

This repository contains **build scripts, patches, and CI configuration only** —
no product. Builds it produces are unsigned development artifacts, not releases.

## How it works

| Piece | Purpose |
|---|---|
| `upstream/stable.json` | The upstream pin (`microsoft/vscode` tag + commit). The only place the upstream version lives. |
| `get_repo.sh` | Shallow-fetches the pinned commit into `vscode/`. Never consults any update API. |
| `product.json` | Our overlay: naming, URLs, and identifiers. Deliberately contains **no extension marketplace, no update endpoint, and no telemetry keys**. |
| `prepare_vscode.sh` | Strips remaining third-party service wiring from upstream's `product.json`, merges the overlay, applies `patches/`, installs dependencies, scrubs telemetry endpoints. |
| `build.sh` | Runs the stock gulp `vscode-<platform>-<arch>-min` build. |
| `patches/` | Ordered patch series (currently empty — see `patches/README.md` for policy). |
| `dev/` | Local workflows: incremental builds, creating and re-rolling patches. |
| `.github/workflows/build.yml` | 3-OS build matrix (Linux/macOS/Windows) producing unsigned archives as Actions artifacts. |

## Getting a build

Push to a build branch (or run the workflow manually) and download the
`Belay-<platform>-<arch>` artifact from the Actions run. Artifacts are unsigned:
on macOS you'll need `xattr -cr Belay.app` (or right-click → Open) the first time;
Windows will show SmartScreen warnings. That is expected at this stage.

Local builds are for development on a machine with a GUI:

```sh
./get_repo.sh      # fetch pinned upstream into vscode/
./dev/build.sh     # prepare + incremental build for your OS/arch
```

Requirements match upstream's: Node (see `.nvmrc`), Python 3.11+, and the
[Code - OSS prerequisites](https://github.com/microsoft/vscode/wiki/How-to-Contribute#prerequisites)
for your platform.

## Trademarks & attribution

- Not affiliated with, endorsed by, or sponsored by Microsoft.
- "Visual Studio Code" and related marks are trademarks of Microsoft
  Corporation. This project does not use them; it builds from the MIT-licensed
  Code - OSS sources with its own naming and endpoints, and does not point at
  Microsoft's marketplace, update, or telemetry services.
- Build pipeline adapted from [VSCodium](https://github.com/VSCodium/vscodium)
  (MIT). See `THIRD_PARTY_NOTICES.md`.

## License

[MIT](./LICENSE)
