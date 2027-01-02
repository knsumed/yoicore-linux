# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

GST_ORG_MODULE=gst-plugins-bad

inherit gstreamer-meson

DESCRIPTION="HTTP client source plugin for GStreamer"
KEYWORDS="amd64"

RDEPEND=">=net-libs/neon-0.30.0:=[${MULTILIB_USEDEP}]"
DEPEND="${RDEPEND}"
