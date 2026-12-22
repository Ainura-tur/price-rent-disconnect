"""Checks of the APRA instruments (Online Appendix S5): the three measures without the 2021
buffer, without Sydney, and the buffer alone; the exposure instrument without Sydney; and each
city's investor share of new lending in 2014. Writes ext_variants.csv and investor_share_2014.csv
to results/apra_variants/ and prints a placebo of the policy indicators on pre-period changes."""
import numpy as np, pandas as pd
from paths import OUT_VARIANTS as OUT
from data import load, CFG as cfg, C4, C5
d=load()
from scipy import stats
from est2 import fit2
# The last entry: city effects only, or city and quarter effects (the exposure instrument, as in ext.py).
variants=[('Three measures',['lim','ioc','buf'],C5,False),('Without the 2021 buffer',['lim','ioc'],C5,False),
          ('Three measures, no Sydney',['lim','ioc','buf'],C5[1:],False),('2021 buffer alone',['buf'],C5,False),
          ('Exposure x interest-only cap, no Sydney',['zexp'],C5[1:],True)]
rows=[]
for lab,zs,cs0,tw in variants:
    for name,yv,own,cs in cfg[1:]:
        cs=[c for c in cs if c in cs0]
        for h in [4,8,12]:
            x=d[d.city.isin(cs)].copy(); g=x.groupby('city')
            x['Y']=g[yv].shift(-h)-g[yv].shift(1); x['X']=g['li'].shift(-h)-g['li'].shift(1)
            ctrl=[f'di_l{j}' for j in range(1,5)]+[f'{own}_l{j}' for j in range(1,5)]+['tight_l1']+([] if tw else ['dc_l1'])
            x=x.replace([np.inf,-np.inf],np.nan).dropna(subset=['Y','X']+zs+ctrl)
            r=fit2(x,'Y','X',zs,ctrl,tw); r.update(spec=lab,outcome=name,h=h); rows.append(r)
R=pd.DataFrame(rows); R.to_csv(OUT/'ext_variants.csv',index=False)
share=d.groupby('city').s14.first().reindex(C5).rename('investor_share_2014'); share.to_csv(OUT/'investor_share_2014.csv')
print(share.round(3).to_string())
pd.set_option('display.width',250)
print(R[['spec','outcome','h','F','iv','iv_se','ols','ar_p','J_p','n']].round(3).to_string(index=False))
# placebo: do episode dummies at t predict the change from t-5 to t-1?
print('\nPlacebo: pre-period change l(t-1)-l(t-5) on episode dummies at t; controls lags 5-8, tightness and cash-rate change at t-5')
g=d.groupby('city')
for j in range(5,9):
    for v in ['di','dp','dr','dn']: d[f'{v}_l{j}']=g[v].shift(j)
d['tight_l5']=g.tightness.shift(5); d['dc_l5']=g.dc.shift(5)
from est import demean, dk
from est2 import resid, wald
for zs in [['nat'],['lim','ioc','buf']]:
  for name,yv,own,cs in cfg:
    x=d[d.city.isin(cs)].copy(); g=x.groupby('city')
    x['Y']=g[yv].shift(1)-g[yv].shift(5)
    ctrl=[f'di_l{j}' for j in range(5,9)]+([f'{own}_l{j}' for j in range(5,9)] if own!='di' else [])+['tight_l5','dc_l5']
    x=x.replace([np.inf,-np.inf],np.nan).dropna(subset=['Y']+zs+ctrl)
    W=demean(x,['Y']+zs+ctrl,False); C=W[ctrl].values
    b,V,w=wald(resid(W['Y'].values,C),resid(W[zs].values,C),x['q'])
    print(zs,name,'coef',np.round(b,3),'p',round(1-stats.chi2.cdf(w,len(zs)),3))
