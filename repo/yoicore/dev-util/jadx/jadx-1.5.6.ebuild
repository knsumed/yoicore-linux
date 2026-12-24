# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop

DESCRIPTION="Decompiler from Android Dex and APK files to Java, with a graphical interface"
HOMEPAGE="https://github.com/skylot/jadx"
SRC_URI="
	https://github.com/skylot/jadx/releases/download/v${PV}/jadx-${PV}.zip
"
S="${WORKDIR}"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=virtual/jre-17:*
"
BDEPEND="
	app-arch/unzip
"

src_install() {
	# the jar of the upstream release: a Gradle build needs the network
	insinto /opt/jadx
	doins -r lib
	exeinto /opt/jadx/bin
	doexe bin/jadx bin/jadx-gui
	dosym ../../opt/jadx/bin/jadx /usr/bin/jadx
	dosym ../../opt/jadx/bin/jadx-gui /usr/bin/jadx-gui
	make_desktop_entry jadx-gui JADX applications-development "Development;Java"
	dodoc README.md
}
