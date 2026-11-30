#!/bin/bash
############################################################
#  proot-shell.sh
#  الدخول إلى shell بيئة proot مباشرة من ترمينال الـJupyter
#  (كما في root-maker.sh — تفعيل الروت داخل proot).
#
#  الاستخدام:
#    proot-shell        # أو: bash proot-shell.sh
############################################################
set -u

PROOT="/usr/local/bin/proot"
ROOTFS="/opt/proot-env"

if [ ! -x "$PROOT" ]; then
    echo "خطأ: proot غير مركّب ($PROOT)."
    exit 1
fi
if [ ! -d "$ROOTFS" ]; then
    echo "خطأ: rootfs غير موجود ($ROOTFS)."
    exit 1
fi

echo "الدخول إلى بيئة proot (rootfs: $ROOTFS) ..."
exec "$PROOT" \
    --rootfs="$ROOTFS" \
    -w /home/jovyan \
    -b /usr -b /bin -b /sbin -b /lib -b /lib64 \
    -b /opt -b /var -b /etc -b /home \
    -b /dev -b /sys -b /proc -b /tmp \
    --kill-on-exit \
    /bin/bash
