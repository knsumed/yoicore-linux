# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Use Windows VST2, VST3 and CLAP plugins in Linux music programs"
HOMEPAGE="https://github.com/robbert-vdh/yabridge"
SRC_URI="https://github.com/robbert-vdh/yabridge/releases/download/${PV}/yabridge-${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/yabridge"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="-* amd64"
RESTRICT="strip"

RDEPEND="
	virtual/wine
	x11-libs/libxcb
"

QA_PREBUILT="*"

src_install() {
	# The host for 32-bit plugins needs a 32-bit Wine, which is not built here
	rm yabridge-host-32.exe{,.so} || die

	# yabridgectl looks here for the libraries, the libraries for the host
	exeinto /usr/lib64
	doexe libyabridge-*.so
	dobin yabridge-host.exe yabridge-host.exe.so yabridgectl
	dodoc CHANGELOG.md README.md
}

pkg_postinst() {
	elog "Tell yabridge where the Windows plugins are, then make the bridges:"
	elog "  yabridgectl add \"\$HOME/.wine/drive_c/Program Files/Common Files/VST3\""
	elog "  yabridgectl sync"
}
