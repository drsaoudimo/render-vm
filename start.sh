#!/bin/bash
set -euo pipefail

if [[ -z "${JUPYTER_TOKEN:-}" ]]; then
  echo "ERROR: Set JUPYTER_TOKEN in your hosting environment."
  exit 1
fi

PORT="${PORT:-10000}"

# ---- Chrome Remote Desktop (headless host) ----
# الـPIN من متغير البيئة CRD_PIN (يعدّله المستخدم في لوحة Render)،
# وإن لم يُعرّف يُولّد PIN عشوائي ويُسجّله في الـlog.
CRD_PIN="${CRD_PIN:-}"
if [ -z "$CRD_PIN" ]; then
    CRD_PIN="$(shuf -i 100000-999999 -n 1)"
    echo "CRD_PIN not set — generated: ${CRD_PIN} (visible in service logs)"
fi
if command -v chrome-remote-desktop >/dev/null 2>&1; then
    echo "${CRD_PIN}" | chrome-remote-desktop headless \
        > /var/log/chrome-remote-desktop-headless.log 2>&1 &
    echo "Chrome Remote Desktop headless host started (PIN: ${CRD_PIN})"
    echo "Connect via https://remotedesktop.google.com/_/ and enter the PIN."
else
    echo "WARNING: chrome-remote-desktop not installed — skipping headless host."
fi

echo "============================================================"
echo "  DBGAMING JUPYTER - Starting secure notebook workspace"
echo "  Port: ${PORT}"
echo "============================================================"
exec start-notebook.py \
  --ServerApp.ip=0.0.0.0 \
  --ServerApp.port="${PORT}" \
  --ServerApp.root_dir=/home/jovyan/work \
  --ServerApp.allow_remote_access=True \
  --ServerApp.open_browser=False
