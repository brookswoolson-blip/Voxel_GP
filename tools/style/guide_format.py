"""Format GDScript with gdformat, then apply the official guide's rules that gdformat differs on.

The official style guide and gdformat disagree in two places, and the guide wins:
  * the guide indents continuation lines inside round brackets by two levels, gdformat by one;
  * the guide puts a space inside the braces of a one-line dictionary, gdformat does not.
"""

from gdtoolkit.formatter import format_code

from gdscript_scan import iter_code, open_parens_per_line

# gdformat wraps here, which leaves room for the extra indent and stays under the 100 limit.
WRAP_AT = 88


def indent_continuations(source: str) -> str:
    """Add the guide's second indent level to every line inside open round brackets."""
    extra = open_parens_per_line(source)
    lines = source.split("\n")
    return "\n".join(
        "\t" * extra[number] + line if line.strip() else line
        for number, line in enumerate(lines)
    )


def space_braces(source: str) -> str:
    """Put one space inside the braces of dictionaries written on a single line."""
    inserts = []
    stack = []
    for offset, char in iter_code(source):
        if char == "{":
            stack.append(offset)
        elif char == "}" and stack:
            start = stack.pop()
            body = source[start + 1 : offset]
            if "\n" in body or not body.strip():
                continue
            if not body.startswith(" "):
                inserts.append(start + 1)
            if not body.endswith(" "):
                inserts.append(offset)
    for position in sorted(inserts, reverse=True):
        source = source[:position] + " " + source[position:]
    return source


def format_source(source: str) -> str:
    """Return the source as the style guide wants it."""
    return space_braces(indent_continuations(format_code(source, WRAP_AT)))
