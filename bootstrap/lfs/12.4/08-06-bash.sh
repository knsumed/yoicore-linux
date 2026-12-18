#!/bin/bash
# Bash-5.3
# Extracted from Linux From Scratch 12.4 (SysV) by extract_lfs.py:
#   https://www.linuxfromscratch.org/lfs/view/12.4/chapter06/bash.html
# LFS computer instructions are licensed under the MIT License; see LICENSE.MIT.
# context: lfs
# tarball: bash-5.3.tar.gz
./configure --prefix=/usr                      \
            --build=$(sh support/config.guess) \
            --host=$LFS_TGT                    \
            --without-bash-malloc

make

make DESTDIR=$LFS install

ln -sv bash $LFS/bin/sh
