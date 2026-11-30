#!/bin/bash
############################################################
#  start-remote-desktop.sh
#  تشغيل desktop (XFCE + Chrome Remote Desktop) من ترمينال
#  الـJupyter. الـPIN يُطلب تفاعلياً من الترمينال (لا يُوضع
#  في Docker ولا في متغيرات البيئة إلا إذا عيّنت CRD_PIN).
#
#  الاستخدام في ترمينال الـJupyter:
#    start-remote-desktop
#  (أو: bash /usr/local/bin/start-remote-desktop)
############################################################
set -u

if [ ! -x /usr/local/bin/proot ] || [ ! -d /opt/proot-env ]; then
    echo "خطأ: proot أو rootfs غير موجودين (تحقق من تنصيب الصورة)."
    exit 1
fi

echo "============================================================"
echo " تشغيل Chrome Remote Desktop (XFCE) داخل proot"
echo " أدخل الـPIN (6 أرقام) عند الطلب ..."
echo "============================================================"

exec /usr/local/bin/proot \
    --rootfs=/opt/proot-env \
    -w /home/jovyan \
    -b /usr -b /bin -b /sbin -b /lib -b /lib64 \
    -b /opt -b /var -b /etc -b /home \
    -b /dev -b /sys -b /proc -b /tmp \
    --kill-on-exit \
    /bin/bash /usr/local/bin/start-xfce-remote.sh
