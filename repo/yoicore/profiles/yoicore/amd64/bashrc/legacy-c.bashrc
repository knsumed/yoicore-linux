# Old C code: pointer type mismatches and missing includes are warnings again, and the fields of
# ncurses' WINDOW are visible.
export CFLAGS="${CFLAGS} -Wno-error=incompatible-pointer-types -Wno-error=implicit-function-declaration -DNCURSES_OPAQUE=0"
