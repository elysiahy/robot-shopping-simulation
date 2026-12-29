from pathlib import Path
from PIL import Image
import numpy as np, re,ast,statistics,math,csv
root=Path(__file__).resolve().parent
if root.name=='work':root=root.parent/'outputs'/'evidence'
a=np.asarray(Image.open(root/'02_RGB.png').convert('RGB'),dtype=float)
def detect(arr):
 out=[]
 for j in range(3):
  c=arr[:,:,j];mask=(c>100)&(c>2*np.maximum(arr[:,:,(j+1)%3],arr[:,:,(j+2)%3]));v,u=np.nonzero(mask)
  out.append((len(u),round(float(u.mean()),2) if len(u) else '-',round(319-float(v.mean()),2) if len(u) else '-'))
 return out
cases=[]
for factor in [1,.6,.5,.45,.4,.35]:cases.append(('gain '+str(factor),np.floor(a*factor)))
for n in [9,18,22,23,27]:
 b=a.copy();b[142:178,142:142+n]=128;cases.append(('mask '+str(n),b))
b=a.copy();b[142:178,82:100]=a[142:178,142:160];cases.append(('second red',b))
with open(root/'image_tests.csv','w',encoding='utf-8-sig',newline='') as f:
 w=csv.writer(f);w.writerow(['case','red_N','red_u','red_v','green_N','green_u','green_v','blue_N','blue_u','blue_v','area_ok'])
 for label,b in cases:
  result=detect(b);w.writerow([label]+[x for row in result for x in row]+[all(500<=r[0]<=2100 for r in result)])
metrics=[]
for i in range(1,7):
 txt=(root/f'run{i}.txt').read_text();ys=ast.literal_eval(txt.splitlines()[0].split(': ')[1]);final=ast.literal_eval(txt.splitlines()[-1].split(': ')[1]);assert 'PASS 3/3' in txt
 for j,c in enumerate(['red','green','blue']):
  x,y=map(float,re.search(c+r' pixels=\d+ .*?xy=([-\d.]+),([-\d.]+)',txt).groups());e=1000*math.hypot(x+.582,y-ys[j]);events=[]
  for stage in ['detected','lift','release','landed']:
   line=next(l for l in txt.splitlines() if f' {c} {stage} ' in l);fields=line.split();events.append([float(fields[0])]+list(map(float,fields[3:])))
  det,lift,rel,land=events;target=(-.52,-.45+(1-j)*.083);dist=lambda a,b:math.dist(a[:2],b[:2])*1000
  metrics.append([i,c,ys[j],e,lift[0]-det[0],rel[0]-lift[0],land[0]-rel[0],(lift[3]-det[3])*1000,dist(rel[1:],target),dist(rel[1:],land[1:]),dist(final[j],target)])
with open(root/'motion.csv','w',encoding='utf-8-sig',newline='') as f:
 w=csv.writer(f);w.writerow(['run','color','initial_y_m','vision_mm','lift_s','transfer_s','settle_check_s','rise_mm','release_error_mm','release_to_landed_mm','final_error_mm']);w.writerows([[round(v,5) if type(v)==float else v for v in r] for r in metrics])
if __name__=='__main__':
 print((root/'image_tests.csv').read_text(encoding='utf-8-sig'))
 for k in range(3,11):
  vals=[r[k] for r in metrics];print(k,*[round(x,3) for x in (min(vals),statistics.mean(vals),statistics.median(vals),max(vals))])
 print('rgb',a[160,160],a[60,160],a[260,160],a[60,60]);print([round(r[-1],1) for r in metrics])
