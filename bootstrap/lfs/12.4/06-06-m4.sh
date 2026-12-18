#!/bin/bash
# M4-1.4.20
# Extracted from Linux From Scratch 12.4 (SysV) by extract_lfs.py:
#   https://www.linuxfromscratch.org/lfs/view/12.4/chapter06/m4.html
# LFS computer instructions are licensed under the MIT License; see LICENSE.MIT.
# context: lfs
# tarball: m4-1.4.20.tar.xz
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(build-aux/config.guess)

make

make DESTDIR=$LFS install
