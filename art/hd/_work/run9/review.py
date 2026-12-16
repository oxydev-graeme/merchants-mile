"""Compose the delivered sea art over its intended HD terrain."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HD=Path(__file__).resolve().parents[2]
WORK=Path(__file__).resolve().parent
NEAREST=Image.Resampling.NEAREST

def src(name,folder="sprites"):
    return Image.open(HD/folder/(name+".png")).convert("RGBA")

def tile(name,v=0):
    im=src(name,"tiles"); return im.crop((v*24,0,v*24+24,24))

def ground(names,w,h):
    im=Image.new("RGBA",(w,h))
    for y in range(0,h,24):
        for x in range(0,w,24):
            name=names(x//24,y//24)
            im.alpha_composite(tile(name,((x//24)*11+(y//24)*7)%4),(x,y))
    return im

def place(scene,name,x,bottom,folder="sprites"):
    im=src(name,folder)
    scene.alpha_composite(im,(x-im.width//2,bottom-im.height))

def panel(sheet,scene,x,y,label,scale=3):
    d=ImageDraw.Draw(sheet)
    d.text((x,y),label,fill="#f3e6c5")
    sheet.paste(scene.resize((scene.width*scale,scene.height*scale),NEAREST).convert("RGB"),(x,y+18))

def make():
    sheet=Image.new("RGB",(1590,1890),"#20252c")
    d=ImageDraw.Draw(sheet)
    d.text((20,12),"MERCHANT'S MILE  /  HD RUN 9  /  THE SEA",fill="#f3e6c5",font_size=28)
    d.text((20,46),"All new assets at 3x, placed over existing HD terrain",fill="#b2bab0",font_size=16)

    coast=lambda x,y: "water" if y<2 else ("desert_sand" if x<7 else "town_floor")
    a=ground(coast,240,96)
    for name,x,b in (("harbour_master",31,93),("warehouse",94,93),("shipyard",171,93)):
        place(a,name,x,b)
    panel(sheet,a,20,85,"QUAY / timber offices, store and open hull yard")
    b=ground(lambda x,y:"desert_sand" if x<4 else "town_floor",240,96)
    for name,x,bottom in (("house_b",35,91),("customs_house",106,92),("lighthouse",192,91)):
        place(b,name,x,bottom)
    panel(sheet,b,790,85,"TOWN SCALE / existing house, customs and beacon")

    c=ground(lambda x,y:"water",240,96)
    # straight eight-tile run, including head
    for j in range(8):
        c.alpha_composite(tile("pier_end" if j==7 else "pier",j%4),(24+j*24,36))
    for name,x,bottom in (("fishing_boat",39,86),("ship_smack",85,81),
                          ("ship_coaster",147,83),("ship_cog",205,88)):
        place(c,name,x,bottom)
    panel(sheet,c,20,416,"MOORINGS / open boat, smack, coaster, cog / eight joined pier tiles")
    e=ground(lambda x,y:"water",240,96)
    for j in range(8): e.alpha_composite(tile("pier_ew",j%4),(j*24,52))
    place(e,"ship_carrack",116,85)
    panel(sheet,e,790,416,"CARRACK / three masts, castles / east-west decking")

    f=ground(lambda x,y:"desert_sand",240,72)
    place(f,"shipwreck",53,69); place(f,"shipwreck_searched",151,69)
    panel(sheet,f,20,747,"SHORE / wreck and searched wreck")
    g=ground(lambda x,y:"desert_sand",240,72)
    place(g,"pirate_cove",52,69); place(g,"pirate_cove_searched",143,69)
    panel(sheet,g,790,747,"COVE / sealed chest and emptied chest")

    h=ground(lambda x,y:"grass",240,48)
    place(h,"player",63,45); place(h,"pirate",121,45); place(h,"pedlar",184,45)
    panel(sheet,h,20,1005,"PEOPLE / player, hostile pirate, pedlar")
    i=ground(lambda x,y:"town_floor",240,72)
    for name,x in (("harbour_master",40),("warehouse",105),("customs_house",185)):
        place(i,name,x,69)
        night=src(name+"_night")
        i.alpha_composite(night,(x-night.width//2,69-night.height))
    panel(sheet,i,790,1005,"NIGHT OVERLAYS / inspected over their daylight sprites")

    # Individual 4x proof, every requested game file.
    names=["harbour_master","warehouse","shipyard","customs_house","lighthouse",
           "harbour_master_night","warehouse_night","customs_house_night","lighthouse_night",
           "ship_smack","ship_coaster","ship_cog","ship_carrack","fishing_boat",
           "pirate","shipwreck","shipwreck_searched","pirate_cove","pirate_cove_searched"]
    proof=Image.new("RGB",(1600,((len(names)+3)//4)*340),"#20252c")
    pd=ImageDraw.Draw(proof)
    for k,name in enumerate(names):
        x=(k%4)*400; y=(k//4)*340
        pd.text((x+8,y+8),name,fill="#f3e6c5")
        im=src(name)
        if name.endswith("_night"):
            base=src(name[:-6]); base.alpha_composite(im); im=base
        back=ground(lambda xx,yy:"water" if name.startswith("ship_") or name=="fishing_boat" else "desert_sand",96,66)
        back.alpha_composite(im,((96-im.width)//2,66-im.height))
        proof.paste(back.resize((384,264),NEAREST).convert("RGB"),(x+6,y+34))
    proof.save(WORK/"individuals_4x.png")

    # North-south pier placed as a continuous eight-tile run from beach into sea.
    run=ground(lambda x,y:"desert_sand" if y<2 else "water",72,240)
    for j in range(8):
        run.alpha_composite(tile("pier_end" if j==7 else "pier",j%4),(24,j*24+24))
    run.resize((288,960),NEAREST).save(WORK/"pier_1x8_4x.png")

    # Whole sprite sheet at 3x so all 32 movement cels can be inspected.
    walk=src("pirate_walk").resize((432,288),NEAREST)
    sheet.paste(walk,(20,1295),walk)
    d.text((20,1274),"PIRATE / 8 cels x 4 facings",fill="#f3e6c5")
    # All 12 ground variants at a readable scale.
    for j,name in enumerate(("pier","pier_ew","pier_end")):
        im=src(name,"tiles").resize((384,96),NEAREST)
        x=510; y=1290+j*145
        d.text((x,y),name,fill="#f3e6c5")
        sheet.paste(im,(x,y+17),im)
    sheet.crop((0,0,1590,1730)).save(HD/"contact_sheet_run9.png")

if __name__=="__main__": make()
