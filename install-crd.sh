#!/bin/bash
############################################################
#  install-crd.sh
#  تنصيب Chrome Remote Desktop في ترمينال الـJupyter
#  (بعد تنصيب proot). يُنفذ بعد نشر الخدمة:
#
#    bash install-crd.sh        # أو: install-crd
#
#  يستخدم repo جوجل الرسمي (مع سقيفة الـdeb المباشر).
############################################################
set -u

if [ -x /opt/google/chrome-remote-desktop/chrome-remote-desktop ]; then
    echo "Chrome Remote Desktop مركّب بالفعل — لا حاجة للتنصيب."
    exit 0
fi

echo "============================================================"
echo " تنصيب Chrome Remote Desktop (في الترمينال)"
echo "============================================================"

SUDO="sudo"

# ---------- 1) repo جوجل الرسمي ----------
echo "[1/3] إضافة repo جوجل ..."
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://dl.google.com/linux/linux_signing_key.pub \
    | sudo gpg --dearmor -o /etc/apt/keyrings/google-chrome.gpg
echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/google-chrome.gpg] http://dl.google.com/linux/chrome/deb/ stable main" \
    | sudo tee /etc/apt/sources.list.d/google-chrome.list > /dev/null

echo "[2/3] apt-get update + install chrome-remote-desktop ..."
sudo apt-get update -o Acquire::Retries=5
if ! sudo apt-get install -y --fix-missing chrome-remote-desktop; then
    echo "! فشل التنصيب من repo — المحاولة بالـdeb المباشر ..."
    sudo curl -fsSL --retry 5 --retry-delay 3 \
        -o /tmp/chrome-remote-desktop.deb \
        https://dl.google.com/linux/direct/chrome-remote-desktop_current_amd64.deb
    sudo apt-get install -y --fix-missing /tmp/chrome-remote-desktop.deb
    sudo rm -f /tmp/chrome-remote-desktop.deb
fi

# ---------- 2) إضافة المستخدم إلى المجموعة ----------
echo "[3/3] إضافة المستخدم إلى مجموعة chrome-remote-desktop ..."
sudo usermod -aG chrome-remote-desktop "$(id -un)"

if [ -x /opt/google/chrome-remote-desktop/chrome-remote-desktop ]; then
    echo "============================================================"
    echo " تم تنصيب Chrome Remote Desktop بنجاح."
    echo "--------------------------------------------------------------"
    echo " للتشغيل:  bash run.sh   (ثم أدخل الـPIN)"
    echo "============================================================"
else
    echo "خطأ: التنصيب فشل. تحقق من اتصال dl.google.com وحاول مرة أخرى."
    exit 1
fi
