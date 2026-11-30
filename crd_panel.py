# crd_panel.py
# لوحة تحكم ويب لـChrome Remote Desktop داخل بيئة proot.
# يتم تحميلها كـJupyter Server Extension وتُعرض على:
#   <خدمة Render>/crd-panel
# تُدخل الـPIN لتفعيل/تحديث الـhost، وتُظهر حالة الـhost،
# وتوفر زر "اتصال" لفتح واجهة Google الرسمية.

import json
import os
import subprocess

from jupyter_server.base.handlers import JupyterHandler
from jupyter_server.utils import url_path_join
from tornado import web

HOST_NAME = os.environ.get("CRD_HOST_NAME", "render-desktop")
PROOT = "/usr/local/bin/proot"
ROOTFS = "/opt/proot-env"
START_SCRIPT = "/usr/local/bin/start-xfce-remote.sh"
PIN_FILE = "/tmp/crd_panel_pin"
LOG_OUTER = "/tmp/crd-xfce-outer.log"
LOG_HOST = "/tmp/chrome-remote-desktop-xfce.log"


def _proot_cmd():
    return [
        PROOT,
        "--rootfs=" + ROOTFS,
        "-w", "/home/jovyan",
        "-b", "/usr", "-b", "/bin", "-b", "/sbin",
        "-b", "/lib", "-b", "/lib64", "-b", "/opt", "-b", "/var",
        "-b", "/etc", "-b", "/home",
        "-b", "/dev", "-b", "/sys", "-b", "/proc", "-b", "/tmp",
        "--kill-on-exit",
        "/bin/bash", START_SCRIPT,
    ]


def _is_running():
    try:
        out = subprocess.run(
            ["pgrep", "-f", "chrome-remote-desktop/start-host"],
            capture_output=True, text=True, timeout=5,
        )
        return bool(out.stdout.strip())
    except Exception:
        return False


def _read_pin():
    try:
        with open(PIN_FILE) as f:
            return f.read().strip()
    except Exception:
        return ""


