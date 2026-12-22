# syntax=docker/dockerfile:1

FROM golang:1.27-alpine AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY cmd ./cmd
COPY internal ./internal
ARG GIT_COMMIT=unknown
RUN CGO_ENABLED=0 go build -trimpath \
    -ldflags="-s -w -X main.commit=${GIT_COMMIT}" \
    -o /out/envp ./cmd/envp \
  && mkdir -p /out/data \
  && chown 65532:65532 /out/data

FROM scratch
COPY --from=build /out/envp /envp
COPY --from=build --chown=65532:65532 /out/data /data
USER 65532:65532
# Leave PORT unset so compose/Fly can put the API on 8081 behind nginx.
ENV INTERNAL_PORT=9090 \
    DB_PATH=/data/shares.db
EXPOSE 8080 9090
VOLUME ["/data"]
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD ["/envp", "healthcheck"]
ENTRYPOINT ["/envp"]
