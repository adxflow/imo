#!/usr/bin/env python3
"""Static guard: module boundaries, GNAT filenames and project imports."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
allowed = {
    "gui": {"gui"},
    "database": {"database"},
    "net": {"net"},
    "web": {"web", "net"},
}
expected_projects = {
    "nat": set(),
    "nat_gui": {"nat"},
    "nat_database": {"nat"},
    "nat_net": {"nat"},
    "nat_web": {"nat_net"},
    "nat_gui_web": {"nat_web"},
}
assert {p.name for p in SRC.iterdir() if p.is_dir()} == set(allowed)
assert {p.stem for p in ROOT.glob("*.gpr")} == set(expected_projects)
assert (SRC / "nat.ads").read_text().strip() == "package NAT is\nend NAT;"
count = 0
for mod, dependencies in allowed.items():
    for path in (SRC / mod).rglob("*"):
        if path.suffix not in (".ads", ".adb"):
            continue
        source = path.read_text()
        # Strip Ada strings and line comments before examining the context.
        code = re.sub(r'"(?:[^"\n]|"")*"|--[^\n]*', "", source)
        declaration = re.search(
            r"(?im)^\s*(?:private\s+)?package\s+(?:body\s+)?(NAT\.[\w.]+)\s+(?:is|renames)\b",
            code,
        )
        assert declaration, f"missing package declaration: {path}"
        unit = declaration[1].lower()
        assert unit.split(".")[1] == mod, f"namespace mismatch: {path}"
        assert path.stem == unit.replace(".", "-"), f"GNAT filename mismatch: {path}"
        allowed_here = set(dependencies)
        if mod == "gui" and path.is_relative_to(SRC / "gui/backend/web"):
            allowed_here.add("web")
        for dep in re.findall(r"(?im)^\s*(?:private\s+|limited\s+)?with\s+NAT\.([\w]+)", code):
            assert dep.lower() in allowed_here, f"{path}: forbidden NAT.{dep} dependency"
        count += 1
for project, imports in expected_projects.items():
    content = (ROOT / (project + ".gpr")).read_text()
    actual = set(re.findall(r'(?im)^with\s+"([\w]+)\.gpr";', content))
    assert actual == imports, (project, actual, imports)
    for directory in re.findall(r'"((?:src|examples|tests)(?:/[\w/]+)?)"', content):
        assert (ROOT / directory).is_dir(), (project, directory)
test_root = ROOT / "tests"
assert {path.name for path in test_root.iterdir() if path.is_file()} == {"check-modules.py"}, \
    "Keep module tests and runners in their module folders"
for mod in allowed:
    assert (test_root / mod / "run.sh").is_file(), f"missing {mod} runner"
print(f"PASS: {count} Ada module files, empty root, {len(expected_projects)} project dependency boundaries and module-local test runners")
