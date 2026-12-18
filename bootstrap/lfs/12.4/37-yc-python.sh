#!/bin/bash
# Python rebuilt with zlib and bz2 (stage0 addition)
# Extracted from Linux From Scratch 12.4 (SysV) by extract_lfs.py:
#   https://www.linuxfromscratch.org/lfs/view/12.4/chapter07/Python.html
# LFS computer instructions are licensed under the MIT License; see LICENSE.MIT.
# context: chroot
# tarball: Python-3.13.7.tar.xz
./configure --prefix=/usr       \
            --enable-shared     \
            --without-ensurepip \
            --without-static-libpython

make

make install
