# Builder always runs on the NATIVE build platform and cross-compiles to the
# target. Go cross-compiles without emulation and UPX can pack foreign-arch
# ELF binaries, so a multi-arch build costs roughly one native build per target
# instead of a full emulated toolchain run.
FROM --platform=$BUILDPLATFORM golang:alpine AS builder
RUN apk add --no-cache ca-certificates git upx
ARG GATUS_REF=master
RUN git clone --depth 1 --branch ${GATUS_REF} https://github.com/TwiN/gatus.git /app
WORKDIR /app

ARG TARGETARCH
ARG TARGETVARIANT
RUN set -eu; \
  case "${TARGETVARIANT:-}" in \
  v5) export GOARM=5 ;; \
  v6) export GOARM=6 ;; \
  v7) export GOARM=7 ;; \
  esac; \
  CGO_ENABLED=0 GOOS=linux GOARCH="${TARGETARCH}" \
  go build -trimpath -ldflags="-s -w" -o gatus .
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
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
ENV GATUS_CONFIG_PATH=""
ENV GATUS_LOG_LEVEL="INFO"
ENV TZ="Asia/Bangkok"
ENV PORT="8080"
EXPOSE ${PORT}
ENTRYPOINT ["/gatus"]
