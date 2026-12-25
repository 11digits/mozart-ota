#!/usr/bin/env python3
"""Generate updates.json (LineageOS Updater format) from the SourceForge RSS feed
of the unofficial LineageOS builds for Huawei MediaPad M2 8.0 (mozart)."""
import json
import re
import urllib.request
from email.utils import parsedate_to_datetime
from pathlib import Path
from datetime import timezone

RSS = "https://sourceforge.net/projects/mozart-android/rss?path=/rom"
OUT = Path(__file__).resolve().parent.parent / "updates.json"
NAME_RE = re.compile(
    r"^lineage-(?P<version>\d+(?:\.\d+)+)-\d{8}-(?P<romtype>[A-Z]+)-mozart\.zip$"
)


def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": "mozart-ota/1.0"})
    with urllib.request.urlopen(req, timeout=60) as resp:
        return resp.read().decode("utf-8", "replace")


def main():
    xml = fetch(RSS)
    updates = []
    for item in re.findall(r"<item>(.*?)</item>", xml, re.S):
        m = re.search(r"<title><!\[CDATA\[(.*?)\]\]></title>", item)
        link = re.search(r"<link>(.*?)</link>", item)
        pub = re.search(r"<pubDate>(.*?)</pubDate>", item)
        size = re.search(r'<media:content[^>]*filesize="(\d+)"', item)
        md5 = re.search(r'<media:hash algo="md5">([0-9a-fA-F]{32})</media:hash>', item)
        if not (m and link and pub and size and md5):
            continue
        filename = m.group(1).strip().rsplit("/", 1)[-1]
        nm = NAME_RE.match(filename)
        if not nm:
            continue
        dt = parsedate_to_datetime(pub.group(1).strip().replace(" UT", " GMT"))
        if dt.tzinfo is None:
            dt = dt.replace(tzinfo=timezone.utc)
        updates.append({
            "datetime": int(dt.timestamp()),
            "filename": filename,
            "id": md5.group(1).lower(),
            "romtype": nm.group("romtype"),
            "size": int(size.group(1)),
            "url": link.group(1).strip(),
            "version": nm.group("version"),
        })
    updates.sort(key=lambda u: u["datetime"], reverse=True)
    OUT.write_text(json.dumps({"response": updates}, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {OUT} with {len(updates)} updates")


if __name__ == "__main__":
    main()
