"""Static RC4 visual audit board assembled from admitted project assets.

This is not a gameplay capture or contact-boundary proof. The actual
Windows capture artifact and native R05/R40c checks provide that evidence.
"""
import argparse
import io
import subprocess
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps

parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument("--root",type=Path,required=True)
parser.add_argument("--out",type=Path,required=True)
args=parser.parse_args()
root=args.root/"game"
bg="#091420"
ink="#e4edf4"
accent="#9be7e2"
deck=Image.new("RGBA",(1040,750),bg)
draw=ImageDraw.Draw(deck)
body=ImageFont.truetype("DejaVuSans.ttf",16)
small=ImageFont.truetype("DejaVuSans.ttf",14)
bold=ImageFont.truetype("DejaVuSans-Bold.ttf",19)
head=ImageFont.truetype("DejaVuSans-Bold.ttf",32)

def bitmap(path):
    if path.suffix==".svg":
        data=subprocess.check_output(["inkscape",str(path),"--export-type=png","--export-filename=-"],stderr=subprocess.DEVNULL)
        return Image.open(io.BytesIO(data)).convert("RGBA")
    return Image.open(path).convert("RGBA")

def center(image, point):
    deck.alpha_composite(image,(round(point[0]-image.width/2),round(point[1]-image.height/2)))

def card(x,y,title,desc):
    draw.rounded_rectangle((x,y,x+486,y+289),radius=10,fill="#101e2b",outline="#3c6277",width=2)
    draw.text((x+17,y+14),title,fill=accent,font=bold)
    draw.text((x+17,y+40),desc,fill=ink,font=small)

draw.text((26,20),"Starfall RC5 visual baseline",fill=ink,font=head)
draw.text((28,64),"Existing RC4 assets and current HUD forms • proximity audit, not a gameplay screenshot",fill=accent,font=body)
card(26,104,"01  Vanguard: stock gear at tier 3","Actual top-down sources and authored mount centers")
# Fittings.tscn uses the 0.25 hull scale and these three local offsets.
hull=bitmap(root/"art/orbital/sprites/ships/vanguard.png")
zoom=3
center(hull.resize((round(hull.width*.25*zoom),round(hull.height*.25*zoom)),Image.Resampling.LANCZOS),(269,263))
partdir=root/"art/vanguard/orbital_standard/parts"
for name,(x,y),(w,h) in [
    ("pulse_cannon_t3",(0,-16),(18,21)),
    ("missile_burst",(13,12),(17,17)),
    ("standard_shield",(0,13),(16,16))]:
    center(bitmap(partdir/(name+".svg")).resize((w*zoom,h*zoom),Image.Resampling.LANCZOS),(269+x*zoom,263+y*zoom))
draw.text((44,357),"Repair next: attachment silhouettes and coherent material.",fill=ink,font=small)
card(528,104,"02  Existing enemy silhouettes","Needle, Rook, Wraith, Bastion, Relay")
for x,name in zip(range(589,951,82),["needle","rook","wraith","bastion","relay"]):
    image=bitmap(root/f"art/enemies/{name}.png")
    image.thumbnail((77,78),Image.Resampling.LANCZOS)
    center(image,(x,254))
    draw.text((x,305),name.capitalize(),fill=ink,font=small,anchor="mt")
draw.text((546,357),"Preserve role readability before adding surface detail.",fill=ink,font=small)
card(26,410,"03  Orbital: backdrop, hull and barrels","Representative source art; spacing does not show hitboxes")
back=ImageOps.fit(bitmap(root/"rc/art/sectors/orbital.webp"),(445,147))
deck.alpha_composite(back,(46,476))
boss=bitmap(root/"rc/art/flagships/iron_warden.webp");boss.thumbnail((207,128))
part=bitmap(root/"rc/art/flagships/part_barrels.webp");part.thumbnail((70,70))
center(boss,(235,548));center(part,(414,548))
draw.text((44,663),"Check actual moving hardpoints and attack origin in-engine.",fill=ink,font=small)
card(528,410,"04  HUD: current compact state","Tier, secondary stock and passive shield silhouettes")
draw.rounded_rectangle((568,525,966,576),6,fill="#101e2b",outline="#668396",width=2)
for y in [544,552]:
    draw.line(((584,y),(593,y-8),(602,y)),fill=accent,width=3)
draw.text((613,540),"7/20",fill=ink,font=bold)
for x in [701,815]:
    draw.line(((x,532),(x,568)),fill="#668396",width=2)
for i,x in enumerate([727,752]):
    draw.polygon(((x,541),(x+8,550),(x,559),(x-8,550)),fill=ink if i==0 else None,outline=ink,width=2)
for i,x in enumerate([843,873,903]):
    draw.polygon(((x-8,541),(x+8,541),(x+7,555),(x,561),(x-7,555)),fill=accent if i==0 else None,outline=accent,width=2)
draw.text((546,663),"Keep filled vs outlined state, including reduced effects.",fill=ink,font=small)
draw.text((28,717),"Static reference • imported assets reviewed for source association; rights and human readability remain open",fill=accent,font=small)
deck.convert("RGB").save(args.out,format="WEBP",quality=86,method=6)
