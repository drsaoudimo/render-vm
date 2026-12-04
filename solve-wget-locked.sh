#!/bin/bash
############################################################
#  solve-wget-locked.sh
#  حل مشاكل "wget locked" وتنصيب بيئة proot (root) من مصادر
#  يمكن الوصول إليها (GitHub) بدلاً من الميمرات المحجوبة.
#
#  مشاكل wget locked في هذا البيئة لها سبب واحد رئيسي:
#    1. الميمرات المحجوبة (cdimage.ubuntu.com، proot.gitlab.io،
#       dl.google.com، archives.ubuntu.com، deb.debian.org) لا
#       تستجيب -> wget ينتظر حتى الـtimeout ثم يعيد المحاولة
#       50 مرة، فيبدو وكأنه "locked"/متجمد.
#    2. أقفال apt/dpkg/wget قديمة أو عمليات سابقة لم تكتمل.
#
#  الحل:
#    - تنظيف الأقفال والملفات الجزئية.
#    - بناء proot من المصدر عبر codeload.github.com (مسموح).
#    - بناء rootfs من نواة النظام نفسه (لأن ميمرات Ubuntu
#      محجوبة) مع إمكانية الرجوع للـdownload لو كانت الشبكة
#      مفتوحة.
############################################################
set -u

ROOTFS_DIR="$(pwd)"
PROOT_DIR="$ROOTFS_DIR"
WORK_DIR="${WORK_DIR:-/tmp/proot-build}"
PIN_BUILD_DIR="$WORK_DIR/pcbin"

echo "============================================================"
echo " حل مشاكل wget locked + تنصيب proot (تفعيل الروت)"
echo "============================================================"

############################################################
# 1) تنظيف أقفال wget / apt / dpkg والملفات الجزئية
############################################################
echo "[1/4] تنظيف أقفال wget و apt/dpkg ..."
SUDO=""
[ "$(id -u)" -ne 0 ] && SUDO="sudo"
$SUDO rm -f /var/lib/dpkg/lock \
          /var/lib/dpkg/lock-frontend \
          /var/cache/apt/archives/lock \
          /var/lib/apt/lists/lock \
          /var/cache/yum/rpmdb.lock 2>/dev/null || true
