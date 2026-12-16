"""Verify exactly the nine run 10 goods across all three sprite sets."""
from pathlib import Path
from PIL import Image
from draw import ART, HD, GOODS, PAL

def main():
    errors=[]; allowed=set(PAL)
    if len(PAL)!=48 or len(allowed)!=48: errors.append('HD palette is not 48 unique colours')
    for folder,size in ((ART/'icons',16),(ART/'items',32),(HD/'pickups',18)):
        for name in GOODS:
            path=folder/f'{name}.png'
            if not path.exists(): errors.append(f'missing {path}'); continue
            with Image.open(path) as im:
                if im.format!='PNG' or im.mode!='RGBA' or im.size!=(size,size) or getattr(im,'n_frames',1)!=1:
                    errors.append(f'bad PNG format, mode, size or frame count: {path}'); continue
                alpha=im.getchannel('A'); counts=alpha.histogram()
                if not counts[0] or not counts[255]: errors.append(f'missing transparent or solid pixels: {path}')
                shadow=False
                for y in range(size):
                    for x in range(size):
                        r,g,b,a=im.getpixel((x,y))
                        if a==0: continue
                        if (r,g,b) not in allowed: errors.append(f'off-palette: {path} {(x,y)}')
                        if a==255: continue
                        if size==18 and (r,g,b)==PAL[0] and a in (60,82) and y>=14: shadow=True
                        else: errors.append(f'invalid alpha: {path} {(x,y)} {a}')
                if size==18 and not shadow: errors.append(f'no contact shadow: {path}')
                if size==32:
                    l,t,r,b=alpha.getbbox()
                    if min(l,t,size-r,size-b)<1: errors.append(f'Pack margin under 1px: {path}')
    sheet=HD/'contact_sheet_run10.png'
    if not sheet.exists(): errors.append(f'missing {sheet}')
    else:
        with Image.open(sheet) as im:
            if im.format!='PNG' or im.size!=(730,1724): errors.append('contact sheet size/format')
    if errors: raise SystemExit('\n'.join(errors))
    print('PASS: 27 sea-goods sprites, exact sizes, RGBA, 48-colour palette, transparent backgrounds, Pack margins, pickup shadows, contact sheet.')

if __name__=='__main__': main()
