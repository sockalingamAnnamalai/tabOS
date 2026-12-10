#!/usr/bin/bash
# Selects the kernel: linux-surface (default) or Fedora's stock signed kernel.
source /tmp/sgo-build/lib.sh

flavor="${1:?kernel flavor required (surface|stock)}"

case "$flavor" in
  stock)
    log "Keeping Fedora's stock kernel (signed for Secure Boot)"
    ;;
  surface)
    log "Replacing Fedora kernel with linux-surface kernel"
    # Remove the stock kernel without touching anything that depends on it.
    mapfile -t stock_kernel_pkgs < <(rpm -qa --qf '%{NAME}\n' | grep -E '^kernel(-core|-modules|-modules-core|-modules-extra)?$' | sort -u)
    [ "${#stock_kernel_pkgs[@]}" -gt 0 ] || die "no stock kernel packages found to replace"
    log "Removing: ${stock_kernel_pkgs[*]}"
    rpm -e --nodeps "${stock_kernel_pkgs[@]}"
    rm -rf /usr/lib/modules/*
    pkg_install kernel-surface iptsd
    require_rpm kernel-surface iptsd

    shopt -s nullglob
    kdirs=(/usr/lib/modules/*/)
    [ "${#kdirs[@]}" -eq 1 ] || die "expected exactly one kernel in /usr/lib/modules, found ${#kdirs[@]}"
    kver=$(basename "${kdirs[0]}")
    [ -f "/usr/lib/modules/$kver/vmlinuz" ] || die "vmlinuz missing for $kver"

    log "Generating initramfs for $kver"
    # Generic (not host-specific) initramfs with ostree support, as Fedora Atomic needs.
    DRACUT_NO_XATTR=1 dracut --no-hostonly --kver "$kver" --reproducible --zstd \
        --add ostree -f "/usr/lib/modules/$kver/initramfs.img"
    chmod 0600 "/usr/lib/modules/$kver/initramfs.img"
    ;;
  *)
    die "unknown kernel flavor '$flavor'"
    ;;
esac

# Pen/touch device data from linux-surface (userspace only, safe with both kernels).
if rpm -q libwacom-data >/dev/null 2>&1; then
  dnf -y swap libwacom-data libwacom-surface-data || die "libwacom-surface-data swap failed"
fi
if rpm -q libwacom >/dev/null 2>&1; then
  dnf -y swap libwacom libwacom-surface || die "libwacom-surface swap failed"
fi

log "Kernel(s) now in image: $(ls /usr/lib/modules | tr '\n' ' ')"
