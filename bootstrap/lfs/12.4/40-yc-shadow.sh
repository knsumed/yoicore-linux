#!/bin/bash
# Shadow (stage0 addition for Portage)
# acct-group/* and acct-user/* packages run groupadd/useradd from the build
# host (IDEPEND) when they are merged into the stage3 ROOT; without shadow in
# stage0, Portage meets the cycle acct-group/shadow -> sys-apps/shadow ->
# acct-group/shadow.  Listed in ../../portage/stage0-provided.tsv.
# Adapted from Linux From Scratch 12.4 (SysV), without the man pages:
#   https://www.linuxfromscratch.org/lfs/view/12.4/chapter08/shadow.html
# LFS computer instructions are licensed under the MIT License; see LICENSE.MIT.
# context: chroot
# tarball: shadow-4.18.0.tar.xz
sed -i 's/groups$(EXEEXT) //' src/Makefile.in

sed -e 's:#ENCRYPT_METHOD DES:ENCRYPT_METHOD YESCRYPT:' \
    -e 's:/var/spool/mail:/var/mail:'                   \
    -e '/PATH=/{s@/sbin:@@;s@/bin:@@}'                  \
    -i etc/login.defs

touch /usr/bin/passwd
./configure --sysconfdir=/etc   \
            --disable-static    \
            --with-{b,yes}crypt \
            --without-libbsd    \
            --with-group-name-max-length=32

make

make exec_prefix=/usr install
