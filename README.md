# Gatus Docker

Ultra-Lightweight Gatus Dockerized in 7.12 MB, on 8 architectures

## ✨ Features

- 🛠 **Ridiculously Small**: 7.12 MB versus 47.5 MB upstream — **6.7× smaller**, on a `scratch` base with zero OS.
- ⚡ **Real Monitoring**: HTTP/HTTPS, TLS certificate expiry, DNS, ICMP ping, and SQLite persistence — all of Gatus, none of the bloat.
- 🌍 **8 Architectures**: One tag, every machine. Docker picks the right one automatically.
- 🚀 **Cross-Compiled**: Builds natively for every target instead of crawling under emulation — 8 arches in ~6 minutes.
- 🕒 **Timezone Ready**: IANA database baked in, `TZ=Asia/Bangkok` out of the box.
- 🎓 **Educational Value**: A worked example of `scratch` images, Go stripping, UPX packing, and multi-arch bake.

## 🌱 Getting Started

### 💡 Prerequisites

- [Docker](https://www.docker.com/get-started) installed on your machine.

### Pull the Docker Image

Published for `linux/amd64`, `arm64`, `arm/v7`, `arm/v6`, `386`, `ppc64le`, `riscv64` and `s390x` — Docker picks the right one automatically:

```
docker pull ghcr.io/lezgend/gatus:latest
```

### Run the Application

Start the container using Docker:

```
docker run -d --rm --name gatus -p 8080:8080 ghcr.io/lezgend/gatus:latest
```

The application will be accessible at `http://localhost:8080`.

Check that it is healthy:

```
curl -i http://localhost:8080/health
```

### Use Your Own Config

A default `config.yaml` ships inside the image, so it runs with no setup. To use your own:

```
docker run -d --name gatus -p 8080:8080 \
  -v "$PWD/config.yaml:/config/config.yaml:ro" \
  ghcr.io/lezgend/gatus:latest
```

## 🌱 Getting Started with Docker Compose

### Create `docker-compose.yaml` File

In the root of your project directory, create a `docker-compose.yaml` file with the following content:

```yaml
services:
  gatus:
    image: ghcr.io/lezgend/gatus:latest
    container_name: gatus
    restart: always
    environment:
      TZ: Asia/Bangkok
    ports:
      - 8080:8080
    volumes:
      - ./config.yaml:/config/config.yaml:ro
      - gatus-data:/data

volumes:
  gatus-data:
```

### Start the Application with Docker Compose

Run the following command to start the application:

```
docker compose up -d
```

The application will be accessible at `http://localhost:8080`.

## ⚙️ Configuration

| Variable            | Default        | Notes                         |
| ------------------- | -------------- | ----------------------------- |
| `GATUS_CONFIG_PATH` | `""`           | Override the config path      |
| `GATUS_LOG_LEVEL`   | `INFO`         |                               |
| `PORT`              | `8080`         |                               |
| `TZ`                | `Asia/Bangkok` | Affects server log timestamps |

Want SQLite persistence instead of in-memory storage? Mount a volume and add:

```yaml
storage:
  type: sqlite
  path: /data/data.db
```

The dashboard always renders timestamps in the **viewer's** browser timezone. Maintenance windows do not follow `TZ` either — set them per window:

```yaml
maintenance:
  start: 23:00
  duration: 4h
  timezone: Asia/Bangkok
```

## 🔄 Automatic Updates

A GitHub Actions workflow checks for a new upstream [Gatus release](https://github.com/TwiN/gatus/releases) every day. When there is one it builds all 8 architectures, runs a smoke test, pushes the image, and publishes a matching GitHub release here. If upstream has nothing new, the run ends without building.

| Tag | Meaning |
| --- | --- |
| `latest` | The newest build |
| `v1.1.0` | This image's own version. Bumped **minor** for each new upstream release (`v1.0.0` → `v1.1.0` → `v1.2.0`) |
| `upstream-v5.38.0` | The image built from that exact Gatus release. Use it to pin Gatus itself |

The Gatus version inside any image is also in its description: `docker inspect ghcr.io/lezgend/gatus:latest`.

Run the workflow by hand from the **Actions** tab (**Run workflow**) to pick an upstream ref, choose a `patch` or `major` bump, or force a rebuild, for example to pick up a newer Go or Alpine. Creating a release by hand still works and builds under the tag you chose.

The smoke test builds `linux/amd64`, starts it and requires `/health` to return 200 before anything is pushed, so a broken upstream release cannot overwrite a working `latest`. A failed run leaves the old image in place and retries the next day.

GitHub switches off scheduled workflows on a public repo after 60 days with no repository activity. If the daily check stops running, re-enable it in the **Actions** tab.

## 🔧 Building Locally

Follow these steps to build and run the Docker image locally.

### 💡 Prerequisites

- Ensure [Docker](https://www.docker.com/get-started) is installed on your system.

### Steps to Build and Run

1. Clone the repository:

```
git clone https://github.com/Lezgend/gatus-docker.git && cd gatus-docker
```

2. Build the image:

```
docker build -t gatus:latest .
```

3. Start the container:

```
docker run -d --rm --name gatus -p 8080:8080 gatus:latest
```

4. Access the application in your web browser at:

```
http://localhost:8080
```

No build context is needed — the Dockerfile clones Gatus itself. Build a specific version with `--build-arg GATUS_REF=v5.36.0`.

### Building All 8 Architectures

Multi-arch needs a container-driver builder and a registry to push to:

```
docker buildx create --name multi --driver docker-container --bootstrap
```

```
docker buildx bake --builder multi --push
```

## 📊 Size by Architecture

| Platform        | Binary         | Packed |
| --------------- | -------------- | ------ |
| `linux/arm/v7`  | **6,798,888**  | ✅     |
| `linux/arm/v6`  | 6,806,708      | ✅     |
| `linux/arm64`   | 6,937,088      | ✅     |
| `linux/ppc64le` | 7,329,636      | ✅     |
| `linux/riscv64` | 7,739,028      | ✅     |
| `linux/386`     | 8,002,312      | ✅     |
| `linux/amd64`   | 8,552,608      | ✅     |
| `linux/s390x`   | **34,472,096** | ❌     |

`s390x` ships unpacked because UPX has no s390x target — it is a 5× outlier. Drop it from `docker-bake.hcl` if you do not deploy to IBM Z.

How 45 MiB became 6.8 MiB (measured on `linux/arm64`; the 7.12 MB headline is that image):

| Build                            | On disk   | Pull (gz) | Startup |
| -------------------------------- | --------- | --------- | ------- |
| `ghcr.io/twin/gatus:latest`      | 45.26 MiB | 21.92 MiB | —       |
| `scratch` + `-ldflags="-s -w"`   | 31.73 MiB | 11.50 MiB | 8 ms    |
| `scratch` + strip + `upx --best` | 10.82 MiB | 10.41 MiB | 122 ms  |
| + `upx --best --lzma`            | 7.85 MiB  | 7.79 MiB  | 457 ms  |
| **this image** (+ no inlining)   | 6.79 MiB  | 6.72 MiB  | 449 ms  |

The last step is `-gcflags=all=-l -tags=grpcnotrace`: disabling compiler inlining cuts the packed binary by about 17% for some CPU cost on hot paths, which an I/O-bound monitor does not notice. Earlier rows were measured on an older upstream commit, so they drift slightly as Gatus updates.

## ⚠️ Know Before You Ship

**Vulnerability scanning does not work on packed images.** UPX makes the binary unreadable to SBOM and CVE tooling — Trivy reports **0 packages** instead of the real **90**, so a CI security gate passes it trivially. Those zeros mean _blind_, not _clean_. Remove the `upx` step for an 11.50 MiB pull with working scans.

**Startup costs ~450 ms** while the UPX stub inflates the binary into memory. Irrelevant for a long-running daemon.

**No shell.** `scratch` has no `sh`, so `docker exec` and `HEALTHCHECK` with `curl` will not work. Health-check from outside the container.

**Runs as non-root (UID 65532).** A fresh named volume at `/data` works, because the image ships `/data` owned by that user. A bind mount keeps the host folder's owner, so run `chown 65532:65532 ./data` on it first, or Gatus fails with `unable to open database file`. For a tighter container add `--read-only --cap-drop ALL --security-opt no-new-privileges`; ICMP, DNS and HTTPS checks still pass. ICMP works unprivileged on Docker's default settings, but some runtimes (Kubernetes, for example) may need the `net.ipv4.ping_group_range` sysctl or the `NET_RAW` capability. If you cannot allow that, remove the `USER` line in the `Dockerfile`.

## 🤝 Contributing

Contributions are welcome! Feel free to submit issues or pull requests to improve the project.

## 📜 License

This project is licensed under the Apache-2.0 License. See the [LICENSE](LICENSE) file for details.

Gatus itself is licensed under Apache-2.0 by [TwiN](https://github.com/TwiN/gatus) — this project only packages it.

## 🌍 Why This Exists

Upstream Gatus ships a 47 MB image where 47 MB is almost entirely one Go binary with its debug symbols still attached. Strip them, pack what is left, and the same monitoring service fits in 7 MB across eight architectures. This project celebrates the beauty of simplicity and optimization in containerized applications — a must-see for Docker minimalists and efficiency enthusiasts!
