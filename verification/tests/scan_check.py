"""Check that every flop of m_qspi is controllable from pins in scan mode (BUG-043).
usage: scan_check.py <flattened yosys JSON> <scan|func>
scan: i_scan_mode was tied to 1. Every flop clock is a clock pin and every asynchronous set or
      reset is a reset pin, or an AND of reset pins (the input flops of a reset synchronizer).
func: i_scan_mode was tied to 0. No flop is clocked or reset by the scan pins."""
import sys, json, collections
net, mode = sys.argv[1:3]
m = json.load(open(net))['modules']['m_qspi']
CLK = {'i_clk_apb', 'i_clk_axi', 'i_clk_serial'} | ({'i_clk_scan'} if mode == 'scan' else set())
RST = {'i_rst_n_apb', 'i_rst_n_axi', 'i_rst_n_serial'} | ({'i_rst_n_scan'} if mode == 'scan' else set())
port = {b: p for p, v in m['ports'].items() if v['direction'] == 'input' for b in v['bits']}
drv = {b: (n, c) for n, c in m['cells'].items() for p, bits in c['connections'].items()
       if c['port_directions'][p] == 'output' for b in bits}
def sources(b, seen=()):
    """Pins behind a net through AND gates only; anything else is named as it is."""
    if b in port: return {port[b]}
    if b not in drv or b in seen: return {'net %s' % b}
    n, c = drv[b]
    if c['type'] in ('$and', '$logic_and', '$_AND_'):
        return sources(c['connections']['A'][0], seen + (b,)) | sources(c['connections']['B'][0], seen + (b,))
    return {'%s %s' % (c['type'], n)}
bad = collections.Counter(); used = collections.Counter(); flops = 0
for n, c in m['cells'].items():
    con, w = c['connections'], len(c['connections'].get('Q', []))
    clk = con.get('CLK') or con.get('WR_CLK') or con.get('C')
    if not clk or c['type'].startswith('$print') or c['type'].startswith('$check'): continue
    flops += w
    for b in set(clk):
        s = sources(b)
        used[('clock', '+'.join(sorted(s)))] += w
        if mode == 'scan' and not (len(s) == 1 and s <= CLK): bad['clock from ' + ', '.join(sorted(s))] += w
        if mode == 'func' and any('_scan' in x for x in s): bad['functional clock from scan pin'] += w
    for p in ('ARST', 'ALOAD', 'SET', 'CLR'):
        for b in set(con.get(p, [])):
            if not isinstance(b, int): continue
            s = sources(b); used[('reset', '+'.join(sorted(s)))] += w
            if mode == 'scan' and not s <= RST: bad['reset from ' + ', '.join(sorted(s))] += w
            if mode == 'func' and any('_scan' in x for x in s): bad['functional reset from scan pin'] += w
for k, v in sorted(used.items()): print('  %s %-40s %5d flops' % (k[0], k[1], v))
for k, v in bad.items(): print('  CHECK FAIL: %s: %d flops' % (k, v))
print('SCAN_CHECK %s %s, %d flops' % (mode, 'FAIL' if bad or not flops else 'PASS', flops))
sys.exit(1 if bad or not flops else 0)
