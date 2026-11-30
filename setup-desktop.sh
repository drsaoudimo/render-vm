#!/bin/bash
############################################################
#  setup-desktop.sh
#  تنصيب desktop بالترتيب المطلوب:
#   1) proot (يُمنح صلاحيات root)
#   2) Google RDP — Chrome Remote Desktop
#
#  يُنفذ من ترمينال الـJupyter على Render:
#    bash setup-desktop.sh
############################################################
set -u

echo "============================================================"
echo " الخطوة 1/2: تنصيب/تجهيز proot (صلاحيات root)"
echo "============================================================"

PROOT="/usr/local/bin/proot"
ROOTFS="/opt/proot-env"

if [ ! -x "$PROOT" ]; then
    echo "proot غير موجود — بنائه من المصدر (GitHub) ..."
    # في بيئة غير Docker: استخدم solve-wget-locked.sh الكامل
    if [ -x /home/user/render-vm/proot/usr/local/bin/proot ]; then
        cp /home/user/render-vm/proot/usr/local/bin/proot "$PROOT"
    fi
    if [ ! -x "$PROOT" ]; then
        echo "خطأ: تجهيز proot فشل. في صورة Render يُركّب تلقائياً — أعد نشر الخدمة."
        exit 1
    fi
fi
chmod +x "$PROOT" 2>/dev/null || true

if [ ! -d "$ROOTFS" ]; then
    mkdir -p "$ROOTFS"/root "$ROOTFS"/home "$ROOTFS"/tmp "$ROOTFS"/run
fi

echo "proot جاهز: $PROOT"
echo "rootfs جاهز: $ROOTFS"
echo "للدخول إلى بيئة root:  proot-shell"
echo ""
echo "✔ الخطوة 1/2 مكتملة — proot يمنح صلاحيات root."

echo "============================================================"
echo " الخطوة 2/2: تنصيب Google RDP — Chrome Remote Desktop"
echo "============================================================"

if [ ! -x /usr/local/bin/install-crd ]; then
    echo "خطأ: install-crd.sh غير موجود في الصورة."
    exit 1
fi

sudo bash /usr/local/bin/install-crd.sh || {
    echo "خطأ: تنصيب Chrome Remote Desktop فشل."
    exit 1
}

echo ""
echo "============================================================"
echo " تم التنصيب بالترتيب المطلوب:"
echo "   1) proot (root)   ✔"
echo "   2) Google RDP     ✔"
echo "--------------------------------------------------------------"
echo " للتشغيل وإدخال الـPIN:   run"
echo "============================================================"
