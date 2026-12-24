# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit perl-module

DESCRIPTION="Search and play YouTube videos from the terminal, without an API key"
HOMEPAGE="https://github.com/trizen/pipe-viewer"
SRC_URI="
	https://github.com/trizen/pipe-viewer/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="Artistic-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-perl/Data-Dump
	dev-perl/JSON
	dev-perl/LWP-Protocol-https
	dev-perl/URI
	dev-perl/libwww-perl
	media-video/mpv
	net-misc/yt-dlp
"
BDEPEND="
	dev-perl/Module-Build
"
