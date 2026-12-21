"""Anderson-Rubin sets for the APRA instruments (Online Appendix S5).

Two designs, at horizons 0, 4, 8 and 12:
  four cities, common controls (the rows of common3.py): each APRA measure as the
    only instrument (Table S5.2), the benchmark and the cap together, and all
    three measures (the notes to Table S5.2); outcomes are prices and the price
    lead over new-lease rents;
  five cities (the rows of ext.py): the three measures together (Table S5.1 and
    its notes); outcomes are prices, CPI rents and new-lease rents.
A value b0 of the response enters the 90 percent set when the Driscoll-Kraay
Wald test of the instruments, in a regression of y - b0*x on the instruments
after the controls and city effects are partialled out, does not reject at the
10 percent level. The grid runs from -1 to 1 in steps of 0.001, and from -1.5
to 1.5 for the three measures together. A set that reaches an end of the grid
has an undetermined endpoint; pieces counts its separate intervals.
Writes results/apra_variants/ar_sets.csv."""
import numpy as np, pandas as pd
from scipy import stats
from paths import OUT_VARIANTS as OUT
from data import load, CFG as cfg, C4, C5
from est import demean
from est2 import fit2, resid
d = load()
ZS = ['lim', 'ioc', 'buf']

def quarter_sums(S, t):
    """Scores summed within each quarter, quarters in order, as est.dk does."""
    return pd.DataFrame(S).groupby(t.values).sum().sort_index().values

def dk_sums(T, L=4):
    O = T.T @ T
    for l in range(1, L + 1):
        w = 1 - l / (L + 1); G = T[l:].T @ T[:-l]; O += w * (G + G.T)
    return O

def ar_set(df, y, zs, ctrl, lim, L=4):
    W = demean(df, list(dict.fromkeys([y, 'X'] + zs + ctrl)), False); C = W[ctrl].values
    Y = resid(W[y].values, C); X = resid(W['X'].values, C); Z = resid(W[zs].values, C); t = df['q']
    A = np.linalg.inv(Z.T @ Z)
    bY = A @ Z.T @ Y; bX = A @ Z.T @ X                   # y - b0*x on Z is linear in b0
    TY = quarter_sums(Z * (Y - Z @ bY)[:, None], t); TX = quarter_sums(Z * (X - Z @ bX)[:, None], t)
    grid = np.round(np.arange(-lim, lim + 1e-9, 0.001), 3); p = np.empty(len(grid))
    for i, b0 in enumerate(grid):
        b = bY - b0 * bX; V = A @ dk_sums(TY - b0 * TX, L) @ A
        p[i] = 1 - stats.chi2.cdf(float(b @ np.linalg.solve(V, b)), len(zs))
    acc = p > 0.10
    out = dict(grid_lo=-lim, grid_hi=lim, empty=not acc.any(), set_lo=np.nan, set_hi=np.nan, pieces=0, at_edge=False)
    if acc.any():
        out.update(set_lo=grid[acc].min(), set_hi=grid[acc].max(), at_edge=bool(acc[0] or acc[-1]),
                   pieces=int(acc[0]) + int(np.sum(acc[1:] & ~acc[:-1])))
    return out

rows = []
# Four cities, common controls
for zs, lim in [(['ioc'], 1.0), (['lim'], 1.0), (['buf'], 1.0), (['lim', 'ioc'], 1.0), (ZS, 1.5)]:
    for h in [0, 4, 8, 12]:
        x = d[d.city.isin(C4)].copy(); g = x.groupby('city')
        for v in ['lp', 'ln', 'lr', 'li']: x['Y_' + v] = g[v].shift(-h) - g[v].shift(1)
        x['X'] = x['Y_li']; x['gap1'] = x.Y_lp - x.Y_ln
        ctrl = [f'{v}_l{j}' for v in ['di', 'dp', 'dn', 'dr'] for j in range(1, 5)] + ['tight_l1', 'dc_l1']
        x = x.dropna(subset=['Y_lp', 'Y_ln', 'Y_lr', 'X'] + ZS + ctrl)
        for y, nm in [('Y_lp', 'Prices'), ('gap1', 'Price lead over new-lease rents')]:
            r = fit2(x, y, 'X', zs, ctrl, False); s = ar_set(x, y, zs, ctrl, lim)
            rows.append(dict(design='Four cities, common controls', instruments='+'.join(zs), outcome=nm, h=h,
                             **{k: r.get(k, np.nan) for k in ['n', 'F', 'iv', 'iv_se', 'ols', 'ar_p', 'J_p']}, **s))
# Five cities, the three measures together
for name, yv, own, cs in cfg:
    if yv == 'li': continue
    for h in [0, 4, 8, 12]:
        x = d[d.city.isin(cs)].copy(); g = x.groupby('city')
        x['Y'] = g[yv].shift(-h) - g[yv].shift(1); x['X'] = g['li'].shift(-h) - g['li'].shift(1)
        ctrl = [f'di_l{j}' for j in range(1, 5)] + [f'{own}_l{j}' for j in range(1, 5)] + ['tight_l1', 'dc_l1']
        x = x.replace([np.inf, -np.inf], np.nan).dropna(subset=['Y', 'X'] + ZS + ctrl)
        r = fit2(x, 'Y', 'X', ZS, ctrl, False); s = ar_set(x, 'Y', ZS, ctrl, 1.5)
        rows.append(dict(design='Five cities', instruments='+'.join(ZS), outcome=name, h=h,
                         **{k: r.get(k, np.nan) for k in ['n', 'F', 'iv', 'iv_se', 'ols', 'ar_p', 'J_p']}, **s))
R = pd.DataFrame(rows); R.to_csv(OUT / 'ar_sets.csv', index=False)
pd.set_option('display.width', 250); pd.set_option('display.max_rows', 200)
print(R[['design', 'instruments', 'outcome', 'h', 'F', 'iv', 'set_lo', 'set_hi', 'empty', 'at_edge', 'pieces', 'n']].round(3).to_string(index=False))
