#!/bin/bash
############################################################
#  start-xfce-remote.sh
#  تفعيل Chrome Remote Desktop (مع XFCE) داخل proot.
#  يتم تشغيله داخل الـproot (على Render) — يشغّل الـhost
#  headless مع الـPIN، وعند الاتصال يُظهر بيئة XFCE.
#
#  الـPIN يُؤخذ من متغير البيئة CRD_PIN (من لوحة Render)،
#  وإن لم يُعرّف يُطلب من السطر التالي.
############################################################
set -u

LOG="${CRD_LOG:-/var/log/chrome-remote-desktop-xfce.log}"
HOST_NAME="${CRD_HOST_NAME:-render-desktop}"

PIN="${CRD_PIN:-}"
if [ -z "$PIN" ]; then
    read -r -p "أدخل الـPIN (6 أرقام): " PIN
fi
case "$PIN" in
    ""|*[!0-9]*) echo "خطأ: الـPIN يجب أن يكون 6 أرقام."; exit 1 ;;
esac
[ "${#PIN}" -ne 6 ] && { echo "خطأ: الـPIN يجب أن يكون 6 أرقام."; exit 1; }

START_HOST="/opt/google/chrome-remote-desktop/start-host"
if [ ! -x "$START_HOST" ]; then
    echo "خطأ: سكربت الـhost غير موجود: $START_HOST"
    echo "      نفّذ أولاً: bash install-desktop-xfce.sh"
    exit 1
fi

echo "============================================================"
echo " تفعيل Chrome Remote Desktop (XFCE)"
echo " الـhost: ${HOST_NAME}   الـPIN: ${PIN}"
echo " الـlog: ${LOG}"
echo "============================================================"

# إيقاف أي تشغيل سابق
pkill -f "start-host" 2>/dev/null || true
sleep 1

# تشغيل الـhost headless (يبدأ شاشة افتراضية ويُشغّل XFCE
# عبر /etc/chrome-remote-desktop-session عند الاتصال)
"$START_HOST" --pin="$PIN" --name="$HOST_NAME" >"$LOG" 2>&1 &
HOST_PID=$!

sleep 3
if kill -0 "$HOST_PID" 2>/dev/null; then
    echo "الـhost يعمل (PID ${HOST_PID})."
else
    echo "خطأ: الـhost لم يشتغل — تحقق من الـlog:"
    tail -10 "$LOG" 2>/dev/null
    exit 1
fi

echo "-----------------------------------------------------------"
echo " افتح من جهازك:  https://remotedesktop.google.com/_/"
echo " اختر جهازاً جديداً، أدخل الـPIN: ${PIN}"
echo "-----------------------------------------------------------"
echo " إيقاف الـhost:  pkill -f start-host"

# إبقاء السكربت حياً لحماية الـhost
wait "$HOST_PID"
