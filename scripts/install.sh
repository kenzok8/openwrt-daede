#!/bin/sh

set -eu

FEED_BASE_URL="https://down.dllkids.xyz/openwrt-feed/daed"
GITHUB_API_URL="https://api.github.com/repos/kenzok8/openwrt-daede/releases/latest"
GITHUB_PROXY_PREFIX="${GITHUB_PROXY_PREFIX-https://gh-proxy.com/}"
TMP_DIR="/tmp/daede-install"

# dae|daed|both
DAEDE_CORE="${DAEDE_CORE:-both}"

# Capture each attempt so a failed curl cannot prepend a partial response to wget.
# Keep tool errors on stderr: HTTP status, TLS and DNS errors matter for diagnosis.
fetch_text() (
  url="$1"
  if command -v curl >/dev/null 2>&1; then
    if response="$(curl -fsSL "$url")"; then
      printf '%s\n' "$response"
      return 0
    fi
    echo "[WARN] curl failed for $url; trying wget." >&2
  fi
  if command -v wget >/dev/null 2>&1; then
    if response="$(wget -O- "$url")"; then
      printf '%s\n' "$response"
      return 0
    fi
  fi
  echo "[WARN] Fetch failed: $url" >&2
  return 1
)

download_file() {
  url="$1"
  out="$2"
  if command -v curl >/dev/null 2>&1; then
    if curl -fL "$url" -o "$out"; then return 0; fi
    echo "[WARN] curl failed for $url; trying wget." >&2
  fi
  wget -O "$out" "$url"
}

download_url() {
  url="$1"
  case "$url" in
    https://github.com/*)
      printf '%s%s\n' "$GITHUB_PROXY_PREFIX" "$url"
      ;;
    *)
      printf '%s\n' "$url"
      ;;
  esac
}

# Mirrors can die at any time, so fall back to GitHub directly
download_github_url() {
  _gh_url="$1"
  _gh_out="$2"
  download_file "$(download_url "$_gh_url")" "$_gh_out" && return 0
  if [ -n "$GITHUB_PROXY_PREFIX" ]; then
    echo "加速站下载失败，改用直连 GitHub 重试" >&2
    download_file "$_gh_url" "$_gh_out"
    return $?
  fi
  return 1
}

# dae/daed need v2ray-geoip/geosite, which the device's own repos may not have;
# take them from our aggregated feed instead.
resolve_geodata() {
  sdk="$1"; arch="$2"
  [ -n "$sdk" ] || return 1
  dir="${FEED_BASE_URL%/daed}/${sdk}/${arch}"
  listing="$(fetch_text "${dir}/" || true)"
  [ -n "$listing" ] || return 1
  for pkg in v2ray-geoip v2ray-geosite; do
    if [ "$PM" = "apk" ]; then
      file="$(printf '%s\n' "$listing" | grep -oE "${pkg}-[0-9][^\"/<]*\.apk" | head -n 1)"
    else
      file="$(printf '%s\n' "$listing" | grep -oE "${pkg}_[^\"/<]*_all\.ipk" | head -n 1)"
    fi
    [ -n "$file" ] || return 1
    printf '%s/%s\n' "$dir" "$file"
  done
}

resolve_btf_url() {
  sdk="$1"; arch="$2"
  [ -n "$sdk" ] || return 1
  dir="${FEED_BASE_URL%/daed}/${sdk}/${arch}"
  listing="$(fetch_text "${dir}/" || true)"
  [ -n "$listing" ] || return 1
  if [ "$PM" = "apk" ]; then
    file="$(printf '%s\n' "$listing" | grep -oE "vmlinux-btf-[0-9][^\"/<]*\.apk" | head -n 1)"
  else
    file="$(printf '%s\n' "$listing" | grep -oE "vmlinux-btf_[^\"/<]*\.ipk" | head -n 1)"
  fi
  [ -n "$file" ] || return 1
  printf '%s/%s\n' "$dir" "$file"
}

detect_manager() {
  sdk="$(detect_sdk || true)"
  case "$sdk" in
    2[5-9].*|[3-9][0-9].*)
      if command -v apk >/dev/null 2>&1; then echo apk; return; fi
      ;;
  esac
  if command -v opkg >/dev/null 2>&1; then echo opkg; return; fi
  if command -v apk >/dev/null 2>&1; then echo apk; return; fi
  echo "unsupported"
}

