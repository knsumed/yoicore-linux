"""pipeline/keys/export-public.sh: packages outlive the yearly renewals of the key."""
import os
import shutil
import subprocess
from pathlib import Path

import pytest

SCRIPT = Path(__file__).resolve().parents[2] / "pipeline/keys/export-public.sh"


@pytest.mark.skipif(not shutil.which("gpg"), reason="needs gpg")
def test_two_renewals_keep_all_bindings(tmp_path):
    home = tmp_path / "h"  # short: the socket of gpg-agent is in it
    home.mkdir(mode=0o700)
    script = tmp_path / "pipeline/keys/export-public.sh"
    script.parent.mkdir(parents=True)
    shutil.copy(SCRIPT, script)
    pkg = tmp_path / "repo/yoicore/sec-keys/openpgp-keys-yoicore"
    pkg.mkdir(parents=True)
    (pkg / "openpgp-keys-yoicore-20230101.ebuild").touch()

    def gpg(day, *args):
        return subprocess.run(
            ["gpg", "--homedir", home, "--batch", "--quiet", "--pinentry-mode", "loopback", "--passphrase", "",
             f"--faked-system-time={day}T120000", *args],
            check=True, capture_output=True, text=True).stdout

    gpg(20230101, "--quick-gen-key", "test", "ed25519", "cert", "never")
    master = gpg(20230101, "--list-keys", "--with-colons").split("fpr:::::::::")[1].split(":")[0]
    gpg(20230101, "--quick-add-key", master, "ed25519", "sign", "1y")
    for day in (20230101, 20230701, 20240101):  # before the key expires
        if day > 20230101:
            gpg(day, "--quick-set-expire", master, "1y", "*")
        public = tmp_path / "public.asc"
        public.write_text(gpg(day, "--armor", "--export"))
        subprocess.run(["bash", script, public, str(day)], check=True)
    packets = subprocess.run(["gpg", "--list-packets", pkg / "files/yoicore-20240101.asc"],
                             check=True, capture_output=True, text=True, env={**os.environ, "GNUPGHOME": str(home)}).stdout
    assert packets.count("sigclass 0x18") == 3
    subprocess.run(["gpgconf", "--homedir", home, "--kill", "all"])
