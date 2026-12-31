# Collapsible disks · maintainer and Claude Code notes

Based on ha-nas-card 1.33.0 (87f20df). This change can be applied independently of #141. When rebasing, preserve other changes to the Information and power sections. No migration, new entity, service, custom backend or persistent storage is required.

## Try it

Add the following option to a full card, or to a mini card and open its zoomed view. The visual editors provide the same switch next to Show disks.

```yaml
type: custom:nas-card
show_disks: true
collapse_disks: true
```

With the default `collapse_disks: false`, existing cards still start expanded. With `show_disks: false` or no disks there is no heading. This does not change volume visibility. The compact view remains compact.

## Implementation map

- `src/full-card.js` renders a native button and a matching panel keyed by the instance UID. The delegated click handler uses the composed path. Keyboard activation restores focus. Opening Information and toggling Disks on the same card are independent. There is no new power command.
- The in-memory override lasts through hass state refreshes. New configuration, disconnection and leaving mini zoom (`src/mini-card.js`) restore the configured initial state. No global selection is shared.
- Reuse the existing pool traversal, drive sorting, diskHealth and configured Celsius thresholds. Count each affected disk once. A failed health check or critical temperature takes precedence over a warm drive. Missing readings do not by themselves raise an alarm. The folded panel has no clickable drive tiles. Expanding it reuses the original detail and more-info logic.
- `src/visual-editors.js` treats the initial state as a default-off option and omits false from saved YAML. `src/i18n/*.js` supplies the label. The warning uses status_problem. See README and CHANGELOG.
- `test/disks.test.mjs` covers both editors, full and mini, two instances, two pools with eight disks and one M.2, missing data, warning severity and visibility. `test/nas-card.test.mjs` normalizes the per-instance aria-controls suffix in the existing full/zoom comparison. The new tests also check the actual ID and its reference.

## Reproduce and review

Run `npm ci`, `npm run check`, then `npm test` with the project's Chromium installation or CHROMIUM_PATH. Run the repository pre-commit checks before release. On Windows the i18n split test needs permission for temporary directory symlinks or an equivalent local junction adapter. Do not commit generated dist assets or that adapter.

Using the Synology fixture, show two cards side by side. Toggle one using a pointer, Enter and Space. Check the focus, aria-expanded, the count, the volume rows and the other card. Try a narrow layout, a sensor update and a critical drive while folded. Verify no service call on toggle. Reopen mini zoom to check its initial state. Check both editors with the option on and off.

Remove collapse_disks to return to an expanded starting state. Revert this feature patch and rebuild to restore the previous static heading.
