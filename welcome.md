# DB GAMING JUPYTER

Welcome to your browser-based Python workspace.

- **Notebook:** create and run `.ipynb` files.
- **Terminal:** use the JupyterLab Launcher to open a terminal.
- **Python:** Python 3 with NumPy, pandas, Matplotlib, seaborn, SciPy and scikit-learn.
- **Git:** Git is installed in the container.

## الأوامر المطلوبة (proot ثم Google RDP)

الأوامر الأصلية المطلوبة:

```bash
git clone https://github.com/evilsaad0-hash/proot
cd proot
bash root-maker.sh      # ينصب proot + Ubuntu rootfs (يُفعّل الروت)
```

### الحل المدمج (ينفذ كل شيء بالترتيب + RDP)

بدل تشغيل `root-maker.sh` يدوياً (تفاعلي)، يُنفّذ السكربت نفس الخطوات
تلقائياً ثم يضيف **Google RDP (Chrome Remote Desktop)** داخل proot:

```bash
proot-rdp        # 1) git clone  2) cd proot  3) root-maker.sh  4) Google RDP
```

ثم للتشغيل وإدخال الـPIN:

```bash
run-rdp          # يُشغّل RDP داخل proot ويطلب الـPIN (6 أرقام)
```

ثم افتح `https://remotedesktop.google.com/_/` من جهازك، اختر الجهاز
وأدخل الـPIN لترى شاشة XFCE.

## Chrome Remote Desktop + XFCE (الـPIN من ترمينال الـJupyter)

- **الـPIN لا يُوضع في Docker** — تُدخله تفاعلياً في الترمينال.
- **Chrome Remote Desktop يُنصَب في الترمينال** (ليس في الـDocker build).

### الوصفة البديلة (الترتيب: proot أولاً، ثم Google RDP):
1. افتح **ترمينال** في JupyterLab
2. نفذ السكربت الذي ينفذ الترتيب بدلًا عنك:

   ```bash
   setup-desktop      # 1) proot (root)  →  2) Google RDP (Chrome Remote Desktop)
   ```

3. نفذ:

   ```bash
   run                # تشغيل desktop — سيطلب الـPIN (6 أرقام)
   ```

4. أدخل الـPIN → افتح `https://remotedesktop.google.com/_/` من جهازك،
   اختر الجهاز وأدخل الـPIN نفسه لرؤية شاشة XFCE.

(يمكن فصل الخطوتين: `proot-shell` للدخول إلى proot، ثم `install-crd` لتنصيب RDP،
ثم `run` للتشغيل.)

(يمكن أيضاً استخدام الواجهة `/crd-panel` بعد التنصيب — لكن الـPIN يبقى
تدخلاً يدوياً.)

## رابط الـcode على GitHub

- المستودع: **https://github.com/drsaoudimo/render-vm**
- الفرع: `arena/a2920148-render-vm`
- السكربتات الأساسية:
  - `proot-rdp.sh` — **الحل المطلوب**: clone + root-maker.sh + Google RDP
  - `run-rdp.sh` — تشغيل Google RDP داخل proot مع الـPIN
  - `proot-shell.sh` — **الدخول إلى shell بيئة proot** (تفعيل الروت)
  - `run.sh` — تشغيل desktop (XFCE + CRD) من الترمينال
  - `install-crd.sh` — تنصيب Chrome Remote Desktop في الترمينال
  - `start-xfce-remote.sh` — تفعيل الـhost بالـPIN داخل proot
  - `install-desktop-xfce.sh` — تنصيب XFCE + CRD (عند الحاجة)
  - `crd_panel.py` — لوحة التحكم الويب (اختياري)
  - `solve-wget-locked.sh` — حل مشاكل wget + proot/rootfs

### دخول بيئة proot
```bash
proot-shell
```
يُدخلك إلى shell داخل rootfs الـproot (يحتوي على XFCE وكل الأدوات).
للخروج: `exit`.

## Important deployment notes

1. Keep `JUPYTER_TOKEN` secret. Anyone with the token can access your workspace.
2. Render's free service may sleep and its filesystem is ephemeral. Use a paid persistent disk if you need files to survive redeploys/restarts.
3. This is a single-user Jupyter workspace, not a multi-account hosting panel.
4. desktop mode (XFCE + Chrome Remote Desktop) is memory-heavy; if the free
   plan (512MB) is tight, consider upgrading the instance type for desktop use.
