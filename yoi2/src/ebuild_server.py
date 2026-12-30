# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Portage started once for many install scripts: runner.rs starts it.

Usage: python -c THIS EBUILD, with a socket as standard input.  A request is
one line, SCRIPT NUL ARGS... NUL NUL KEY=VALUE..., and the answer its wait
status.  Each request runs in a fork, so it starts from a clean Portage.
"""
import atexit
import bz2
import functools
import gc
import io
import os
import re
import runpy
import subprocess
import sys
import traceback

ebuild = sys.argv[1]
main = runpy.run_path(ebuild, run_name="yoi")["main"]
import portage
import portage.package.ebuild.doebuild as doebuild
from portage.util.locale import check_locale, split_LC_ALL

# Portage's checks after a script.  They are for the build machine: yoi does
# without them for the many packages whose usual scripts it runs itself (C79).
doebuild._post_phase_cmds.pop("preinst", None)
doebuild._post_phase_cmds.pop("postinst", None)
# It unpacks the whole environment for fields that no file of the package has:
# all of them (USER_PATCHES, MD5, REQUIRED_USE) matter only for building.
portage.dbapi.vartree.vardbapi._aux_env_search = lambda self, cpv, wants: {}

# Portage saves all variables and functions of the script twice afterwards:
# for the next phase, which only preinst has here, and in the installed
# environment.bz2, where yoi keeps the package's own.  A bashrc is the last
# thing read before the script.
keep = os.memfd_create("bashrc")
os.write(
    keep,
    b"""if [[ ${EBUILD_PHASE} != preinst ]]; then
__save_ebuild_env() { :; }
fi
__filter_readonly_variables() { cat; }
# yoi refreshes these caches itself, once, by the files of all the packages.
for f in xdg_{desktop_database,icon_cache,mimeinfo_database}_update \\
	gnome2_{schemas,gdk_pixbuf,giomodule_cache}_update; do
	eval "${f}() { :; }"
done
""",
)
keep = f"/proc/{os.getpid()}/fd/{keep}"

# With YOI_INITRAMFS=later (scripts.rs): another script of the same transaction
# makes the initramfs after this one.
later = os.memfd_create("bashrc")
os.write(later, b'dist-kernel_reinstall_initramfs() { einfo "The initramfs is made at the end."; }\n')
later = f"/proc/{os.getpid()}/fd/{later}"

# Before a script Portage filters the saved variables with several programs;
# here its filter runs in this process.  Only the pattern comes from bash.
bash_filter = runpy.run_path(os.path.join(portage.const.PORTAGE_BIN_PATH, "filter-bash-environment.py"))
PATTERN = """
source "${PORTAGE_BIN_PATH}/isolated-functions.sh" && source "${PORTAGE_BIN_PATH}/phase-functions.sh" || exit
PORTAGE_PYTHON=echo
__filter_readonly_variables --filter-features --filter-locale --filter-path --filter-sandbox </dev/null
"""


@functools.cache
def pattern(eapi, emerge_from):
    env = {"PORTAGE_BIN_PATH": portage.const.PORTAGE_BIN_PATH, "PATH": os.environ["PATH"]}
    env |= {"EAPI": eapi, "EMERGE_FROM": emerge_from}
    out = subprocess.run(["bash", "-c", PATTERN], env=env, stdout=subprocess.PIPE, check=True).stdout
    return re.compile(b"^(" + b"|".join([*out.split()[1:], rb"\d.*", rb".*\W.*"]) + b")$")


def filtered(settings, lines):
    out = io.BytesIO()
    bash_filter["filter_bash_environment"](pattern(settings["EAPI"], settings.get("EMERGE_FROM", "")), lines, out)
    return out.getvalue()


ready = None  # a saved environment that needs no filter any more


def extract(self):
    """BinpkgEnvExtractor with no bash and bzip2 of its own."""
    global ready
    ready = self._get_dest_env_path()
    with bz2.open(self._get_saved_env_path()) as f:
        lines = f.readlines()
    with open(ready, "wb") as f:
        f.write(filtered(self.settings, lines))
    self.returncode = os.EX_OK
    self._async_wait()


doebuild.BinpkgEnvExtractor._start = extract


def spawn_phase(phase, settings, *args, spawn=doebuild._spawn_phase, **kwargs):
    settings.pop("PORTAGE_UPDATE_ENV", None)
    files = settings.get("PORTAGE_BASHRC_FILES", "")
    ours = f"{keep}\n{later}" if os.environ.get("YOI_INITRAMFS") == "later" else keep
    settings["PORTAGE_BASHRC_FILES"] = f"{files}\n{ours}".strip()
    saved = os.path.join(settings["T"], "environment")
    if saved != ready and os.path.exists(saved):  # what preinst left
        with open(saved, "rb") as f:
            lines = f.readlines()
        with open(saved, "wb") as f:
            f.write(filtered(settings, lines))
    # Portage looked in the vdb, where the new version is by now: the scripts
    # took it for the one that is replaced.
    if phase in ("preinst", "postinst") and "YOI_REPLACING" in os.environ:
        settings["REPLACING_VERSIONS"] = os.environ["YOI_REPLACING"]
    try:
        return spawn(phase, settings, *args, **kwargs)
    finally:
        # Written without variables and functions, see above; the package's
        # next script would find it and do nothing.
        if phase != "preinst" and os.path.exists(saved):
            os.unlink(saved)


doebuild._spawn_phase = spawn_phase


def configured():
    """What Portage's configuration depends on that packages change."""
    try:
        return os.stat(os.path.join(os.environ.get("ROOT", "/"), "etc/profile.env")).st_mtime_ns
    except OSError:
        return None


