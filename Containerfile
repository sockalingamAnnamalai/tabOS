# Surface Go Tablet OS — Phase 1 image definition.
#
# Built on Fedora Kinoite (Fedora Atomic, KDE) and turned into a touch-first
# tablet system: Plasma Mobile session, Waydroid, Android network isolation,
# low-memory tuning. See docs/ARCHITECTURE.md.
#
# Build args:
#   KERNEL_FLAVOR = surface  -> linux-surface kernel (Secure Boot must be off)
#                 = stock    -> Fedora's signed kernel (works with Secure Boot on)

ARG FEDORA_VERSION=45
ARG BASE_IMAGE=quay.io/fedora/fedora-kinoite
# Base image digest. Fedora keeps only the newest fedora-kinoite:45 image, so CI
# resolves the current digest for every build, passes it here and records it in
# the build manifest. This default is the latest digest seen (2026-12-11).
ARG BASE_DIGEST=sha256:68601e13386dafafc01f4d71ce87ef4c9f5c1587ccc32d70c69e8749e57db593

FROM ${BASE_IMAGE}:${FEDORA_VERSION}@${BASE_DIGEST}

ARG KERNEL_FLAVOR=surface
ARG SGO_VERSION=0.3.1-dev
ARG SGO_GIT_SHA=unknown

COPY build_files/ /tmp/sgo-build/
COPY system_files/ /
COPY docs/ /usr/share/doc/sgo/

RUN set -euo pipefail; \
    bash /tmp/sgo-build/10-repos.sh && \
    bash /tmp/sgo-build/20-kernel.sh "${KERNEL_FLAVOR}" && \
    bash /tmp/sgo-build/30-packages.sh && \
    bash /tmp/sgo-build/40-configure.sh "${SGO_VERSION}" "${KERNEL_FLAVOR}" "${SGO_GIT_SHA}" && \
    bash /tmp/sgo-build/90-cleanup.sh

RUN bootc container lint
