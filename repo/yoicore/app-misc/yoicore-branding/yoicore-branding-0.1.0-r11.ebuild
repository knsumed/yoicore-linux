# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils tmpfiles udev xdg

DESCRIPTION="yoiCore-linux artwork: logo, terminal logo, GRUB theme, fastfetch and desktop settings"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
# Same source archive as app-admin/yoi (`make dist`, `make manifest`).
SRC_URI="https://forge.yoicore.invalid/yoicore/yoicore-linux/archive/v${PV}.tar.gz -> yoicore-linux-${PV}.tar.gz"
S="${WORKDIR}/yoicore-linux-${PV}/branding"

# Artwork: CC BY-SA 4.0 (architecture C31).
# Colours of KDE Plasma: LGPL-2+, from its BreezeDark.
LICENSE="CC-BY-SA-4.0 LGPL-2+"
SLOT="0"
KEYWORDS="amd64"
RESTRICT="mirror"

src_install() {
	insinto /usr/share/yoicore
	doins yoi-logo.png yoi-logo-transparent.png yoi-ascii.txt yoi-ascii.ans
	doins yoicore.svg yoicore.txt yoicore.ans

	# LOGO=yoicore in os-release: "About this system" and login screens look for it.
	# On a dark square: the light logo alone cannot be seen on a light panel.
	insinto /usr/share/icons/hicolor/scalable/apps
	newins yoicore-app.svg yoicore.svg
	doins yoicore-symbolic.svg # takes the colour of the panel
	dosym ../icons/hicolor/scalable/apps/yoicore.svg /usr/share/pixmaps/yoicore.svg

	insinto /usr/share/wallpapers/yoiCore/contents/images
	newins yoicore-wallpaper.png 3840x2160.png
	insinto /usr/share/wallpapers/yoiCore
	newins - metadata.json <<<'{"KPlugin": {"Id": "yoiCore", "Name": "yoiCore", "License": "CC-BY-SA-4.0"}}'
	dosym ../wallpapers/yoiCore/contents/images/3840x2160.png /usr/share/backgrounds/yoicore.png

	# The look of KDE Plasma, for who has not chosen one; the wallpaper of others.
	insinto /usr/share/color-schemes
	doins kde/YoiCore.colors
	insinto /usr/share/plasma/look-and-feel/org.yoicore.desktop
	doins kde/metadata.json
	insinto /usr/share/plasma/look-and-feel/org.yoicore.desktop/contents
	doins kde/defaults
	insinto /usr/share/plasma/look-and-feel/org.yoicore.desktop/contents/splash
	doins kde/Splash.qml
	insinto /usr/share/plasma/look-and-feel/org.yoicore.desktop/contents/splash/images
	doins yoicore.svg kde/ring.svg
	insinto /usr/share/plasma/look-and-feel/org.yoicore.desktop/contents/previews
	doins kde/preview.png kde/fullscreenpreview.jpg kde/splash.png
	insinto /etc/xdg
	doins kde/kdeglobals
	insinto /usr/share/glib-2.0/schemas
	doins gnome/50_yoicore.gschema.override

	# Login screens: SDDM (KDE Plasma has its own) and LightDM.
	insinto /usr/share/sddm/themes/yoicore
	doins login/sddm/{Main.qml,metadata.desktop,theme.conf}
	insinto /usr/lib/sddm/sddm.conf.d
	newins login/sddm.conf 50-yoicore.conf
	# The colours of Plasma's login screen, which has no settings of a user.
	dosym ../../color-schemes/YoiCore.colors /usr/share/yoicore/greeter/kdeglobals
	insinto /usr/share/lightdm/lightdm-gtk-greeter.conf.d
	newins login/lightdm-gtk-greeter.conf 50-yoicore.conf

	# GRUB theme; yoi-installer sets GRUB_THEME to it in /etc/default/grub.
	insinto /usr/share/grub/themes/yoicore
	doins grub/theme.txt grub/*.png grub/*.pf2

	# System-wide fastfetch config ($XDG_CONFIG_DIRS defaults to /etc/xdg).
	insinto /etc/xdg/fastfetch
	doins fastfetch/config.jsonc

	# procfs loads binfmt_misc itself, with a warning at each boot. ntsync makes
	# Windows games faster in Wine and Proton, which do not load it themselves.
	insinto /usr/lib/modules-load.d
	newins - yoicore.conf <<<$'binfmt_misc\nntsync'

	# Only the hard limit: programs with select() need the soft one as it is.
	insinto /etc/security/limits.d
	newins system/limits.conf 50-yoicore.conf

	# Less delay and no stalls (C102).
	insinto /usr/lib/sysctl.d
	doins system/60-yoicore.conf
	udev_dorules system/60-yoicore-disk.rules
	udev_dorules system/70-yoicore-serial.rules
	dotmpfiles system/yoicore-preempt.conf

	# LightDM, SDDM and greetd read /etc/profile before they start a session.
	insinto /etc/profile.d
	doins system/yoicore-{path,ssh-agent}.sh

	dodoc README.md
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
	udev_reload
	tmpfiles_process yoicore-preempt.conf
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
	udev_reload
}
