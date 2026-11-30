"""Build the RGB444 lookup tables in lane coordinates (u, height above the lane)."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
def canvas(width):
    return Image.new("RGB", (width,64))
def color(code):
    return tuple(int(c,16)*17 for c in code)
def block(d,x,y,w,depth,h,top,side,end):
    # In lane coordinates the track slope is removed; height still points upwards.
    def face(points,c): d.polygon(points,fill=color(c))
    face([(x,y-h),(x+w,y-h),(x+w-depth,y+depth-h),(x-depth,y+depth-h)],top)
    face([(x-depth,y+depth-h),(x+w-depth,y+depth-h),(x+w-depth,y+depth),(x-depth,y+depth)],side)
    face([(x+w-depth,y+depth-h),(x+w,y-h),(x+w,y),(x+w-depth,y+depth)],end)
def vehicle(bus,left):
    w=64 if bus else 32
    im=canvas(w); d=ImageDraw.Draw(im); dep=8 if bus else 6
    base=43; span=w-dep-2
    top,side,end=('EB2','C71','A51') if bus else ('49C','268','247')
    block(d,dep,base,span,dep,8,top,side,end)
    for cx in [7,w-dep-6]:
        d.ellipse((cx-3,base+dep-4,cx+3,base+dep+2),fill=color('112'))
        d.rectangle((cx-1,base+dep-2,cx+1,base+dep),fill=color('566'))
    cab=dep+(7 if left else 1); length=span-9
    block(d,cab,base-7,length,dep,12 if bus else 9,top,side,end)
    roof=base-7+dep-(12 if bus else 9)
    for pos in range(cab-dep+2,cab-dep+length-2,8 if bus else 7):
        d.rectangle((pos,roof+2,min(cab-dep+length-2,pos+5),roof+7),fill=color('598'))
    if not left:
        ex=cab+length
        d.polygon([(ex-dep+1,roof+2),(ex-1,roof-dep+2),(ex-1,roof-dep+7),(ex-dep+1,roof+7)],fill=color('8AB'))
    else:
        d.rectangle((cab-dep+1,roof+1,cab-dep+4,roof+8),fill=color('9BC'))
    d.rectangle((1 if left else w-5,base+2,3 if left else w-3,base+4),fill=color('FD8'))
    return im
def tree():
    im=canvas(32); d=ImageDraw.Draw(im)
    block(d,15,46,6,4,10,'864','643','532')
    block(d,10,36,21,9,15,'593','264','374')
    block(d,11,25,18,8,11,'6A3','385','495')
    return im
def log():
    im=canvas(64); d=ImageDraw.Draw(im)
    d.rounded_rectangle((1,22,62,52),radius=9,fill=color('643'))
    d.rounded_rectangle((2,22,59,43),radius=8,fill=color('854'))
    d.ellipse((49,23,63,51),fill=color('B85'))
    d.arc((52,28,61,46),65,292,fill=color('965'),width=2)
    d.rectangle((31,18,32,24),fill=color('574'))
    d.polygon([(31,20),(26,18),(24,14),(29,15),(32,18)],fill=color('5A3'))
    d.polygon([(32,20),(34,15),(38,13),(37,18)],fill=color('6B3'))
    return im
def train():
    im=canvas(128); d=ImageDraw.Draw(im)
    for i,(x,w) in enumerate([(7,36),(47,36),(87,39)]):
        block(d,x,43,w,7,18,'CCA' if i<2 else 'D52','B32' if i!=1 else 'C72','843')
        d.rectangle((x-6,37,x+w-9,39),fill=color('DDB'))
        for j in range(x-4,x+w-12,7):
            d.rectangle((j,27+7,j+4,36),fill=color('345'))
        d.rectangle((x-5,47,x+w-9,49),fill=color('334'))
    d.polygon([(112,25),(123,25),(125,34),(118,40),(111,36)],fill=color('456'))
    d.rectangle((122,39,125,42),fill=color('FD8'))
    return im
def rows(im,width):
    for y in range(64):
        pixels=[im.getpixel((u,y)) if u<im.width else (0,0,0) for u in range(width)]
        if any(max(p) for p in pixels):
            yield y,''.join(''.join(format(v//17,'x') for v in p) for p in reversed(pixels))
def write_rom(name,images,w):
    multi=len(images)>1
    out=[f"module {name}("+("kind,u,line" if multi else "col,row")+",pixel);"]
    out+=["    input [2:0] kind; input [5:0] u,line;" if multi else "    input [6:0] col; input [5:0] row;",
          "    output [11:0] pixel;",f"    reg [{w*12-1}:0] strip;","    always @(*) begin",
          "        case ({kind,line})" if multi else "        case (row)"]
    for k,im in enumerate(images,1):
        for y,data in rows(im,w):
            out.append(f"            {64*k+y if multi else y}: strip={12*w}'h{data};")
    return '\n'.join(out+['            default: strip=0;','        endcase','    end',
        '    assign pixel=strip >> ('+('u' if multi else 'col')+'*12);','endmodule',''])
(ROOT/'rtl/scenery_rom.v').write_text(write_rom('scenery_rom',[tree(),vehicle(True,False),vehicle(False,False),log(),vehicle(True,True),vehicle(False,True)],64))
p=ROOT/'rtl/valley_art.v'
p.write_text(p.read_text().split('module valley_train')[0]+write_rom('valley_train',[train()],128))
