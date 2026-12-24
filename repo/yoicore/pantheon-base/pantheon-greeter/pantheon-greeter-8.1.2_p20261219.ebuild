# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# GTK 4 version, not tagged yet.
PANTHEON_COMMIT="4afbb93fd655ea2f5eafc090764147641ea6b521"

inherit pantheon

DESCRIPTION="LightDM login screen of the Pantheon desktop"

LICENSE="GPL-3+"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	dev-libs/libgee:0.8=
	dev-libs/wayland
	gui-libs/gtk:4[wayland]
	gui-libs/libadwaita:1[vala]
	sys-apps/accountsservice[vala]
	x11-misc/lightdm[vala]
"
RDEPEND="
	${DEPEND}
	gnome-base/gnome-settings-daemon
	pantheon-base/gala
	pantheon-base/pantheon-session
"
BDEPEND="
	dev-util/wayland-scanner
"

src_prepare() {
	pantheon_src_prepare
	# yoiCore: no systemd user session here, the greeter needs its own bus.
	sed -i "s/^Exec=/&dbus-run-session /" data/io.elementary.greeter.desktop.in || die
}