detect_arch() {
  pm="$1"
  if [ "$pm" = "opkg" ]; then
    opkg print-architecture | awk '/^arch / {print $2}' | tail -n 1
    return
  fi
  # apk --print-arch drops the subtarget (aarch64_cortex-a53 -> aarch64), so prefer DISTRIB_ARCH
  distrib_arch="$(sed -n "s/^DISTRIB_ARCH=['\"]\([^'\"]*\)['\"].*/\1/p" /etc/openwrt_release 2>/dev/null | head -n 1)"
  if [ -n "$distrib_arch" ]; then
    printf '%s\n' "$distrib_arch"
  else
    apk --print-arch
  fi
}

detect_sdk() {
  if [ ! -r /etc/openwrt_release ]; then return 1; fi
  release="$(sed -n "s/^DISTRIB_RELEASE=['\"]\\([^'\"]*\\)['\"]$/\\1/p" /etc/openwrt_release | head -n 1)"
  [ -n "$release" ] || return 1
  sdk="$(printf '%s\n' "$release" | grep -Eo '[0-9]+\.[0-9]+' | head -n 1)"
  [ -n "$sdk" ] || return 1
  printf '%s\n' "$sdk"
}

# aarch64 subtargets without a feed (e.g. cortex-a76) fall back to aarch64_generic.
fallback_arch() {
  case "$1" in
    aarch64_generic) return 1 ;;
    aarch64_*)       printf 'aarch64_generic\n' ;;
    *)               return 1 ;;
  esac
}

feed_bases() {
  printf '%s\n' "$FEED_BASE_URL"
}

feed_base_for() {
  printf '%s/%s/%s' "$1" "$2" "$3"
}

package_sdks() {
  sdk="$1"
  [ -n "$sdk" ] || return 0

  if [ "$PM" = "opkg" ]; then
    case "$sdk" in
      2[5-9].*|[3-9][0-9].*)
        # QWRT may report an OpenWrt 25.x SDK while still shipping opkg.
        # Use the last IPK feed first instead of downloading APK packages.
        printf '24.10\n'
        [ "$sdk" = "24.10" ] || printf '%s\n' "$sdk"
        return
        ;;
    esac
  fi

  printf '%s\n' "$sdk"
}

# Core before LuCI, so the dependency resolves from local files.
wanted_pkgs() {
  case "$DAEDE_CORE" in
    dae)  printf 'dae\nluci-app-daede\n' ;;
    both) printf 'dae\ndaed\nluci-app-daede\n' ;;
    *)    printf 'daed\nluci-app-daede\n' ;;
  esac
}

# Globals filled by the resolver: space-separated list of "pkg|url|sha256".
PLAN=""
MANIFEST_TEXT=""

manifest_value() {
  printf '%s\n' "$MANIFEST_TEXT" | sed -n "s/^$1=//p" | head -n 1
}

# Resolve every wanted package from the R2 feed manifest. Manifest lines look like:
#   dae=dae_..._<arch>.ipk
#   dae_sha256=<hex>           (optional)
#   daed=...
#   luci-app-daede=...
resolve_from_manifest() {
  sdk="$1"
  arch="$2"
  for fb in $(feed_bases); do
    base="$(feed_base_for "$fb" "$sdk" "$arch")"
    MANIFEST_TEXT="$(fetch_text "${base}/manifest-daede.txt" || true)"
    if [ -z "$MANIFEST_TEXT" ]; then
      echo "[WARN] Feed manifest unavailable or empty: ${base}/manifest-daede.txt" >&2
      continue
    fi

    plan=""
    ok=1
    for pkg in $(wanted_pkgs); do
      file="$(manifest_value "$pkg")"
      if [ -z "$file" ]; then
        echo "Manifest has no entry for '$pkg' on ${sdk}/${arch}"
        ok=0
        break
      fi
      file_ext="${file##*.}"
      if [ "$file_ext" != "$EXT" ]; then
        echo "Manifest entry for '$pkg' on ${sdk}/${arch} is .${file_ext}, but ${PM} needs .${EXT}; skipping"
        ok=0
        break
      fi
      sha="$(manifest_value "${pkg}_sha256")"
      plan="${plan}${pkg}|${base}/${file}|${sha}
"
    done
    [ "$ok" = 1 ] || continue
    PLAN="$plan"
    return 0
  done
  return 1
}

