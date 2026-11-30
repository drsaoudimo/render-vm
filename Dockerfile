FROM quay.io/jupyter/base-notebook:python-3.12

USER root
# تجنب build-essential (غير مطلوب — proot يُحمّل كـbinary) وإضافة
# صلابة لـapt: إعادة محاولات للمرايا + --fix-missing.
RUN for i in 1 2 3; do \
      apt-get update -o Acquire::Retries=5 && break || sleep 5; \
    done \
    && apt-get install -y --no-install-recommends --fix-missing \
    git curl wget unzip nano vim-tiny zip ca-certificates sudo gnupg \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# ---- XFCE desktop + X server + dbus (للعرض عبر Chrome Remote Desktop) ----
RUN for i in 1 2 3; do \
      apt-get update -o Acquire::Retries=5 && break || sleep 5; \
    done \
    && apt-get install -y --no-install-recommends --fix-missing \
    xfce4 xfce4-terminal xfce4-goodies dbus-x11 dbus \
    x11-xserver-utils xvfb \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# ---- Chrome Remote Desktop (headless host) — مركّب وقت البناء على Render ----
# (الرابط الرسمي: chrome-remote-desktop_current_amd64.deb — بشرطة سفلية)
# apt-get install للـdeb مباشرةً يحل الاعتماديات تلقائياً (أفضل من dpkg -i).
# سقيفة: repo جوجل الرسمي لو فشل التحميل المباشر.
RUN for i in 1 2 3; do \
      apt-get update -o Acquire::Retries=5 && break || sleep 5; \
    done \
    && apt-get -f install -y --fix-missing \
    && ( \
        curl -fsSL --retry 5 --retry-delay 3 -o /tmp/chrome-remote-desktop.deb \
          https://dl.google.com/linux/direct/chrome-remote-desktop_current_amd64.deb \
        && apt-get install -y --fix-missing /tmp/chrome-remote-desktop.deb \
       ) || { \
        echo "Direct .deb failed — using Google apt repository fallback..."; \
        mkdir -p /etc/apt/keyrings; \
        curl -fsSL https://dl.google.com/linux/linux_signing_key.pub \
          | gpg --dearmor -o /etc/apt/keyrings/google-chrome.gpg; \
        echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/google-chrome.gpg] http://dl.google.com/linux/chrome/deb/ stable main" \
          > /etc/apt/sources.list.d/google-chrome.list; \
        apt-get update -o Acquire::Retries=5; \
        apt-get install -y --fix-missing chrome-remote-desktop; \
       } \
    && rm -f /tmp/chrome-remote-desktop.deb \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# ---- PRoot (للدخول إلى بيئة root) ----
# المحاولة الأولى من المصدر الرسمي، والبديل من GitHub release
RUN curl -fsSL -o /usr/local/bin/proot https://proot.gitlab.io/proot/bin/proot \
    || curl -fsSL -o /usr/local/bin/proot \
         https://github.com/proot-me/proot/releases/download/v5.5.0/proot \
    && chmod +x /usr/local/bin/proot

# ---- هيكل rootfs لـproot (binds أدلّة الـcontainer → يحتوي على XFCE + CRD) ----
RUN mkdir -p /opt/proot-env/root /opt/proot-env/home /opt/proot-env/tmp /opt/proot-env/run

# ---- سكربت الـsession: ما يشتغله CRD عند الاتصال (يُظهر XFCE) ----
RUN printf '#!/bin/sh\nexec /etc/X11/Xsession /usr/bin/xfce4-session\n' \
      > /etc/chrome-remote-desktop-session \
    && chmod +x /etc/chrome-remote-desktop-session

# إضافة المستخدم إلى مجموعة chrome-remote-desktop
RUN usermod -aG chrome-remote-desktop ${NB_UID}

USER ${NB_UID}
WORKDIR /home/jovyan

# Useful Python tooling for notebooks
RUN python -m pip install --no-cache-dir --upgrade pip && \
    python -m pip install --no-cache-dir \
      jupyterlab ipykernel pandas numpy matplotlib seaborn requests \
      beautifulsoup4 pillow scipy scikit-learn

COPY --chown=${NB_UID}:${NB_GID} jupyter_server_config.py /home/jovyan/.jupyter/jupyter_server_config.py
COPY --chown=${NB_UID}:${NB_GID} welcome.md /home/jovyan/work/README-EVILSAAD.md
COPY --chown=${NB_UID}:${NB_GID} start.sh /usr/local/bin/evilsaad-start
COPY --chown=${NB_UID}:${NB_GID} start-xfce-remote.sh /usr/local/bin/start-xfce-remote
COPY --chown=${NB_UID}:${NB_GID} start-remote-desktop.sh /usr/local/bin/start-remote-desktop
COPY --chown=${NB_UID}:${NB_GID} run.sh /usr/local/bin/run
COPY crd_panel.py /opt/jupyter/crd_panel.py

RUN chmod +x /usr/local/bin/evilsaad-start /usr/local/bin/start-xfce-remote \
             /usr/local/bin/start-remote-desktop /usr/local/bin/run && \
    mkdir -p /home/jovyan/work && \
    printf '\n# EVILSAAD JUPYTER\nprintf "\\033[1;35mEVILSAAD JUPYTER\\033[0m\\nPython workspace ready.\\n"\n' >> /home/jovyan/.bashrc

EXPOSE 10000
ENTRYPOINT ["/usr/local/bin/evilsaad-start"]
