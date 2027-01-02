"""A package renamed from now on must block its old name: see the header of profiles/moves."""
from pathlib import Path

REPO = Path(__file__).resolve().parents[2] / "repo/yoicore"
# The last line from before this rule.
LAST_OLD = "move sys-apps/portage app-admin/yoi-engine"


def test_renamed_packages_block_their_old_name():
    lines = [line for line in (REPO / "profiles/moves").read_text().splitlines() if line.startswith("move ")]
    for line in lines[lines.index(LAST_OLD):]:
        _, old, new = line.split()
        for ebuild in (REPO / new).glob("*.ebuild"):
            assert f"!{old}" in ebuild.read_text(), f"{ebuild.name} needs !{old} in RDEPEND"
