#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Create the `build` VM (architecture §13.1): Debian stable cloud image,
# converted to a standalone 60 GB thin qcow2 (no backing file, so the whole
# footprint is one file), plus a cloud-init seed that creates user "builder"
# with SSH key access and grows the root file system.
#
# Host requirements: qemu-img, qemu-system-x86_64, xorriso, curl, sha512sum,
# ssh-keygen.  Nothing is downloaded except the Debian image and its checksums.
#
# Usage: tests/vm/create-build-vm.sh            -> work/vm/build.qcow2
#        tests/vm/run-build-vm.sh               (then: ssh -p 2222 builder@127.0.0.1)
# Check: qemu-img info work/vm/build.qcow2 -> "virtual size: 60 GiB", disk size < 3 GiB
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

DEBIAN_URL=${DEBIAN_URL:-https://cloud.debian.org/images/cloud/trixie/latest}
IMAGE=debian-13-genericcloud-amd64.qcow2
disk=${VM_WORK}/build.qcow2
[[ -e ${disk} ]] && vm_die "${disk} exists; delete it to recreate the VM"

for t in qemu-img xorriso curl sha512sum ssh-keygen; do
	command -v "${t}" >/dev/null || vm_die "missing ${t}"
done

cd "${VM_WORK}"
if [[ ! -f ${IMAGE} ]]; then
	vm_msg "downloading ${IMAGE}"
	curl -fL --retry 3 -o "${IMAGE}.part" "${DEBIAN_URL}/${IMAGE}"
	mv "${IMAGE}.part" "${IMAGE}"
fi
curl -fsSL "${DEBIAN_URL}/SHA512SUMS" | grep " ${IMAGE}\$" | sha512sum --check --quiet ||
	vm_die "checksum mismatch for ${IMAGE}"

vm_msg "creating ${disk} (60 GB, thin)"
qemu-img convert -O qcow2 -o lazy_refcounts=on "${IMAGE}" "${disk}"
qemu-img resize "${disk}" 60G

[[ -f builder_ed25519 ]] || ssh-keygen -q -t ed25519 -N '' -C yoicore-build-vm -f builder_ed25519
mkdir -p seed
cat > seed/meta-data <<META
instance-id: yoicore-build
local-hostname: yoicore-build
META
cat > seed/user-data <<USER
#cloud-config
users:
  - name: builder
    groups: [sudo]
    sudo: "ALL=(ALL) NOPASSWD:ALL"
    shell: /bin/bash
    ssh_authorized_keys:
      - $(cat builder_ed25519.pub)
growpart: {mode: auto, devices: ["/"]}
# Seed host only (first bootstrap): the LFS host prerequisites
# (bootstrap/check-host.sh) are part of the VM image, declared here and
# installed by cloud-init at first boot. Later build VMs are yoiCore systems
# and get them with \`yoi install\` (tests/vm/e2e-bootstrap.sh, prereq).
packages: [build-essential, bison, gawk, m4, texinfo, python3, xz-utils, zstd, curl, rsync]
# Weekly TRIM is not enough during builds; pipeline/cleanup.sh runs fstrim.
runcmd:
  - [ln, -sf, bash, /bin/sh]   # LFS requires /bin/sh -> bash
  - [systemctl, enable, --now, fstrim.timer]
  - [fallocate, -l, 4G, /swapfile]
  - [chmod, "600", /swapfile]
  - [mkswap, /swapfile]
  - [swapon, /swapfile]
  - [sh, -c, "echo '/swapfile none swap sw 0 0' >> /etc/fstab"]
USER
xorriso -as mkisofs -quiet -volid cidata -joliet -rock -output seed.iso seed/meta-data seed/user-data
vm_msg "done: ${disk} (actual size $(( $(vm_actual_size "${disk}") / 1024 / 1024 )) MiB), seed.iso, builder_ed25519"
