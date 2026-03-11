FROM nginx:1.27-alpine
LABEL org.opencontainers.image.source=https://github.com/bohunn/quake-multiplayer-server

RUN rm -rf /usr/share/nginx/html/*

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY index.html /usr/share/nginx/html/index.html

# ezQuake clients
ARG EZQUAKE_VERSION=3.6.9
RUN mkdir -p /usr/share/nginx/html/files && \
    wget -q -O /usr/share/nginx/html/files/ezquake-windows.zip \
        "https://github.com/QW-Group/ezquake-source/releases/download/${EZQUAKE_VERSION}/ezQuake-windows-x64.zip" && \
    wget -q -O /usr/share/nginx/html/files/ezquake-linux.zip \
        "https://github.com/QW-Group/ezquake-source/releases/download/${EZQUAKE_VERSION}/ezQuake-linux-x86_64.zip" && \
    wget -q -O /usr/share/nginx/html/files/ezquake-macos.zip \
        "https://github.com/QW-Group/ezquake-source/releases/download/${EZQUAKE_VERSION}/ezQuake-macOS-universal.zip"

# Shareware pak0.pak (maps + base models)
RUN apk add --no-cache p7zip && \
    cd /tmp && \
    wget -q "https://ftp.gwdg.de/pub/misc/ftp.idsoftware.com/idstuff/quake/quake106.zip" && \
    unzip quake106.zip resource.1 && \
    7z e resource.1 -o/tmp/quake_out 'ID1/PAK0.PAK' && \
    mv /tmp/quake_out/PAK0.PAK /usr/share/nginx/html/files/pak0.pak && \
    rm -rf /tmp/quake106.zip /tmp/resource.1 /tmp/quake_out && \
    apk del p7zip

# LibreQuake pak1.pak (missing viewmodels: v_spike, v_nail2, v_rock2, v_shot2)
RUN cd /tmp && \
    wget -q "https://github.com/lavenderdotpet/LibreQuake/releases/download/v0.09-beta/full.zip" && \
    unzip full.zip "full/id1/pak1.pak" && \
    mv /tmp/full/id1/pak1.pak /usr/share/nginx/html/files/pak1.pak && \
    rm -rf /tmp/full.zip /tmp/full

# OpenShift: allow arbitrary UID
RUN chgrp -R 0 /var/cache/nginx /var/run /var/log/nginx && \
    chmod -R g=u /var/cache/nginx /var/run /var/log/nginx && \
    sed -i '/^user  nginx;/d' /etc/nginx/nginx.conf

EXPOSE 8080

USER 1000

CMD ["nginx", "-g", "daemon off;"]
