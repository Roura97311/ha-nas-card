# Synology packages — maintainer and Claude Code handoff

Based on ha-nas-card 1.32.2, commit `5e890bb`. The user wants to see package updates separately from DSM without installing anything from the card. The picture uses a mock NAS and invented package data.

![Example in French with both kinds of updates](synology-packages.png)

## Review order and boundaries

1. [Registry discovery](../src/entity-discovery-2.js), `discoverRegistry`. The previous first-match rule could treat a package as the OS because both share the same root device and update domain. For Synology, collect `package_update` entity IDs in `nas.packages`. Prefer the explicit `update` translation key for DSM. Preserve the existing fallback for unclassified update entities. Do not infer identity from a localized name. Registry discovery is cached, so cache IDs only.
2. [Comparison](../src/packages.js), `packageRows` and `packageCatalog`. Read current states on render. [Entry point](../src/index.js) includes this module before the full card. The build concatenates modules. Keep top-level identifiers unique.
3. [Refresh](../src/shared-styles.js), `_signature`. Include only this NAS's packages and selected feed. The minute bucket rechecks age on subsequent HA state events. There is no independent polling timer. An idle client may keep its previous display until the next event.
4. [Full card](../src/full-card.js), `_infoTiles` and `_packages`. The tile follows DSM in the existing responsive grid. The open list spans both columns. Prioritize updates, then candidates, then progress, skipped, unknown and current versions. Keyboard activation retains focus. A row opens the native entity dialog through the existing `data-entity` handler. No service is called by this feature. [Mini card](../src/mini-card.js) inherits the view when expanded. Its compact layout stays unchanged.
5. [Editors](../src/visual-editors.js) expose `show_packages` (default true) and `community_packages_entity` (unset by default) on Synology. The section requires Information. Labels are in all 23 language files. The icon is in [core.js](../src/core.js).
6. [Tests](../test/packages.test.mjs) use only the repository mocks and synthetic data. Keep the two-NAS test even when changing discovery.

## Decision table

| Input | Result |
| --- | --- |
| Missing state or unavailable package | Omit row. Hide the tile if no rows remain. |
| Separate connectivity sensor off but package entities available | Keep HA package data. Do not change power handling. The integration may lag. |
| Installation in progress, including numeric zero percent | In progress |
| Latest matches skipped version and differs from installed | Skipped |
| Native state on | Update available, even if the latest string is missing |
| Installed and latest strings match | Up to date according to the given source |
| Missing native latest and a unique newer compatible catalog entry | Check in DSM |
| No valid comparison | Unknown |

DSM and Community describe the **source of the check**. Unknown packages stay in the DSM group. No assumption about a package's publisher is made. Disabled entities and packages absent from Home Assistant cannot be discovered by this card.

## Try the optional fallback

Use [the configuration guide](../README.md#synology-package-updates) and [the example](synology-community.yaml). The URL is a placeholder. Use a public HTTPS source you trust, or adapt an existing sensor. For a test with no network request, supply the example sensor attributes in a mock and set `checked_at` to the current time. A sample feed payload is below.

```json
{"packages":[{"package":"demo-package","version":"1.10-2","dsm_min_ver":"7.1","dsm_max_ver":"7.2.2"}]}
```

With `links.demo-package` mapped to `update.example_package`, DSM 7.2.2, installed 1.9-10 and unknown native latest, expect **Check in DSM**. The versions are compared by decimal components, so 10 comes after 9. Try two matching offers, an age of three hours, a future time, DSM 7.3 or another NAS. Expect no catalog suggestion. A native latest version takes precedence. The card does not evaluate CPU architecture, signatures or dependencies. The optional [shell helper](synology-inventory.sh) only prints metadata locally. No credentials, scheduled DSM task, webhook or inventory upload are needed.

## Reproduce and roll back

```sh
npm ci
npx playwright install chromium
npm run check
node --test test/packages.test.mjs
npm test
sh -n examples/synology-inventory.sh
```

On Windows the upstream translation split test needs permission to create directory symlinks or an equivalent local junction adapter. Do not commit generated dist files. For manual QA, expand Information on both card types, toggle Packages with Enter and Space, verify focus, change only a package state, then test a second device with unavailable entities. Check for overflow at 245, 350 and 562 px. Confirm that package changes leave the OS indicator and power actions unchanged.

Local verification on the proposed change used a browser with read-only HA state snapshots and a simulated catalog adapter. No live upgrade or NAS service call was made. The YAML example was checked with synthetic responses and the shell helper against a sample INFO file. Neither helper was installed on a production server.

To disable only community estimates, clear the sensor selection and remove the optional YAML if unused. To hide the whole tile, set `show_packages: false`. To revert discovery too, revert the feature commit and rebuild. No storage migration is needed.
