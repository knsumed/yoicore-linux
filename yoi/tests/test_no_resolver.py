# SPDX-License-Identifier: GPL-2.0-only
"""U-YOI-8: yoi must never contain or import a dependency resolver (ADR-1)."""

import ast
from pathlib import Path

FORBIDDEN = {
    "_emerge.depgraph",
    "_emerge.resolver",
    "_emerge.create_depgraph_params",
    "_emerge.Scheduler",
    "portage.dep.dep_check",
}
SOURCES = sorted((Path(__file__).resolve().parents[1] / "yoi").rglob("*.py"))


def _imports(path: Path):
    tree = ast.parse(path.read_text(), filename=str(path))
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            for alias in node.names:
                yield alias.name
        elif isinstance(node, ast.ImportFrom) and node.module:
            yield node.module
            for alias in node.names:
                yield f"{node.module}.{alias.name}"


def test_sources_found():
    assert len(SOURCES) >= 8


def test_no_resolver_imports():
    bad = [(p.name, mod) for p in SOURCES for mod in _imports(p)
           if any(mod == f or mod.startswith(f + ".") for f in FORBIDDEN)
           or mod.startswith("_emerge")]
    assert bad == []


def test_no_dynamic_import_of_emerge_internals():
    for p in SOURCES:
        text = p.read_text()
        assert "__import__(" not in text and "importlib" not in text, p.name
