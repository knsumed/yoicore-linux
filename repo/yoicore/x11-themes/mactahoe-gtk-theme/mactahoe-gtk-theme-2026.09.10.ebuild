# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="GTK theme in the style of macOS Tahoe"
HOMEPAGE="https://github.com/vinceliuice/MacTahoe-gtk-theme"
SRC_URI="https://github.com/vinceliuice/MacTahoe-gtk-theme/archive/refs/tags/2026-09-10.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/MacTahoe-gtk-theme-2026-09-10"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-themes/gtk-engines-murrine
"
BDEPEND="
	dev-lang/sassc
	dev-libs/glib:2
	sys-apps/which
"

src_prepare() {
	default
	# no animation (it needs a terminal), no program in the home directory
	sed -i 's/^silent_mode="false"/silent_mode="true"/' libs/lib-core.sh || die
	sed -i '/^  install_app$/d' install.sh || die
}

src_install() {
	dodir /usr/share/themes
	# The script looks up the home directory of this user.
	SUDO_USER="$(id -un)" ./install.sh -d "${ED}/usr/share/themes" || die
	einstalldocs
}
