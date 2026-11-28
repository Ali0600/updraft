#!/usr/bin/env bash
# Starts a MinIO-compatible server for the S3 storage tests and waits until it
# answers.
#
# The image is PGSTY Silo, the community-maintained fork of the open-source
# MinIO server. MinIO, Inc. deleted the minio/minio repository from Docker Hub
# and archived the upstream source, so the old digest pin can no longer be
# pulled. Silo keeps the protocol, the MINIO_* environment variables and the
# /minio/health/* endpoints, so the error shapes the S3 suite pins were
# measured against the same server lineage. See DECISIONS.md D20.
#
# A `docker run` step rather than a `services:` block, because service
# containers cannot pass a command and the server does nothing without
# `server /data`. Pinned by digest (the multi-arch index of
# RELEASE.2026-11-12T00-00-00Z) for the same reason every third-party action
# in this repo is pinned by SHA.
#
# The credentials below are test-only, for a container bound to loopback and
# destroyed with the runner. They are deliberately not "minioadmin", so that
# scanning this repository for real-looking credentials never matches here.
set -euo pipefail

MINIO_IMAGE="docker.io/pgsty/silo@sha256:c20d112390b9a9ce8c11b8af95ad35bcaa62f4759663c09c936cd8d2b511f329"

docker run -d --name updraft-minio \
  -p 127.0.0.1:9000:9000 \
  -e MINIO_ROOT_USER=updraft-test-key \
  -e MINIO_ROOT_PASSWORD=updraft-test-secret-0123456789 \
  "$MINIO_IMAGE" server /data

for _ in $(seq 1 60); do
  if curl -fsS http://127.0.0.1:9000/minio/health/live >/dev/null 2>&1; then
    echo "MinIO-compatible server is up"
    exit 0
  fi
  sleep 1
done

echo "MinIO-compatible server did not become ready" >&2
docker logs updraft-minio >&2 || true
exit 1