# Read the IPK index without passing compressed bytes through shell variables.
load_opkg_index() (
  index_tmp="$(mktemp /tmp/daede-index.XXXXXX)" || return 1
  trap 'rm -f "$index_tmp"' EXIT
  download_file "$1/Packages.gz" "$index_tmp" >&2 || return 1
  gzip -dc "$index_tmp"
)

# Match whole control fields, including architecture; never select a similarly
# named package or a different target. Return filename and checksum together.
find_opkg_entry() {
  awk -v wanted="$1" -v target="$2" '
    BEGIN { RS = ""; FS = "\n" }
    {
      package = arch = filename = sha = ""
      for (i = 1; i <= NF; i++) {
        line = $i
        sub(/\r$/, "", line)
        if (line ~ /^Package: /) { sub(/^Package: */, "", line); package = line }
        else if (line ~ /^Architecture: /) { sub(/^Architecture: */, "", line); arch = line }
        else if (line ~ /^Filename: /) { sub(/^Filename: */, "", line); filename = line }
        else if (line ~ /^SHA256sum: /) { sub(/^SHA256sum: */, "", line); sha = line }
      }
      if (package == wanted && (arch == target || arch == "all") &&
          filename ~ /\.ipk$/ && length(sha) == 64 && sha !~ /[^0-9a-fA-F]/) {
        print filename "|" tolower(sha)
        exit
      }
    }
  '
}

resolve_from_opkg_index() {
  [ "$PM" = "opkg" ] || return 1
  for index_fb in $(feed_bases); do
    index_base="$(feed_base_for "$index_fb" "$1" "$2")"
    index_text="$(load_opkg_index "$index_base")" || {
      echo "[WARN] IPK index unavailable or invalid: ${index_base}/Packages.gz" >&2
      continue
    }
    index_plan=""
    index_ok=1
    for index_pkg in $(wanted_pkgs); do
      index_entry="$(printf '%s\n' "$index_text" | find_opkg_entry "$index_pkg" "$2")"
      if [ -z "$index_entry" ]; then
        echo "[WARN] IPK index has no checksummed '$index_pkg' for $1/$2" >&2
        index_ok=0
        break
      fi
      index_file="${index_entry%%|*}"
      index_sha="${index_entry#*|}"
      # OpenWrt indexes normally use a basename or ./basename.
      case "$index_file" in
        ./*) index_file="${index_file#./}" ;;
      esac
      case "$index_file" in
        */*|*'|'*) index_ok=0; break ;;
      esac
      index_plan="${index_plan}${index_pkg}|${index_base}/${index_file}|${index_sha}
"
    done
    [ "$index_ok" = 1 ] || continue
    PLAN="$index_plan"
    return 0
  done
  return 1
}

# GitHub release fallback (best effort, no sha256 available there).
resolve_from_github() {
  arch="$1"
  ext="$2"
  payload="$(fetch_text "$GITHUB_API_URL" || fetch_text "${GITHUB_PROXY_PREFIX}${GITHUB_API_URL}" || true)"
  if [ -z "$payload" ]; then
    echo "[WARN] GitHub API unavailable or empty: $GITHUB_API_URL" >&2
    return 1
  fi
  urls="$(printf '%s\n' "$payload" | grep -oE '"browser_download_url":[[:space:]]*"[^"]*"' | sed -n 's/"browser_download_url":[[:space:]]*"\([^"]*\)"/\1/p')"
  if [ -z "$urls" ]; then
    echo "[WARN] GitHub API returned no release download URLs: $GITHUB_API_URL" >&2
    return 1
  fi

  plan=""
  for pkg in $(wanted_pkgs); do
    if [ "$pkg" = "luci-app-daede" ]; then
      if [ "$ext" = "apk" ]; then
        url="$(printf '%s\n' "$urls" | grep -E "/luci-app-daede-[^/]*-${arch}\.apk$" | head -n 1)"
      else
        url="$(printf '%s\n' "$urls" | grep -E '/luci-app-daede_.*_all\.ipk$' | head -n 1)"
      fi
    else
      if [ "$ext" = "apk" ]; then
        url="$(printf '%s\n' "$urls" | grep -E "/${pkg}-[^/]*-${arch}\.apk$" | head -n 1)"
      else
        url="$(printf '%s\n' "$urls" | grep -E "/${pkg}_[^/]*_${arch}\.ipk$" | head -n 1)"
      fi
    fi
    if [ -z "$url" ]; then
      echo "GitHub release has no '$pkg' for arch: $arch"
      return 1
    fi
    plan="${plan}${pkg}|${url}|
