# Builder always runs on the NATIVE build platform and cross-compiles to the
# target. Go cross-compiles without emulation and UPX can pack foreign-arch
# ELF binaries, so a multi-arch build costs roughly one native build per target
# instead of a full emulated toolchain run.
FROM --platform=$BUILDPLATFORM golang:alpine AS builder
RUN apk add --no-cache ca-certificates git upx
ARG GATUS_REF=master
RUN git clone --depth 1 --branch ${GATUS_REF} https://github.com/TwiN/gatus.git /app
WORKDIR /app
# Empty data dir for the final stage. A fresh named volume mounted at /data copies
# its ownership, so the unprivileged user can write the SQLite file there.
RUN mkdir /data

ARG TARGETARCH
ARG TARGETVARIANT
# -gcflags=all=-l disables inlining: ~17% smaller packed binary for some CPU cost
# on hot paths (negligible for an I/O-bound monitor). -tags=grpcnotrace drops
# grpc's x/net/trace dependency. Remove either flag to get the stock build back.
RUN set -eu; \
  case "${TARGETVARIANT:-}" in \
  v5) export GOARM=5 ;; \
  v6) export GOARM=6 ;; \
  v7) export GOARM=7 ;; \
  esac; \
  CGO_ENABLED=0 GOOS=linux GOARCH="${TARGETARCH}" \
  go build -trimpath -ldflags="-s -w" -tags=grpcnotrace -gcflags=all=-l -o gatus .
# UPX has no target for s390x / loong64 / mips*, so pack only where supported.
# Those arches still ship, just unpacked (~36 MB instead of ~8 MB).
RUN set -eu; \
  case "${TARGETARCH}" in \
  s390x|loong64|mips*) \
  echo "upx: no target for ${TARGETARCH}, shipping unpacked" ;; \
  *) \
  upx --best --lzma gatus && upx -t gatus ;; \
  esac

FROM scratch
COPY --from=builder /app/gatus /gatus
COPY --from=builder /app/config.yaml /config/config.yaml
COPY --from=builder --chown=65532:65532 /data /data
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
ENV GATUS_CONFIG_PATH=""
ENV GATUS_LOG_LEVEL="INFO"
ENV TZ="Asia/Bangkok"
ENV PORT="8080"
EXPOSE ${PORT}
# Run unprivileged. A numeric UID works on scratch (no /etc/passwd needed). Drop
# this line only if you need raw-socket ICMP checks on a runtime that does not
# allow unprivileged ping (see README).
USER 65532:65532
ENTRYPOINT ["/gatus"]
