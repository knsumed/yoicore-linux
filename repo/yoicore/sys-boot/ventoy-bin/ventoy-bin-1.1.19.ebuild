# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop xdg

MY_P="ventoy-${PV}"
DESCRIPTION="Bootable USB stick that starts the ISO files copied onto it"
HOMEPAGE="https://www.ventoy.net/"
SRC_URI="https://github.com/ventoy/Ventoy/releases/download/v${PV}/${MY_P}-linux.tar.gz"
S="${WORKDIR}/${MY_P}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="-* amd64"
RESTRICT="strip"

RDEPEND="
	app-arch/xz-utils
	sys-apps/util-linux
	sys-auth/polkit
	sys-block/parted
	sys-fs/dosfstools
	x11-libs/gtk+:3
"

QA_PREBUILT="*"

src_prepare() {
	default

	rm -rf VentoyGUI.{aarch64,i386,mips64el} tool/{aarch64,i386,mips64el} || die
	rm tool/x86_64/{Ventoy2Disk.{gtk2,qt5},mkexfatfs_static.xz} || die

	# Upstream unpacks its tools at the first start, in its own directory
	local f
	for f in tool/x86_64/*.xz; do
		xz -d "${f}" || die
	done
	chmod +x tool/x86_64/* || die

	# The window is made with GTK 3 or Qt 5: always the first
	echo gtk3 > ventoy_gui_type || die
}

src_install() {
	insinto /opt/ventoy
	doins -r .
	fperms -R +x /opt/ventoy/tool/x86_64
	fperms +x /opt/ventoy/{VentoyGUI.x86_64,tool/ventoy_lib.sh,tool/VentoyWorker.sh}

	local script
	for script in *.sh; do
		fperms +x /opt/ventoy/${script}
	done
	dosym -r /var/log/ventoy.log /opt/ventoy/log.txt

	_ventoy_command ventoy Ventoy2Disk.sh
	_ventoy_command ventoygui VentoyGUI.x86_64
	_ventoy_command ventoyweb VentoyWeb.sh
	_ventoy_command ventoyplugson VentoyPlugson.sh

	newicon -s 128 WebUI/static/img/VentoyLogo.png ventoy.png
	make_desktop_entry --eapi9 ventoygui -n Ventoy -i ventoy \
		-c "System;Utility;" -C "Make a USB stick that starts ISO files"
}

# The programs of Ventoy look for their files in the current directory
_ventoy_command() {
	newbin - "$1" <<-EOF
		#!/bin/sh
		cd /opt/ventoy && exec ./$2 "\$@"
	EOF
}