"
  done
  PLAN="$plan"
  return 0
}

verify_sha256() {
  file="$1"
  want="$2"
  [ -n "$want" ] || return 0
  if command -v sha256sum >/dev/null 2>&1; then
    got="$(sha256sum "$file" | awk '{print $1}')"
  elif command -v openssl >/dev/null 2>&1; then
    got="$(openssl dgst -sha256 "$file" | awk '{print $NF}')"
  else
    echo "[WARN] no sha256 tool, skipping checksum for $(basename "$file")"
    return 0
  fi
  if [ "$got" != "$want" ]; then
    echo "Checksum mismatch for $(basename "$file"): expected $want, got $got"
    return 1
  fi
  echo "  sha256 ok: $(basename "$file")"
}

# dae/daed load CO-RE eBPF that needs kernel BTF: /sys/kernel/btf/vmlinux when the
# kernel was built with CONFIG_DEBUG_INFO_BTF, else a packaged detached BTF.
btf_available() {
  [ -e /sys/kernel/btf/vmlinux ] && return 0
  [ -e "/usr/lib/debug/boot/vmlinux-$(uname -r)" ] && return 0
  return 1
}

ensure_btf() {
  if btf_available; then
    echo "Kernel BTF present; dae/daed eBPF is ready."
    return 0
  fi
  echo "[WARN] Kernel BTF missing after install; dae/daed eBPF may not load."
  echo "       vmlinux-btf ships in the feed as a dae/daed dependency; if it was"
  echo "       skipped or your kernel differs from the feed build, reflash with"
  echo "       CONFIG_DEBUG_INFO_BTF or install a matching package:"
  echo "       https://github.com/kenzok8/vmlinux-btf"
  return 1
}

PM="$(detect_manager)"
if [ "$PM" = "unsupported" ]; then
  echo "No supported package manager (opkg/apk)."
  exit 1
fi

ARCH="$(detect_arch "$PM")"
[ -n "$ARCH" ] || { echo "Cannot detect architecture"; exit 1; }

EXT="ipk"
[ "$PM" = "apk" ] && EXT="apk"

SDK="$(detect_sdk || true)"

RESOLVED_ARCH=""
RESOLVED_SDK=""
# Keep SDK selection limited to the detected version and the QWRT IPK exception.
# An older SDK is not automatically ABI-compatible.
SDK_CANDIDATES="$(package_sdks "$SDK")"
for sdk_try in $SDK_CANDIDATES; do
  for a in "$ARCH" $(fallback_arch "$ARCH" || true); do
    feed_source=""
    if resolve_from_manifest "$sdk_try" "$a"; then
      feed_source="manifest"
    elif resolve_from_opkg_index "$sdk_try" "$a"; then
      feed_source="Packages.gz"
    fi
    if [ -n "$feed_source" ]; then
      [ "$sdk_try" = "$SDK" ] || echo "Device reports SDK ${SDK:-?}; using ${sdk_try} ${EXT} feed for ${PM}."
      echo "Using R2 feed $feed_source: ${sdk_try}/${a}"
      RESOLVED_ARCH="$a"
      RESOLVED_SDK="$sdk_try"
      break 2
    fi
  done
done
if [ -z "$RESOLVED_ARCH" ]; then
  for a in "$ARCH" $(fallback_arch "$ARCH" || true); do
    if resolve_from_github "$a" "$EXT"; then
      echo "Using GitHub latest release: ${a}"
      RESOLVED_ARCH="$a"; break
    fi
  done
fi
[ -n "$RESOLVED_ARCH" ] || { echo "Cannot resolve daede packages: PM=$PM SDK=${SDK:-unknown} arch=$ARCH; attempted SDKs: $(printf '%s' "$SDK_CANDIDATES" | tr '\n' ' ')" >&2; exit 1; }
[ "$RESOLVED_ARCH" = "$ARCH" ] || echo "No ${ARCH} feed; using ${RESOLVED_ARCH} (ABI-compatible)."
# apk rejects packages whose arch is not listed in /etc/apk/arch; register fallback arch
if [ "$PM" = "apk" ] && [ "$RESOLVED_ARCH" != "$ARCH" ]; then
  if ! grep -qxF "$RESOLVED_ARCH" /etc/apk/arch 2>/dev/null; then
    echo "$RESOLVED_ARCH" >> /etc/apk/arch
  fi
