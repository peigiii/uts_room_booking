"""Probe the public timetable's week echo before accepting future-week data.

This is read-only. Matching the week echo alone is NOT proof of dated sessions.
No staff labels, session cookies or credentials are written to the report.
"""
import argparse
import datetime as dt
import hashlib
import http.cookiejar
import json
from pathlib import Path
import time
from html.parser import HTMLParser
import urllib.parse
import urllib.request


class CoverageParser(HTMLParser):
    def __init__(self):
        super().__init__()
        self.week = None
        self.room = None
        self.in_room_select = False
        self.table_depth = 0
        self.table_text = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == 'input' and attrs.get('name') == 'week':
            self.week = attrs.get('value')
        if tag == 'select':
            self.in_room_select = attrs.get('name') == 'room'
        if tag == 'option' and self.in_room_select and 'selected' in attrs:
            self.room = attrs.get('value')
        if tag == 'table':
            self.table_depth += 1

    def handle_endtag(self, tag):
        if tag == 'table':
            self.table_depth -= 1
        if tag == 'select':
            self.in_room_select = False

    def handle_data(self, data):
        if self.table_depth and data.strip():
            self.table_text.append(' '.join(data.split()))


def check(start, output):
    root = Path(__file__).resolve().parents[1]
    rooms = json.loads((root / 'docs/timetable_public/rooms.json').read_text())
    room = next(r for r in rooms if r['room_id'].startswith('R111@'))
    opener = urllib.request.build_opener(
        urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()))

    def fetch(url):
        with opener.open(url, timeout=35) as response:
            if response.status != 200:
                raise RuntimeError(f'Unexpected HTTP status: {response.status}')
            return response.read().decode('utf-8')

    fetch('https://uts.timetablehub.com/')
    first = start - dt.timedelta(days=start.weekday())
    last = start + dt.timedelta(days=30)
    weeks = []
    current = first
    # The source's existing parameter represents Monday 05:00 in Malaysia.
    campus = dt.timezone(dt.timedelta(hours=8))
    while current <= last:
        stamp = int(dt.datetime.combine(current, dt.time(5), campus).timestamp())
        params = dict(semester='2026/27SEP', week=stamp, overlap='N',
                      department='', empty_room_only='N', room=room['room_id'])
        url = 'https://uts.timetablehub.com/local/sis/public/timetable/room.php?' + urllib.parse.urlencode(params)
        parser = CoverageParser()
        parser.feed(fetch(url))
        if parser.room != room['room_id'] or not parser.table_text or parser.week is None:
            raise RuntimeError('Unexpected source response; no coverage accepted')
        returned_date = dt.datetime.fromtimestamp(int(parser.week), campus).date()
        weeks.append(dict(requested_week_start=current.isoformat(), requested_week_parameter=stamp,
                          returned_week_start=returned_date.isoformat(), returned_week_parameter=int(parser.week),
                          week_parameter_matches=str(stamp) == parser.week,
                          timetable_text_sha256=hashlib.sha256('\n'.join(parser.table_text).encode()).hexdigest()))
        current += dt.timedelta(days=7)
        time.sleep(1.5)
    report = dict(checked_at=dt.datetime.now(campus).isoformat(), source='https://uts.timetablehub.com/local/sis/public/timetable/room.php',
                  room_id=room['room_id'], requested_from=start.isoformat(), requested_to=last.isoformat(),
                  checks=weeks, coverage_extension_allowed=False,
                  conclusion='Public source does not expose verifiable per-date future sessions. A matching week parameter alone does not authorize extending coverage.',
                  database_modified=False)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(report, indent=2) + '\n', encoding='utf-8')
    print(json.dumps(report, indent=2))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--from-date', type=dt.date.fromisoformat, required=True)
    parser.add_argument('--output', type=Path, default=Path('docs/timetable_public/future_coverage_check.json'))
    args = parser.parse_args()
    check(args.from_date, args.output)
