# Old C code: what C99 and later refuse is a warning again, and the fields of ncurses' WINDOW are
# visible (ncurses.h sets NCURSES_OPAQUE itself unless NCURSES_INTERNALS is defined).
CFLAGS+=" -Wno-error=incompatible-pointer-types -Wno-error=int-conversion"
CFLAGS+=" -Wno-error=implicit-function-declaration -Wno-error=implicit-int"
CFLAGS+=" -Wno-error=return-mismatch -Wno-error=return-type -Wno-error=implicit-void-ptr-cast"
CFLAGS+=" -DNCURSES_INTERNALS"
export CFLAGS
