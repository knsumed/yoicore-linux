# Per-package environment for the single profile (profile-bashrcs format).
# Packages that must be built with GCC rather than Clang (architecture T1).
sys-libs/glibc        gcc.bashrc
sys-devel/gcc         gcc.bashrc
sys-devel/binutils    gcc.bashrc
# Clang refuses their code or their build system passes GCC-only options.
app-admin/radmind  gcc.bashrc
app-admin/xstow  gcc.bashrc
app-editors/ng  gcc.bashrc
app-laptop/i8kutils  gcc.bashrc
app-misc/lockfile-progs  gcc.bashrc
dev-build/remake  gcc.bashrc
dev-libs/libtecla  gcc.bashrc
dev-util/statifier  gcc.bashrc
dev-vcs/gitg  gcc.bashrc
games-puzzle/einstein  gcc.bashrc
games-puzzle/gweled  gcc.bashrc
media-gfx/engauge  gcc.bashrc
media-gfx/povray  gcc.bashrc
media-libs/alsa-oss  gcc.bashrc
media-libs/devil  gcc.bashrc
media-libs/libbsb  gcc.bashrc
media-libs/libdc1394  gcc.bashrc
media-libs/smpeg2  gcc.bashrc
media-sound/din  gcc.bashrc
media-sound/glurp  gcc.bashrc
media-sound/horgand  gcc.bashrc
media-sound/peercast  gcc.bashrc
media-sound/ttaenc  gcc.bashrc
media-sound/tudor-volumed  gcc.bashrc
media-video/dirac  gcc.bashrc
net-mail/cyrus-imapd  gcc.bashrc
sci-electronics/gspiceui  gcc.bashrc
sci-electronics/xoscope  gcc.bashrc
sys-boot/syslinux  gcc.bashrc
sys-firmware/seabios  gcc.bashrc
sys-boot/mbr  gcc.bashrc
x11-plugins/gkrellsun  gcc.bashrc
# Old C code that needs softer diagnostics.
app-editors/curses-hexedit  legacy-c.bashrc
media-gfx/xpaint  legacy-c.bashrc
media-sound/cvoicecontrol  legacy-c.bashrc
net-analyzer/sniffit  legacy-c.bashrc
net-mail/gnubiff  legacy-c.bashrc
sci-geosciences/foxtrotgps  legacy-c.bashrc
x11-plugins/wmbinclock  legacy-c.bashrc
app-misc/oneko  legacy-c.bashrc
x11-plugins/wmmaiload  legacy-c.bashrc
