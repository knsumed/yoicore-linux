# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="session-settings"

inherit pantheon

DESCRIPTION="Session files of the Pantheon desktop"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	gnome-base/gnome-settings-daemon
"
RDEPEND="
	${DEPEND}
	dev-libs/glib:2
	gnome-base/gnome-keyring
	gnome-base/gnome-session
	gnome-base/gnome-settings-daemon
	media-fonts/inter
	media-fonts/open-sans
	media-fonts/roboto-mono
	pantheon-base/gala
	pantheon-base/pantheon-agent-polkit
	pantheon-base/pantheon-applications-menu
	pantheon-base/pantheon-default-settings
	pantheon-base/pantheon-dock
	pantheon-base/pantheon-files
	pantheon-base/pantheon-notifications
	pantheon-base/pantheon-portals
	pantheon-base/pantheon-quick-settings
	pantheon-base/pantheon-settings-daemon
	pantheon-base/wingpanel
	sys-apps/dbus
	sys-apps/xdg-desktop-portal-gtk
	x11-misc/xdg-user-dirs-gtk
	x11-themes/elementary-icon-theme
	x11-themes/elementary-sound-theme
	x11-themes/elementary-stylesheet
	x11-themes/elementary-wallpapers
"

src_prepare() {
	pantheon_src_prepare
	# yoiCore: gnome-session starts through systemd only, use our own script.
	sed -i \
		-e "s/^Name=.*/Name=Pantheon/" \
		-e "s|^Exec=.*|Exec=dbus-run-session /usr/libexec/pantheon-session|" \
		wayland-sessions/pantheon-wayland.desktop.in || die
	grep -q pantheon-session wayland-sessions/pantheon-wayland.desktop.in || die
}

src_configure() {
	local emesonargs=(
		-Dfallback-session=
		-Dsystemd=false
	)
	meson_src_configure
}

src_install() {
	meson_src_install

	exeinto /usr/libexec
	doexe "${FILESDIR}"/pantheon-session

	# yoiCore: upstream starts these through systemd user units.
	insinto /etc/xdg/autostart
	local name exec
	while read -r name exec; do
		cat > "${T}/pantheon-${name}.desktop" <<-EOF || die
			[Desktop Entry]
			Type=Application
			Name=${name}
			Exec=${exec}
			TryExec=${exec%% *}
			OnlyShowIn=Pantheon;
			NoDisplay=true
		EOF
		doins "${T}/pantheon-${name}.desktop"
	done < "${FILESDIR}"/autostart.list
}
