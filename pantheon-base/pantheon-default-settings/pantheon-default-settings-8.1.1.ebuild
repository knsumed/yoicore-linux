# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Default settings of the Pantheon desktop"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	sys-apps/accountsservice[vala]
	sys-apps/dbus
	sys-auth/polkit
"
RDEPEND="${DEPEND}"

src_prepare() {
	pantheon_src_prepare
	# yoiCore: key of a patched gnome-settings-daemon, unknown to ours.
	sed -i "/^terminal=/d" overrides/default-settings.gschema.override.in || die
}

src_configure() {
	local emesonargs=(
		-Dapparmor-profiles=false
		-Dappcenter-flatpak=false
		-Dgeoclue=false
	)
	meson_src_configure
}

src_install() {
	meson_src_install
	# yoiCore: sudo, netplan, NetworkManager, CUPS and /etc/skel settings are
	# for elementary OS as a whole; they would change every other desktop.
	rm -r "${ED}"/etc "${ED}"/usr/share/{applications,cups} || die
	mv "${ED}"/usr/share/glib-2.0/schemas/{default-settings,00_io.elementary.pantheon}.gschema.override || die
}
