#!/bin/bash
# Sed-4.9
# Extracted from Linux From Scratch 12.4 (SysV) by extract_lfs.py:
#   https://www.linuxfromscratch.org/lfs/view/12.4/chapter06/sed.html
# LFS computer instructions are licensed under the MIT License; see LICENSE.MIT.
# context: lfs
# tarball: sed-4.9.tar.xz
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(./build-aux/config.guess)

make

make DESTDIR=$LFS install
