# Third-party notices

This repository adapts and builds upon the following MIT-licensed projects.
Scrupulous attribution is policy here, not courtesy.

## VSCodium

The build pipeline in this repository (`get_repo.sh`, `prepare_vscode.sh`,
`build.sh`, `utils.sh`, `undo_telemetry.sh`, `version.sh`, the `patches/`
mechanism, and the `dev/` workflow scripts) is adapted from
[VSCodium](https://github.com/VSCodium/vscodium).

> MIT License
>
> Copyright (c) 2018-present Peter Squicciarini and VSCodium contributors

Full license: https://github.com/VSCodium/vscodium/blob/master/LICENSE

## Code - OSS (microsoft/vscode)

Builds produced by this pipeline compile the MIT-licensed
[Code - OSS](https://github.com/microsoft/vscode) sources at the commit pinned
in `upstream/stable.json`. The upstream sources are not vendored in this
repository; they are fetched at build time.

> MIT License
>
> Copyright (c) Microsoft Corporation. All rights reserved.

Full license: https://github.com/microsoft/vscode/blob/main/LICENSE.txt

"Visual Studio Code" is a Microsoft product built on Code - OSS with
proprietary additions and Microsoft trademarks; nothing in this repository
uses or refers to that product's branding, marketplace, update, or telemetry
services.
