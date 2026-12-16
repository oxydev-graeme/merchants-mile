"""Check every round-nine game PNG and the animation/tile layouts."""
from pathlib import Path
from PIL import Image
import json

HD=Path(__file__).resolve().parents[2]
PALETTE={tuple(Image.open(HD/"palette.png").convert("RGB").getpixel((i,0))) for i in range(48)}
S={
 "harbour_master":(48,48),"warehouse":(60,48),"shipyard":(72,54),
 "customs_house":(60,54),"lighthouse":(24,66),
 "harbour_master_night":(48,48),"warehouse_night":(60,48),
 "customs_house_night":(60,54),"lighthouse_night":(24,66),
 "ship_smack":(36,30),"ship_coaster":(48,39),"ship_cog":(60,51),
 "ship_carrack":(78,63),"fishing_boat":(27,18),"pirate":(18,24),
 "pirate_walk":(144,96),"shipwreck":(60,36),"shipwreck_searched":(60,36),
 "pirate_cove":(48,36),"pirate_cove_searched":(48,36),
}
T={"pier":(96,24),"pier_ew":(96,24),"pier_end":(96,24)}

def check():
    count=0
    for name,size in (S|T).items():
        path=HD/("tiles" if name in T else "sprites")/(name+".png")
        im=Image.open(path)
        assert im.mode=="RGBA",(name,"mode",im.mode)
        assert im.size==size,(name,"size",im.size)
        assert all(v%3==0 for v in size),(name,"density")
        pix=list(im.getdata())
        assert {p[3] for p in pix}<={0,255},(name,"alpha")
        assert {p[:3] for p in pix if p[3]}<=PALETTE,(name,"palette")
        if name in T: assert all(p[3]==255 for p in pix),(name,"tile opacity")
        else:
            assert any(p[3]==0 for p in pix),(name,"transparent ground")
            assert any(p[3]==255 for p in pix),(name,"empty sprite")
        if name.endswith("_night"):
            day=Image.open(path.with_name(name[:-6]+".png"))
            assert all(a[3]==0 or b[3]==255 for a,b in zip(pix,day.getdata())),(name,"night mask")
        elif name in S and name!="pirate_walk":
            # All statics reach their intended bottom-centre attachment.
            assert any(im.getpixel((x,size[1]-1))[3] for x in range(size[0]//3,2*size[0]//3)),(name,"anchor")
        count+=1
    walk=Image.open(HD/"sprites/pirate_walk.png")
    stand=Image.open(HD/"sprites/pirate.png")
    assert walk.crop((0,0,18,24)).tobytes()==stand.tobytes(),"standing cel"
    for row in range(4):
        cels=[walk.crop((col*18,row*24,(col+1)*18,(row+1)*24)) for col in range(8)]
        assert all(c.getbbox() for c in cels),(row,"blank cel")
        assert len({c.tobytes() for c in cels})==8,(row,"duplicate walk cel")
    for name in T:
        im=Image.open(HD/"tiles"/(name+".png"))
        variants=[im.crop((v*24,0,(v+1)*24,24)) for v in range(4)]
        assert len({v.tobytes() for v in variants})>1,(name,"identical variants")
        # Matching border pixels allow any same-orientation neighbours.
        if name=="pier":
            assert all(v.getpixel((0,y))==variants[0].getpixel((23,y)) for v in variants for y in range(24)),name
    anchors=json.loads((HD/"anchors.json").read_text())
    swaps=json.loads((HD/"swaps.json").read_text())
    for name in ("harbour_master","customs_house"):
        assert name in anchors and name in swaps,name
    assert "warehouse" in swaps
    print(f"PASS: {count} PNGs; 32 pirate cels; 12 pier variants; palette, alpha, size, anchors and swaps")

if __name__=="__main__": check()
