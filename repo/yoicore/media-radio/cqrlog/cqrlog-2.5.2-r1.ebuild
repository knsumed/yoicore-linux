# Copyright 1999-2023 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit optfeature

DESCRIPTION="CQRLOG is an advanced ham radio logger based on MySQL database"
HOMEPAGE="https://www.cqrlog.com/ https://github.com/ok2cqr/cqrlog"
SRC_URI="https://github.com/ok2cqr/cqrlog/archive/v${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/lazarus-1.8.0[qt6]
	>=dev-lang/fpc-3.0.2
"
RDEPEND="
	dev-libs/libqt6pas
	virtual/mysql[server]
"
DEPEND="dev-libs/libqt6pas"

PATCHES=(
	"${FILESDIR}/${PN}-2.5.2-makefile.patch"
)

src_prepare() {
	default
	# our lazarus has Qt 6 only; the code for Qt 5 fits
	sed -i 's/{$ifdef LCLQT5}/{$if defined(LCLQT5) or defined(LCLQT6)}/' src/lnet/lib/lclnet.pas || die
	# yoiCore: without ~/.config the first start could not write its country tables
	sed -i 's/^    CreateDirUTF8(fHomeDir);/    ForceDirectories(fHomeDir);/' src/dData.pas || die
}

pkg_postinst() {
	optfeature "monitoring radio settings" media-libs/hamlib
}
