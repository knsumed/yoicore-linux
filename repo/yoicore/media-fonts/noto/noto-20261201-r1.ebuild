# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=9

inherit font

DESCRIPTION="Google's font family that aims to support all the world's languages"
HOMEPAGE="https://fonts.google.com/noto https://github.com/notofonts/notofonts.github.io"

COMMIT="7a35fe3411ec512a8a0ed9f9e7ace74a24ea3444"
SRC_URI="https://github.com/notofonts/notofonts.github.io/archive/${COMMIT}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/notofonts.github.io-${COMMIT}"

LICENSE="OFL-1.1"
SLOT="0"
KEYWORDS="amd64"
# yoiCore: off, as in Arch. 1550 of 2171 files, but no language: Regular and Bold stay.
IUSE="extra"

RESTRICT="binchecks strip"

FONT_SUFFIX="ttf"
FONT_CONF=(
	# From ArchLinux
	"${FILESDIR}/66-noto-serif.conf"
	"${FILESDIR}/66-noto-mono.conf"
	"${FILESDIR}/66-noto-sans.conf"
)

src_install() {
	mkdir install-hinted || die
	mv fonts/*/hinted/ttf/*.tt[fc] install-hinted/. || die

	# Allow to drop some fonts optionally for people that want to save
	# disk space. Following ArchLinux options.
	# yoiCore: before fonts.dir is made, which would list them. -f: 740 names match twice.
	use extra || rm -f install-hinted/Noto*{Condensed,SemiBold,Extra}*.ttf || die

	FONT_S="${S}/install-hinted/" font_src_install
}
