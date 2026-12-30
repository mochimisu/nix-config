"""Verify local Markdown links and heading anchors in a repository source tree."""

import re
from pathlib import Path
from urllib.parse import unquote, urlsplit


def markdown_lines(path):
    fence = None
    for number, line in enumerate(path.read_text().splitlines(), 1):
        marker = line.lstrip()[:3]
        if marker in {"```", "~~~"}:
            if fence is None:
                fence = marker
            elif marker == fence:
                fence = None
        elif fence is None:
            yield number, line


def anchors(path):
    used = set()
    for _, line in markdown_lines(path):
        if match := re.match(r"^#{1,6}\s+(.+)", line):
            slug = re.sub(r"[^\w -]", "", match[1].strip().lower()).replace(" ", "-")
            name = slug
            i = 0
            while name in used:
                i += 1
                name = f"{slug}-{i}"
            used.add(name)
    return used


def main():
    root = Path.cwd()
    problems = []
    count = 0
    for doc in sorted(root.rglob("*.md")):
        for number, line in markdown_lines(doc):
            for raw in re.findall(r"\[[^\]]*\]\(([^)\s]+)\)", line):
                link = urlsplit(raw)
                if link.scheme or link.netloc:
                    continue
                count += 1
                path = (doc.parent / unquote(link.path)).resolve() if link.path else doc
                if not path.is_relative_to(root) or not path.exists():
                    problems.append(f"{doc.relative_to(root)}:{number}: missing {raw}")
                elif link.fragment and path.suffix == ".md":
                    if unquote(link.fragment) not in anchors(path):
                        problems.append(f"{doc.relative_to(root)}:{number}: missing heading {raw}")
    for problem in problems:
        print(problem)
    print(f"Checked {count} local Markdown links, {len(problems)} broken.")
    return bool(problems)


if __name__ == "__main__":
    raise SystemExit(main())
