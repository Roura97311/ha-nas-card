# Power buttons — maintainer and Claude Code handoff

Base: juju35/ha-nas-card 1.33.0 (87f20df). Start here for the power fix.
It is independent of the loader proposal. No migration or external dependencies.

## Reproduce

On a NAS reporting CPU, memory or temperature over the LAN, set
`online_entity: binary_sensor.example_control` to the Tailscale **Connected to control**
entity and use a test wake button. Simulate the control connection going offline.
In 1.33.0 the first button changes to Wake (or is disabled without a usable wake
target), and Shutdown is disabled even if DSM is responding. This was observed
in a live dashboard. The reverse case was simulated. No power command was issued.

## Decision and scope

[Home Assistant's Tailscale source](https://github.com/home-assistant/core/blob/dev/homeassistant/components/tailscale/binary_sensor.py)
reports a control connection. That connection alone cannot establish LAN reachability.
In `src/shared-styles.js`, `_pingEntity` ignores an explicit Tailscale
`connected_to_control` entity in either state. With no translation key, it uses
the Tailscale platform plus the connectivity device class. Without registry
evidence the explicit override stays authoritative. No name or suffix matching.

The normal path is unchanged: `_autoPing` selects a unique local Ping match,
then `_powerState` falls back to NAS telemetry. All unavailable readings can
also mean an integration outage. Stale telemetry can look online. For best
results provide a real LAN Ping via `online_entity` (default auto).
`_signature`, the status, address, restart/wake and shutdown share the selection.
`_confirmPower` blocks offline shutdown and rechecks the NAS, offline state
and command availability before dispatch. A changed online/offline decision
requires a new click. Wake targets and transport are unchanged.

## Verify and roll back

Run `npm ci`, `npm run check`, `node --test test/tailscale-power.test.mjs`,
then `npm test` with the project's browser dependencies. Five of the first
six cases failed on the original code. Expect all seven to pass after the fix.
The full card and expanded mini use synthetic states and a stubbed service.
Check restart/shutdown online, wake only offline with a target, authoritative
Ping overrides, changed confirmations and a renamed sensor. This cannot test
delivery of a physical Wake-on-LAN packet. No patched card was deployed.

Use a local Ping or template for explicit control. Revert the power commit
to restore the previous selection and confirmation rules. No HA data is changed.
