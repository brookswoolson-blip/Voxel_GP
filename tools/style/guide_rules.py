"""Project rules that gdlint has no check for, built on gdtoolkit's own parser."""

import re
from pathlib import Path
from typing import Callable, List, NamedTuple

from gdtoolkit.parser import parser
from lark import Token, Tree

from gdscript_scan import code_only

MAX_FUNCTION_LINES = 35

# Built-in virtual methods in the order the style guide lists them; the rest share the last slot.
VIRTUAL_ORDER = ["_init", "_enter_tree", "_ready", "_process", "_physics_process"]
OTHER_VIRTUALS = {
    "_draw", "_exit_tree", "_get", "_get_property_list", "_gui_input", "_input", "_notification",
    "_set", "_shortcut_input", "_to_string", "_unhandled_input", "_unhandled_key_input",
}
UNTYPED = {
    "class_var_empty": "variable", "class_var_assigned": "variable",
    "func_var_empty": "variable", "func_var_assigned": "variable",
    "func_arg_regular": "parameter", "for_stmt": "loop variable",
}
MODEL_CALLS = re.compile(
    r"openai|anthropic|claude|chatgpt|\bgpt-?\d|gemini|generativelanguage|mistral|cohere|ollama"
    r"|huggingface|openrouter|\bllm\b|chat/completions",
    re.IGNORECASE,
)


class Finding(NamedTuple):
    """One thing that breaks a rule."""

    line: int
    rule: str
    message: str


class Script(NamedTuple):
    """A parsed script and everything the rules need to know about it."""

    path: Path
    source: str
    code: str
    tree: Tree
    is_test: bool


def load_script(path: Path) -> Script:
    """Read and parse one script."""
    source = path.read_text(encoding="utf-8")
    tree = parser.parse(source, gather_metadata=True)
    return Script(path, source, code_only(source), tree, path.name.startswith("test_"))


def _name(node: Tree) -> str:
    """The identifier a declaration introduces."""
    for child in node.scan_values(lambda value: isinstance(value, Token)):
        if child.type == "NAME":
            return str(child)
    return "?"


def _functions(tree: Tree) -> List[Tree]:
    """Every function definition, however deeply nested."""
    return list(tree.find_data("func_def"))


def check_types(script: Script) -> List[Finding]:
    """Variables, parameters and return values all state their type."""
    found = []
    for node in script.tree.iter_subtrees():
        if node.data in UNTYPED:
            text = f"{UNTYPED[node.data]} '{_name(node)}' has no type"
            found.append(Finding(node.meta.line, "static-typing", text))
    for header in script.tree.find_data("func_header"):
        line_end = script.code.find("\n", header.meta.end_pos - 1)
        if "->" not in script.code[header.meta.start_pos : line_end]:
            text = f"function '{_name(header)}' has no return type"
            found.append(Finding(header.meta.line, "static-typing", text))
    return found


INFERRED = re.compile(r"\bvar\s+(\w+)\s*:=\s*(.+)")
STATED = re.compile(r"\bvar\s+(\w+)\s*:\s*([\w.]+(?:\[[^\]=]*\])?)\s*=\s*(.+)")
CLEAR_TYPE = re.compile(r"^([A-Z]\w*(\.[A-Z]\w*)*(\.new)?\(|&?\"|true\b|false\b|.*\bas\s+[\w.]+\s*$)")


def check_inference(script: Script) -> List[Finding]:
    """`:=` only where the line itself shows the type, and no type stated twice."""
    found = []
    lines = script.source.split("\n")
    for number, code in enumerate(script.code.split("\n"), 1):
        raw = lines[number - 1]
        inferred = INFERRED.search(raw) if ":=" in code else None
        if inferred and not CLEAR_TYPE.match(inferred.group(2)):
            text = f"state the type of '{inferred.group(1)}': the line does not make it clear"
            found.append(Finding(number, "static-typing", text))
        stated = STATED.search(code)
        # int(x) and float(x) convert rather than construct, so there the type is still stated.
        builds = stated and stated.group(2)[0].isupper()
        if builds and re.match(re.escape(stated.group(2)) + r"(\.new)?\(", stated.group(3)):
            text = f"type of '{stated.group(1)}' is stated twice: use ':='"
            found.append(Finding(number, "static-typing", text))
    return found


def _function_rank(name: str, static: bool) -> int:
    """Where the style guide puts a function inside its class."""
    if name == "_static_init":
        return 0
    if static:
        return 2 if name.startswith("_") else 1
    if name in VIRTUAL_ORDER:
        return 3 + VIRTUAL_ORDER.index(name)
    if name in OTHER_VIRTUALS:
        return 8
    return 10 if name.startswith("_") else 9


def _check_body_order(body: Tree) -> List[Finding]:
    """Functions of one class in the guide's order, inner classes at the end."""
    found = []
    highest, highest_name = -1, ""
    for child in body.children:
        if not isinstance(child, Tree):
            continue
        if child.data == "class_def":
            rank, name = 99, _name(child)
        elif child.data in ("func_def", "static_func_def"):
            name = _name(child)
            rank = _function_rank(name, child.data == "static_func_def")
        else:
            continue
        if rank < highest:
            text = f"'{name}' belongs before '{highest_name}'"
            found.append(Finding(child.meta.line, "code-order", text))
        else:
            highest, highest_name = rank, name
    return found


