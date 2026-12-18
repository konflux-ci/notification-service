FROM registry.access.redhat.com/ubi9/go-toolset:latest@sha256:52315e9945ed5fb419d5f6325303373c4141277634a2791082fe4af52b437293 AS builder

ARG TARGETOS
ARG TARGETARCH
ENV GOTOOLCHAIN=local
WORKDIR /opt/app-root/src
# Copy the Go Modules manifests
COPY go.mod go.mod
COPY go.sum go.sum
# cache deps before building and copying source so that we don't need to re-download as much
# and so that source changes don't invalidate our downloaded layer
RUN go mod download

# Copy the go source
COPY cmd/main.go cmd/main.go
COPY internal/controller/ internal/controller/
COPY pkg/notifier/ pkg/notifier/

# Build
# the GOARCH has not a default value to allow the binary be built according to the host where the command
# was called. For example, if we call make docker-build in a local env which has the Apple Silicon M1 SO
# the docker BUILDPLATFORM arg will be linux/arm64 when for Apple x86 it will be linux/amd64. Therefore,
# by leaving it empty we can ensure that the container and binary shipped on it will have the same platform.
RUN CGO_ENABLED=0 GOOS=${TARGETOS:-linux} GOARCH=${TARGETARCH} go build -a -o manager cmd/main.go

FROM registry.access.redhat.com/ubi9/ubi-minimal:latest@sha256:47b58c9be571650bbf7007cd1a8249889cf72c0bfc2b01e62256284911d9d986

COPY LICENSE /licenses
COPY --from=builder /opt/app-root/src/manager /
USER 65532:65532

LABEL name="Konflux Notification Service"
LABEL description="Konflux Notification Service"
LABEL com.redhat.component="konflux-notification-service-container"
LABEL io.k8s.description="Konflux Notification Service"
LABEL io.k8s.display-name="konflux-notification-service"
LABEL version="1.0"
LABEL release="1"
LABEL vendor="Red Hat, Inc."
LABEL distribution-scope="public"
LABEL url="https://github.com/konflux-ci/notification-service"

ENTRYPOINT ["/manager"]
