# Shared helpers for the image build scripts. Sourced, not executed.
# shellcheck shell=bash

set -euo pipefail
set -E
on_error() {
    local rc=$? src=${BASH_SOURCE[1]:-script}
    printf '\n!!! [sgo-build] FAILED (exit %s) in %s line %s: %s\n' "$rc" "${src##*/}" "${BASH_LINENO[0]}" "$BASH_COMMAND" >&2
}
trap on_error ERR

log() { printf '\n==> [sgo-build] %s\n' "$*"; }
die() { printf '\n!!! [sgo-build] ERROR: %s\n' "$*" >&2; exit 1; }

# Install packages; fail the build if any is unavailable.
pkg_install() {
    log "Installing: $*"
    dnf -y install --setopt=install_weak_deps=False "$@" || die "package install failed: $*"
}

require_rpm() {
    local p
    for p in "$@"; do
        rpm -q "$p" >/dev/null 2>&1 || die "required package missing after install: $p"
    done
}
