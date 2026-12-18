#!/bin/bash
# Make-4.4.1
# Extracted from Linux From Scratch 12.4 (SysV) by extract_lfs.py:
#   https://www.linuxfromscratch.org/lfs/view/12.4/chapter06/make.html
# LFS computer instructions are licensed under the MIT License; see LICENSE.MIT.
# context: lfs
# tarball: make-4.4.1.tar.gz
./configure --prefix=/usr   \
            --host=$LFS_TGT \
            --build=$(build-aux/config.guess)

make

make DESTDIR=$LFS install
