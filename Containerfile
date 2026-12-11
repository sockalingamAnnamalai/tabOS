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
# Pinned base image digest (fedora-kinoite:45, recorded 2026-12-10).
# Update deliberately; the build manifest records what was used.
ARG BASE_DIGEST=sha256:cdc375c9511fcc2efa86c467f3f48b051fb8c4534de8ab539467eb53d4256232

FROM ${BASE_IMAGE}:${FEDORA_VERSION}@${BASE_DIGEST}

ARG KERNEL_FLAVOR=surface
ARG SGO_VERSION=0.2.0-dev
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
