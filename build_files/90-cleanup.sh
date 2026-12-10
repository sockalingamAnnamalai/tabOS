#!/usr/bin/bash
source /tmp/sgo-build/lib.sh
log "Cleaning up"
dnf clean all
rm -rf /tmp/sgo-build /var/cache/* /var/log/* /var/tmp/* 2>/dev/null || true
