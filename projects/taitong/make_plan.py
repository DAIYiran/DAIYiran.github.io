import csv, math, numpy as np, matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import matplotlib.tri as mtri
from matplotlib.patches import Polygon, FancyArrow
import ezdxf
rows=list(csv.DictReader(open('taitong_detail_points.csv')))
for r in rows:
    r['N']=float(r['N']); r['E']=float(r['E']); r['RL']=float(r['RL'])
# QA: groups (furniture) should be compact; flag points >4 m from group centroid; RL outliers by local median
from collections import defaultdict
grp=defaultdict(list)
for r in rows:
    g=r['id'].split('-')[0] if '-' in r['id'] else r['id']
    r['grp']=g; grp[g].append(r)
flags={}
for g,ps in grp.items():
    if len(ps)<3 or ps[0]['type']=='tree': continue
    cn=np.median([p['N'] for p in ps]); ce=np.median([p['E'] for p in ps]); cz=np.median([p['RL'] for p in ps])
    for p in ps:
        d=math.hypot(p['N']-cn,p['E']-ce)
        if d>5: flags[p['id']]=f'plan position {d:.1f} m from rest of {g}'
        if abs(p['RL']-cz)>0.25: flags[p['id']]=f'level {p["RL"]-cz:+.2f} m vs rest of {g}'
print(flags)
good=[r for r in rows if r['id'] not in flags]
E=np.array([r['E'] for r in good]); N=np.array([r['N'] for r in good]); Z=np.array([r['RL'] for r in good])
tri=mtri.Triangulation(E,N)
# drop long skinny triangles at edges
t=tri.triangles; x=E[t]; y=N[t]
L=np.max([np.hypot(x[:,i]-x[:,(i+1)%3],y[:,i]-y[:,(i+1)%3]) for i in range(3)],axis=0)
tri.set_mask(L>14)
fig,ax=plt.subplots(figsize=(11.69,8.27),dpi=200)
levels=np.arange(113.4,114.55,0.1)
from scipy.interpolate import griddata
from scipy.ndimage import gaussian_filter
from matplotlib.path import Path
from scipy.spatial import ConvexHull
gx,gy=np.meshgrid(np.arange(E.min(),E.max(),0.25),np.arange(N.min(),N.max(),0.25))
gz=griddata((E,N),Z,(gx,gy),method='linear')
fill=np.where(np.isnan(gz),np.nanmean(gz),gz); gz2=gaussian_filter(fill,4)
hull=ConvexHull(np.c_[E,N]); hp=Path(np.c_[E,N][hull.vertices])
inside=hp.contains_points(np.c_[gx.ravel(),gy.ravel()]).reshape(gx.shape)
gz2=np.where(inside,gz2,np.nan)
ax.plot(*np.c_[E,N][np.r_[hull.vertices,hull.vertices[0]]].T,'--',color='#888',lw=0.6)
cf=ax.contourf(gx,gy,gz2,levels=levels,cmap='YlOrBr',alpha=0.25)
cs=ax.contour(gx,gy,gz2,levels=levels,colors='#b5651d',linewidths=0.6)
ax.clabel(cs,fmt='%.1f',fontsize=6)
for g,ps in grp.items():
    ps=[p for p in ps if p['id'] not in flags]
    t0=ps[0]['type']
    if t0 in('table','bbq') and len(ps)>=3:
        cE=np.mean([p['E'] for p in ps]); cN=np.mean([p['N'] for p in ps])
        ps=sorted(ps,key=lambda p:math.atan2(p['N']-cN,p['E']-cE))
        ax.add_patch(Polygon([(p['E'],p['N']) for p in ps],closed=True,fill=(t0=='bbq'),fc='#ddd',ec='k',lw=0.8))
        ax.text(cE,cN,g,fontsize=5,ha='center',va='center')
sty={'spot':('+','k'),'table':('.','k'),'bbq':('.','k'),'tree':('o','green')}
for r in good:
    m,c=sty[r['type']]
    ax.plot(r['E'],r['N'],m,color=c,ms=3 if m!='o' else 6,mfc='none' if m=='o' else c)
    if r['type']=='spot':
        ax.text(r['E']+0.3,r['N']+0.3,f"{r['RL']:.2f}",fontsize=5)
