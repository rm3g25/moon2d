"""Cuts the art of the stand of level 3's opening (docs/plans/level3-opening.md)
into stand/art.js: the layers of the frame level 2 ends on, widened to
672 x 384, the light of every greenhouse apart, the ribs of the farm's dome
in units, the hero, and the game's own sounds.

  python build_art.py [chrome]

It builds the stand of the chase (tools/chase/build_stand.py), opens it in a
headless Chrome - its path may be given - and draws the layers one by one.
Needs Pillow, playwright and ffmpeg.
"""
import base64
import io
import json
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageChops, ImageDraw
from playwright.sync_api import sync_playwright

Here = os.path.dirname(os.path.abspath(__file__))
Root = os.path.join(Here, '..', '..')
Chase = os.path.join(Root, 'tools', 'chase')
sys.path.insert(0, Chase)
from build_stand import HeroSet, read_set # noqa: E402

OutPath = os.path.join(Here, 'stand', 'art.js')
Sounds = ['padclack', 'shelflatch', 'chargerush', 'platform', 'hullgroan', 'ragebreak',
  'hullbreak', 'discblast', 'stonefall']

# The frame at 240 s of the chase, its fight over at 220 s, seen 672 wide: the
# eye 472 units to the right, every layer at its own speed, the gate mirrored
# at the left edge, the farm 29 units further right than its parallax puts it
WidenFrame = """()=>{
      const Side=80, Cam=472, R=Layout.speeds.road, n=Math.round(240*33);
      const S=Object.assign({},Track[n]), v=Layout.speeds;
      const city=v.cityCruise/R;
      S.oC+=Cam*city-Side-29; S.oR+=Cam*city*v.ridgeShareOfCity-Side;
      S.oG+=Cam*v.ground/R-Side; S.oF+=Cam*v.fangs/R-Side;
      Track[n]=S; Sun.x+=Side;
      Layout.screen.w=672; View.width=1890; Px=1890/672; Ctx.imageSmoothingQuality='high';
      Harbour.pier=0; Harbour.tiles=21; Gate.left=0;
      window.drawGateArt=()=>{const I=Images.gate,W=120,H=W*I.height/I.width,T=Gate.foot-H;
        Ctx.save();Ctx.translate(U(W),0);Ctx.scale(-1,1);Ctx.drawImage(shadedImage('gate',GateArt.shade),0,U(T),U(W),U(H));Ctx.restore();
        drawGateLamp(W-GateArt.lampAt[0],T+GateArt.lampAt[1],GateArt.lampRadius);};
      window.drawBarge=()=>drawPlayPiece('hero','hero',136,Layout.screen.floorLine-32,32,32);
      window.drawFlightGuides=()=>drawHarbour();
}"""

