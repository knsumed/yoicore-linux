#!/bin/bash
# Libxcrypt (stage0 addition for Portage: needed by shadow, step 40)
# Adapted from Linux From Scratch 12.4 (SysV), without the test suite:
#   https://www.linuxfromscratch.org/lfs/view/12.4/chapter08/libxcrypt.html
# LFS computer instructions are licensed under the MIT License; see LICENSE.MIT.
# context: chroot
# tarball: libxcrypt-4.4.38.tar.xz
./configure --prefix=/usr                \
            --enable-hashes=strong,glibc \
            --enable-obsolete-api=no     \
            --disable-static             \
            --disable-failure-tokens

make

make install
