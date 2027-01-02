# Copyright 2024 Fabio Scaccabarozzi
# Distributed under the terms of the GNU General Public License v3
# Modified by yoiCore-linux contributors: live-only (9999) dependencies
# removed (pop themes/fonts/appstream data, system76-power); one version per package.

EAPI=8

inherit cosmic-de-r2 desktop

DESCRIPTION="initial setup program for COSMIC DE"
HOMEPAGE="https://github.com/pop-os/cosmic-initial-setup"

SRC_URI="https://github.com/fsvm88/cosmic-overlay/releases/download/${PV}/${PN}-${PV}-r1.full.tar.zst"

# use cargo-license for a more accurate license picture
LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"
IUSE+=" systemd"

RDEPEND+="
	acct-user/cosmic-initial-setup
	=cosmic-base/cosmic-icons-$(ver_cut 1-2)*
	!systemd? ( >=app-admin/openrc-settingsd-1.4.0-r1 )
"

src_prepare() {
	cosmic-de-r2_src_prepare
	# yoiCore: it turned the screen reader on for everybody at the first login.
	sed -i 's/return cosmic::Task::done(Message::ScreenReaderEnabled(true).into());/return cosmic::Task::none();/' \
		src/page/a11y.rs || die
	# timedatectl is systemd's: its question to D-Bus, which openrc-settingsd answers.
	sed -i -e 's/Command::new("timedatectl")/Command::new("gdbus")/' \
		-e 's|\.args(\["set-timezone", &timezone\])|.args(["call", "--system", "--dest", "org.freedesktop.timedate1", "--object-path", "/org/freedesktop/timedate1", "--method", "org.freedesktop.timedate1.SetTimezone", \&timezone, "true"])|' \
		src/page/location.rs || die
	grep -q 'timedate1.SetTimezone", &timezone' src/page/location.rs || die
	grep -q 'ScreenReaderEnabled(true)' src/page/a11y.rs && die "screen reader still turned on"
}

src_install() {
	dobin "$(cosmic-common_target_dir)/$PN"

	domenu res/*.desktop

	insinto /etc/xdg/autostart
	newins res/com.system76.CosmicInitialSetup.Autostart.desktop com.system76.CosmicInitialSetup.desktop

	insinto /usr/share/icons/hicolor/scalable/apps/
	newins res/icon.svg com.system76.CosmicInitialSetup.svg

	insinto /usr/share/polkit-1/rules.d
	doins res/20-cosmic-initial-setup.rules

	insinto /usr/share/cosmic-layouts
	doins -r res/layouts/*

}
