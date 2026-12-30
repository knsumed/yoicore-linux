# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

GST_ORG_MODULE=gst-plugins-good

inherit gstreamer-meson

DESCRIPTION="Wavpack audio encoder/decoder plugin for GStreamer"
KEYWORDS="amd64"

RDEPEND=">=media-sound/wavpack-4.60.1-r1[${MULTILIB_USEDEP}]"
DEPEND="${RDEPEND}"
