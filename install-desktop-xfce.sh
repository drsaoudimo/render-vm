#!/bin/bash
############################################################
#  install-desktop-xfce.sh
#  تنصيب XFCE + Xvfb + dbus + Chrome Remote Desktop
#  داخل بيئة proot (يتم تشغيله داخل الـproot على Render،
#  حيث الميمرات مفتوحة).
#
#  الاستخدام (بعد الدخول إلى proot عبر solve-wget-locked.sh):
#    bash install-desktop-xfce.sh
############################################################
set -u

export DEBIAN_FRONTEND=noninteractive

echo "============================================================"
echo " تنصيب XFCE + Chrome Remote Desktop (داخل proot)"
echo "============================================================"

# ---------- 1) تنظيف أقفال apt (منع wget/apt locked) ----------
echo "[1/4] تنظيف أقفال apt/dpkg ..."
rm -f /var/lib/dpkg/lock /var/lib/dpkg/lock-frontend \
      /var/cache/apt/archives/lock /var/lib/apt/lists/lock 2>/dev/null || true
dpkg --configure -a >/dev/null 2>&1 || true

# ---------- 2) XFCE + X server + dbus ----------
echo "[2/4] تنصيب XFCE و Xvfb و dbus ..."
apt-get update -y
apt-get install -y \
    xfce4 \
    xfce4-terminal \
    xfce4-goodies \
    dbus-x11 \
    dbus \
    x11-xserver-utils \
    xvfb

# ---------- 3) Chrome Remote Desktop ----------
echo "[3/4] تنصيب Chrome Remote Desktop ..."
DEB_URL="https://dl.google.com/linux/direct/chrome-remote-desktop-current-amd64.deb"
DEB_FILE="/tmp/chrome-remote-desktop-current-amd64.deb"
if curl -fsS --max-time 20 -o /dev/null "$DEB_URL" 2>/dev/null; then
    curl -fSL --retry 5 --retry-delay 2 -o "$DEB_FILE" "$DEB_URL"
    apt-get -f install -y >/dev/null 2>&1 || true
    dpkg -i "$DEB_FILE" || apt-get -f install -y
    rm -f "$DEB_FILE"
else
    echo "! خطأ: dl.google.com غير متاح في هذه البيئة."
    echo "   على Render (الشبكة مفتوحة) يتم التنصيب تلقائياً."
    exit 1
fi

# ---------- 4) سكربت الـsession (ما يشتغله CRD عند الاتصال) ----------
echo "[4/4] إعداد سكربت الـsession لـXFCE ..."
cat > /etc/chrome-remote-desktop-session <<'EOF'
#!/bin/sh
exec /etc/X11/Xsession /usr/bin/xfce4-session
EOF
chmod +x /etc/chrome-remote-desktop-session

echo "============================================================"
echo " تم تنصيب XFCE + Chrome Remote Desktop داخل proot."
echo "--------------------------------------------------------------"
echo " للتشغيل:  bash start-xfce-remote.sh"
echo "============================================================"
