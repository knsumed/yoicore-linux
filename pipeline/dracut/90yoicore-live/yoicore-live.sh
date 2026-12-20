#!/bin/sh
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
# Live-only settings over the booted root (module-setup.sh).
if [ -d /yoicore-live ] && [ -n "${NEWROOT}" ]; then
	cp -a /yoicore-live/. "${NEWROOT}/" || warn "yoicore-live: settings not applied"
fi
