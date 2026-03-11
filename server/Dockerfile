FROM debian:bookworm-slim AS build
LABEL org.opencontainers.image.source=https://github.com/bohunn/quake-multiplayer-server

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    cmake \
    curl \
    git \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
RUN git clone --depth 1 https://github.com/QW-Group/mvdsv.git
WORKDIR /src/mvdsv/build
RUN cmake .. -DCMAKE_BUILD_TYPE=Release && make -j$(nproc)

WORKDIR /src
RUN git clone --depth 1 https://github.com/QW-Group/ktx.git
WORKDIR /src/ktx/build
RUN cmake .. -DCMAKE_BUILD_TYPE=Release && make -j$(nproc)

FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    p7zip-full \
    unzip \
    wget \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd -g 1000 quake && \
    useradd -u 1000 -g quake -m quake

WORKDIR /data

COPY --from=build /src/mvdsv/build/mvdsv /usr/local/bin/mvdsv
RUN chmod +x /usr/local/bin/mvdsv

RUN mkdir -p /data/ktx
COPY --from=build /src/ktx/build/qwprogs.so /data/ktx/qwprogs.so

# Shareware pak0.pak (maps + base models)
RUN mkdir -p /data/id1 && \
    cd /tmp && \
    wget -q "https://ftp.gwdg.de/pub/misc/ftp.idsoftware.com/idstuff/quake/quake106.zip" && \
    unzip quake106.zip resource.1 && \
    7z e resource.1 -o/tmp/quake_out 'ID1/PAK0.PAK' && \
    mv /tmp/quake_out/PAK0.PAK /data/id1/pak0.pak && \
    rm -rf /tmp/quake106.zip /tmp/resource.1 /tmp/quake_out

# LibreQuake pak1.pak (fills missing viewmodels: v_spike, v_nail2, v_rock2, v_shot2)
RUN cd /tmp && \
    wget -q "https://github.com/lavenderdotpet/LibreQuake/releases/download/v0.09-beta/full.zip" && \
    unzip full.zip "full/id1/pak1.pak" && \
    mv /tmp/full/id1/pak1.pak /data/id1/pak1.pak && \
    rm -rf /tmp/full.zip /tmp/full

# Cleanup build deps
RUN apt-get purge -y p7zip-full unzip wget && apt-get autoremove -y && \
    rm -rf /var/lib/apt/lists/*

# OpenShift: group-writable for arbitrary UID
RUN chgrp -R 0 /data && chmod -R g=u /data

USER 1000

EXPOSE 27500/udp

ENTRYPOINT ["mvdsv", "-port", "27500", "-game", "ktx", "-basedir", "/data", "+set", "sv_progtype", "1"]
