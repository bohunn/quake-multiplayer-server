# QuakeWorld Multiplayer Server

QuakeWorld (Quake 1) deathmatch server for Kubernetes and OpenShift. Includes a game server (MVDSV + KTX) and a download site serving ezQuake clients and game data.

## Architecture

```
                         ┌──────────────────────────────────────┐
                         │  Kubernetes / OpenShift              │
Players (ezQuake)        │                                      │
    │                    │  ┌──────────────┐  ┌──────────────┐  │
    ├── UDP :30000 ─────►│  │ quake-server │  │ quake-download│  │
    │                    │  │ MVDSV + KTX  │  │ nginx         │  │
    └── HTTP :30080 ────►│  │ UDP :27500   │  │ TCP :8080     │  │
         (downloads)     │  └──────────────┘  └──────────────┘  │
                         └──────────────────────────────────────┘
```

- **quake-server** -- MVDSV dedicated server with KTX mod, FFA deathmatch with voting
- **quake-download** -- nginx serving ezQuake client zips, pak0.pak (shareware), pak1.pak (LibreQuake)

## Prerequisites

- Docker (or Podman) with buildx for multi-arch builds
- `kubectl` or `oc` CLI authenticated to your cluster
- Access to push images to a container registry (GHCR, Docker Hub, etc.)

## Quick Start

### 1. Clone and configure

```bash
git clone https://github.com/bohunn/quake-multiplayer-server.git
cd quake-multiplayer-server
```

Edit `k8s/configmap.yaml` and change `rcon_password` from `CHANGE_ME` to something secure.

### 2. Build images

Standard build (same architecture as your machine):

```bash
make build
```

Cross-platform build (e.g. building for ARM64 from x86):

```bash
docker buildx create --name multiarch --use --bootstrap
docker buildx build --platform linux/arm64 -t ghcr.io/bohunn/quake-server:latest -f server/Dockerfile server/ --push
docker buildx build --platform linux/arm64 -t ghcr.io/bohunn/quake-download:latest -f download/Dockerfile download/ --push
```

### 3. Push images

```bash
docker login ghcr.io -u <username>
make push
```

If using a different registry, override `REGISTRY`:

```bash
make push REGISTRY=docker.io/yourusername
```

Make sure the container packages are set to **public** on GHCR, or create an image pull secret:

```bash
kubectl create secret docker-registry ghcr-pull \
  --docker-server=ghcr.io \
  --docker-username=<username> \
  --docker-password=<token> \
  -n quake
kubectl secrets link default ghcr-pull --for=pull -n quake
```

### 4. Deploy

**Kubernetes:**

```bash
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/deployment-server.yaml
kubectl apply -f k8s/service-server.yaml
kubectl apply -f k8s/deployment-download.yaml
kubectl apply -f k8s/service-download.yaml
```

**OpenShift** (includes Route for the download site):

```bash
make deploy
```

### 5. Verify

```bash
kubectl get pods -n quake
kubectl logs -n quake deployment/quake-server --tail=10
```

Expected output:

```
============= Starting MVDSV 1.20-dev =============
execing server.cfg
execing ktx.cfg
LoadLibrary (/data/ktx/qwprogs.so)
```

### 6. Get connection info

```bash
kubectl get svc -n quake
```

Note the NodePort values for `quake-server` (UDP) and `quake-download` (TCP).

## Playing

1. Open the download page at `http://<node-ip>:30080`
2. Download ezQuake for your platform
3. Download `pak0.pak` and `pak1.pak`
4. Extract ezQuake, place both pak files in the `id1/` subfolder
5. Launch ezQuake, open console with `~`
6. Set your name: `name "YourName"`
7. Connect: `connect <node-ip>:30000`

## In-Game Voting

Players can vote to change settings mid-game:

```
callvote map e1m3
callvote mode ffa
callvote mode 2on2
callvote mode 4on4
callvote timelimit 20
callvote fraglimit 100
```

Votes pass with 51% majority.

## Server Configuration

All server settings are in `k8s/configmap.yaml`:

- `server.cfg` -- MVDSV settings (hostname, maxclients, map, rcon_password)
- `ktx.cfg` -- KTX mod settings (game mode, voting)

After changing the ConfigMap:

```bash
kubectl apply -f k8s/configmap.yaml
kubectl rollout restart deployment -n quake quake-server
```

## Available Maps

Shareware episode 1: `e1m1` through `e1m8`

## Resource Usage

| Component | CPU | Memory |
|-----------|-----|--------|
| quake-server | ~6m | ~64Mi |
| quake-download | ~1m | ~5Mi |

## Cleanup

```bash
make undeploy
```

Or with kubectl:

```bash
kubectl delete namespace quake
```
