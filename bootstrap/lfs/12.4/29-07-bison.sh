#!/bin/bash
# Bison-3.8.2
# Extracted from Linux From Scratch 12.4 (SysV) by extract_lfs.py:
#   https://www.linuxfromscratch.org/lfs/view/12.4/chapter07/bison.html
# LFS computer instructions are licensed under the MIT License; see LICENSE.MIT.
# context: chroot
# tarball: bison-3.8.2.tar.xz
./configure --prefix=/usr \
            --docdir=/usr/share/doc/bison-3.8.2

make

make install
