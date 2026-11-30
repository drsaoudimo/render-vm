# DB GAMING JUPYTER

Welcome to your browser-based Python workspace.

- **Notebook:** create and run `.ipynb` files.
- **Terminal:** use the JupyterLab Launcher to open a terminal.
- **Python:** Python 3 with NumPy, pandas, Matplotlib, seaborn, SciPy and scikit-learn.
- **Git:** Git is installed in the container.

## Chrome Remote Desktop + XFCE (عند الطلب)

- افتح الواجهة: **`/crd-panel`** (محمية بـ`JUPYTER_TOKEN`).
- أدخل الـPIN (6 أرقام) واضغط **تفعيل / تحديث الـPIN** → يُشغّل الـhost
  (XFCE + Chrome Remote Desktop داخل proot).
- اضغط **اتصال** لفتح `https://remotedesktop.google.com/_/` واختر الجهاز
  وأدخل الـPIN لرؤية شاشة XFCE.
- الـdesktop **لا يُشغّل تلقائياً** (لتجنب استهلاك الذاكرة). لتشغيله تلقائياً
  عند تشغيل الخدمة، عيّن `CRD_AUTOSTART=1` في بيئة Render.
- الـPIN يُولّد تلقائياً في بيئة `CRD_PIN` (يمكن تغييره من لوحة Render).

## Important deployment notes

1. Keep `JUPYTER_TOKEN` secret. Anyone with the token can access your workspace.
2. Render's free service may sleep and its filesystem is ephemeral. Use a paid persistent disk if you need files to survive redeploys/restarts.
3. This is a single-user Jupyter workspace, not a multi-account hosting panel.
4. desktop mode (XFCE + Chrome Remote Desktop) is memory-heavy; if the free
   plan (512MB) is tight, consider upgrading the instance type for desktop use.
