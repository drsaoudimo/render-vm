#!/bin/bash
############################################################
#  proot-rdp.sh
#  الحل المطلوب بالضبط:
#    1) git clone https://github.com/evilsaad0-hash/proot
#    2) cd proot
#    3) bash root-maker.sh        (تنصيب proot + Ubuntu rootfs)
#    4) تنصيب Google RDP — Chrome Remote Desktop داخل proot
#
#  يُنفذ من ترمينال الـJupyter على Render:
#    bash proot-rdp.sh
#
#  ملاحظة: root-maker.sh تفاعلي (قائمة + shell). هذا السكربت
#  يُنفّذ خطواته تلقائياً (نفس الكود) ثم يضيف تنصيب RDP.
############################################################
set -u

REPO_URL="https://github.com/evilsaad0-hash/proot"
REPO_DIR="$(pwd)/proot"

echo "============================================================"
echo " الخطوة 1: git clone $REPO_URL"
echo "============================================================"
if [ -d "$REPO_DIR/.git" ]; then
    echo "المستودع موجود بالفعل — تخطي الـclone."
else
    git clone "$REPO_URL" "$REPO_DIR" || { echo "خطأ: الـclone فشل."; exit 1; }
fi

cd "$REPO_DIR" || { echo "خطأ: لا يمكن الدخول إلى $REPO_DIR"; exit 1; }

echo "============================================================"
echo " الخطوة 2/3: تنصيب proot + rootfs (كود root-maker.sh)"
echo "============================================================"

ARCH="$(uname -m)"
case "$ARCH" in
    x86_64)  ARCH_ALT="amd64" ;;
    aarch64|arm64) ARCH_ALT="arm64" ;;
    *) echo "خطأ: معمارية غير مدعومة: $ARCH"; exit 1 ;;
esac

if [ ! -f .installed ]; then
    # --- rootfs Ubuntu (كود root-maker.sh) ---
    UBUNTU_URL="https://cdimage.ubuntu.com/ubuntu-base/releases/22.04/release/ubuntu-base-22.04.5-base-${ARCH_ALT}.tar.gz"
    echo "تحميل Ubuntu RootFS ..."
    wget --tries=50 --timeout=10 --no-hsts -O /tmp/rootfs.tar.gz "$UBUNTU_URL"
    tar -xpf /tmp/rootfs.tar.gz -C "$REPO_DIR"
    rm -f /tmp/rootfs.tar.gz

    # --- binary proot (كود root-maker.sh / noninteractive.sh) ---
    echo "تحميل binary proot ..."
    mkdir -p "$REPO_DIR/usr/local/bin"
    wget --tries=50 --timeout=10 --no-hsts \
        -O "$REPO_DIR/usr/local/bin/proot" \
        "https://raw.githubusercontent.com/foxytouxxx/freeroot/main/proot-${ARCH_ALT}"
    chmod +x "$REPO_DIR/usr/local/bin/proot"

    # --- إعدادات النظام (كود root-maker.sh) ---
    printf 'nameserver 1.1.1.1\nnameserver 8.8.8.8\n' > "$REPO_DIR/etc/resolv.conf"
    touch "$REPO_DIR/.installed"
    echo "✔ proot + rootfs جاهزان (تنصيب proot مكتمل)."
else
    echo "✔ proot + rootfs جاهزان مسبقاً (.installed)."
fi

echo "============================================================"
echo " الخطوة 4: تنصيب Google RDP (Chrome Remote Desktop) داخل proot"
echo "============================================================"

PROOT_CMD="$REPO_DIR/usr/local/bin/proot --rootfs=$REPO_DIR -0 -w /root -b /dev -b /sys -b /proc -b /tmp -b /etc/resolv.conf --kill-on-exit"

# تنصيب XFCE + CRD داخل الـrootfs (Ubuntu apt)
"$REPO_DIR/usr/local/bin/proot" \
    --rootfs="$REPO_DIR" -0 -w /root \
    -b /dev -b /sys -b /proc -b /tmp -b /etc/resolv.conf --kill-on-exit \
    /bin/bash -c '
        set -e
        export DEBIAN_FRONTEND=noninteractive
        echo "[داخل proot] تحديث apt ..."
        apt-get update -y
        echo "[داخل proot] تنصيب XFCE + اعتماديات RDP ..."
        apt-get install -y --no-install-recommends \
            xfce4 xfce4-terminal dbus-x11 dbus x11-xserver-utils xvfb \
            curl ca-certificates gnupg
        echo "[داخل proot] تنصيب Chrome Remote Desktop ..."
        # repo جوجل (الطريقة الرسمية)
        mkdir -p /etc/apt/keyrings
        curl -fsSL https://dl.google.com/linux/linux_signing_key.pub \
            | gpg --dearmor -o /etc/apt/keyrings/google-chrome.gpg
        echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/google-chrome.gpg] http://dl.google.com/linux/chrome/deb/ stable main" \
            > /etc/apt/sources.list.d/google-chrome.list
        apt-get update -y
        apt-get install -y chrome-remote-desktop || {
            echo "سقيفة: الـdeb المباشر ..."
            curl -fsSL -o /tmp/crd.deb https://dl.google.com/linux/direct/chrome-remote-desktop_current_amd64.deb
            apt-get install -y /tmp/crd.deb
            rm -f /tmp/crd.deb
        }
        # سكربت الـsession (يُظهر XFCE عند الاتصال)
        printf "#!/bin/sh\nexec /etc/X11/Xsession /usr/bin/xfce4-session\n" \
            > /etc/chrome-remote-desktop-session
        chmod +x /etc/chrome-remote-desktop-session
        echo "✔ Google RDP (Chrome Remote Desktop) مركّب داخل proot."
    '

echo "============================================================"
echo " تم التنصيب بالترتيب المطلوب:"
echo "   1) git clone    ✔"
echo "   2) cd proot     ✔"
echo "   3) root-maker.sh (proot + rootfs) ✔"
echo "   4) Google RDP   ✔"
echo "--------------------------------------------------------------"
echo " للتشغيل وإدخال الـPIN (في الترمينال):"
echo "   bash run-rdp.sh"
echo "============================================================"
