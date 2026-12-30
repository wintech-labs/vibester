#!/usr/bin/env python3
"""Compares rules/apple.md with Apple's live App Review Guidelines.

Prints the page's "Last Updated" date and the guideline numbers that are only
on the page or only in the file. Standard library only; sends nothing but the
page request.

Usage: python3 check_apple_rules.py [saved-page.html]
Exit: 0 in sync, 1 differences, 2 page could not be read.
"""

import html
import re
import sys
import urllib.request
from pathlib import Path

URL = "https://developer.apple.com/app-store/review/guidelines/"
RULES = Path(__file__).resolve().parent.parent / "rules" / "apple.md"
NUMBER = r"[1-5]\.\d{1,2}(?:\.\d{1,2})?"


def page_text(source: str) -> str:
    source = re.sub(r"(?s)<(script|style)\b.*?</\1>", "", source)
    source = re.sub(r"<(?:li|p|h\d|div|br)\b[^>]*>", "\n", source)
    text = html.unescape(re.sub(r"<[^>]+>", "", source))
    return re.sub(r"\s*\n\s*", "\n", re.sub(r"[ \t\xa0]+", " ", text))


def key(number: str):
    return [int(part) for part in number.split(".")]


def main() -> int:
    try:
        if len(sys.argv) > 1:
            source = Path(sys.argv[1]).read_text(errors="replace")
        else:
            request = urllib.request.Request(URL, headers={"User-Agent": "Mozilla/5.0"})
            with urllib.request.urlopen(request, timeout=30) as response:
                source = response.read().decode("utf-8", "replace")
    except OSError as error:
        print(f"Could not read the page: {error}")
        return 2
    text = page_text(source)
    live = set(re.findall(rf"(?m)^({NUMBER})(?=[ (]|$)", text))
    if len(live) < 50:
        print("The page changed shape: read it by hand.")
        return 2
    rules = RULES.read_text()
    ours = set(re.findall(rf"(?m)^\| ({NUMBER}) \|", rules))
    date = re.search(r"Last Updated: ([^\n]+)", text)
    noted = re.search(r"Last Updated: ([A-Z][a-z]+ \d+, \d{4})", rules)
    live_date = date.group(1).strip() if date else "not found"
    our_date = noted.group(1) if noted else "not found"
    new, gone = sorted(live - ours, key=key), sorted(ours - live, key=key)
    print(f"Page: {live_date} | rules/apple.md: {our_date}")
    print(f"Guidelines on the page: {len(live)} | in the file: {len(ours)}")
    print("Only on the page:", ", ".join(new) or "none")
    print("Only in the file:", ", ".join(gone) or "none")
    if live_date != our_date:
        print("The date differs: read the changed guidelines and update the file.")
    return 1 if new or gone or live_date != our_date else 0


if __name__ == "__main__":
    sys.exit(main())
