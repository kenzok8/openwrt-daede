#!/bin/sh
# Remove the LuCI app, the dae/daed cores and runtime leftovers.
# Config is kept unless DAEDE_PURGE=1 is set.

set -eu

PKGS="luci-app-daede daed dae"
PURGE="${DAEDE_PURGE:-0}"
CRONTAB="/etc/crontabs/root"

if command -v opkg >/dev/null 2>&1; then
  PM=opkg
elif command -v apk >/dev/null 2>&1; then
  PM=apk
else
  echo "No supported package manager (opkg/apk)." >&2
  exit 1
fi

installed() {
  for pkg in $PKGS; do
    if [ "$PM" = apk ]; then
      apk info -e "$pkg" >/dev/null 2>&1 || continue
    else
      opkg list-installed "$pkg" | grep -q "^$pkg " || continue
    fi
    printf '%s ' "$pkg"
  done
}

found="$(installed)"
if [ -n "$found" ]; then
  for svc in daed dae; do
    [ -x "/etc/init.d/$svc" ] || continue
    "/etc/init.d/$svc" stop >/dev/null 2>&1 || true
    "/etc/init.d/$svc" disable >/dev/null 2>&1 || true
  done
  # shellcheck disable=SC2086
  if [ "$PM" = apk ]; then
    apk del $found || true
  else
    opkg remove $found --autoremove || true
  fi
fi

# Never delete files of a package that is still installed: it corrupts the package database
left="$(installed)"
if [ -n "$left" ]; then
  echo "[ERROR] Still installed: $left- see the messages above." >&2
  exit 1
fi

if [ -f "$CRONTAB" ] && grep -q 'luci-app-daede' "$CRONTAB"; then
  sed -i '/luci-app-daede/d' "$CRONTAB"
  /etc/init.d/cron restart >/dev/null 2>&1 || true
fi

rm -rf /tmp/daede-* /tmp/luci-app-daede.* /tmp/dae-validate.dae \
  /tmp/luci-indexcache* /tmp/luci-modulecache \
  /var/log/dae /var/log/daed /usr/share/luci-app-daede
for dir in /usr/share/dae /usr/share/daed; do
  rm -f "$dir/geoip.dat" "$dir/geosite.dat"
  rmdir "$dir" 2>/dev/null || true
done

if [ "$PURGE" = 1 ]; then
  rm -rf /etc/dae /etc/daed
  rm -f /etc/config/dae /etc/config/daed /etc/config/daede
  rm -f /etc/config/dae-opkg /etc/config/daed-opkg /etc/config/daede-opkg
  echo "Uninstall complete, config removed."
else
  echo "Uninstall complete. Config kept in /etc/dae, /etc/daed and /etc/config; run again with DAEDE_PURGE=1 to delete it."
fi
echo "v2ray-geoip, v2ray-geosite and vmlinux-btf may remain because other apps can share them."