def _restart_host(pin):
    """إيقاف أي تشغيل سابق ثم تشغيل الـhost بالـPIN الجديد (مفصولاً)."""
    subprocess.run(["pkill", "-f", "chrome-remote-desktop/start-host"],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        with open(PIN_FILE, "w") as f:
            f.write(pin)
    except Exception:
        pass
    env = dict(os.environ, CRD_PIN=pin, CRD_LOG=LOG_HOST)
    with open(LOG_OUTER, "ab") as log:
        subprocess.Popen(
            _proot_cmd(),
            env=env,
            stdout=log,
            stderr=log,
            stdin=subprocess.DEVNULL,
            start_new_session=True,
        )


HTML = """<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>لوحة تحكم Chrome Remote Desktop</title>
<style>
  :root { --bg:#0f172a; --card:#1e293b; --acc:#38bdf8; --ok:#22c55e; --bad:#ef4444; --txt:#e2e8f0; }
  * { box-sizing: border-box; }
  body { margin:0; font-family: system-ui, "Segoe UI", Tahoma, sans-serif;
         background:var(--bg); color:var(--txt); min-height:100vh;
         display:flex; align-items:center; justify-content:center; padding:20px; }
  .card { background:var(--card); border-radius:16px; padding:32px;
          width:100%; max-width:520px; box-shadow:0 20px 50px rgba(0,0,0,.45); }
  h1 { font-size:20px; margin:0 0 4px; }
  p.sub { color:#94a3b8; margin:0 0 22px; font-size:14px; }
  .badge { display:inline-flex; align-items:center; gap:8px; padding:6px 14px;
           border-radius:999px; font-size:14px; font-weight:600; }
  .badge.on { background:rgba(34,197,94,.15); color:var(--ok); }
  .badge.off { background:rgba(239,68,68,.15); color:var(--bad); }
  .dot { width:10px; height:10px; border-radius:50%; background:currentColor; }
  label { display:block; font-size:14px; margin:20px 0 8px; color:#cbd5e1; }
  input[type=password] { width:100%; padding:12px 14px; border-radius:10px;
           border:1px solid #334155; background:#0b1220; color:var(--txt);
           font-size:18px; letter-spacing:4px; text-align:center; }
  input[type=password]:focus { outline:none; border-color:var(--acc); }
  .row { display:flex; gap:10px; margin-top:18px; }
  button { flex:1; padding:12px; border:none; border-radius:10px; font-size:15px;
           font-weight:600; cursor:pointer; transition:.15s; }
  button.primary { background:var(--acc); color:#082f49; }
  button.primary:hover { filter:brightness(1.1); }
  button.ghost { background:#334155; color:var(--txt); }
  button.ghost:hover { background:#3f4d63; }
  .msg { margin-top:14px; font-size:14px; min-height:20px; }
  .msg.ok { color:var(--ok); } .msg.err { color:var(--bad); }
  .note { margin-top:22px; font-size:12.5px; color:#94a3b8; line-height:1.7;
          background:rgba(56,189,248,.08); border:1px solid rgba(56,189,248,.2);
          padding:12px 14px; border-radius:10px; }
  a.connect { display:block; text-align:center; margin-top:14px; padding:12px;
              background:linear-gradient(135deg,#38bdf8,#818cf8); color:#0b1220;
              border-radius:10px; font-weight:700; text-decoration:none; }
</style>
</head>
<body>
  <div class="card">
    <h1>لوحة تحكم Chrome Remote Desktop</h1>
    <p class="sub">بيئة XFCE عبر proot — أدخل الـPIN لتفعيل الخادم أو تحديثه</p>

    <span id="badge" class="badge off"><span class="dot"></span><span id="badgeTxt">جارٍ التحقق…</span></span>

    <label for="pin">الـPIN (6 أرقام)</label>
    <input id="pin" type="password" inputmode="numeric" maxlength="6"
           placeholder="••••••" autocomplete="off">

    <div class="row">
      <button class="primary" onclick="setPin()">تفعيل / تحديث الـPIN</button>
      <button class="ghost" onclick="stopHost()">إيقاف الخادم</button>
    </div>

    <div id="msg" class="msg"></div>

    <a class="connect" href="https://remotedesktop.google.com/_/" target="_blank" rel="noopener">
      اتصال — فتح واجهة Google الرسمية ↗
    </a>

    <div class="note">
      • الـPIN الذي تدخله يُرسل إلى الخادم ليُشغّل/يُجدّد جلسة Chrome Remote Desktop.<br>
      • بعد الضغط على <b>اتصال</b>، اختر الجهاز وأدخل الـPIN نفسه في واجهة جوجل.<br>
      • الحالة تُحدَّث تلقائياً؛ الـlog: <code>/tmp/chrome-remote-desktop-xfce.log</code>
    </div>
  </div>

<script>
  const badge = document.getElementById('badge');
  const badgeTxt = document.getElementById('badgeTxt');
  const msg = document.getElementById('msg');

  function setBadge(running) {
    badge.className = 'badge ' + (running ? 'on' : 'off');
    badgeTxt.textContent = running ? 'الخادم يعمل' : 'الخادم متوقف';
  }

  async function refresh() {
    try {
      const r = await fetch('api/status', { headers: { 'Accept': 'application/json' } });
      const d = await r.json();
      setBadge(d.running);
    } catch (e) { setBadge(false); }
  }

  function show(text, ok) {
    msg.textContent = text;
    msg.className = 'msg ' + (ok ? 'ok' : 'err');
  }

  async function setPin() {
    const pin = document.getElementById('pin').value.trim();
    if (!/^\\d{6}$/.test(pin)) { show('الـPIN يجب أن يكون 6 أرقام.', false); return; }
    show('جارٍ تفعيل الخادم بالـPIN…', true);
    try {
      const r = await fetch('api/pin', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ pin: pin })
      });
      const d = await r.json();
      if (d.ok) { show('تم تفعيل الـhost بالـPIN الجديد.', true); refresh(); }
      else { show(d.error || 'فشل التفعيل.', false); }
    } catch (e) { show('فشل الاتصال بالخادم.', false); }
  }

  async function stopHost() {
    try {
      await fetch('api/stop', { method: 'POST' });
      show('تم إيقاف الخادم.', true);
      refresh();
    } catch (e) { show('فشل الإيقاف.', false); }
  }

  refresh();
  setInterval(refresh, 5000);
</script>
</body>
</html>
"""


class CRDPanelHandler(JupyterHandler):
    def get(self):
        self.set_header("Content-Type", "text/html; charset=utf-8")
        self.write(HTML)


class CRDStatusHandler(JupyterHandler):
    def get(self):
        self.finish(json.dumps({
            "running": _is_running(),
            "host": HOST_NAME,
            "pin_set": bool(_read_pin()),
        }))


class CRDPinHandler(JupyterHandler):
    def post(self):
        try:
            data = json.loads(self.get_body() or "{}")
        except Exception:
            data = {}
        pin = str(data.get("pin", "")).strip()
        if not (len(pin) == 6 and pin.isdigit()):
            self.set_status(400)
            self.finish(json.dumps({"ok": False, "error": "الـPIN يجب أن يكون 6 أرقام."}))
            return
        _restart_host(pin)
        self.finish(json.dumps({"ok": True, "pin": pin}))


class CRDStopHandler(JupyterHandler):
    def post(self):
        subprocess.run(["pkill", "-f", "chrome-remote-desktop/start-host"],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        self.finish(json.dumps({"ok": True}))


def _load_jupyter_server_extension(server_app):
    web_app = server_app.web_app
    host_pattern = ".*$"
    base = url_path_join(server_app.base_url, "crd-panel")
    web_app.add_handlers(
        host_pattern,
        [
            (base, CRDPanelHandler),
            (base + r"/api/status", CRDStatusHandler),
            (base + r"/api/pin", CRDPinHandler),
            (base + r"/api/stop", CRDStopHandler),
        ],
    )