CutLayers = """()=>{
      window.frame=()=>{};
      const S=Track[Math.round(240*33)],oC=S.oC,out={};
      const clear=()=>{Ctx.setTransform(1,0,0,1,0,0);Ctx.globalAlpha=1;Ctx.globalCompositeOperation='source-over';Ctx.clearRect(0,0,View.width,View.height)};
      const snap=n=>{out[n]=View.toDataURL('image/png')};
      const black=()=>{clear();Ctx.fillStyle='#000';Ctx.fillRect(0,0,View.width,View.height)};
      const inDome=E=>{const c=cityLeft(E,oC)+E.w/2;return c>205};
      Now=240;LifeTick=240*33;TrainTime=Now*33;Drawn=[];
      black();
      drawSun(oC);drawPlane(oC+Layout.screen.w/2);drawRidge(S.oR);drawFloorUnderEye(S.oC,0);
      City.elements.forEach((E,i)=>{if(!inDome(E))drawElement(E,oC,true,i)});
      snap('back');
      // shadows of the frame alone
      const Ribs=frameRibs(oC);
      clear();renderShadows(Ribs.Shadows);drawShadows(...floorSpan());snap('shadow');
      clear();renderShadows(Ribs.Shadows);drawShadows(...groundSpan());snap('shadowhill');
      const Src=farmSources(oC,LifeTick);
      const lit=City.elements.map(E=>E.FarmLevel);
      black();if(renderLight(farmApronMesh(Src,oC)))addLight(...floorSpan());if(renderLight(farmAirMesh(Src,oC)))addLight(0,384);snap('haze');
      // buildings unlit
      const lightsOff=()=>City.elements.forEach(E=>E.FarmLevel=0);
      const all=()=>City.elements.forEach((E,i)=>{if(inDome(E))drawElement(E,oC,true,i)});
      const keepLights=window.drawLights;
      lightsOff();window.drawLights=()=>{};clear();all();snap('halls');window.drawLights=keepLights;
      // each light: black buildings, one glow
      const list=[];const W=View.width,H=View.height;
      window.drawLights=()=>{};
      black();all();const base=Ctx.getImageData(0,0,W,H).data;
      City.elements.forEach((E,i)=>{
        if(!inDome(E)||!Farm.glass[E.id]||!(cityLeft(E,oC)<672))return;
        lightsOff();E.FarmLevel=1;black();all();
        const d=Ctx.getImageData(0,0,W,H),q=d.data;let x0=W,y0=H,x1=-1,y1=-1;
        for(let y=0;y<H;y++)for(let x=0;x<W;x++){const o=(y*W+x)*4;let m=0;for(let c=0;c<3;c++){q[o+c]=Math.max(0,q[o+c]-base[o+c]);m=Math.max(m,q[o+c])}q[o+3]=255;if(m>3){if(x<x0)x0=x;if(x>x1)x1=x;if(y<y0)y0=y;if(y>y1)y1=y}}
        if(x1<0)return;
        const c=document.createElement('canvas');c.width=x1-x0+1;c.height=y1-y0+1;c.getContext('2d').putImageData(d,-x0,-y0);
        list.push({id:E.id,x:x0,y:y0,w:c.width,h:c.height,lit:lit[i],color:Farm.glass[E.id].color,img:c.toDataURL('image/png')});
      });
      window.drawLights=keepLights;
      clear();drawGround(S.oG);snap('hills');
      clear();drawFangs(S.oF);snap('fangs');
      clear();Harbour.pier=0;for(let i=0;i<21;i++)drawPlayPiece('road-tile','',i*32,352,32,32);snap('road');
      // the gate, unmirrored places mirrored, no lamp
      clear();{const I=Images.gate,w=120,h=w*I.height/I.width,T=Gate.foot-h;Ctx.save();Ctx.translate(U(w),0);Ctx.scale(-1,1);Ctx.drawImage(shadedImage('gate',GateArt.shade),0,U(T),U(w),U(h));Ctx.restore();}snap('gate');
      const F=FarmFrame,Sh=frameShape(F);
      const R=Sh.Edges.map(e=>[...e.A,...e.B,e.Thick].map(v=>+v.toFixed(2)));
      const N=Sh.Nodes.filter(n=>n.Share>F.beaconsAbove).map(n=>n.At.map(v=>+v.toFixed(2)));
      return {out,list,geo:{ribs:R,nodes:N,rib:F.rib,cx:F.x+F.w/2-oC,w:F.w,h:F.h,d:F.d,focal:Camera.focal,horizon:Camera.horizon,baseY:Camera.baseY,ribDark:RibDarkRgb,beacon:Beacons,sun:[Sun.x,Sun.y,Sun.disc],lamp:GateArt.lampAt,gate:Gate.foot},src:Src.map(s=>[s.X,s.Y,s.Color,s.Power])};
    }"""


def cut_layers(APage, AChrome):
  with sync_playwright() as Play:
    Browser = Play.chromium.launch(executable_path=AChrome, args=['--no-sandbox'])
    Page = Browser.new_page(viewport={'width': 1900, 'height': 1090})
    Page.goto('file:///' + os.path.abspath(APage).replace(os.sep, '/').lstrip('/') + '?shot&flight=220&t=240')
    Page.wait_for_timeout(4000)
    Page.evaluate(WidenFrame)
    Page.wait_for_timeout(1500)
    Cut = Page.evaluate(CutLayers)
    Browser.close()
  return Cut


def picture(AUrl):
  return Image.open(io.BytesIO(base64.b64decode(AUrl.split(',')[1]))).convert('RGBA')


def webp(APicture, AQuality):
  Buffer = io.BytesIO()
  APicture.save(Buffer, 'WEBP', quality=AQuality, alpha_quality=92, method=5)
  return 'data:image/webp;base64,' + base64.b64encode(Buffer.getvalue()).decode()


