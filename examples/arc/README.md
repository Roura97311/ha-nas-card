# Arc Loader and Arc Control — maintainer and Claude Code handoff

For juju35/ha-nas-card 1.33.0 (87f20df). This second commit can be reviewed
separately from [the power fix](../tailscale-power.md). It adapts an existing
DSM monitoring setup for the full NAS card and the expanded mini.

## What runs where

DSM (DiskStation Manager) is Synology's operating system. In the community
often called XPEnology, some people run DSM on third-party x86-64 machines.
The model exposed by the DSM integration alone cannot identify such a machine.

1. [Arc (Arc Loader)](https://github.com/AuxXxilium/arc) runs at boot, before DSM.
   Its release cycle is independent of DSM. [Loader releases](https://github.com/AuxXxilium/arc/releases/latest).
2. DSM runs the services and the Package Center.
3. [Arc Control](https://github.com/AuxXxilium/arc-control) is a separate application
   installed in DSM. It can monitor, configure and update the loader. Updating
   this application does not establish that the loader is current.
   [Package releases](https://github.com/AuxXxilium/arc-control/releases/latest).

See the [project documentation](https://xpenology.tech/documentation/),
[Arc project repositories](https://github.com/AuxXxilium) and
[community support](https://ndesk.xpenology.tech). Arc Control also supports
[arx](https://github.com/AuxXxilium/arx), a different loader whose builds
must not be compared to Arc releases. This example targets Arc only.

## Before and after

Version 1.33.0 already reports DSM and packages, including community candidates.
It has no separate bootloader status. With the mapping below, Information gains
two rows. Each name opens the corresponding release notes. The arrow separates
installed and published versions. The footer shows the sample time and opens
the NAS interface using the existing card URL or device URL when available.
Sign into DSM and open Arc Control there. No DSM session or privileged API
is embedded in the card. The normal package list, counts, power controls and
DSM update status stay independent. No automatic installation or reboot.

## Configure one machine

1. Merge [receiver.yaml](receiver.yaml) under Home Assistant's existing
   `template` section. Define `demo_arc_webhook` in your private
   `secrets.yaml` as a unique, long random string. Never publish this value.
   The receiver accepts only local POST requests and validates four strings.
   Validate the configuration and reload template entities. Check the actual
   entity ID. For additional machines use a new secret, unique ID, name,
   default entity ID and separate scheduler configuration for each.
2. On the DSM machine inspect [collect.sh](collect.sh). It needs a POSIX
   shell, awk, grep, tr and curl with TLS. Run `sh collect.sh` without arguments
   to print the JSON without posting it. It makes two HTTPS HEAD requests to
   the public GitHub release pages, without sending local versions or identifiers.
3. For delivery, make a private curl configuration file readable only by the
   scheduled task account. Its **only** line should look like this fictional
   example. Replace the host and the final path segment with the internal HA
   HTTPS endpoint and the **value** of the secret.

   ```text
   url = "https://ha.example.org/api/webhook/REPLACE_WITH_PRIVATE_VALUE"
   ```

   Use a trusted certificate and a local route. Keep the file outside the
   repository. Run `sh /path/to/collect.sh /path/to/private.curl` in DSM Task
   Scheduler at boot and hourly with the least privileges needed to read the
   metadata. Validate the first receipt in HA before scheduling. Never expose
   the webhook publicly. A failed delivery leaves the last timestamp unchanged.
4. Add this YAML mapping to the desired card. All names are fictional.
   `arc` defaults to absent. `entity` is required for the two rows.
   `control` is optional and must be the Arc Control update entity of this NAS.
   The card checks membership of the NAS package list. Verify the mapping
   manually, including the sensor, which has no automatic device association.

   ```yaml
   type: custom:nas-card
   nas: Demo_NAS
   arc:
     entity: sensor.demo_arc
     control: update.demo_control
   ```

## Data path and limits

- The collector reads LLABEL and LVERSION from `/usr/arc/VERSION`, rejects
  an explicit non-Arc label and can use Arc Control's static cache from the
  current boot. It reads the Arc Control package version from DSM's package
  INFO metadata. These are implementation details and may change. It never
  sources those files. Published data comes from the two fixed latest-release
  redirects. Arc Control tags currently use the `arc-control_x64_` prefix.
  Unrecognised tags, failed requests or missing metadata yield empty strings.
- Sample payload (synthetic):

  ```json
  {"installed":"4.1.9","latest":"4.1.10","package_installed":"5.1.2-9","package_latest":"5.1.2-10"}
  ```

- The receiver uses `installed` as sensor state, puts `latest` into
  `latest_version`, retains the two package fields and records `observed_at`
  at receipt. A missing loader can coexist with a known package.
- [arcRows](../../src/arc.js) accepts samples aged from zero to less than
  three hours. Missing, stale, future or unavailable samples cannot supply
  versions. A valid native package entity can still supply its own readings.
  The local package version comes first from the sample, the published one
  first from DSM. Native progress, skipped and available states take priority.
  Numeric comparison uses [comparePackage](../../src/packages.js). Different
  build formats, pre-releases, unsupported versions and older remote releases
  do not generate upgrade advice. A newer GitHub version alone means **Check
  in DSM**. Architecture and compatibility are not guaranteed.
- [NasCard._arc](../../src/full-card.js) renders the links and status in
  Information. [NasBase._signature](../../src/shared-styles.js) tracks the
  selected states and the minute while open. Age is rechecked on HA updates
  or reopening, without a polling timer. [The editor](../../src/visual-editors.js)
  preserves the mapping. [The entry point](../../src/index.js) includes the
  module. No new runtime library or browser fetch.

## Reproduce and remove

From the repository root with Node and the project browser dependencies:

```sh
npm ci
npm run check
node --test test/arc.test.mjs test/tailscale-power.test.mjs
sh examples/arc/test-collector.sh
npm test
```

The [Arc tests](../../test/arc.test.mjs) cover independent versions, numeric
ordering, freshness, native package priority, cross-NAS isolation, links,
malformed data and both cards. The shell fixtures substitute metadata and
curl, including a stale cache and failed requests. Expected and observed
locally: five Arc cases, seven power cases, collector fixtures and 209 total
Node tests passed. Windows used a temporary directory junction in place of
a directory symlink for the translation test. The YAML and Jinja condition
were also checked locally. The original implementation ran on a real DSM
setup. The portable example and modified card were tested with fixtures,
without deploying them to a live NAS or sending power commands.

Remove the `arc` mapping to return to the existing card layout. Disable the
scheduled task, remove its private curl file, the template and its secret
if unused. Revert the Arc commit to remove the feature while keeping the
power fix. No package or bootloader rollback is needed.
