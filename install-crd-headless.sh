#!/bin/bash
############################################################
#  install-crd-headless.sh
#  تنصيب Google Chrome Remote Desktop (headless) على Render
#  وإدخال الـPIN لتفعيل الـhost.
#
#  الاستخدام:
#    ./install-crd-headless.sh            # يطلب PIN من السطر التالي
#    PIN=123456 ./install-crd-headless.sh # يمرر PIN مسبقاً
#
#  ملاحظة: رابط الـdeb الرسمي (dl.google.com) محظور داخل
#  بعض البيئات المقيدة. هذا السكربت يتحقق من الوصول ويلغّي
#  العملية بخطأ واضح لو كان الرابط محجوباً.
############################################################
set -u

DEB_URL="https://dl.google.com/linux/direct/chrome-remote-desktop-current-amd64.deb"
DEB_FILE="/tmp/chrome-remote-desktop-current-amd64.deb"
LOG="/var/log/chrome-remote-desktop-headless.log"

SUDO=""
[ "$(id -u)" -ne 0 ] && SUDO="sudo"

echo "============================================================"
echo " تنصيب Chrome Remote Desktop (headless)"
echo "============================================================"

# ---------- 1) التحقق من الوصول لمرفق Google ----------
echo "[1/5] التحقق من الوصول إلى dl.google.com ..."
if ! curl -fsS --max-time 20 -o /dev/null "$DEB_URL" 2>/dev/null; then
    echo "!"
    echo "خطأ: رابط الـdeb (dl.google.com) غير متاح في هذه البيئة."
    echo "     (هذه البيئة تحظر المضيفين الخارجيين؛ على Render الحقيقي"
    echo "      تكون الشبكة مفتوحة ويتم التنصيب تلقائياً.)"
    echo "     الحل: قم برفع الـdeb يدوياً ثم نفّذ:"
    echo "       sudo dpkg -i $DEB_FILE"
    exit 1
fi
echo "    -> الرابط متاح."

# ---------- 2) تنظيف أقفال apt (منع wget/apt locked) ----------
echo "[2/5] تنظيف أقفال apt/dpkg ..."
$SUDO rm -f /var/lib/dpkg/lock /var/lib/dpkg/lock-frontend \
          /var/cache/apt/archives/lock /var/lib/apt/lists/lock 2>/dev/null || true
$SUDO dpkg --configure -a >/dev/null 2>&1 || true

# ---------- 3) تحميل وتثبيت الـdeb ----------
echo "[3/5] تحميل وتثبيت الـdeb ..."
curl -fSL --retry 5 --retry-delay 2 -o "$DEB_FILE" "$DEB_URL"
$SUDO apt-get -f install -y >/dev/null 2>&1 || true
$SUDO dpkg -i "$DEB_FILE" || $SUDO apt-get -f install -y

# ---------- 4) الـPIN ----------
PIN="${PIN:-}"
if [ -z "$PIN" ]; then
    read -r -p "أدخل الـPIN (6 أرقام): " PIN
fi
case "$PIN" in
    ""|*[!0-9]*) echo "خطأ: الـPIN يجب أن يكون 6 أرقام."; exit 1 ;;
esac
if [ "${#PIN}" -ne 6 ]; then
    echo "خطأ: الـPIN يجب أن يكون 6 أرقام."; exit 1
fi

# ---------- 5) تفعيل الـhost headless ----------
echo "[4/5] تفعيل الـhost (headless) بالـPIN ..."
$SUDO pkill -f chrome-remote-desktop 2>/dev/null || true
# headless يقرأ الـPIN من stdin
echo "$PIN" | $SUDO chrome-remote-desktop headless >"$LOG" 2>&1 &
sleep 5
if pgrep -f "chrome-remote-desktop headless" >/dev/null; then
    echo "    -> الـhost يعمل (الـlog: $LOG)"
else
    echo "    -> تحقق من الـlog: $LOG"
    tail -5 "$LOG" 2>/dev/null
    exit 1
fi

echo "============================================================"
echo " تم التفعيل بنجاح!"
echo "-----------------------------------------------------------"
echo " افتح من جهازك:  https://remotedesktop.google.com/_/"
echo " اختر جهازاً جديداً وأدخل الـPIN: $PIN"
echo " الـlog: $LOG"
echo " إيقاف الـhost: sudo pkill -f chrome-remote-desktop"
echo "============================================================"
