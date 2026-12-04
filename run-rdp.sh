#!/bin/bash
############################################################
#  run-rdp.sh
#  تفعيل Google RDP (Chrome Remote Desktop) داخل بيئة proot
#  ويطلب الـPIN تفاعلياً من الترمينال.
#
#  الاستخدام (بعد proot-rdp.sh، من نفس المجلد):
#    bash run-rdp.sh
############################################################
set -u

ROOTFS_DIR="$(cd "$(dirname "$0")" && pwd)"
PROOT="$ROOTFS_DIR/usr/local/bin/proot"

if [ ! -x "$PROOT" ]; then
    echo "خطأ: proot غير موجود ($PROOT). نفّذ أولاً: bash proot-rdp.sh"
    exit 1
fi
if [ ! -x "$ROOTFS_DIR/.installed" ]; then
    echo "خطأ: rootfs غير جاهز. نفّذ أولاً: bash proot-rdp.sh"
    exit 1
fi

PIN="${CRD_PIN:-}"
if [ -z "$PIN" ]; then
    read -r -p "أدخل الـPIN (6 أرقام): " PIN
fi
case "$PIN" in
    ""|*[!0-9]*) echo "خطأ: الـPIN يجب أن يكون 6 أرقام."; exit 1 ;;
esac
[ "${#PIN}" -ne 6 ] && { echo "خطأ: الـPIN يجب أن يكون 6 أرقام."; exit 1; }

HOST_NAME="${CRD_HOST_NAME:-render-desktop}"
LOG="/tmp/chrome-remote-desktop-xfce.log"

echo "============================================================"
echo " تفعيل Google RDP (Chrome Remote Desktop) داخل proot"
echo " الـhost: ${HOST_NAME}   الـPIN: ${PIN}"
echo " الـlog: ${LOG}"
echo "============================================================"

pkill -f "start-host" 2>/dev/null || true
sleep 1

"$PROOT" \
    --rootfs="$ROOTFS_DIR" -0 -w /root \
    -b /dev -b /sys -b /proc -b /tmp -b /etc/resolv.conf --kill-on-exit \
    /opt/google/chrome-remote-desktop/start-host \
    --pin="$PIN" --name="$HOST_NAME" >"$LOG" 2>&1 &
HOST_PID=$!

sleep 3
if kill -0 "$HOST_PID" 2>/dev/null; then
    echo "✔ الـhost يعمل داخل proot (PID ${HOST_PID})."
else
    echo "خطأ: الـhost لم يشتغل — تحقق من الـlog:"
    tail -10 "$LOG" 2>/dev/null
    exit 1
fi

echo "-----------------------------------------------------------"
echo " افتح من جهازك:  https://remotedesktop.google.com/_/"
echo " اختر جهازاً جديداً وأدخل الـPIN: ${PIN}"
echo "-----------------------------------------------------------"
echo " إيقاف الـhost:  pkill -f start-host"

wait "$HOST_PID"
