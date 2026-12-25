#!/system/bin/sh
# /system/build.prop is parsed before Magisk runs, so set the OTA feed at runtime
resetprop lineage.updater.uri https://raw.githubusercontent.com/11digits/mozart-ota/main/updates.json
