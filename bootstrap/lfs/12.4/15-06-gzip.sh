#!/bin/bash
# Gzip-1.14
# Extracted from Linux From Scratch 12.4 (SysV) by extract_lfs.py:
#   https://www.linuxfromscratch.org/lfs/view/12.4/chapter06/gzip.html
# LFS computer instructions are licensed under the MIT License; see LICENSE.MIT.
# context: lfs
# tarball: gzip-1.14.tar.xz
./configure --prefix=/usr --host=$LFS_TGT

make

make DESTDIR=$LFS install
