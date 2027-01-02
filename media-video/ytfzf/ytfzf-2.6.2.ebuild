# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Find and watch YouTube videos from the terminal"
HOMEPAGE="https://github.com/pystardust/ytfzf"
SRC_URI="
	https://github.com/pystardust/ytfzf/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/jq
	app-shells/fzf
	media-video/mpv
	net-misc/curl
	net-misc/yt-dlp
"

src_compile() { :; }

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}"/usr DOCDIR="${EPREFIX}/usr/share/doc/${PF}" \
		LICENSEDIR="${EPREFIX}/usr/share/doc/${PF}" install addons doc
	# a man page that is not compressed twice, a licence that is in the repository
	rm "${ED}/usr/share/doc/${PF}/LICENSE" || die
}