# The gate with its portal cut out, and its shut leaves apart
def cut_gate(AGate, AArt, AGeo):
  Top, Smooth = 670, 4
  Gate = AGate.crop((0, Top, 345, 995))
  Left, Right, High, Low = 34, 249, 843 - Top, 990 - Top
  Mask = Image.new('L', (Gate.width * Smooth, Gate.height * Smooth), 0)
  Draw = ImageDraw.Draw(Mask)
  Draw.rounded_rectangle((Left * Smooth, High * Smooth, Right * Smooth, (Low + 60) * Smooth),
    radius=20 * Smooth, fill=255)
  Draw.rectangle((0, Low * Smooth, Mask.width, Mask.height), fill=0)
  Mask = Mask.resize(Gate.size, Image.LANCZOS)
  AArt['leaf'] = webp(Gate.crop((Left, High, Right, Low)), 90)
  Gate.putalpha(ImageChops.multiply(Gate.split()[3], ImageChops.invert(Mask)))
  AArt['gate'] = webp(Gate, 90)
  AGeo['gateBox'] = [0, Top, 345, 325]
  AGeo['door'] = [Left, High + Top, Right - Left, Low - High, 107]


# One sheet for the lights of the greenhouses; each light learns its place
def pack_lights(ALights, AArt, AGeo):
  Width, X, Y, Row = 1024, 0, 0, 0
  Sheet = Image.new('RGB', (Width, 1024))
  for Light in ALights:
    Glow = picture(Light.pop('img')).convert('RGB')
    if X + Glow.width + 2 > Width:
      X, Y, Row = 0, Y + Row + 2, 0
    Sheet.paste(Glow, (X, Y))
    Light['u'], Light['v'] = X, Y
    X, Row = X + Glow.width + 2, max(Row, Glow.height)
  Height = 512 if Y + Row <= 512 else 1024
  AGeo['atlas'], AGeo['lights'] = [Width, Height], ALights
  AArt['lights'] = webp(Sheet.crop((0, 0, Width, Height)), 90)


def sound(AName):
  Path = os.path.join(Root, 'bin', 'sounds', AName + '.wav')
  Mp3 = subprocess.run(['ffmpeg', '-v', 'error', '-i', Path, '-ac', '1', '-b:a', '72k', '-f', 'mp3', '-'],
    capture_output=True, check=True).stdout
  return 'data:audio/mpeg;base64,' + base64.b64encode(Mp3).decode()


def main():
  Chrome = sys.argv[1] if len(sys.argv) > 1 else None
  with tempfile.TemporaryDirectory() as Folder:
    Page = os.path.join(Folder, 'chase.html')
    subprocess.run([sys.executable, os.path.join(Chase, 'build_stand.py'), Page], check=True)
    Cut = cut_layers(Page, Chrome)
  Layers = {Name: picture(Url) for Name, Url in Cut['out'].items()}
  Geo, Near = {**Cut['geo'], 'src': Cut['src']}, (0, 740, 1890, 1080)
  Art = {
    'back': webp(Layers['back'].convert('RGB'), 93),
    'haze': webp(Layers['haze'].convert('RGB').resize((945, 540)), 88),
    'halls': webp(Layers['halls'].crop((560, 500, 1890, 770)), 88),
    'shadow': webp(Layers['shadow'].resize((945, 540)), 80),
    'shadowhill': webp(Layers['shadowhill'].resize((945, 540)), 80),
    'hills': webp(Layers['hills'].crop(Near), 90),
    'fangs': webp(Layers['fangs'].crop(Near), 86),
    'road': webp(Layers['road'].crop((0, 980, 1890, 1080)), 88),
  }
  cut_gate(Layers['gate'], Art, Geo)
  pack_lights(Cut['list'], Art, Geo)
  Frames, Hero = read_set(HeroSet), Image.new('RGBA', (512, 64))
  for i in range(8):
    Hero.paste(Image.open(io.BytesIO(Frames[str(i + 1)])).convert('RGBA'), (i * 64, 0))
  Art['hero'] = webp(Hero, 95)
  Songs = {Name: sound(Name) for Name in Sounds}
  with open(OutPath, 'w', encoding='utf-8', newline='\n') as Out:
    Out.write('const ART=' + json.dumps(Art) + ';\nconst SND=' + json.dumps(Songs) +
      ';\nconst GEO=' + json.dumps(Geo, separators=(',', ':')) + ';\n')
  print(f'{os.path.normpath(OutPath)}: {len(Art)} pictures, {len(Geo["ribs"])} ribs, {len(Songs)} sounds')


if __name__ == '__main__':
  main()
