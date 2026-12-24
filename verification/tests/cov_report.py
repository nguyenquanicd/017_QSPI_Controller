#!/usr/bin/env python3
"""Merge the Verilator coverage files of m_qspi and report line, expression, toggle and FSM coverage.

usage: cov_report.py [-x exclusions] [-g goal] [-l] file.dat ...
  -g  goal in percent: GOAL PASS only when every type is above it in every module
  -l  list every point that is neither hit nor excluded

A point is one RTL place (module, line, column, name). Its count is summed over all instances,
configurations, benches and seeds. The "raw" table has no exclusions. An exclusion that names a point
some test did hit is wrong and an exclusion that names nothing is out of date: both fail the goal.
"""
import argparse
import collections
import glob
import re
import sys

KIND = {'toggle': 'toggle', 'line': 'line', 'branch': 'line', 'expr': 'expr', 'fsm_state': 'fsm_state', 'fsm_arc': 'fsm_arc'}


def parse(key):
    """Return (type, file, line, column, name) of one coverage key, or None for other files."""
    d = dict(kv.split('\x02', 1) for kv in key.split('\x01') if '\x02' in kv)
    f = re.split(r'[\\/]', d.get('f', ''))[-1]
    t = KIND.get(d.get('t') or d.get('page', '').split('/')[0].replace('v_', ''))
    if t is None or not re.match(r'm_(qspi|vlsit_csr_qspi)', f):
        return None
    name = d.get('o', '')
    if 'Fv' in d:   # FSM points carry the instance path; drop it so the benches merge
        name = '%s %s->%s' % (re.sub(r'^\S*\.(?=\w+::)', '', name), d.get('Ff', ''), d.get('Ft', ''))
    return t, f, int(d.get('l', 0)), int(d.get('n', 0) or 0), name.strip()


def load(patterns):
    points, memo = collections.Counter(), {}
    for p in patterns:
        files = glob.glob(p)
        if not files:
            sys.exit('no coverage file ' + p)
        for fn in files:
            with open(fn, encoding='latin-1') as fh:
                for ln in fh:
                    if ln.startswith("C '"):
                        key, cnt = ln[3:].rsplit("' ", 1)
                        if key not in memo:
                            memo[key] = parse(key)
                        if memo[key]:
                            points[memo[key]] += int(cnt)
    return points


class Exclusion:
    """One line: toggle|const <file> <signal>[<hi>:<lo>] # reason, or expr|line <file> <text in the name> # reason.

    const is a toggle entry for a net with a fixed value; its step from the simulator's initial value at time 0
    (0->1) is no sign of a wrong entry, a 1->0 change is.
    """

    def __init__(self, text, reason):
        self.text, self.reason, self.points, self.hit = text, reason, 0, 0
        self.type, self.file, what = text.split(None, 2)
        self.const = self.type == 'const'
        if self.const:
            self.type = 'toggle'
        m = re.match(r'(.+?)\[(\d+)(?::(\d+))?\]$', what) if self.type == 'toggle' else None
        self.what = m.group(1) if m else what
        self.hi = int(m.group(2)) if m else None
        self.lo = int(m.group(3) or m.group(2)) if m else None

    def match(self, k):
        if k[0] != self.type or k[1] != self.file:
            return False
        if self.type != 'toggle':
            return self.what in k[4]
        m = re.match(r'(.+?)(?:\[(\d+)\])?:[01]->[01]$', k[4])
        if not m or m.group(1) != self.what:
            return False
        return self.hi is None or (m.group(2) is not None and self.lo <= int(m.group(2)) <= self.hi)


def table(title, tot, types):
    print(title)
    print('%-31s' % 'module' + ''.join('%21s' % t for t in types))
    for f in sorted({f for _, f in tot}, key=lambda s: (s == 'TOTAL', s)):
        row = '%-31s' % f
        for t in types:
            h, n = tot.get((t, f), (0, 0))
            row += '%21s' % ('%d/%d %6.2f%%' % (h, n, 100.0 * h / n) if n else '-')
        print(row)
    print()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('-x')
    ap.add_argument('-g', type=float)
    ap.add_argument('-l', action='store_true')
    ap.add_argument('dat', nargs='+')
    a = ap.parse_args()
    points = load(a.dat)
    ex = []
    if a.x:
        with open(a.x, encoding='utf-8') as fh:
            for ln in fh:
                text, _, reason = ln.strip().partition(' # ')
                if text and not text.startswith('#'):
                    if not reason:
                        sys.exit('exclusion without a reason: ' + ln)
                    ex.append(Exclusion(text.strip(), reason.strip()))
    raw, net, miss = {}, {}, []
    by_file = collections.defaultdict(list)
    for e in ex:
        by_file[e.type, e.file].append(e)
    for k, c in sorted(points.items()):
        hits = [e for e in by_file[k[0], k[1]] if e.match(k)]
        for e in hits:
            e.points += 1
            e.hit += c > 0 and not (e.const and k[4].endswith(':0->1'))
        for tot in ([raw] if hits else [raw, net]):
            for f in (k[1], 'TOTAL'):
                h, n = tot.get((k[0], f), (0, 0))
                tot[k[0], f] = (h + (c > 0), n + 1)
        if not hits and not c:
            miss.append(k)
    types = [t for t in ('line', 'expr', 'fsm_state', 'fsm_arc', 'toggle') if (t, 'TOTAL') in raw]
    table('Raw coverage, nothing excluded', raw, types)
    if ex:
        table('Coverage without the points that cannot change (cov_exclusions.txt)', net, types)
        print('excluded points: ' + ', '.join('%s %d of %d' % (t, raw[t, 'TOTAL'][1] - net[t, 'TOTAL'][1], raw[t, 'TOTAL'][1]) for t in types))
    bad = [e for e in ex if e.hit or not e.points]
    for e in bad:
        print('WRONG EXCLUSION %s: %d points, %d of them hit' % (e.text, e.points, e.hit))
    if a.g is not None:
        low = ['%s %s' % k for k, (h, n) in sorted(net.items()) if 100.0 * h <= a.g * n]
        for s in low:
            print('BELOW GOAL ' + s)
        print('GOAL %s: every type above %g %% in every module' % ('FAIL' if low or bad else 'PASS', a.g))
    if a.l:
        print('\nuncovered points: %d' % len(miss))
        for k in miss:
            print('MISS %s %s:%d:%d %s' % k)


main()
