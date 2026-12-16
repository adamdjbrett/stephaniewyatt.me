#!/usr/bin/env bash
set -euo pipefail

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
site=https://stephaniewyatt.me

check_url() {
  local url=$1 expected=$2 actual status
  if actual=$(curl -sS --connect-timeout 5 --max-time 10 -o "$work/body" \
    -w '%{http_code} %{redirect_url}' "$url"); then
    if [[ "$actual" != "$expected" ]]; then
      echo "$url returned $actual (expected $expected)"
      return 1
    fi
  else
    status=$?
    case $status in
      35|60) echo "$url TLS failed (curl $status). Check the certificate for this hostname." ;;
      *) echo "$url could not be reached (curl $status)." ;;
    esac
    return 1
  fi
}

verify() {
  check_url 'https://www.stephaniewyatt.me/about/' "301 $site/about/" || return 1
  check_url "$site/about" '301 https://tcu.academia.edu/StephanieWyatt' || return 1
  check_url "$site/site" '301 https://stephaniewyatt.net/' || return 1
  check_url "$site/home" '301 https://stephaniewyatt.net/' || return 1
  check_url "$site/" '301 https://tcu.academia.edu/StephanieWyatt' || return 1
}

for attempt in {1..12}; do
  if verify; then
    echo "Verified $site and public routing."
    exit 0
  fi
  if (( attempt < 12 )); then sleep 10; fi
done
echo '::error::Public checks failed. Inspect DNS and TLS, then rerun verification without uploading.'
exit 1
