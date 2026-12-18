#!/bin/bash
# Entering the Chroot Environment
# Extracted from Linux From Scratch 12.4 (SysV) by extract_lfs.py:
#   https://www.linuxfromscratch.org/lfs/view/12.4/chapter07/chroot.html
# LFS computer instructions are licensed under the MIT License; see LICENSE.MIT.
# context: host
# tarball: -

# SKIPPED (entering the chroot is done by build-stage0.sh):
#   chroot "$LFS" /usr/bin/env -i   \
#       HOME=/root                  \
#       TERM="$TERM"                \
#       PS1='(lfs chroot) \u:\w\$ ' \
#       PATH=/usr/bin:/usr/sbin     \
#       MAKEFLAGS="-j$(nproc)"      \
#       TESTSUITEFLAGS="-j$(nproc)" \
#       /bin/bash --login