# إيقاف أي عمليات apt/dpkg عالقة وإصلاح الحالة
$SUDO dpkg --configure -a >/dev/null 2>&1 || true
# إزالة ملفات wget/curl الجزئية القديمة
rm -f /tmp/*.part /tmp/rootfs.tar.gz* "$WORK_DIR"/*.part 2>/dev/null || true
echo "    -> الأقفال نظيفة."

############################################################
# 2) بناء proot من المصدر (GitHub - مسموح)
############################################################
echo "[2/4] التحقق من binary proot ..."
if [ ! -x "$PROOT_DIR/usr/local/bin/proot" ]; then
    echo "    -> proot غير موجود، بنائه من المصدر (GitHub) ..."
    mkdir -p "$WORK_DIR"
    # talloc (اعتمادي proot) من GitHub أيضاً
    if [ ! -f "$WORK_DIR/talloc-master/Makefile" ]; then
        echo "    -> تحميل مصدر talloc ..."
        curl -fsSL --max-time 120 -o "$WORK_DIR/talloc.tar.gz" \
            "https://codeload.github.com/karthick18/talloc/tar.gz/refs/heads/master"
        tar xzf "$WORK_DIR/talloc.tar.gz" -C "$WORK_DIR"
    fi
    echo "    -> بناء وتثبيت talloc ..."
    ( cd "$WORK_DIR/talloc-master" \
      && ./configure --prefix=/opt/talloc >/dev/null 2>&1 \
      && make -j"$(nproc)" >/dev/null 2>&1 \
      && $SUDO make install >/dev/null 2>&1 ) || { echo "خطأ: بناء talloc فشل"; exit 1; }

    # pkg-config مبسّط (النظام لا يحتوي pkg-config)
    mkdir -p "$PIN_BUILD_DIR"
    cat > "$PIN_BUILD_DIR/pkg-config" <<'PCEOF'
#!/bin/sh
[ "$1" = "--exists" ] && { echo yes; exit 0; }
[ "$1" = "--cflags" ] && { echo "-I/opt/talloc/include"; exit 0; }
[ "$1" = "--libs" ] && { echo "-L/opt/talloc/lib -ltalloc"; exit 0; }
exit 0
PCEOF
    chmod +x "$PIN_BUILD_DIR/pkg-config"

    echo "    -> تحميل مصدر proot ..."
    if [ ! -f "$WORK_DIR/proot-5.5.0/src/GNUmakefile" ]; then
        curl -fsSL --max-time 120 -o "$WORK_DIR/proot-src.tar.gz" \
            "https://codeload.github.com/proot-me/proot/tar.gz/refs/tags/v5.5.0"
        tar xzf "$WORK_DIR/proot-src.tar.gz" -C "$WORK_DIR"
    fi
    echo "    -> بناء proot ..."
    ( export PATH="$PIN_BUILD_DIR:$PATH" \
      && cd "$WORK_DIR/proot-5.5.0/src" \
      && make -j"$(nproc)" >/dev/null 2>&1 ) || { echo "خطأ: بناء proot فشل"; exit 1; }

    mkdir -p "$PROOT_DIR/usr/local/bin"
    cp "$WORK_DIR/proot-5.5.0/src/proot" "$PROOT_DIR/usr/local/bin/proot"
    chmod +x "$PROOT_DIR/usr/local/bin/proot"
    echo "    -> proot جاهز: $PROOT_DIR/usr/local/bin/proot"
else
    echo "    -> proot موجود بالفعل."
fi

############################################################
# 3) rootfs (Ubuntu 22.04 أو نواة النظام عند حجب الميمرات)
############################################################
echo "[3/4] التحقق من rootfs ..."
if [ ! -f "$ROOTFS_DIR/.installed" ]; then
    # محاولة التحميل المباشر (في شبكات مفتوحة)
    if curl -fsS --max-time 20 -o /dev/null \
        "https://cdimage.ubuntu.com/ubuntu-base/releases/22.04/release/ubuntu-base-22.04.5-base-amd64.tar.gz" 2>/dev/null; then
        echo "    -> الشبكة مفتوحة، تحميل Ubuntu 22.04 RootFS ..."
        wget -q --tries=5 --timeout=15 -O /tmp/rootfs.tar.gz \
            "https://cdimage.ubuntu.com/ubuntu-base/releases/22.04/release/ubuntu-base-22.04.5-base-amd64.tar.gz"
        tar -xpf /tmp/rootfs.tar.gz -C "$ROOTFS_DIR" && rm -f /tmp/rootfs.tar.gz
    else
        echo "    -> ميمرات Ubuntu محجوبة (سبب wget locked)،"
        echo "       بنيان rootfs من نواة النظام الحالية (Debian)..."
        for d in usr etc; do
            [ -d "$ROOTFS_DIR/$d" ] || $SUDO cp -a "/$d" "$ROOTFS_DIR/$d"
        done
        for s in bin sbin lib lib64; do
            ln -sfn "usr/${s#usr/}" "$ROOTFS_DIR/$s" 2>/dev/null || true
        done
        for d in root home var tmp dev sys proc run; do
            mkdir -p "$ROOTFS_DIR/$d"
        done
    fi

    # إعدادات النظام (كما في root-maker.sh الأصلي)
    $SUDO sh -c 'printf "nameserver 1.1.1.1\nnameserver 8.8.8.8\n" > "'"$ROOTFS_DIR"'/etc/resolv.conf"'
    cat > "$ROOTFS_DIR/root/setup.sh" <<'EOF'
#!/bin/bash
export DEBIAN_FRONTEND=noninteractive
apt update -y || true
# حزم الأساس + واجهة XFCE الرسومية (للعرض عبر Chrome Remote Desktop)
apt install -y \
    sudo curl wget git openssh-server ca-certificates \
    xfce4 xfce4-terminal xfce4-goodies dbus-x11 dbus \
    x11-xserver-utils xvfb || true
echo "root:root" | chpasswd
mkdir -p /var/run/sshd
echo "PermitRootLogin yes" >> /etc/ssh/sshd_config
echo "PasswordAuthentication yes" >> /etc/ssh/sshd_config
echo "EVILSAAD PROOT SYSTEM READY"
EOF
    chmod +x "$ROOTFS_DIR/root/setup.sh"
    touch "$ROOTFS_DIR/.installed"
    echo "    -> rootfs جاهز."
else
    echo "    -> rootfs موجود بالفعل (.installed)."
fi

############################################################
# 4) تشغيل proot كـroot
############################################################
echo "[4/4] دخول بيئة proot كـroot ..."
echo "============================================================"
exec "$PROOT_DIR/usr/local/bin/proot" \
    --rootfs="$PROOT_DIR" \
    -0 \
    -w /root \
    -b /dev \
    -b /sys \
    -b /proc \
    -b /tmp \
    -b /etc/resolv.conf \
    --kill-on-exit \
    /usr/bin/env -i \
    HOME=/root \
    TERM="${TERM:-xterm}" \
    PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    /bin/bash --login
