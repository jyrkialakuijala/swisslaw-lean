#!/usr/bin/env python3
"""The dated steps as a calendar file (iCalendar, RFC 5545).

  python3 -I tools/calendar_ics.py

Writes docs/data/law-ahead.ics, one event per:

* step of the law ahead (tools/upcoming.json): the acts it changes, the acts it brings,
  the circulars it repeals; an all-day event on the day;
* consultation of data/proposed.json: from its opening to its closing day;
* stage of FINMA's announced projects (data/finma-projects.json): consultation,
  adoption, entry into force, each given by FINMA as a quarter, so an event over the
  quarter, marked as planned.

The file is reproducible: the time stamp is the day the data were last asked, and the
identifiers are derived from the data. Subscribe to the file served with the views, or
import it.
"""
import json, pathlib, re

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "data" / "law-ahead.ics"


def esc(s):
    return s.replace("\\", "\\\\").replace(";", "\\;").replace(",", "\\,").replace("\n", "\\n")


def fold(line):
    """Lines of at most 75 octets, continued with a space (RFC 5545 3.1)."""
    out, cur = [], b""
    for ch in line:
        b = ch.encode()
        if len(cur) + len(b) > (75 if not out else 74):
            out.append(cur.decode())
            cur = b""
        cur += b
    out.append(cur.decode())
    return "\r\n ".join(out)


def ymd(d):
    return d.replace("-", "")


def quarter(q):
    """«Q3/26» → (first day, first day of the next quarter)."""
    m = re.fullmatch(r"Q([1-4])/(\d\d)", q or "")
    if not m:
        return None
    n, y = int(m.group(1)), 2000 + int(m.group(2))
    start = f"{y}{3 * n - 2:02d}01"
    end = f"{y + 1}0101" if n == 4 else f"{y}{3 * n + 1:02d}01"
    return start, end


def next_day(d):
    import datetime
    return (datetime.date.fromisoformat(d) + datetime.timedelta(days=1)).strftime("%Y%m%d")


def events():
    up = json.loads((ROOT / "tools" / "upcoming.json").read_text())
    proposed = json.loads((ROOT / "data" / "proposed.json").read_text())
    projects = json.loads((ROOT / "data" / "finma-projects.json").read_text())
    ev = []
    for s in up["steps"]:
        parts = [f"Changed: {', '.join(s['versions'])}."]
        if s["new"]:
            parts.append("New: " + ", ".join(f"{n['abbrev']} ({n['fullTitle'] if 'fullTitle' in n else n['title']})"
                                             for n in s["new"]) + ".")
        if s.get("repealedCirculars"):
            parts.append("Circulars repealed: " + ", ".join(f"FINMA-RS {c['id']} (by the {c['by']})"
                                                            for c in s["repealedCirculars"]) + ".")
        ev.append({"uid": f"step-{s['date']}", "start": ymd(s["date"]), "end": next_day(s["date"]),
                   "summary": f"Swiss financial-market law: step of {s['date']}",
                   "description": " ".join(parts) + " See docs/views.html#upcoming."})
    for p in proposed["steps"]:
        ev.append({"uid": f"proposed-{p['id']}", "start": ymd(p["opened"]), "end": next_day(p["closes"]),
                   "summary": f"Consultation: {p['title']}",
                   "description": f"Opened {p['opened']}, closes {p['closes']}. {p.get('announcement', '')}".strip()})
    for p in projects["projects"]:
        for stage, label in (("consultation", "consultation"), ("adoption", "adoption"), ("entry", "entry into force")):
            q = quarter(p.get(stage))
            if not q:
                continue
            what = ", ".join(f"FINMA-RS {c}" for c in p.get("circulars", [])) or p.get("ordinance", "")
            ev.append({"uid": f"finma-{p['id']}-{stage}", "start": q[0], "end": q[1],
                       "summary": f"FINMA, planned {label} ({p[stage]}): {p['title']}",
                       "description": f"{p['instrument'].capitalize()}" + (f"; {what}" if what else "")
                                      + f". From FINMA's overview of {projects['asOf']}: {projects['source']}"})
    return ev, max(projects["asOf"], json.loads((ROOT / "data" / "versions.json").read_text())["asked"])


def main():
    ev, asked = events()
    L = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//swisslaw-lean//law ahead//EN", "CALSCALE:GREGORIAN",
         "X-WR-CALNAME:Swiss financial-market law ahead"]
    for e in sorted(ev, key=lambda e: (e["start"], e["uid"])):
        L += ["BEGIN:VEVENT", f"UID:{e['uid']}@swisslaw-lean", f"DTSTAMP:{ymd(asked)}T000000Z",
              f"DTSTART;VALUE=DATE:{e['start']}", f"DTEND;VALUE=DATE:{e['end']}",
              fold(f"SUMMARY:{esc(e['summary'])}"), fold(f"DESCRIPTION:{esc(e['description'])}"),
              "TRANSP:TRANSPARENT", "END:VEVENT"]
    L.append("END:VCALENDAR")
    OUT.write_bytes(("\r\n".join(L) + "\r\n").encode())
    print(f"calendar: {len(ev)} events → {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
