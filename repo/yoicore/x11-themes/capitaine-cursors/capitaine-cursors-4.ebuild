# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

MY_PV="r${PV}"
DESCRIPTION="Mouse cursors inspired by macOS and based on Breeze, dark and light"
HOMEPAGE="https://github.com/keeferrourke/capitaine-cursors"
SRC_URI="https://github.com/keeferrourke/capitaine-cursors/archive/refs/tags/${MY_PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/${PN}-${MY_PV}"

LICENSE="LGPL-3"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	app-alternatives/bc
	gnome-base/librsvg
	x11-apps/xcursorgen
"

src_prepare() {
	default

	# Inkscape is much to install for this, and the script has options of an old one
	sed -e 's|inkscape -z -e "\(.*\).png" -w $4 -h $4 -d $5 $0|rsvg-convert -w ${4%.*} -h ${4%.*} -o "\1.png" "$0" \|\| kill $PPID|' \
		-i build.sh || die
	grep -q rsvg-convert build.sh || die
}

src_compile() {
	./build.sh --type dark --max-dpi xhd || die
	# Both kinds are drawn in the same directory
	rm -r _build || die
	./build.sh --type light --max-dpi xhd || die
}

src_install() {
	mv dist/dark dist/capitaine-cursors || die
	mv dist/light dist/capitaine-cursors-light || die
	insinto /usr/share/icons
	doins -r dist/capitaine-cursors dist/capitaine-cursors-light
	einstalldocs
}
