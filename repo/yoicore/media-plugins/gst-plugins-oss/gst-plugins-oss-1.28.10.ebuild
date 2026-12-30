# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

GST_ORG_MODULE=gst-plugins-good

inherit gstreamer-meson

DESCRIPTION="OSS (Open Sound System) support plugin for GStreamer"
KEYWORDS="amd64"

RDEPEND=""
DEPEND="virtual/os-headers"
