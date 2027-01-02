# Clang does not link libatomic by itself; the project does not ask for it.
export LDFLAGS+=" -Wl,--push-state,--no-as-needed -latomic -Wl,--pop-state"
