#!/bin/bash
# Texinfo-7.2
# Extracted from Linux From Scratch 12.4 (SysV) by extract_lfs.py:
#   https://www.linuxfromscratch.org/lfs/view/12.4/chapter07/texinfo.html
# LFS computer instructions are licensed under the MIT License; see LICENSE.MIT.
# context: chroot
# tarball: texinfo-7.2.tar.xz
./configure --prefix=/usr

make

make install
