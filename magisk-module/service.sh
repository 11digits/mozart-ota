#!/system/bin/sh
# Self-heal the mozart fixes in /system when a ROM update removed them.
# Magisk puts its busybox first in PATH and busybox mount segfaults on this
# device, so force the system toybox applets instead.
PATH=/system/bin:/system/xbin:/vendor/bin
export PATH

MODDIR=${0%/*}
F=$MODDIR/files
URI=https://raw.githubusercontent.com/11digits/mozart-ota/main/updates.json

BIN=/system/vendor/bin/hw/android.hardware.drm@1.3-service.widevine
RC=/system/vendor/etc/init/android.hardware.drm@1.3-service.widevine.rc
MAN=/system/vendor/etc/vintf/manifest.xml
GPS=/system/etc/gps_debug.conf
PROP=/system/build.prop

need=0
[ -f "$BIN" ] || need=1
[ -f "$RC" ] || need=1
for L in libwvhidl.so libcrypto_shim.so libprotobuf-cpp-lite-3.9.1.so; do
  [ -f "/system/vendor/lib/$L" ] || need=1
done
grep -q widevine "$MAN" 2>/dev/null || need=1
grep -q '^XTRA_SERVER_1=' "$GPS" 2>/dev/null || need=1
grep -q '^lineage.updater.uri=' "$PROP" 2>/dev/null || need=1
[ "$need" = "1" ] || exit 0

LOG=/data/local/tmp/mozart-heal.log
exec >> "$LOG" 2>&1
echo "=== heal $(date) ==="

i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 90 ]; do sleep 1; i=$((i+1)); done

ok=0
for try in 1 2 3 4 5; do
  /system/bin/mount -o rw,remount / 2>&1
  if touch /system/.heal_test 2>/dev/null; then ok=1; break; fi
  sleep 3
done
if [ "$ok" != "1" ]; then echo "cannot remount / rw"; exit 0; fi
rm -f /system/.heal_test

cp -f "$F/bin/android.hardware.drm@1.3-service.widevine" "$BIN"
cp -f "$F/etc/android.hardware.drm@1.3-service.widevine.rc" "$RC"
for L in libwvhidl.so libcrypto_shim.so libprotobuf-cpp-lite-3.9.1.so; do
  cp -f "$F/lib/$L" "/system/vendor/lib/$L"
  chown 0:0 "/system/vendor/lib/$L"
  chmod 0644 "/system/vendor/lib/$L"
  chcon u:object_r:vendor_file:s0 "/system/vendor/lib/$L"
done
chown 0:2000 "$BIN"
chmod 0755 "$BIN"
chcon u:object_r:hal_drm_default_exec:s0 "$BIN"
chown 0:0 "$RC"
chmod 0644 "$RC"
chcon u:object_r:vendor_configs_file:s0 "$RC"

if ! grep -q widevine "$MAN" 2>/dev/null; then
  if cmp -s "$MAN" "$F/etc/manifest.orig.xml" 2>/dev/null; then
    cp -f "$F/etc/manifest.widevine.xml" "$MAN"
  else
    awk '/<fqname>@1\.0::IDrmFactory\/default<\/fqname>/ && !done {
           print
           print "        <fqname>@1.3::ICryptoFactory/widevine</fqname>"
           print "        <fqname>@1.3::IDrmFactory/widevine</fqname>"
           done=1
           next
         }
         { print }' "$MAN" > "$F/manifest.new"
    if grep -q widevine "$F/manifest.new"; then
      cp -f "$F/manifest.new" "$MAN"
    else
      cp -f "$F/etc/manifest.widevine.xml" "$MAN"
    fi
    rm -f "$F/manifest.new"
  fi
fi
chown 0:0 "$MAN"
chmod 0644 "$MAN"
chcon u:object_r:vendor_configs_file:s0 "$MAN"

if ! grep -q '^XTRA_SERVER_1=' "$GPS" 2>/dev/null; then
  printf '\n# PSDS/LTO servers for GpsPsdsDownloader (read from this file by GnssConfiguration)\nXTRA_SERVER_1=http://gllto1.glpals.com/7day/v3/latest/lto2.dat\nXTRA_SERVER_2=http://gllto2.glpals.com/7day/v3/latest/lto2.dat\n' >> "$GPS"
  chown 0:0 "$GPS"
  chmod 0644 "$GPS"
  chcon u:object_r:system_file:s0 "$GPS"
fi

if ! grep -q '^lineage.updater.uri=' "$PROP" 2>/dev/null; then
  printf '\nlineage.updater.uri=%s\n' "$URI" >> "$PROP"
  chown 0:0 "$PROP"
  chmod 0644 "$PROP"
  chcon u:object_r:system_file:s0 "$PROP"
fi

sync
/system/bin/mount -o ro,remount / 2>/dev/null
echo "=== done: bin=$(ls $BIN 2>&1) manifest=$(grep -c widevine $MAN) gps=$(grep -c ^XTRA_SERVER_1= $GPS) prop=$(grep -c ^lineage.updater.uri= $PROP) ==="
exit 0
