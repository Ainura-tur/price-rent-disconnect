"""Update the window, composition, and pre-pandemic checks with the archived inputs.
Usage: OPENBLAS_NUM_THREADS=1 python run_sensitivity.py REPO OUTPUT (see analysis/README.md).
"""
import argparse
from pathlib import Path
import numpy as np
import pandas as pd
from run_matched_validation import read_panel, design, regress, boot_counts, bands, HORIZONS, MIN_SHARE

P = pd.Period
BASE = ['di', *[f'credit{k}' for k in range(1,5)], 'tight', 'cash']
NAMES = ['price','new','cpi']
LAGS = [[f'{name}{i}' for i in range(1,5)] for name in NAMES]


def path_estimates(panel, shock, predicate, controls, common, rng, draws=399):
    frames = []
    for h in HORIZONS:
        out = [f'{y}_h{h}' for y in NAMES]
        all_ctrl = BASE + sum(LAGS, [])
        extras = [f'{v}{h}' for v in controls] if h else []
        rows = panel[predicate(panel.q, h)].dropna(subset=all_ctrl+out+extras)
        frames.append((rows, out, extras))
    qmap = pd.PeriodIndex(sorted(frames[0][0].q.unique()), freq='Q')
    des = [[design(f, BASE+lag+extra,[y],qmap) for lag,y in zip(LAGS,o)]
           if not common else [design(f,BASE+sum(LAGS,[])+extra,o,qmap)]
           for f,o,extra in frames]

    def estimate(w, se=False):
        if common:
            if se:
                return tuple(np.stack(z) for z in zip(*[regress(d[0],w,shock,True) for d in des]))
            return np.stack([regress(d[0],w,shock) for d in des])
        if se:
            results = np.array([[regress(d,w,shock,True) for d in h] for h in des]).squeeze(-1)
            return results[:,:,0],results[:,:,1]
        return np.array([[regress(d,w,shock)[0] for d in h] for h in des])

    pe,se = estimate(np.ones(len(qmap)),True)
    bs = np.zeros((draws,13,3))*np.nan
    for i,weights in enumerate(boot_counts(len(qmap),8,draws,rng)):
        try:
            bs[i] = estimate(weights)
        except ValueError:
            continue
    ok = np.isfinite(bs).all(axis=(1,2))
    if ok.sum() < MIN_SHARE*draws:
        raise RuntimeError(f'only {ok.sum()} of {draws} resamples are usable')
    gap = pe[:,:2]-pe[:,1:3]
    g = bs[:,:,:2]-bs[:,:,1:3]
    # Main common-control tests use both gaps. Older outcome-specific
    # comparisons use a band over horizons for the new-lease–CPI gap only.
    idx = slice(None) if common else slice(1,None)
    lo,hi = bands(gap[:,idx],g[ok,:,idx])
    prob = (g[ok]>0).mean(axis=0)
    table = pd.DataFrame(pe,columns=NAMES)
    for j,name in enumerate(NAMES):
        table[name+'_se'] = se[:,j]
    table['n'] = [len(f) for f,_,_ in frames]
    table['draws'] = sum(ok)
    table['gap'] = gap[:,1]
    table['gap_lo'] = lo[:,-1]
    table['gap_hi'] = hi[:,-1]
    table['gap_prob'] = prob[:,1]
    return table,bs


def many_draws(des,counts,shock,chunk=5000):
    """The estimate of regress() in every draw. It adds up cross-products by quarter once and
    then reweights them. Rank-deficient draws give missing values."""
    x,y,t = des
    size = np.sqrt((x**2).sum(axis=0))
    z = x/size
    quarters,k = counts.shape[1],x.shape[1]
    xx,xy = np.zeros((quarters,k,k)),np.zeros((quarters,k))
    np.add.at(xx,t,z[:,:,None]*z[:,None,:])
    np.add.at(xy,t,z*y)
    out = np.full(len(counts),np.nan)
    for start in range(0,len(counts),chunk):
        w = counts[start:start+chunk]
        lhs = np.tensordot(w,xx,1)
        scale = np.sqrt(np.einsum('ijj->ij',lhs))
        scale[scale == 0] = 1
        ok = np.linalg.eigvalsh(lhs/(scale[:,:,None]*scale[:,None,:]))[:,0] > 1e-10
        rows = start+np.flatnonzero(ok)
        out[rows] = np.linalg.solve(lhs[ok],(w[ok]@xy)[:,:,None])[:,0,0]/size[0]*shock
    return out


