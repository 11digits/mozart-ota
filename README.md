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
