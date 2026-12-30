# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

GST_ORG_MODULE=gst-plugins-bad

inherit gstreamer-meson

DESCRIPTION="Calculate Chromaprint fingerprint from audio files for GStreamer"
KEYWORDS="amd64"

RDEPEND="media-libs/chromaprint:=[${MULTILIB_USEDEP}]"
DEPEND="${RDEPEND}"
