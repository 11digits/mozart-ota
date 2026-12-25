# mozart-ota

LineageOS Updater feed (`updates.json`) for the unofficial LineageOS builds of the
Huawei MediaPad M2 8.0 (`mozart`) published by
[yukino1111](https://github.com/yukino1111/mozart-releases) on
[SourceForge](https://sourceforge.net/projects/mozart-android/files/rom/).

Raw URL used by the Updater app:

```
https://raw.githubusercontent.com/11digits/mozart-ota/main/updates.json
```

## How it works

- `scripts/gen_updates.py` reads the SourceForge RSS feed and writes `updates.json`
  in the LineageOS Updater format (`response[]` with `datetime`, `filename`, `id`
  (md5), `romtype`, `size`, `url`, `version`).
- `.github/workflows/update.yml` runs the script weekly (and on demand) and commits
  `updates.json` when a new build appears.

## Enabling on the device

The Updater app reads the system property `lineage.updater.uri`:

```
lineage.updater.uri=https://raw.githubusercontent.com/11digits/mozart-ota/main/updates.json
```

(added to `/system/build.prop`; `mozart-postflash-fixes.zip` re-adds it after a ROM reflash.)

## Restoring the local fixes after a ROM update

Flashing a new LineageOS build overwrites `/system` and takes the Widevine L3 HAL
(Netflix), the PSDS/LTO servers (`gps_debug.conf`) and the `lineage.updater.uri`
property with it. `mozart-postflash-fixes.zip` re-applies all three.

On the tablet the zip lives at `/sdcard/mozart-postflash/mozart-postflash-fixes.zip`
(attached to the latest GitHub release). Flash it in TWRP right after a ROM
update (Install → select the zip), then reboot. It:

- copies the `android.hardware.drm@1.3-service.widevine` service, its init `.rc`
  and the three vendor libs into `/system/vendor`, with owners/modes/SELinux labels
- adds `@1.3::ICryptoFactory/widevine` and `@1.3::IDrmFactory/widevine` to
  `/system/vendor/etc/vintf/manifest.xml` (merges them, or replaces the file with
  the prepared copy when the stock manifest is still untouched)
- appends the PSDS/LTO `XTRA_SERVER_1/2` servers to `/system/etc/gps_debug.conf`
- appends `lineage.updater.uri` to `/system/build.prop`

The script is idempotent and system-as-root aware (works when TWRP mounts the
system partition at `/system_root`). `postflash/update-binary` is the script
source. Copies of the stock files and of the Widevine files are kept on the SD
card under `/sdcard/mozart-postflash/`.