def check_order(script: Script) -> List[Finding]:
    """The style guide's code order, for the script and each inner class."""
    found = _check_body_order(script.tree)
    for inner in script.tree.find_data("class_def"):
        found += _check_body_order(inner)
    return found


def check_function_length(script: Script) -> List[Finding]:
    """Functions stay short."""
    found = []
    for function in _functions(script.tree):
        length = function.meta.end_line - function.meta.line
        if length > MAX_FUNCTION_LINES:
            text = f"'{_name(function)}' has {length} lines, the limit is {MAX_FUNCTION_LINES}"
            found.append(Finding(function.meta.line, "short-functions", text))
    return found


def check_comments(script: Script) -> List[Finding]:
    """Every script says what it is for, and every function what it does."""
    lines = script.source.split("\n")
    found = []
    if not any(line.startswith("## ") for line in lines[:12]):
        found.append(Finding(1, "comments", "no '##' description at the top of the script"))
    if script.is_test:
        return found
    for function in _functions(script.tree):
        above = function.meta.line - 2
        while above >= 0 and lines[above].lstrip().startswith("@"):
            above -= 1
        if above < 0 or not lines[above].lstrip().startswith("#"):
            text = f"no comment above '{_name(function)}'"
            found.append(Finding(function.meta.line, "comments", text))
    return found


LINE_RULES = [
    (re.compile(r"&&|\|\|"), "boolean-operators", "use 'and' / 'or'"),
    (re.compile(r"!(?!=)"), "boolean-operators", "use 'not'"),
    (re.compile(r"(?<![\w.)\]])\.\d"), "numbers", "write the zero before the decimal point"),
    (re.compile(r"\b\d+\.(?![\d.\w])"), "numbers", "write the zero after the decimal point"),
    (re.compile(r"\b0x[0-9a-f]*[A-F]"), "numbers", "use lowercase hexadecimal letters"),
    (re.compile(r";"), "one-statement", "one statement per line"),
    (re.compile(r"^\s*(if|elif|else|for|while)\b.*:\s*\S+.*$"), "one-statement", ""),
    (re.compile(r"^\s*enum\b.*\{.*\S.*"), "enums", "write each enum member on its own line"),
]


def _is_inline_block(line: str) -> bool:
    """True if a block's body follows its colon on the same line."""
    depth = 0
    for position, char in enumerate(line):
        depth += (char in "([{") - (char in ")]}")
        if char == ":" and depth == 0:
            rest = line[position + 1 :]
            if re.match(r"\s*\w[\w.]*(\[.*\])?\s+in\b", rest):
                continue
            return bool(rest.strip())
    return False


def check_lines(script: Script) -> List[Finding]:
    """Rules that can be read off a single line."""
    found = []
    for number, line in enumerate(script.code.split("\n"), 1):
        for pattern, rule, message in LINE_RULES:
            if not pattern.search(line):
                continue
            if not message:
                if not _is_inline_block(line):
                    continue
                message = "put the body on its own line"
            found.append(Finding(number, rule, message))
    return found


def check_names(script: Script) -> List[Finding]:
    """File names in snake_case, matching the class name."""
    stem = script.path.stem
    found = []
    if not re.fullmatch(r"[a-z][a-z0-9]*(_[a-z0-9]+)*", stem):
        found.append(Finding(1, "file-name", "file names are snake_case"))
    named = re.search(r"^class_name\s+(\w+)", script.code, re.MULTILINE)
    if named:
        snake = re.sub(r"(?<=[a-z0-9])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])", "_", named.group(1))
        if snake.lower() != stem:
            found.append(Finding(1, "file-name", f"'{named.group(1)}' goes in {snake.lower()}.gd"))
    return found


def check_no_model_calls(script: Script) -> List[Finding]:
    """Nothing in the game calls an AI model: the engine and the language do the work."""
    found = []
    for number, line in enumerate(script.source.split("\n"), 1):
        match = MODEL_CALLS.search(line)
        if match:
            text = f"'{match.group(0)}': use the engine's own libraries, not an AI model"
            found.append(Finding(number, "no-model-calls", text))
    return found


CHECKS: List[Callable[[Script], List[Finding]]] = [
    check_types, check_inference, check_order, check_function_length, check_comments, check_lines,
    check_names, check_no_model_calls,
]


def check_script(script: Script) -> List[Finding]:
    """Run every rule on one script."""
    return sorted(finding for check in CHECKS for finding in check(script))


def check_test_coverage(project: Path) -> List[Finding]:
    """Every game script has a unit test file with accuracy tests and a performance test."""
    found = []
    for path in sorted((project / "scripts").rglob("*.gd")):
        test = project / "tests" / "unit" / f"test_{path.name}"
        name = path.relative_to(project)
        if not test.exists():
            found.append(Finding(1, "unit-tests", f"{name} has no {test.relative_to(project)}"))
            continue
        tests = re.findall(r"^func (test_\w+)", test.read_text(encoding="utf-8"), re.MULTILINE)
        timed = [entry for entry in tests if entry.startswith("test_performance")]
        if not timed:
            found.append(Finding(1, "unit-tests", f"{test.name} has no test_performance_* test"))
        if len(tests) == len(timed):
            found.append(Finding(1, "unit-tests", f"{test.name} has no accuracy test"))
    return found
