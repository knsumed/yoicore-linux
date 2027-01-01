# Copyright 2024 Fabio Scaccabarozzi
# Distributed under the terms of the GNU General Public License v3
# Modified by yoiCore-linux contributors: live-only (9999) dependencies
# removed (pop themes/fonts/appstream data, system76-power); one version per package.

# TODO: at some point, use properly tagged releases
# for now it's too in flux, 9999 is easier
EAPI=8

inherit cosmic-de-r2

DESCRIPTION="Modular IPC-based desktop launcher service"
HOMEPAGE="https://github.com/pop-os/launcher"

SRC_URI="https://github.com/fsvm88/cosmic-overlay/releases/download/${PV}/${PN}-${PV}.full.tar.zst"

# use cargo-license for a more accurate license picture
LICENSE="MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND+="
>=x11-misc/xdg-utils-1.2.1-r1
"
# most of these are used by the plugins
RDEPEND+="
>=cosmic-base/pop-icon-theme-3.5.1
sci-libs/libqalculate
>=sys-apps/fd-9
|| (
	>=sys-power/power-profiles-daemon-0.21
)
"

src_prepare() {
	cosmic-de-r2_src_prepare
	# yoiCore: there is no systemctl
	sed -i 's/systemctl/loginctl/g' scripts/session/*.sh || die
}

src_configure() {
	cosmic-de-r2_src_configure -p pop-launcher-bin
}

_install_plugin() {
	insinto /usr/lib/pop-launcher/plugins/"${1}"
	doins plugins/src/"${1}"/*.ron
	# Symlink to the multicall binary
	dosym -r "/usr/bin/${PN}" /usr/lib/pop-launcher/plugins/"${1}"/"${1/_/-}"
}

src_install() {
	newbin "$(cosmic-common_target_dir)/$PN-bin" "$PN"

	_install_plugin "calc"
	_install_plugin "cosmic_toplevel"
	_install_plugin "desktop_entries"
	_install_plugin "files"
	_install_plugin "find"
	_install_plugin "pop_shell"
	_install_plugin "pulse"
	_install_plugin "recent"
	_install_plugin "scripts"
	_install_plugin "terminal"
	_install_plugin "web"

	# yoiCore: the program looks here, not in /usr/share; the other scripts need system76-power
	insinto /usr/lib/pop-launcher/scripts
	insopts -m0755
	doins -r scripts/session
}
