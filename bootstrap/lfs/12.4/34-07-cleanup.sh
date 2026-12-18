#!/bin/bash
# Cleaning up and Saving the Temporary System
# Extracted from Linux From Scratch 12.4 (SysV) by extract_lfs.py:
#   https://www.linuxfromscratch.org/lfs/view/12.4/chapter07/cleanup.html
# LFS computer instructions are licensed under the MIT License; see LICENSE.MIT.
# context: chroot
# tarball: -

# SKIPPED (leaving the chroot is done by build-stage0.sh):
#   exit

# SKIPPED (unmounting is done by build-stage0.sh):
#   mountpoint -q $LFS/dev/shm && umount $LFS/dev/shm
#   umount $LFS/dev/pts
#   umount $LFS/{sys,proc,run,dev}

# SKIPPED (backup of the temporary system: optional, not automated):
#   cd $LFS
#   tar -cJpf $HOME/lfs-temp-tools-12.4.tar.xz .
rm -rf /usr/share/{info,man,doc}/*

find /usr/{lib,libexec} -name \*.la -delete

rm -rf /tools
