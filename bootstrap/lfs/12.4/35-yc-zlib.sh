#!/bin/bash
# Zlib (stage0 addition for Portage)
# Extracted from Linux From Scratch 12.4 (SysV) by extract_lfs.py:
#   https://www.linuxfromscratch.org/lfs/view/12.4/chapter08/zlib.html
# LFS computer instructions are licensed under the MIT License; see LICENSE.MIT.
# context: chroot
# tarball: zlib-1.3.1.tar.gz
./configure --prefix=/usr

make

make check

make install

rm -fv /usr/lib/libz.a
