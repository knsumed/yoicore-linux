# Old terminal code: struct termio, which glibc 2.42 dropped.  The programs look for
# /usr/include/termio.h to choose it over the BSD interface, hence the macros they would have set.
source "${BASH_SOURCE[0]%/*}/legacy-c.bashrc"
export CFLAGS+=" -include ${BASH_SOURCE[0]%/*}/include/termio.h -I${BASH_SOURCE[0]%/*}/include -DSYS5 -DHAVE_TERMIO_H"
