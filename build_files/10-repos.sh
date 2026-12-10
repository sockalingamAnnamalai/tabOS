#!/usr/bin/bash
# Adds the linux-surface package repository after verifying its signing key.
source /tmp/sgo-build/lib.sh

command -v dnf >/dev/null || die "dnf is not available in the base image"

# Fingerprint of the linux-surface signing key (primary key), checked before trust.
SURFACE_KEY_FPR="87DEFA4AB94A99A4C8C3112556C464BAAC421453"
SURFACE_KEY_URL="https://raw.githubusercontent.com/linux-surface/linux-surface/master/pkg/keys/surface.asc"

log "Fetching linux-surface signing key"
curl --fail --silent --show-error --location --retry 3 -o /tmp/surface.asc "$SURFACE_KEY_URL"
got=$(gpg --quiet --with-colons --show-keys /tmp/surface.asc 2>/dev/null | awk -F: '/^fpr:/ {print $10; exit}')
[ "$got" = "$SURFACE_KEY_FPR" ] || die "linux-surface key fingerprint mismatch (got '$got')"
install -D -m 0644 /tmp/surface.asc /etc/pki/rpm-gpg/RPM-GPG-KEY-linux-surface
rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-linux-surface

cat > /etc/yum.repos.d/linux-surface.repo <<'EOF'
[linux-surface]
name=linux-surface
baseurl=https://pkg.surfacelinux.com/fedora/f$releasever/
enabled=1
gpgcheck=1
repo_gpgcheck=0
skip_if_unavailable=0
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-linux-surface
EOF
log "linux-surface repository added (key $SURFACE_KEY_FPR verified)"
