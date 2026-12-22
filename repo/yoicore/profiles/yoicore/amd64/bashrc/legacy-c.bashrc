# Old C code: pointer type mismatches are warnings again, and the fields of
# ncurses' WINDOW are visible.
export CFLAGS="${CFLAGS} -Wno-error=incompatible-pointer-types -DNCURSES_OPAQUE=0"
