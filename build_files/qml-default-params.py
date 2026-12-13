#!/usr/bin/python3
"""Build-time fix for Plasma Mobile's app switcher (swipe up from the bottom).

plasma-mobile 6.8.4's KWin effect "mobiletaskswitcher" has QML functions that
mix typed parameters with default values, e.g.
    function openApp(index: int, duration = 200): void {
Fedora 45's Qt (6.12) refuses that ("Type annotations on default parameters are
not supported"), so the whole effect fails to load and the bottom-edge swipe
does nothing. Dropping the type annotations from such functions only (keeping
the defaults) makes them plain JavaScript functions with the same behaviour.

Usage: qml-default-params.py DIR   -> prints "patched N" (0 when not needed)
"""
import pathlib, re, sys

FUNC = re.compile(r"^(\s*function\s+\w+\s*)\(")
PARAM = re.compile(r"^\s*(\w+)\s*:\s*[\w.<>]+\s*(=.*)?$", re.S)


def split_top(s):
    out, depth, cur = [], 0, ""
    for ch in s:
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
        if ch == "," and depth == 0:
            out.append(cur)
            cur = ""
        else:
            cur += ch
    out.append(cur)
    return out


def fix_line(line):
    m = FUNC.match(line)
    if not m:
        return line
    start = m.end()  # just after "("
    depth, i = 1, start
    while i < len(line) and depth:
        depth += {"(": 1, ")": -1}.get(line[i], 0)
        i += 1
    if depth:
        return line  # signature spans lines: leave it
    params = split_top(line[start:i - 1])
    if not any("=" in p for p in params) or not any(PARAM.match(p) for p in params):
        return line
    new = []
    for p in params:
        pm = PARAM.match(p)
        new.append(" " + pm.group(1) + (" " + pm.group(2).strip() if pm.group(2) else "") if pm else p)
    new[0] = new[0].lstrip()
    rest = re.sub(r"^\s*:\s*[\w.<>]+\s*\{", " {", line[i:])
    return m.group(1) + "(" + ",".join(new) + ")" + rest


n = 0
for f in sorted(pathlib.Path(sys.argv[1]).rglob("*.qml")):
    old = f.read_text().splitlines(keepends=True)
    new = [fix_line(l) for l in old]
    changed = sum(a != b for a, b in zip(old, new))
    if changed:
        f.write_text("".join(new))
        n += changed
        for a, b in zip(old, new):
            if a != b:
                print(f"{f.name}: {b.strip()[:160]}")
print(f"patched {n}")