fi

rm -rf "$TMP_DIR"
mkdir -p "$TMP_DIR"
# /tmp lives in RAM
trap 'rm -rf "$TMP_DIR"' EXIT

FILES=""
echo "$PLAN" | while IFS='|' read -r pkg url sha; do
  [ -n "$pkg" ] || continue
  out="$TMP_DIR/${pkg}.${EXT}"
  echo "Downloading ${pkg}..."
  download_github_url "$url" "$out"
  verify_sha256 "$out" "$sha"
done

# The loop above ran in a subshell, so rebuild the list here.
for pkg in $(wanted_pkgs); do
  FILES="$FILES $TMP_DIR/${pkg}.${EXT}"
done

GEO_SDK="${RESOLVED_SDK:-$SDK}"
GEO_URLS="$(resolve_geodata "$GEO_SDK" "$RESOLVED_ARCH" || true)"
if [ -n "$GEO_URLS" ]; then
  for gurl in $GEO_URLS; do
    gout="$TMP_DIR/${gurl##*/}"
    echo "Downloading ${gurl##*/}..."
    if download_github_url "$gurl" "$gout"; then
      FILES="$FILES $gout"
    else
      echo "[WARN] geodata download failed; install may fail on v2ray-geoip/geosite."
    fi
  done
else
  echo "[WARN] v2ray-geoip/geosite not found in feed for ${GEO_SDK:-?}/${RESOLVED_ARCH}; relying on device repos."
fi

BTF_URL="$(resolve_btf_url "$GEO_SDK" "$RESOLVED_ARCH" || true)"
if [ -n "$BTF_URL" ]; then
  bout="$TMP_DIR/${BTF_URL##*/}"
  echo "Downloading ${BTF_URL##*/}..."
  if download_github_url "$BTF_URL" "$bout"; then
    FILES="$FILES $bout"
  else
    echo "[WARN] vmlinux-btf download failed; install may fail on the BTF dependency."
  fi
else
  echo "[WARN] vmlinux-btf not found in feed for ${GEO_SDK:-?}/${RESOLVED_ARCH}; install may fail on the BTF dependency."
fi

# Non-fatal: deps may already be cached or reachable.
if [ "$PM" = "opkg" ]; then
  opkg update || echo "[WARN] opkg update failed, dependency resolution may break"
else
  apk update || echo "[WARN] apk update failed, dependency resolution may break"
fi

echo "Installing (core first, then LuCI)..."
_install_rc=0
if [ "$PM" = "opkg" ]; then
  # shellcheck disable=SC2086
  opkg install --force-reinstall $FILES || _install_rc=$?
else
  echo "[WARN] no stable signing key yet, using --allow-untrusted; sha256 is verified above when the manifest provides it."
  # shellcheck disable=SC2086
  apk add --allow-untrusted --force-non-repository $FILES || _install_rc=$?
fi

# opkg/apk can exit 0 without the core (issue #30), or fail on an unrelated conflict
# while the core landed, so judge by the binary.
core_missing=0
case "$DAEDE_CORE" in
  daed|both) [ -x /usr/bin/daed ] || core_missing=1 ;;
esac
case "$DAEDE_CORE" in
  dae|both) [ -x /usr/bin/dae ] || core_missing=1 ;;
esac

if [ "$core_missing" -eq 1 ]; then
  if [ "$_install_rc" -ne 0 ]; then
    echo "[ERROR] Package install failed (exit $_install_rc) and the core binary is missing."
  else
    echo "[ERROR] Install finished but the core binary is missing — a dependency was likely skipped."
  fi
  echo "        Most common cause: unmet dependencies (v2ray-geoip / v2ray-geosite / kmod-*)."
  echo "        Run '$PM update' first, ensure those deps are reachable, then retry."
  exit 1
fi

if [ "$_install_rc" -ne 0 ]; then
  echo "[WARN] '$PM' reported an error (exit $_install_rc) but the core binary is present;"
  echo "       the error likely comes from an unrelated package conflict. Continuing."
fi

echo "Install complete."
echo "[INFO] This one-click installer does not add a persistent package feed."
echo "[INFO] LuCI online upgrades require a configured, signed daede feed."
echo "[INFO] See https://kenzok8.github.io/openwrt-daede/install.html#feed"

ensure_btf "$PM" "$RESOLVED_ARCH" || true