def warm():
    """What every fork would find out again."""
    settings = portage.config(clone=portage.portdb.doebuild_settings)  # locale: set for each script
    split_LC_ALL(settings)
    check_locale(silent=True, env=dict(settings.items()))
    portage.locks._get_lock_fn()


def run(args, env):
    for key, value in env:
        os.environ[key] = value
    sys.argv = args
    if args[0] != ebuild:
        os.dup2(os.open(os.devnull, os.O_WRONLY), 1)
        runpy.run_path(args[0], run_name="__main__")
        return
    for settings in portage.settings, portage.portdb.doebuild_settings:
        settings.unlock()
        for key, value in env:
            settings[key] = value
            settings.backup_changes(key)
    portage.settings.lock()
    main()


loaded = ()
for eapi in "7", "8", "9":
    pattern(eapi, "")
gc.freeze()  # shared with the forks as it is
requests = os.fdopen(os.dup(0), "rb")
answers = os.dup(0)
os.dup2(os.open(os.devnull, os.O_RDONLY), 0)
# yoi may be gone before it needs a script (Ctrl-C while it downloads).
sys.excepthook = lambda kind, e, trace: (
    None if issubclass(kind, (ConnectionResetError, BrokenPipeError)) else sys.__excepthook__(kind, e, trace)
)
os.write(answers, b"0\n")
for line in requests:
    args, _, env = line[:-1].partition(b"\0\0")
    args = [os.fsdecode(a) for a in args.split(b"\0")]
    env = [os.fsdecode(e).split("=", 1) for e in env.split(b"\0") if e]
    if args[0] == ebuild and loaded != (now := configured()):
        portage._reset_legacy_globals()
        portage.settings.lock()  # reads the configuration
        warm()
        loaded = now
    pid = os.fork()
    if not pid:
        status = 1
        try:
            requests.close()
            os.close(answers)
            run(args, env)
            status = 0
        except SystemExit as e:
            status = e.code if isinstance(e.code, int) else int(bool(e.code))
            if isinstance(e.code, str):
                print(e.code, file=sys.stderr)
        except BaseException:
            traceback.print_exc()
        finally:  # without the slow end of Python: nothing in memory matters
            atexit._run_exitfuncs()
            sys.stdout.flush()
            sys.stderr.flush()
            os._exit(status & 255)
    os.write(answers, b"%d\n" % os.waitpid(pid, 0)[1])
