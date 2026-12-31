"""Check the structure of the lockstep regions of m_qspi (PARA_ASIL_TARGET 1 and 2).
usage: dcls_check.py <flattened yosys JSON, not optimised across the regions> [<PARA_ASIL_TARGET>]
Rules: every region has one clock; no synchroniser cell and no latch is inside; every region input
starts, through logic only, at flops of the same clock or at top-level ports of the same clock domain."""
import sys, json, collections
net = sys.argv[1]
m = json.load(open(net))['modules']['m_qspi']
# Yosys names a flattened unnamed cell $flatten\\inst.\\inst.$type$file:line$n.
m['cells'] = {n.replace('$flatten', '').replace('\\', ''): c for n, c in m['cells'].items()}
# The two scan pins are constant outside scan test. They reach the regions through the reset multiplexers.
SCAN = ('i_scan_mode', 'i_rst_n_scan')
REG = {'gen_safe.u_dcls_serial.': ('i_clk_serial', SCAN), 'gen_safe.u_dcls_axi.': ('i_clk_axi', ('i_axi_',) + SCAN)}
if sys.argv[2:] == ['2']: REG['gen_safe.gen_asil_d.u_dcls_apb.'] = ('i_clk_apb', ('i_apb_', 'i_dma_') + SCAN)
port = {b: p for p, v in m['ports'].items() if v['direction'] == 'input' for b in v['bits']}
drv = {b: (n, c) for n, c in m['cells'].items() for p, bits in c['connections'].items()
       if c['port_directions'][p] == 'output' for b in bits}
def flop(c): return 'dff' in c['type'].lower() or c['type'].startswith('$mem')
def clock(c):
    out = set()
    for p in ('CLK', 'C', 'WR_CLK', 'RD_CLK'):
        for b in c['connections'].get(p, []):
            while isinstance(b, int) and b in drv and drv[b][1]['type'] in ('$_BUF_', '$buf', '$pos'): b = drv[b][1]['connections']['A'][0]
            if isinstance(b, int): out.add(port.get(b, 'net driven by ' + drv[b][0] if b in drv else 'net %s' % b))
    return out
bad = 0
for pre, (clk, okports) in REG.items():
    cells = {n: c for n, c in m['cells'].items() if n.startswith(pre)}
    clocks, lat, syn, flops, reset = collections.Counter(), [], [], 0, set()
    for n, c in cells.items():
        if 'latch' in c['type']: lat.append(n)
        if 'sync_2ff' in n.lower() or '_sync.' in n: syn.append(n)
        if flop(c):
            flops += len(c['connections']['Q']) if 'Q' in c['connections'] else 0
            for k in clock(c): clocks[k] += 1
    inner = {b for n, c in cells.items() for p, bits in c['connections'].items() if c['port_directions'][p] == 'output' for b in bits}
    start = {b for n, c in cells.items() for p, bits in c['connections'].items()
             if c['port_directions'][p] == 'input' and p not in ('CLK', 'C', 'R', 'ARST', 'WR_CLK', 'RD_CLK', 'SRST') for b in bits
             if isinstance(b, int) and b not in inner}
    # All region inputs are followed to flops and ports; combinational cells are passed.
    todo, seen, src, wrong = list(start), set(), collections.Counter(), collections.Counter()
    while todo:
        b = todo.pop()
        if b in seen: continue
        seen.add(b)
        if b in port:
            src['port'] += 1
            if not port[b].startswith(okports): wrong['port ' + port[b]] += 1
        elif b not in drv: wrong['undriven net %s' % b] += 1
        else:
            n, c = drv[b]
            if flop(c):
                src['flop'] += 1
                k = clock(c)
                if k != {clk}: wrong['flop %s, clock %s' % (n, sorted(k))] += 1
            else:
                todo += [x for p, bits in c['connections'].items() if c['port_directions'][p] == 'input' for x in bits if isinstance(x, int)]
    print('%s: %d cells, %d flops, clocks %s, %d input nets from %d flops and %d ports' %
          (pre[:-1], len(cells), flops, dict(clocks), len(start), src['flop'], src['port']))
    f = []
    if not flops: f.append('region not found')
    if set(clocks) != {clk}: f.append('clocks %s, expected %s' % (sorted(clocks), clk))
    f += ['latch ' + x for x in lat[:5]] + ['synchroniser ' + x for x in syn[:5]] + ['input from ' + x for x in list(wrong)[:10]]
    for x in f: print('  CHECK FAIL: ' + x)
    bad += len(f)
print('DCLS_CHECK %s' % ('FAIL' if bad else 'PASS'))
sys.exit(1 if bad else 0)
