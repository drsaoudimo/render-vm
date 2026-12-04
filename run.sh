#!/bin/bash
############################################################
#  run.sh
#  نقطة الدخول الوحيدة لتشغيل desktop (XFCE + Chrome Remote
#  Desktop) داخل بيئة proot.
#
#  تُنفذ من ترمينال الـJupyter على Render:
#    bash run.sh        (أو: run)
#
#  الـPIN يُطلب تفاعلياً من الترمينال (لا يُوضع في Docker).
############################################################
set -u

PROOT="/usr/local/bin/proot"
ROOTFS="/opt/proot-env"
START="/usr/local/bin/start-xfce-remote.sh"

if [ ! -x "$PROOT" ]; then
    echo "خطأ: proot غير مركّب ($PROOT)."
    echo "      في صورة Render يُركّب تلقائياً — أعد نشر الخدمة."
    exit 1
fi
if [ ! -d "$ROOTFS" ]; then
    echo "خطأ: rootfs غير موجود ($ROOTFS)."
    exit 1
fi
if [ ! -x "$START" ]; then
    echo "خطأ: سكربت التشغيل غير موجود ($START)."
    exit 1
fi

# ---------- التحقق من Chrome Remote Desktop (ينصب في الترمينال) ----------
if [ ! -x /opt/google/chrome-remote-desktop/chrome-remote-desktop ]; then
    echo "Chrome Remote Desktop غير مركّب — تنصيبه الآن في الترمينال ..."
    sudo bash /usr/local/bin/install-crd.sh || {
        echo "خطأ: تنصيب Chrome Remote Desktop فشل."
        exit 1
    }
fi

echo "============================================================"
echo " تشغيل desktop: XFCE + Chrome Remote Desktop (داخل proot)"
echo " أدخل الـPIN (6 أرقام) عند الطلب ..."
echo "============================================================"

exec "$PROOT" \
    --rootfs="$ROOTFS" \
    -w /home/jovyan \
    -b /usr -b /bin -b /sbin -b /lib -b /lib64 \
    -b /opt -b /var -b /etc -b /home \
    -b /dev -b /sys -b /proc -b /tmp \
    --kill-on-exit \
    /bin/bash "$START"
