# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

GST_ORG_MODULE=gst-plugins-good

inherit gstreamer-meson

DESCRIPTION="HTTP client source/sink plugin for GStreamer"
KEYWORDS="amd64"

# Since 1.24.x, dlopen()s with preference for 3.0. But just say 3.0 here
# given having a 2.4-only system is impossible at this point.
RDEPEND="net-libs/libsoup:3.0[${MULTILIB_USEDEP}]"
