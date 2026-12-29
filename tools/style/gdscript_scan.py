"""Small helpers that walk GDScript text while skipping strings and comments."""

from typing import Iterator, List, Tuple

OPENERS = "([{"
CLOSERS = ")]}"


def iter_code(source: str) -> Iterator[Tuple[int, str]]:
    """Yield (offset, character) for code only: string bodies and comments are left out."""
    index = 0
    quote = ""
    while index < len(source):
        if quote:
            if source[index] == "\\":
                index += 2
                continue
            if source.startswith(quote, index):
                index += len(quote)
                quote = ""
                continue
            index += 1
            continue
        char = source[index]
        if char == "#":
            newline = source.find("\n", index)
            index = len(source) if newline < 0 else newline
            continue
        if char in "\"'":
            quote = char * 3 if source.startswith(char * 3, index) else char
            index += len(quote)
            continue
        yield index, char
        index += 1


def code_only(source: str) -> str:
    """Return the source with every string and comment character blanked, line breaks kept."""
    kept = [char if char == "\n" else " " for char in source]
    for offset, char in iter_code(source):
        kept[offset] = char
    return "".join(kept)


def open_parens_per_line(source: str) -> List[int]:
    """For each line, count the round brackets that were already open where the line starts.

    A line that starts with closing brackets is counted as if they were already closed, because
    the closing bracket lines up with the statement that opened it.
    """
    code = code_only(source)
    counts: List[int] = []
    stack: List[str] = []
    for line in code.split("\n"):
        text = line.strip()
        leading = len(text) - len(text.lstrip(CLOSERS))
        still_open = stack[: len(stack) - leading] if leading else stack
        counts.append(still_open.count("("))
        for char in line:
            if char in OPENERS:
                stack.append(char)
            elif char in CLOSERS and stack:
                stack.pop()
    return counts
