# Python replica of Part III of reproduction.do (robustness), using the snapshot in data/raw/snapshot.
# Usage: python tools/verify_eurostat.py   (requires pandas and numpy)
import pandas as pd, numpy as np
import sys, pathlib
S=str(pathlib.Path(__file__).resolve().parents[1]/'data'/'raw'/'snapshot')+'/'
RR13="AT BE DK FI FR DE EL IE IT NL PT ES SE".split()
d=pd.read_csv(S+'eurostat_debt.csv',dtype=str); d=d[(d.unit=='PC_GDP')&(d.na_item=='GD')&d.sector.isin(['S13','S1311'])]
d['year']=d.TIME_PERIOD.astype(int); d['v']=d.OBS_VALUE.astype(float); d['s']=np.where(d.sector=='S13','debt_gg','debt_cg')
d=d.pivot_table(index=['geo','year'],columns='s',values='v').reset_index()
g=pd.read_csv(S+'eurostat_gdp.csv',dtype=str); g['year']=g.TIME_PERIOD.astype(int); g['g']=g.OBS_VALUE.astype(float); g=g[['geo','year','g']]
h=pd.read_csv(S+'eurostat_hicp.csv',dtype=str); h['year']=h.TIME_PERIOD.astype(int); h['infl']=h.OBS_VALUE.astype(float); h=h[['geo','year','infl']]
p=h.merge(g,how='outer').merge(d,how='outer'); p=p[p.year.between(1995,2025)].sort_values(['geo','year'])
# balanced grid for lags/leads like xtset
grid=pd.MultiIndex.from_product([p.geo.unique(),range(1995,2026)],names=['geo','year']).to_frame(index=False)
p=grid.merge(p,how='left')
p['rr13']=p.geo.isin(RR13); p['covid']=p.year.isin([2020,2021])
nc=p[p.year>=1996].groupby('geo').debt_cg.count(); p['cg_full']=p.geo.map(nc==30)
gb=p.groupby('geo')
p['debt_gg_l1']=gb.debt_gg.shift(1)
p['g_f5']=sum(gb.g.shift(-k) for k in range(1,6))/5
def cat(x): return pd.cut(x,[-np.inf,30,60,90,np.inf],right=False,labels=[1,2,3,4]).astype(float)
for v,c in [('debt_gg','cat_gg'),('debt_cg','cat_cg'),('debt_gg_l1','cat_gg_l1')]: p[c]=cat(p[v])
def rrtab(m,catv,y,spec):
    out=[]
    for k in range(1,5):
        s=p[m&(p[catv]==k)&p[y].notna()]
        out.append(dict(spec=spec,bin=k,n=len(s),n_countries=s.geo.nunique(),mean_obs=s[y].mean(),mean_cty=s.groupby('geo')[y].mean().mean(),median=s[y].median(),infl_med=s.infl.dropna().median()))
    return out
b=p.rr13&(p.year>=1996)
R=[]
R+=rrtab(b,'cat_gg','g','A. Baseline (gen. gov., t)')
R+=rrtab(b,'cat_gg_l1','g','B. Debt in t-1')
R+=rrtab(b&~p.covid,'cat_gg','g','C. Excl. 2020-2021')
R+=rrtab(b&p.cg_full,'cat_cg','g','D. Central gov., complete countries')
R+=rrtab(b&p.cg_full,'cat_gg','g','E. Gen. gov., sample of D')
R+=rrtab(b,'cat_gg','g_f5','F. Growth t+1 to t+5')
R+=rrtab(p.year>=1996,'cat_gg','g','G. EU27')
T=pd.DataFrame(R); pd.set_option('display.width',200)
print(T.round(2).to_string(index=False))
(pathlib.Path(__file__).resolve().parents[1]/'output').mkdir(exist_ok=True)
T.round(3).to_csv(pathlib.Path(__file__).resolve().parents[1]/'output'/'verification_tables.csv',index=False)
# regressions
q=p[b].copy()
def fe(y,xs,mask=None):
    s=q if mask is None else q[mask]
    s=s.dropna(subset=[y]+[x for x in xs if not x.startswith('cat')]+(['cat_gg'] if any(x.startswith('cat') for x in xs) else []))
    X=[np.ones(len(s))]; names=['_cons']
    for x in xs:
        if x=='cat':
            for k in (1,3,4): X.append((s.cat_gg==k).astype(float).values); names.append(f'{k}.cat_gg')
        else: X.append(s[x].values); names.append(x)
    for yy in sorted(s.year.unique())[1:]: X.append((s.year==yy).astype(float).values)
    for gg in sorted(s.geo.unique())[1:]: X.append((s.geo==gg).astype(float).values)
    X=np.column_stack(X); Y=s[y].values
    XtXi=np.linalg.pinv(X.T@X); bb=XtXi@X.T@Y; e=Y-X@bb
    N,K=X.shape; K=np.linalg.matrix_rank(X); G=s.geo.nunique()
    meat=sum(np.outer(X[(s.geo==c).values].T@e[(s.geo==c).values],X[(s.geo==c).values].T@e[(s.geo==c).values]) for c in s.geo.unique())
    V=XtXi@meat@XtXi*(G/(G-1))*((N-1)/(N-K))
    return {n:(bb[i],np.sqrt(V[i,i])) for i,n in enumerate(names) if n!='_cons'}, N
for lab,args in [('m1',('g',['cat'])),('m2',('g',['debt_gg'])),('m3',('g',['debt_gg_l1'])),('m4',('g',['debt_gg_l1'],~q.covid)),('m5',('g_f5',['debt_gg']))]:
    r,N=fe(*args); print(lab,N,{k:(round(v[0],3),round(v[1],3)) for k,v in r.items()})