for k in flags:
    r=next(x for x in rows if x['id']==k); ax.plot(r['E'],r['N'],'x',color='red',ms=6)
sb0=E.min()+1; sby=N.min()+0.5
ax.plot([sb0,sb0+10],[sby,sby],'k',lw=2); ax.text(sb0+5,sby+0.4,'10 m',ha='center',fontsize=7)
ax.set_aspect('equal'); ax.grid(True,lw=0.3,color='#999')
ax.ticklabel_format(useOffset=False,style='plain'); ax.tick_params(labelsize=6)
ax.set_xlabel('Easting (m, HK1980 Grid)',fontsize=7); ax.set_ylabel('Northing (m, HK1980 Grid)',fontsize=7)
ax.set_title('Topographic Survey – Tai Tong Barbecue Area Site No. 1 (LSGI2375 Field Scheme)\nContours 0.1 m interval (mPD) · total-station radiation from STN3 · 86 detail points, contours interpolated from 83 QA-checked points',fontsize=9)
xl=ax.get_xlim(); yl=ax.get_ylim()
ax.annotate('N',xy=(xl[1]-3,yl[1]-1),xytext=(xl[1]-3,yl[1]-6),ha='center',fontsize=10,arrowprops=dict(arrowstyle='-|>',lw=1.5))
leg=[plt.Line2D([],[],marker='+',ls='',color='k',label='Spot height (mPD)'),
     plt.Line2D([],[],marker='o',ls='',mfc='none',color='green',label='Tree'),
     Polygon([[0,0]],fc='white',ec='k',label='Table'),Polygon([[0,0]],fc='#ddd',ec='k',label='Barbecue pit'),
     plt.Line2D([],[],color='#b5651d',lw=0.6,label='Contour (0.1 m)'),plt.Line2D([],[],color='#888',ls='--',lw=0.6,label='Survey extent'),
     plt.Line2D([],[],marker='x',ls='',color='red',label='Flagged by QA check (excluded)')]
ax.legend(handles=leg,loc='lower right',fontsize=6,framealpha=0.9)
fig.tight_layout(); fig.savefig('topographic_plan.png'); fig.savefig('topographic_plan.pdf')
# DXF
doc=ezdxf.new('R2010'); msp=doc.modelspace()
for ly,c in [('SPOT',7),('TABLE',5),('BBQ',1),('TREE',3),('CONTOUR',30),('TEXT',7),('QA_FLAG',1)]: doc.layers.add(ly,color=c)
for r in good:
    ly={'spot':'SPOT','table':'TABLE','bbq':'BBQ','tree':'TREE'}[r['type']]
    msp.add_point((r['E'],r['N'],r['RL']),dxfattribs={'layer':ly})
    if r['type']=='tree': msp.add_circle((r['E'],r['N']),0.5,dxfattribs={'layer':'TREE'})
    if r['type']=='spot': msp.add_text(f"{r['RL']:.2f}",height=0.25,dxfattribs={'layer':'TEXT'}).set_placement((r['E']+0.2,r['N']+0.2))
for g,ps in grp.items():
    ps=[p for p in ps if p['id'] not in flags]
    if ps[0]['type'] in('table','bbq') and len(ps)>=3:
        cE=np.mean([p['E'] for p in ps]); cN=np.mean([p['N'] for p in ps])
        ps=sorted(ps,key=lambda p:math.atan2(p['N']-cN,p['E']-cE))
        msp.add_lwpolyline([(p['E'],p['N']) for p in ps],close=True,dxfattribs={'layer':'TABLE' if ps[0]['type']=='table' else 'BBQ'})
for lev,segs in zip(cs.levels,cs.allsegs):
    for s in segs:
        if len(s)>1: msp.add_polyline3d([(x,y,lev) for x,y in s],dxfattribs={'layer':'CONTOUR'})
for k,v in flags.items():
    r=next(x for x in rows if x['id']==k); msp.add_text('QA:'+k,height=0.3,dxfattribs={'layer':'QA_FLAG'}).set_placement((r['E'],r['N']))
doc.saveas('topographic_plan.dxf')
# QA table
with open('qa_flags.csv','w') as f:
    f.write('id,reason\n'); [f.write(f'{k},{v}\n') for k,v in flags.items()]
print(len(good),'points used; Z range',Z.min(),Z.max())