def pre2020_comparison(panel,shock,draws=99999,block=8,seed=20261209):
    """Windows ending by 2019 against the full sample, outcome-specific lags (Online Appendix S3).
    Each draw resamples the origin quarters of the full sample and re-estimates both, so the
    difference between them is paired. The p-value is two-sided: twice the smaller share of
    draws on either side of zero, with ties on both sides. The last two columns add a control
    over the window."""
    controls = BASE+sum(LAGS,[])
    first = panel.dropna(subset=controls+[f'{y}_h0' for y in NAMES])
    qmap = pd.PeriodIndex(sorted(first.q.unique()),freq='Q')
    counts = np.array(boot_counts(len(qmap),block,draws,np.random.default_rng(seed)),float)
    one = np.ones(len(qmap))

    def designs(h,windows_2019,extra=None):
        out = [f'{y}_h{h}' for y in NAMES]
        added = [f'{extra}{h}'] if extra else []
        rows = panel[panel.q+h <= P('2019Q4')] if windows_2019 else panel
        rows = rows.dropna(subset=controls+out+added)
        return [design(rows,BASE+lag+added,[y],qmap) for lag,y in zip(LAGS,out)]

    table = []
    for h in (4,8,12):
        full,early = designs(h,False),designs(h,True)
        paths = np.stack([[many_draws(d,counts,shock) for d in des] for des in (full,early)])
        for i in range(25):                       # the fast estimates equal those of regress()
            for des,path in zip((full,early),paths):
                for d,values in zip(des,path):
                    if np.isfinite(values[i]):
                        assert abs(regress(d,counts[i],shock)[0]-values[i]) < 1e-10
        ok = np.isfinite(paths).all(axis=(0,1))
        if ok.sum() < MIN_SHARE*draws:
            raise RuntimeError(f'only {ok.sum()} of {draws} resamples are usable')
        for j,y in enumerate(NAMES):
            whole,part = (regress(des[j],one,shock)[0] for des in (full,early))
            change = paths[0,j,ok]-paths[1,j,ok]
            # A draw without later quarters gives the same estimate twice: a tie, not a sign.
            change[np.abs(change) < 1e-12] = 0
            lo,hi = np.quantile(paths[1,j,ok],[.05,.95])
            change_lo,change_hi = np.quantile(change,[.05,.95])
            table.append(dict(h=h,outcome=y,full=whole,windows_2019=part,windows_2019_lo=lo,windows_2019_hi=hi,
                difference=whole-part,difference_lo=change_lo,difference_hi=change_hi,
                difference_p=2*min((change <= 0).mean(),(change >= 0).mean()),
                **{f'windows_2019_{name}':regress(designs(h,True,v)[j],one,shock)[0]
                   for name,v in (('migration','w_mig'),('tightness','w_tight'))},
                draws=draws,usable=ok.sum(),block=block,seed=seed))
    return pd.DataFrame(table)


def run(root,out):
    out.mkdir(parents=True,exist_ok=True)
    panel, shock = read_panel(root)
    v = {
        'full': lambda q,h: q.notna(),
        'end_2019': lambda q,h: q+h <= P('2019Q4'),
        'end_2021': lambda q,h: q+h <= P('2021Q4'),
        'no_pandemic_window': lambda q,h: (q+h<P('2020Q1')) | (q-1>P('2021Q4')),
        'no_pandemic_shock': lambda q,h: (q<P('2020Q1')) | (q>P('2021Q4')),
        'before_2020': lambda q,h: q<P('2020Q1'),
        'drop2021': lambda q,h: q.dt.year != 2021,
    }
    tables = []
    for name,f in v.items():
        tab,_ = path_estimates(panel,shock,f,[],False,np.random.default_rng(54187))
        tables.append(tab.assign(variant=name))
    pd.concat(tables).to_csv(out/'outcome_specific_pandemic.csv',index_label='h')
    pre2020_comparison(panel,shock).to_csv(out/'pre2020_comparison.csv',index=False)
    windows = [[], ['w_tight'], ['w_mig'], ['w_tight','w_cash']]
    for common in (False,True):
        tables,bootstrap = [],[]
        for extra in windows:
            tab,bs = path_estimates(panel,shock,v['full'],extra,common,np.random.default_rng(62158))
            name = '+'.join(extra) or 'base'
            tables.append(tab.assign(variant=name))
            bootstrap.append(bs)
        pd.concat(tables).to_csv(out/f'{"common" if common else "own"}_window.csv',index_label='h')
        changes = []
        for tab,bs in zip(tables[1:],bootstrap[1:]):
            valid = np.isfinite(bs-bootstrap[0]).all(axis=(1,2))
            if valid.sum() < MIN_SHARE*len(valid):
                raise RuntimeError(f'{tab.variant.iloc[0]}: only {valid.sum()} of {len(valid)} resamples are usable')
            lo,hi = np.quantile((bs-bootstrap[0])[valid],[.05,.95],axis=0)
            for j,y in enumerate(NAMES):
                changes.append(pd.DataFrame(dict(variant=tab.variant, outcome=y,
                    change=tab[y]-tables[0][y],lo=lo[:,j],hi=hi[:,j])))
        pd.concat(changes).to_csv(out/f'{"common" if common else "own"}_window_changes.csv',index_label='h')
    if not (root/'clean_rev'/'new_lease_rents_syd_hedonic.csv').exists():
        print('clean_rev/new_lease_rents_syd_hedonic.csv not found: skipped the Sydney hedonic check.')
        return
    hedonic, _ = read_panel(root,'new_lease_rents_syd_hedonic.csv')
    for common in (False,True):
        tab,_ = path_estimates(hedonic,shock,v['full'],[],common,np.random.default_rng(62158))
        tab.to_csv(out/f'{"common" if common else "own"}_hedonic.csv',index_label='h')


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('repo',type=Path)
    parser.add_argument('output',type=Path)
    args=parser.parse_args()
    run(args.repo,args.output)
