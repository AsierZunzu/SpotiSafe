# Stage 1: Build
FROM golang:1.27-alpine AS builder

WORKDIR /build

# Copy dependency manifests first for layer caching
COPY go.mod go.sum ./
RUN go mod download

# Copy source
COPY cmd/ cmd/
COPY internal/ internal/

# Build static binary
RUN CGO_ENABLED=0 GOOS=linux go build \
    -ldflags="-s -w" \
    -o /spotisafe \
    ./cmd/spotisafe

# Stage 2: Minimal runtime image
# The binary is static (CGO_ENABLED=0), so distroless/static is enough: it has
# CA certificates and tzdata (for TZ) and nothing else, not even a shell.
# Distroless publishes no version tags, so the digest pins the image and
# Dependabot bumps it.
FROM gcr.io/distroless/static-debian13@sha256:4c2cd1dee442c9a99924a378c7c126fac8fef14771579ef567c3f2bdd7a5122a

ENV TZ=UTC

COPY --from=builder /spotisafe /spotisafe

# Runs unprivileged as 1000:1000 by default. Pick another UID/GID with `user:`
# in compose (compose.yaml maps PUID/PGID onto it) or `--user` on docker run;
# the output volume must be writable by that user.
USER 1000:1000

ENTRYPOINT ["/spotisafe"]
