# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit tmpfiles udev xdg

DESCRIPTION="yoiCore-linux artwork: logo, terminal logo, GRUB theme, fastfetch and desktop settings"
HOMEPAGE="https://forge.yoicore.invalid/yoicore/yoicore-linux"
# Same source archive as app-admin/yoi (`make dist`, `make manifest`).
SRC_URI="https://forge.yoicore.invalid/yoicore/yoicore-linux/archive/v${PV}.tar.gz -> yoicore-linux-${PV}.tar.gz"
S="${WORKDIR}/yoicore-linux-${PV}/branding"

# Artwork: CC BY-SA 4.0 (architecture C31).
LICENSE="CC-BY-SA-4.0"
SLOT="0"
KEYWORDS="amd64"
RESTRICT="mirror"

src_install() {
	insinto /usr/share/yoicore
	doins yoi-logo.png yoi-logo-transparent.png yoi-ascii.txt yoi-ascii.ans
	doins yoicore.svg yoicore.txt yoicore.ans

	# LOGO=yoicore in os-release: "About this system" and login screens look for it.
	insinto /usr/share/icons/hicolor/scalable/apps
	doins yoicore.svg
	dosym ../icons/hicolor/scalable/apps/yoicore.svg /usr/share/pixmaps/yoicore.svg

	insinto /usr/share/wallpapers/yoiCore/contents/images
	newins yoicore-wallpaper.png 3840x2160.png
	insinto /usr/share/wallpapers/yoiCore
	newins - metadata.json <<<'{"KPlugin": {"Id": "yoiCore", "Name": "yoiCore", "License": "CC-BY-SA-4.0"}}'
	dosym ../wallpapers/yoiCore/contents/images/3840x2160.png /usr/share/backgrounds/yoicore.png

	# GRUB theme; yoi-installer sets GRUB_THEME to it in /etc/default/grub.
	insinto /usr/share/grub/themes/yoicore
	doins grub/theme.txt grub/*.png grub/*.pf2

	# System-wide fastfetch config ($XDG_CONFIG_DIRS defaults to /etc/xdg).
	insinto /etc/xdg/fastfetch
	doins fastfetch/config.jsonc

	# procfs loads this module itself, with a warning at each boot.
	insinto /usr/lib/modules-load.d
	newins - yoicore.conf <<<binfmt_misc

	# Less delay and no stalls (C102).
	insinto /usr/lib/sysctl.d
	doins system/60-yoicore.conf
	udev_dorules system/60-yoicore-disk.rules
	dotmpfiles system/yoicore-preempt.conf

	dodoc README.md
}

pkg_postinst() {
	xdg_pkg_postinst
	udev_reload
	tmpfiles_process yoicore-preempt.conf
}

pkg_postrm() {
	xdg_pkg_postrm
	udev_reload
}
