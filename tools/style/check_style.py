#!/usr/bin/env python3
"""Check (or fix) every GDScript file in the Godot project against the style rules.

    python3 tools/style/check_style.py          report what breaks the rules, exit 1 if any
    python3 tools/style/check_style.py --fix    reformat first, then report what is left
"""

import argparse
import sys
from pathlib import Path
from typing import List

sys.path.insert(0, str(Path(__file__).resolve().parent))

from gdtoolkit.linter import DEFAULT_CONFIG, lint_code  # noqa: E402

from guide_format import format_source  # noqa: E402
from guide_rules import check_script, check_test_coverage, load_script  # noqa: E402

PROJECT = Path(__file__).resolve().parents[2] / "godot"
SOURCE_FOLDERS = ("scripts", "tests")


def find_scripts(project: Path) -> List[Path]:
    """The project's own scripts. Third-party add-ons are not ours to restyle."""
    return sorted(path for name in SOURCE_FOLDERS for path in (project / name).rglob("*.gd"))


def fix_script(path: Path) -> bool:
    """Reformat one file in place; true if it changed."""
    source = path.read_text(encoding="utf-8")
    formatted = format_source(source)
    if formatted == source:
        return False
    path.write_text(formatted, encoding="utf-8")
    return True


def review_script(path: Path) -> List[str]:
    """Everything wrong with one file, as 'line: [rule] message'."""
    script = load_script(path)
    problems = [f"{item.line}: [{item.rule}] {item.message}" for item in check_script(script)]
    for problem in lint_code(script.source, DEFAULT_CONFIG):
        problems.append(f"{problem.line}: [gdlint {problem.name}] {problem.description}")
    if format_source(script.source) != script.source:
        problems.append("1: [format] not formatted, run check_style.py --fix")
    return problems


def review_project(project: Path, fix: bool) -> int:
    """Review every script and print the result; the number of problems."""
    count = 0
    scripts = find_scripts(project)
    for path in scripts:
        name = path.relative_to(project)
        try:
            if fix and fix_script(path):
                print(f"reformatted {name}")
            problems = review_script(path)
        except Exception as error:  # pylint: disable=broad-except
            problems = [f"1: [parse] {str(error).splitlines()[0]}"]
        count += len(problems)
        for problem in problems:
            print(f"{name}:{problem}")
    for finding in check_test_coverage(project):
        count += 1
        print(f"[{finding.rule}] {finding.message}")
    print(f"{len(scripts)} scripts checked, {count} problem(s)")
    return count


def main() -> int:
    """Command line entry point."""
    options = argparse.ArgumentParser(description=__doc__)
    options.add_argument("--fix", action="store_true", help="reformat files before checking")
    return 1 if review_project(PROJECT, options.parse_args().fix) else 0


if __name__ == "__main__":
    sys.exit(main())
