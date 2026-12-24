"""Verify GUI constraints and positions in the generated XML place."""
from pathlib import Path
import xml.etree.ElementTree as ET
root=ET.parse(Path(__file__).with_name('RobloxQuest-Day9.rbxlx')).getroot()
def name(node): return node.find("Properties/string[@name='Name']").text
def child(node,n): return next(i for i in node.findall('Item') if name(i)==n)
def prop(node,n): return node.find(f"Properties/*[@name='{n}']")
def vals(node,n,keys): return [float(prop(node,n).findtext(k)) for k in keys]
hud=child(child(root,'StarterGui'),'HUD')
for n in ('TopBar','Toast','Controls','Hint'):
 node=child(hud,n); constraint=child(node,'MaxSize'); assert constraint.get('class')=='UISizeConstraint'
 for label in node.iter('Item'):
  if label.get('class') in ('TextLabel','TextButton'):
   assert prop(label,'TextScaled').text=='false'
   assert 13<=float(prop(label,'TextSize').text)<=15
for w,h in [(1007,682),(640,360),(375,667)]:
 bounds={}
 for n in ('TopBar','Toast','Controls','Hint'):
  o=child(hud,n); maxw,maxh=vals(child(o,'MaxSize'),'MaxSize',('X','Y')); xs,xo,ys,yo=vals(o,'Size',('XS','XO','YS','YO')); ww,hh=min(w*xs+xo,maxw),min(h*ys+yo,maxh); xp,xpo,yp,ypo=vals(o,'Position',('XS','XO','YS','YO')); ax,ay=vals(o,'AnchorPoint',('X','Y')); x,y=w*xp+xpo-ax*ww,h*yp+ypo-ay*hh; bounds[n]=(round(x),round(y),round(ww),round(hh)); assert 0<=x and 0<=y and x+ww<=w and y+hh<=h
 for n in ('TopBar','Toast'): assert bounds[n][1]+bounds[n][3] < h*.4
 for n in ('Controls','Hint'): assert bounds[n][1] > h*.75
 print(f'PASS {w}x{h}: {bounds}')
print('PASS: bounded HUD, fixed text sizes, unobstructed center; scene XML')
