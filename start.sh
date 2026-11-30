#!/bin/bash
set -euo pipefail

if [[ -z "${JUPYTER_TOKEN:-}" ]]; then
  echo "ERROR: Set JUPYTER_TOKEN in your hosting environment."
  exit 1
fi

PORT="${PORT:-10000}"

# ---- Chrome Remote Desktop + XFCE (داخل بيئة proot) ----
# يتم تشغيل desktop عند الطلب فقط (من لوحة /crd-panel عند الضغط على
# "تفعيل/تحديث الـPIN") لتجنب استهلاك الذاكرة. إذا أردت تشغيله تلقائياً
# عند تشغيل الخدمة، عيّن متغير البيئة CRD_AUTOSTART=1 في لوحة Render.
if [ "${CRD_AUTOSTART:-0}" = "1" ] && [ -x /usr/local/bin/proot ] && [ -d /opt/proot-env ]; then
    CRD_PIN="${CRD_PIN:-}"
    [ -z "$CRD_PIN" ] && CRD_PIN="$(shuf -i 100000-999999 -n 1)"
    echo "Starting XFCE + Chrome Remote Desktop inside proot (PIN: ${CRD_PIN})..."
    CRD_PIN="$CRD_PIN" CRD_LOG=/tmp/chrome-remote-desktop-xfce.log \
        /usr/local/bin/proot \
        --rootfs=/opt/proot-env \
        -w /home/jovyan \
        -b /usr -b /bin -b /sbin -b /lib -b /lib64 \
        -b /opt -b /var -b /etc -b /home \
        -b /dev -b /sys -b /proc -b /tmp \
        --kill-on-exit \
        /bin/bash /usr/local/bin/start-xfce-remote.sh \
        > /tmp/crd-xfce-outer.log 2>&1 &
    echo "XFCE + Chrome Remote Desktop (proot) launched."
    echo "Connect via https://remotedesktop.google.com/_/ and enter PIN: ${CRD_PIN}"
else
    echo "Desktop (XFCE + Chrome Remote Desktop) is ON-DEMAND."
    echo "Start it from the web panel: /crd-panel  ->  تفعيل / تحديث الـPIN"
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
