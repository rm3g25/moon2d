'use strict';
// The train crash as code: a pure function of time, frame(s).
// The only primitive is SDL_RenderGeometry's: a triangle with a texture, a
// colour in each corner and a blend mode (blend or add). No depth buffer, no
// lights in a shader - what is here can be moved to Delphi line by line.
// Units are pixels of a 1920x1080 frame at depth 0; y goes down, z into the
// screen. The camera rides with the train, so the ground runs left.
const W=1920,H=1080,EYE=590,FOCAL=1500,GROUND=930,SPEED=1150,CAR=1.15;
const KILL=2.55,HIT=3.5,END=8.0;
const clamp=(x,a=0,b=1)=>x<a?a:x>b?b:x,mix=(a,b,k)=>a+(b-a)*k,span=(s,a,d)=>clamp((s-a)/d);
const ease=x=>x*x*(3-2*x),out3=x=>1-(1-x)**3;
const bell=(x,c,w)=>Math.exp(-(((x-c)/w)**2));
function xorshift(seed){let x=seed|0||1;return()=>{x^=x<<13;x^=x>>>17;x^=x<<5;return(x>>>0)/4294967296}}
const hash=(a,b,c)=>{let h=Math.imul(a*73+7|0,374761393)^Math.imul(b*31+3|0,668265263)^Math.imul(c+11|0,2147483647);h=Math.imul(h^h>>>13,1274126177);return((h^h>>>16)>>>0)/4294967296};

// ---------------------------------------------------------------- renderer
let gl,texs={},prog,vbo,batch=[],cur=null,triCount=0,wire=false;
const VS='attribute vec2 p;attribute vec2 t;attribute vec4 c;uniform vec4 v;varying vec2 q;varying vec4 k;void main(){q=t;k=c;vec2 a=(p*v.z+v.xy)/vec2(960.,-540.)+vec2(-1.,1.);gl_Position=vec4(a,0.,1.);}';
const FS='precision mediump float;varying vec2 q;varying vec4 k;uniform sampler2D s;void main(){gl_FragColor=texture2D(s,q)*k;}';
let uView;
function initGL(cv){
  gl=cv.getContext('webgl',{alpha:false,antialias:true,preserveDrawingBuffer:true});
  const sh=(t,s)=>{const o=gl.createShader(t);gl.shaderSource(o,s);gl.compileShader(o);return o};
  prog=gl.createProgram();gl.attachShader(prog,sh(gl.VERTEX_SHADER,VS));gl.attachShader(prog,sh(gl.FRAGMENT_SHADER,FS));
  gl.linkProgram(prog);gl.useProgram(prog);vbo=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,vbo);
  [['p',2,0],['t',2,8],['c',4,16]].forEach(([n,z,o])=>{const l=gl.getAttribLocation(prog,n);gl.enableVertexAttribArray(l);gl.vertexAttribPointer(l,z,gl.FLOAT,false,32,o)});
  uView=gl.getUniformLocation(prog,'v');gl.enable(gl.BLEND);gl.viewport(0,0,W,H)}
function addTexture(name,src,repeat,mips){
  const t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,src);
  const P=(a,b)=>gl.texParameteri(gl.TEXTURE_2D,a,b);const w=repeat?gl.REPEAT:gl.CLAMP_TO_EDGE;
  P(gl.TEXTURE_WRAP_S,w);P(gl.TEXTURE_WRAP_T,w);P(gl.TEXTURE_MAG_FILTER,gl.LINEAR);
  if(mips){gl.generateMipmap(gl.TEXTURE_2D);P(gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR)}else P(gl.TEXTURE_MIN_FILTER,gl.LINEAR);
  texs[name]={t,w:src.width,h:src.height}}
const buf=new Float32Array(3*8*60000);let bn=0;
function flush(){if(!bn)return;const[n,add]=cur;gl.bindTexture(gl.TEXTURE_2D,texs[n].t);
  gl.blendFuncSeparate(gl.SRC_ALPHA,add?gl.ONE:gl.ONE_MINUS_SRC_ALPHA,gl.ZERO,gl.ONE);
  gl.bufferData(gl.ARRAY_BUFFER,buf.subarray(0,bn),gl.DYNAMIC_DRAW);gl.drawArrays(gl.TRIANGLES,0,bn/8);triCount+=bn/24;bn=0}
function use(n,add){if(!cur||cur[0]!==n||cur[1]!==add){flush();cur=[n,add]}else if(bn>buf.length-200)flush()}
function vert(x,y,u,v,r,g,b,a){buf[bn++]=x;buf[bn++]=y;buf[bn++]=u;buf[bn++]=v;buf[bn++]=r;buf[bn++]=g;buf[bn++]=b;buf[bn++]=a}
// a quad of 4 corners [x,y,u,v], one colour
function quad(n,add,p,r,g,b,a){use(n,add);for(const i of[0,1,2,0,2,3])vert(p[i][0],p[i][1],p[i][2],p[i][3],r,g,b,a)}
function sprite(n,add,x,y,w,h,ang,r,g,b,a,flip,u0=0,v0=0,u1=1,v1=1){
  const c=Math.cos(ang)/2,s=Math.sin(ang)/2,ax=w*c,ay=w*s,bx=-h*s,by=h*c;if(flip)[u0,u1]=[u1,u0];
  quad(n,add,[[x-ax-bx,y-ay-by,u0,v0],[x+ax-bx,y+ay-by,u1,v0],[x+ax+bx,y+ay+by,u1,v1],[x-ax+bx,y-ay+by,u0,v1]],r,g,b,a)}
function streak(x0,y0,x1,y1,w,r,g,b,a){const d=Math.hypot(x1-x0,y1-y0)||1,nx=-(y1-y0)/d*w,ny=(x1-x0)/d*w;
  quad('streak',true,[[x0+nx,y0+ny,0,0],[x1+nx,y1+ny,1,0],[x1-nx,y1-ny,1,1],[x0-nx,y0-ny,0,1]],r,g,b,a)}
function strip(n,y0,y1,shift,w,tint,a=1){const u0=shift/w;quad(n,false,[[0,y0,u0,.006],[W,y0,u0+W/w,.006],[W,y1,u0+W/w,.994],[0,y1,u0,.994]],...tint,a)}
const persp=z=>FOCAL/Math.max(120,FOCAL+z);
function project(x,y,z){const k=persp(z);return[960+(x-960)*k,EYE+(y-EYE)*k,k]}

// textures made by code: puffs, a glow, a streak, plain metal
function makeTextures(){
  const canvas=(w,h)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return c};
  const noise=(x,y,s)=>{const xi=Math.floor(x),yi=Math.floor(y),fx=ease(x-xi),fy=ease(y-yi);return mix(mix(hash(xi,yi,s),hash(xi+1,yi,s),fx),mix(hash(xi,yi+1,s),hash(xi+1,yi+1,s),fx),fy)};
  const fbm=(x,y,s)=>{let a=0,k=.5;for(let i=0;i<5;i++){a+=k*noise(x,y,s+i);x*=2.03;y*=2.03;k*=.5}return a};
  for(let n=0;n<4;n++){const c=canvas(192,192),x=c.getContext('2d'),d=x.createImageData(192,192),f=x.createImageData(192,192);
    for(let i=0;i<192*192;i++){const u=(i%192-96)/96,v=((i/192|0)-96)/96,wx=fbm(u*2+9,v*2+3,n*9)-.5,wy=fbm(u*2+2,v*2+8,n*9+50)-.5;
      const r=Math.hypot(u+wx*.7,v+wy*.7),m=fbm(u*3.2+wx*2,v*3.2+wy*2,n*9+20),edge=1-ease(clamp((Math.hypot(u,v)-.6)/.38));
      const body=ease(clamp((.86-r+(m-.5)*.9)/.5))*edge,lit=clamp(.62+(m-.5)*1.5-(v*.22+u*.1));
      d.data.set([lit*255,lit*255,lit*255,body*235],i*4);
      const hot=clamp(body*(.25+1.5*clamp(m*1.7-.45)));f.data.set([255,255,255,hot*255],i*4)}
    x.putImageData(d,0,0);addTexture('smoke'+n,c);x.putImageData(f,0,0);addTexture('fire'+n,c)}
  let c=canvas(128,128),x=c.getContext('2d'),g=x.createRadialGradient(64,64,0,64,64,64);
  for(let i=0;i<=20;i++){const q=i/20;g.addColorStop(q,`rgba(255,255,255,${(1-q)**2.6})`)}x.fillStyle=g;x.fillRect(0,0,128,128);addTexture('glow',c);
  c=canvas(128,16);x=c.getContext('2d');const d=x.createImageData(128,16);for(let i=0;i<2048;i++){const u=i%128/127,v=((i>>7)-7.5)/8;d.data.set([255,255,255,255*u*u*Math.max(0,1-v*v)**2*Math.min(1,(1-u)*12)],i*4)}x.putImageData(d,0,0);addTexture('streak',c);
  c=canvas(4,4);x=c.getContext('2d');x.fillStyle='#fff';x.fillRect(0,0,4,4);addTexture('white',c);
  c=canvas(256,256);x=c.getContext('2d');const p=x.createImageData(256,256);for(let i=0;i<65536;i++){const u=i%256,v=i>>8,m=fbm(u/40,v/40,77),b=fbm(u/7,v/7,99);let q=.42+(m-.5)*.5+(b-.5)*.35;if(u%64<2||v%128<2)q*=.45;if(u%64>1&&u%64<4)q*=1.25;const rust=clamp((m-.55)*5);p.data.set([255*q*(1+rust*.35),255*q*(1-rust*.1),255*q*(1.04-rust*.45),255],i*4)}x.putImageData(p,0,0);addTexture('plate',c,true,true);
  c=canvas(128,128);x=c.getContext('2d');const w=x.createImageData(128,128);for(let i=0;i<16384;i++){const u=(i%128-63.5)/64,v=((i>>7)-63.5)/64,r=Math.hypot(u,v),t=Math.atan2(v,u);let q=r>.98?0:r>.82?.75:r>.74?.25:r>.3?.36+.12*(Math.abs(Math.sin(t*3))>.9):r>.22?.2:.62;q*=.85+.3*fbm(u*6+9,v*6+9,5);p;w.data.set([255*q*1.05,255*q,255*q*.95,r>1?0:255],i*4)}x.putImageData(w,0,0);addTexture('wheel',c)}

// ------------------------------------------------------------- light
// Everything solid is lit in its corners. At rest a face turned to the eye
// gets REST, so a fire has room to brighten it (a colour cannot pass 1)
const REST=.62,norm=v=>{const l=Math.hypot(...v)||1;return v.map(q=>q/l)};
const SUN=norm([-.62,-.38,.68]),FILL=norm([.3,-.52,-.8]);
let fires=[];
function shade(nx,ny,nz,x,y,z,o){
  const f=Math.max(0,nx*FILL[0]+ny*FILL[1]+nz*FILL[2]),s=Math.max(0,nx*SUN[0]+ny*SUN[1]+nz*SUN[2]);
  let r=.19+f*.58+s*1.15,g=.2+f*.59+s*.78,b=.24+f*.62+s*.42;
  for(const q of fires){const dx=q.x-x,dy=q.y-y,dz=q.z-z,d2=dx*dx+dy*dy+dz*dz,d=Math.sqrt(d2)||1;
    const c=Math.max(.12,(nx*dx+ny*dy+nz*dz)/d*.8+.2)*q.i/(1+d2/(q.r*q.r));r+=c*1.5;g+=c*.78;b+=c*.3}
  o[0]=r;o[1]=g;o[2]=b}

// ------------------------------------------------------------- the mesh
// A car is built once, in its own units from the middle of the body: quads
// of 4 corners with the art's own texture points
function buildCar(art,o){
  const T=texs[art],iw=T.w/2,ih=T.h/2,mx=(o.x0+o.x1)/2,my=o.my,V=[],Q=[];
  const X=i=>(i-mx)*CAR,Y=i=>(i-my)*CAR,add=(x,y,z)=>V.push([x,y,z])-1;
  // a grid spanned by f(u,v) -> [x,y,z,tu,tv]
  const grid=(nu,nv,f,tex,k=1,kind=0)=>{const id=[],uv=[];for(let j=0;j<=nv;j++)for(let i=0;i<=nu;i++){const q=f(i/nu,j/nv);id.push(add(q[0],q[1],q[2]));uv.push([q[3],q[4]])}
    for(let j=0;j<nv;j++)for(let i=0;i<nu;i++){const a=j*(nu+1)+i,c=[a,a+1,a+nu+2,a+nu+1];Q.push({v:c.map(q=>id[q]),t:c.map(q=>uv[q]),tex,k,kind})}};
  const D=o.depth/2,I=D-9,nx=o.nx,ny=o.ny,side=(z,back)=>(u,v)=>{const s=back?1-u:u,ix=mix(o.x0,o.x1,s),iy=mix(o.y0,o.y1,v);return[X(ix),Y(iy),z,ix/iw,iy/ih]};
  grid(nx,ny,side(-D),art);grid(nx,ny,side(D,1),art);
  const L0=X(o.x0),L1=X(o.x1),T0=Y(o.y0),B=Y(o.y1),pu=(x,z)=>[x/230,z/230];
  const end=(x,s)=>(u,v)=>{const z=mix(-D,D,s>0?u:1-u),ix=mix(o.ex0,o.ex1,u),iy=mix(o.y0,o.y1,v);return[x,Y(iy),z,ix/iw,iy/ih]};
  grid(6,ny,end(L1,1),art);grid(6,ny,end(L0,-1),art);
  grid(nx,4,(u,v)=>{const x=mix(L0,L1,u),z=mix(-D,D,v);return[x,B,z,...pu(x,z)]},'plate',.55);
  if(o.open){ // walls from inside, the rim, the floor
    const inner=(z,back)=>(u,v)=>{const s=back?1-u:u,x=mix(L0+9,L1-9,s),y=mix(T0,B-8,v);return[x,y,z,x/230,y/230]};
    grid(nx,3,inner(-I,1),'plate',.6);grid(nx,3,inner(I),'plate',.6);
    for(const[x,s]of[[L0+9,1],[L1-9,-1]])grid(4,3,(u,v)=>{const z=mix(-I,I,s>0?u:1-u),y=mix(T0,B-8,v);return[x,y,z,z/230,y/230]},'plate',.6);
    grid(nx,2,(u,v)=>{const x=mix(L0+9,L1-9,u),z=mix(I,-I,v);return[x,B-8,z,...pu(x,z)]},'plate',.5);
    for(const[a,b]of[[I,D],[-D,-I]])grid(nx,1,(u,v)=>{const x=mix(L0,L1,u);return[x,T0,mix(b,a,v),mix(o.x0,o.x1,u)/iw,mix(o.y0+4,o.y0+9,v)/ih]},art,1.1);
    for(const[a,b]of[[L0,L0+9],[L1-9,L1]])grid(1,6,(u,v)=>[mix(a,b,u),T0,mix(I,-I,v),(o.x0+4)/iw,(o.y0+6)/ih],art,1.1);
  }else grid(nx,5,(u,v)=>{const x=mix(L0,L1,u),z=mix(D,-D,v);return[x,T0,z,...pu(x,z)]},'plate',.95);
  for(const r of o.ribs||[])for(const s of[-1,1]){const z0=s*D,z1=s*(D+9),a=r-o.rw,b=r+o.rw; // the posts stand out of the wall
    const face=(u,v)=>{const ix=mix(a,b,s<0?u:1-u),iy=mix(o.y0,o.y1,v);return[X(ix),Y(iy),z1,ix/iw,iy/ih]};grid(1,ny,face,art,1.08);
    for(const[e,q]of[[a,-1],[b,1]])grid(1,ny,(u,v)=>{const iy=mix(o.y0,o.y1,v);return[X(e),Y(iy),(q*s>0)===(u>.5)?z1:z0,e/iw,iy/ih]},art,.75)}
  // the running gear: the art's own frames on both sides, round wheels between
  for(const s of[-1,1])grid(nx,1,(u,v)=>{const q=s<0?u:1-u,ix=mix(o.x0,o.x1,q),iy=mix(o.y1-1,o.yb,v);return[X(ix),Y(iy),s*(D-10),ix/iw,iy/ih]},art,1,1);
  const sill=(y0,y1,z)=>{for(const s of[-1,1])grid(nx>>1,1,(u,v)=>{const x=mix(L0+30,L1-30,s<0?u:1-u);return[x,mix(y0,y1,v),s*z,x/230,v*.1]},'plate',.4);grid(nx>>1,1,(u,v)=>{const x=mix(L0+30,L1-30,u);return[x,y1,mix(-z,z,v),x/230,v*.1]},'plate',.45)};
  sill(B,B+20,16);
  const R=o.wr*CAR,cy=Y(o.wy);for(const w of o.wheels){const cx=X(w);
    for(const s of[-1,1])for(const[z,f]of[[s*(D-13),s],[s*(D-27),-s]])Q.push({v:[[-R,-R],[R,-R],[R,R],[-R,R]].map(([a,b])=>add(cx+(f<0?a:-a),cy+b,z)),t:[[0,0],[1,0],[1,1],[0,1]],tex:'wheel',k:1,kind:2,cx,cy});
    for(const s of[-1,1])for(let i=0;i<14;i++){const a=i/14*6.2832,b=(i+1)/14*6.2832,z0=s*(D-13),z1=s*(D-27),p=(t,z)=>add(cx+Math.cos(t)*R,cy+Math.sin(t)*R,z);
      const c=[p(a,Math.min(z0,z1)),p(b,Math.min(z0,z1)),p(b,Math.max(z0,z1)),p(a,Math.max(z0,z1))];Q.push({v:c,t:[[0,0],[.1,0],[.1,.1],[0,.1]],tex:'plate',k:1.1})}
    for(let i=0;i<4;i++){const a=i*1.5708,b=a+1.5708,p=(t,z)=>add(cx+Math.cos(t)*6,cy+Math.sin(t)*6,z);Q.push({v:[p(a,-D+20),p(b,-D+20),p(b,D-20),p(a,D-20)],t:[[0,0],[.1,0],[.1,.5],[0,.5]],tex:'plate',k:.6})}}
  // the ore
  if(o.open)grid(30,7,(u,v)=>{const x=mix(L0+10,L1-10,u),z=mix(I,-I,v),e=Math.sin(Math.PI*v);
    const h=T0+20-e*(26+16*Math.sin(u*9)+14*Math.sin(u*23+2))-hash(u*30|0,v*7|0,4)*13*e;return[x,h,z,x/330,z/330]},'ground',2.3,3);
  return{V,Q,L0,L1,T:T0,B,D,h:B-T0,W:new Float32Array(V.length*3),P:new Float32Array(V.length*3)}}

const spring=(s,a,rise,over=.25)=>{const t=s-a;return t<=0?0:t<rise?out3(t/rise)*(1+over):1+over*Math.exp(-(t-rise)*9)*Math.cos((t-rise)*34)};
// How the metal gives: a dent where the robot lands, the whole car sagging
// about it, the nose crushed against the ground, the rim caved by the fall
function deform(c,p,s,m){
  let[x,y,z]=p;const L=c.L1-c.L0,u=(x-c.L0)/L,h=clamp((c.B-y)/c.h),side=Math.sign(z)*clamp(Math.abs(z)/c.D);
  const a=m.k1,ix=m.ip,w=bell(u,ix,.12),q=bell(u,ix,.27),j=(hash(x*.09,y*.13,z>0?1:2)-.5);
  if(a){y+=a*(h*w*74+q*20*(1-h*.3));z+=a*side*w*Math.sin(h*2.6)*30*(1+j);x+=a*(ix-u)*w*70*h;y+=a*j*w*34*h;z+=a*j*w*22;y+=a*Math.max(0,.34-u)*-10}
  const b=m.k2;if(b){const n=clamp((u-.8)/.2),e=n*n;x-=b*e*46*(1-h*.35);y-=b*e*(1-h)*20;z+=b*e*(j*46+side*10);y+=b*j*e*26}
  const d=m.k3;if(d){const n=bell(u,.3,.34);y+=d*h*n*(38+j*40);z+=d*h*n*(side*-20+j*30)}
  if(m.flex)y+=m.flex*((u-.5)*2)**2*c.h;
  return[x,y,z]}
function rotate(p,m){let[x,y,z]=p;let c=m.cr,s=m.sr,y1=y*c-z*s,z1=y*s+z*c;c=m.cy;s=m.sy;const x2=x*c+z1*s,z2=-x*s+z1*c;return[m.x+x2*m.cp-y1*m.sp,m.y+x2*m.sp+y1*m.cp,m.z+z2]}
const pose=(x,y,z,p=0,r=0,w=0,o={})=>Object.assign({x,y,z,p,r,w,cp:Math.cos(p),sp:Math.sin(p),cr:Math.cos(r),sr:Math.sin(r),cy:Math.cos(w),sy:Math.sin(w),k1:0,k2:0,k3:0,ip:.75,flex:0},o);
function drawCar(c,m,s,extra){
  const N=c.V.length,PW=c.W,PP=c.P;
  for(let i=0;i<N;i++){let p=c.V[i];if(m.k1||m.k2||m.k3||m.flex)p=deform(c,p,s,m);p=rotate(p,m);const q=project(...p);PW[i*3]=p[0];PW[i*3+1]=p[1];PW[i*3+2]=p[2];PP[i*3]=q[0];PP[i*3+1]=q[1]}
  const L=extra?[...extra]:[],o=[0,0,0];
  for(const q of c.Q){if(q.kind===3&&m.ore<=0)continue;const[a,b,d,e]=q.v;
    const ax=PP[a*3],ay=PP[a*3+1],area=(PP[d*3]-ax)*(PP[e*3+1]-PP[b*3+1])-(PP[d*3+1]-ay)*(PP[e*3]-PP[b*3]);if(area<=0&&q.kind!==1)continue;
    const z=(PW[a*3+2]+PW[b*3+2]+PW[d*3+2]+PW[e*3+2])/4,y=(PW[a*3+1]+PW[d*3+1])/2,x=(PW[a*3]+PW[d*3])/2;
    // nearness is the way from the eye, not the depth alone
    L.push({d:Math.hypot(x-960,y-EYE,z+FOCAL),q,x,y,z,flip:area<=0})}
  L.sort((a,b)=>b.d-a.d);
  for(const f of L){if(f.draw){f.draw();continue}const q=f.q,v=q.v,g=i=>[PW[v[i]*3],PW[v[i]*3+1],PW[v[i]*3+2]],A=g(0),B=g(1),C=g(2),E=g(3);
    const ux=C[0]-A[0],uy=C[1]-A[1],uz=C[2]-A[2],wx=E[0]-B[0],wy=E[1]-B[1],wz=E[2]-B[2];let n=norm([-(uy*wz-uz*wy),-(uz*wx-ux*wz),-(ux*wy-uy*wx)]);
    if(f.flip)n=n.map(k=>-k);shade(...n,f.x,f.y,f.z,o);let k=q.k;const alpha=q.kind===3?clamp(m.ore*3):1;
    let r=o[0]*k,gg=o[1]*k,b=o[2]*k;
    if(m.heat&&q.kind!==3){const u=(c.V[v[0]][0]-c.L0)/(c.L1-c.L0),e=m.heat*bell(u,m.ip,.09)*clamp((c.B-c.V[v[0]][1])/c.h+.2);r+=e*1.5;gg+=e*.42;b+=e*.08}
    let t=q.t;if(q.kind===2){const an=-(m.wheel||0),cs=Math.cos(an),sn=Math.sin(an);t=t.map(([a,b])=>{a-=.5;b-=.5;return[.5+a*cs-b*sn,.5+a*sn+b*cs]})}
    use(q.tex,false);const sink=q.kind===3?(1-m.ore)*c.h*.85:0,P=i=>{if(sink){const p=deform(c,[c.V[v[i]][0],c.V[v[i]][1]+sink,c.V[v[i]][2]],s,m),e=project(...rotate(p,m));return e}return[PP[v[i]*3],PP[v[i]*3+1]]},pt=[P(0),P(1),P(2),P(3)];
    for(const i of[0,1,2,0,2,3])vert(pt[i][0],pt[i][1],t[i][0],t[i][1],Math.min(1,r),Math.min(1,gg),Math.min(1,b),alpha);
    if(wire)wires.push(pt)}
}
let wires=[];

// ------------------------------------------------------------ the flight
let cars={},flight,world;
const REST_X=715;
function simulate(ip){ // the wagon from the blow to the end, 240 steps a second
  const dt=1/240,c=cars.wagon,rest=GROUND-(156-80)*CAR+0,F=[],px0=c.L1-34,py0=c.B+6;
  let mode=0,x=REST_X,y=rest,z=0,th=0,om=0,vx=0,vy=0,u=0,px=x+px0,land=0,lift=0;const push=mix(.82,1.15,clamp((ip-.55)/.4));
  for(let s=HIT;s<END+1;s+=dt){const t=s-HIT;let roll=0,yaw=0;
    if(mode===0){ // the nose digs in and drags, the tail goes up over it
      const kick=t<.05?0:t<.2?2.2:5.4*push;om+=kick*dt;th+=om*dt;u+=(t<.08?0:1180)*dt;px-=u*dt;
      const cs=Math.cos(th),sn=Math.sin(th),py=GROUND+8-Math.max(0,(1-t/.09))*(GROUND+8-(rest+py0));
      const nx=px-(px0*cs-py0*sn),ny=py-(px0*sn+py0*cs);vx=(nx-x)/dt;vy=(ny-y)/dt;x=nx;y=ny;
      if(th>1.12){mode=1;lift=s;vy=-660;}
    }else{
      const free=mode===1;vx+=((free?-250:-SPEED*.92)-vx)*(free?7:3.2)*dt;vy+=1430*dt;if(free)om+=(2.35-om)*3*dt;
      x+=vx*dt;y+=vy*dt;th+=om*dt;
      const m=pose(x,y,z,th,F.length?F[F.length-1].r:0,F.length?F[F.length-1].w:0);let low=-1e9;
      for(const a of[c.L0,c.L1])for(const b of[c.T,c.B+34])for(const d of[-c.D,c.D])low=Math.max(low,rotate([a,b,d],m)[1]);
      if(low>GROUND){y-=low-GROUND;if(vy>0){if(!land){land=s;mode=2;vy=-330;om=2.9}else{vy*=-.32;om*=.86}}}
    }
    const f=lift?s-lift:0;roll=lift?.98*ease(clamp(f/.75))+(land?(s-land)*1.1:0):0;yaw=lift?-.42*Math.sin(clamp(f/1.35)*Math.PI):0;
    const tz=lift?-230*Math.sin(clamp(f/1.5)*Math.PI*.9):0;z=tz;
    F.push({x,y,z,p:th,r:roll,w:yaw})}
  return{F,lift,land,at(s){const i=clamp((s-HIT)*240,0,F.length-2),k=i|0,q=i-k,a=F[k],b=F[k+1],o={};for(const n in a)o[n]=mix(a[n],b[n],q);return o}}}
function wagonPose(s,ip){const bob=Math.sin(s*41)*.9+Math.sin(s*23)*.8;const wheel=Math.min(s,HIT+.5)*SPEED/27;
  if(s<HIT)return pose(REST_X,GROUND-(156-80)*CAR+bob,0,Math.sin(s*17)*.0012,0,0,{ore:1,wheel});
  const f=flight.at(s),o={ip,wheel,k1:spring(s,HIT,.05),k2:spring(s,HIT+.09,.22,.1),k3:flight.land?spring(s,flight.land,.05):0,
    ore:1-ease(span(s,HIT+.42,.85)),heat:Math.exp(-(s-HIT)*.75)*.95,flex:flight.land&&s>flight.land?.05*Math.exp(-(s-flight.land)*5)*Math.sin((s-flight.land)*30):0};
  return pose(f.x,f.y,f.z,f.p,f.r,f.w,o)}

// the robot: hangs over the wagon, dies, falls where ip says
const robotSize=1.72;
function robotAt(s,ip){const hx=REST_X-160+Math.sin(s*1.5)*74+Math.sin(s*3.7)*14,hy=300+Math.sin(s*2.3)*26;
  if(s<KILL)return{x:hx,y:hy,a:Math.sin(s*1.5+1.4)*.09,z:0};
  const a=robotAt(KILL-.0001,ip),k=(s-KILL)/(HIT-KILL),tx=cars.wagon.L0+REST_X+ip*(cars.wagon.L1-cars.wagon.L0),ty=GROUND-292;
  return{x:mix(a.x,tx,k*(.65+.35*k)),y:a.y-60*k*(1-k)*2+(ty-a.y)*k*k,a:a.a+k*k*.62+Math.sin(k*20)*.05*(1-k),z:0}}

// ------------------------------------------------------------ particles
// Each is a closed form of its age: born, thrown, braked, blown, pulled down
let parts,rocks,shards,shots,sounds,lights;
function buildWorld(ip){
  const rnd=xorshift(20260),R=(a,b)=>a+(b-a)*rnd();parts=[];rocks=[];shards=[];shots=[];lights=[];sounds=[];
  const P=(o)=>{parts.push(Object.assign({z:0,vz:0,k:2,g:0,wind:0,spin:R(-1.5,1.5),rot:R(0,6.28),tex:rnd()*4|0,grow:1},o));return o};
  const puffs=(s,x,y,z,n,size,speed,vx,vy,life=1)=>{for(let i=0;i<n;i++){const a=R(0,6.28),e=R(-1,1),q=speed*Math.sqrt(rnd());
      P({kind:'fire',s:s+R(0,.09),x:x+R(-.3,.3)*size,y:y+R(-.3,.3)*size,z:z+R(-60,150),vx:vx+Math.cos(a)*q,vy:vy+Math.sin(a)*q*.8-speed*.25,vz:e*speed*.35,k:3.6,life:R(.38,.95)*life,size:size*R(.6,1.25),grow:1.9,wind:-420,g:-160})}};
  const smoke=(s,x,y,z,n,size,speed,vx,vy,life=1,dark=.2,d=.12)=>{for(let i=0;i<n;i++){const a=R(0,6.28),q=speed*Math.sqrt(rnd());
      P({kind:'smoke',s:s+R(0,d),x:x+R(-.3,.3)*size,y:y+R(-.25,.25)*size,z:z+(rnd()<.8?R(40,170):R(-60,10)),vx:vx+Math.cos(a)*q,vy:vy+Math.sin(a)*q*.7-speed*.3,k:2.2,life:R(1.1,2.6)*life,size:size*R(.7,1.35),grow:2.5,wind:-640,g:-60,dark:dark*R(.6,1.3)})}};
  const sparks=(s,x,y,z,n,speed,head,cone,vx,vy,d=.05,life=1)=>{for(let i=0;i<n;i++){const a=head+R(-.5,.5)*cone,q=speed*R(.25,1);
      P({kind:'spark',s:s+R(0,d),x,y,z:z+R(-60,60),vx:vx+Math.cos(a)*q,vy:vy+Math.sin(a)*q,vz:R(-1,1)*q*.3,k:.7,g:1150,wind:0,life:R(.35,1.15)*life,size:R(1.4,3.4)})}};
  const metal=(s,x,y,z,n,speed,vx,vy,size=1)=>{for(let i=0;i<n;i++){const a=R(-3.1,0),q=speed*R(.3,1),t=[];for(let j=0;j<4;j++)t.push([Math.cos(j*1.57+R(-.4,.4))*R(8,26)*size,Math.sin(j*1.57+R(-.4,.4))*R(5,17)*size]);
      shards.push({s:s+R(0,.04),x,y,z:z+R(-50,50),vx:vx+Math.cos(a)*q,vy:vy+Math.sin(a)*q,vz:R(-1,.7)*q*.6,ax:R(-9,9),ay:R(-9,9),az:R(-8,8),t,hot:R(.3,1)})}};
  const light=(s,x,y,z,i,r,fall)=>lights.push({s,x,y,z,i,r,fall});
  const boom=(s,x,y,z,k,vx=0,vy=0)=>{light(s,x,y,z-60,3.4*k,330*k,4.2);P({kind:'flash',s,x,y,z,vx:0,vy:0,life:.16,size:1500*k});P({kind:'flash',s,x,y,z,vx:vx*.4,vy:0,life:.75,size:900*k,warm:1});
    smoke(s+.05,x,y,z,34*k|0,150*k,470*k,vx,vy,1,.15);puffs(s,x,y,z,58*k|0,135*k,620*k,vx,vy);puffs(s+.1,x,y,z,24*k|0,90*k,900*k,vx,vy,.8);sparks(s,x,y,z,150*k|0,1500*k,-1.57,5.4,vx*.6,vy*.3);metal(s,x,y,z,30*k|0,1050*k,vx*.6,vy*.4,.8+k*.35)};
  // --- the duel
  const muzzle=heroMuzzle;for(let i=0,s=.22;s<KILL;i++,s+=(i%7===6?.3:.085)){const r=robotAt(s+.2,ip),m=muzzle(s,ip),tx=r.x+R(-95,120),ty=r.y+R(-38,46),d=Math.hypot(tx-m.x,ty-m.y),t=d/3300;
    shots.push({s,x:m.x,y:m.y,tx,ty,t});sounds.push(['gun',s,.5]);sparks(s+t,tx,ty,-20,9,620,Math.atan2(m.y-ty,m.x-tx),2.3,0,0,.02,.55);P({kind:'flash',s:s+t,x:tx,y:ty,vx:0,vy:0,life:.07,size:130,warm:1});
    P({kind:'case',s,x:m.x+58,y:m.y+4,vx:R(60,190),vy:R(-430,-260),k:0,g:1500,life:.7,size:5,spin:R(-20,20)});if(i%5===2)sounds.push(['ricochet',s+t,.22])}
  for(const s of[.75,1.3,1.95]){const r=robotAt(s,ip),x=1255+R(-40,60)+(s*97%130);shots.push({s,x:r.x+120,y:r.y+105,tx:x,ty:862,t:.3,foe:1});sparks(s+.3,x,858,-30,30,760,-1.57,2.4,0,0,.03,.7);P({kind:'flash',s:s+.3,x,y:858,vx:0,vy:0,life:.13,size:300,warm:1});sounds.push(['orbgun',s,.5],['gravel',s+.3,.5])}
  // --- the robot dies and falls
  for(let s=1.35;s<HIT;s+=s<KILL?.05:.012){const r=robotAt(s,ip),e=s<KILL;smoke(s,r.x+R(-60,90),r.y-10,30,1,e?38:62,60,0,-40,e?.7:.95,e?.3:.13,.02);if(!e||s>2)puffs(s,r.x+R(-90,110),r.y+R(-20,30),0,1,e?26:52,90,(robotAt(s+.01,ip).x-r.x)*50,(robotAt(s+.01,ip).y-r.y)*50,.7);if(!e)sparks(s,r.x+R(-90,90),r.y,0,2,520,-1.57,3.4,0,120,.01,.6)}
  let r=robotAt(KILL,ip);boom(KILL,r.x+60,r.y-10,-20,.5);boom(KILL+.3,robotAt(KILL+.3,ip).x-90,robotAt(KILL+.3,ip).y+10,-20,.33);
  // --- the blow
  r=robotAt(HIT,ip);boom(HIT,r.x,r.y+60,60,1.05);boom(HIT+.13,r.x-120,r.y+80,90,.5);
  for(let i=0;i<70;i++){const a=rnd()<.5?R(-.35,.15):R(3,3.5);P({kind:'dust',s:HIT+R(0,.1),x:r.x+R(-120,120),y:GROUND-6,z:rnd()<.7?R(40,240):R(-130,0),vx:Math.cos(a)*R(300,1300),vy:R(-120,-10),k:2.6,life:R(.7,1.6),size:R(70,150),grow:2.6,wind:-800})}
  for(let i=0;i<40;i++)sparks(HIT+i*.012,1085,850,0,3,900,-.6+R(-.5,.5),1.5,0,0,.01,.7); // the coupling shears
  // --- the nose ploughs the ground
  const end=flight.lift+.1;for(let s=HIT+.08;s<end;s+=.0045){const f=flight.at(s),m=pose(f.x,f.y,f.z,f.p,f.r,f.w),p=rotate([cars.wagon.L1-20,cars.wagon.B,0],m);
    sparks(s,p[0]+R(-20,20),GROUND-4,-50,4,1250,-2.35,1.15,-500,0,.006,.95);if(rnd()<.8)P({kind:'dust',s,x:p[0]+R(-30,20),y:GROUND-8,z:rnd()<.75?R(40,160):R(-90,0),vx:R(-900,-250),vy:R(-420,-60),k:1.6,life:R(.7,1.7),size:R(50,110),grow:3,wind:-700,g:240});
    if(rnd()<.28)puffs(s,p[0],GROUND-20,-40,1,30,240,-500,-100,.5);if(rnd()<.2)metal(s,p[0],GROUND-14,-60,1,900,-520,0,.75);if(rnd()<.1)light(s,p[0],GROUND-30,-120,.75,230,14)}
  // --- the ore pours out: rocks that fall, hop once and are left behind
  const c=cars.wagon;for(let i=0;i<430;i++){const s=HIT+.4+Math.pow(rnd(),.8)*.95,f=flight.at(s),g=flight.at(s+.01),m=pose(f.x,f.y,f.z,f.p,f.r,f.w),p=rotate([R(c.L0+20,c.L1-30),c.T+R(-6,40),R(-50,50)],m);
    const up=rotate([0,-1,0],Object.assign({},m,{x:0,y:0,z:0})),q=R(60,330),V=[];for(let j=0;j<6;j++)V.push(R(.62,1.25));
    const o={s,x:p[0],y:p[1],z:p[2],vx:(g.x-f.x)*70+up[0]*q+R(-90,90),vy:(g.y-f.y)*55+up[1]*q+R(-120,60),vz:up[2]*q*.8+R(-80,80),size:R(6,15)*(rnd()<.12?2:1),V,ax:R(-7,7),ay:R(-7,7)};
    const b=o.vy,h=GROUND-6-o.y;o.hit=(-b+Math.sqrt(b*b+2*1430*Math.max(1,h)))/1430;o.hop=(b+1430*o.hit)*-R(.12,.4);rocks.push(o);
    if(i%3===0)P({kind:'dust',s:s+o.hit,x:o.x+o.vx*o.hit,y:GROUND-6,z:o.z+o.vz*o.hit,vx:-700,vy:-60,k:.6,life:.7,size:36,grow:2.6,wind:-SPEED})
    if(i%4===0)P({kind:'dust',s,x:o.x,y:o.y,z:o.z,vx:o.vx*.6,vy:o.vy*.6,k:1.4,life:R(.7,1.3),size:R(50,90),grow:2,wind:-300,g:260})}
  // --- burning all the way, then down
  for(let s=HIT+.1;s<END;s+=.016){const f=flight.at(s),m=pose(f.x,f.y,f.z,f.p,f.r,f.w),p=rotate([c.L0+ip*(c.L1-c.L0),c.T+50,R(-40,40)],m);if(p[0]<-500)break;const g=flight.at(s+.01),vx=(g.x-f.x)*40,vy=(g.y-f.y)*40;
    smoke(s,...p,1,60,60,vx,vy,.9,.12,.02);if(s<HIT+3)puffs(s,...p,1,36,110,vx,vy,.6);if(rnd()<.6)sparks(s,...p,2,420,-1.57,6,vx,vy,.01,.7)}
  if(flight.land){const f=flight.at(flight.land),s=flight.land;boom(s,f.x-40,GROUND-90,60,.85,-260,-60);for(let i=0;i<90;i++)P({kind:'dust',s:s+R(0,.16),x:f.x+R(-380,380),y:GROUND-8,z:R(-240,100),vx:R(-900,500),vy:R(-520,-20),k:2,life:R(.9,2),size:R(80,170),grow:2.6,wind:-900,g:120});
    for(let q=s;q<s+1.4;q+=.008){const g=flight.at(q);if(g.x<-300)break;sparks(q,g.x+R(-300,300),GROUND-5,-90,2,950,-2.5,1.4,-600,0,.01,.8)}}
  for(let s=HIT+.4;s<END;s+=.09+rnd()*.16)sparks(s,1097,846,-10,7,330,2.6,1.8,-120,0,.03,.8); // the torn coupling spits on
  // --- what is heard
  sounds.push(['granade',KILL,.55],['ramwhine',KILL+.05,.7],['granade',HIT-.02,1],['hullbreak',HIT,1],['diveslam',HIT,1],['crash',HIT+.03,.9],['scrape',HIT+.12,.9],['hullgroan',HIT+.45,1],['stonefall',HIT+.75,.8],['hullgroan',HIT+1.05,.8]);
  if(flight.land)sounds.push(['granade',flight.land,1],['diveslam',flight.land,1],['crash',flight.land+.02,1],['hullbreak',flight.land+.05,.7],['scrape',flight.land+.25,.8],['hullgroan',flight.land+.5,.6]);
  parts.sort((a,b)=>a.s-b.s)}
function at(p,t){const e=p.k?(1-Math.exp(-p.k*t))/p.k:t;return[p.x+p.vx*e+p.wind*(t-e),p.y+p.vy*e+.5*p.g*t*t,p.z+(p.vz||0)*e]}
const FIRE=[[0,1,.93,.7],[.12,1,.74,.3],[.34,1,.42,.08],[.62,.62,.16,.03],[.85,.22,.05,.02],[1,.07,.03,.02]];
function fireColour(q){for(let i=1;i<FIRE.length;i++)if(q<=FIRE[i][0]){const a=FIRE[i-1],b=FIRE[i],k=(q-a[0])/(b[0]-a[0]);return[mix(a[1],b[1],k),mix(a[2],b[2],k),mix(a[3],b[3],k)]}return[0,0,0]}
function drawParts(s,near){
  const live=[];for(const p of parts){if(p.s>s)break;const t=s-p.s;if(t<p.life)live.push([p,t])}
  const heat=fires.reduce((a,f)=>a+f.i*.2,0);
  const soft=(p,t,add)=>{const q=t/p.life,[x,y,z]=at(p,t);if((z<20)!==near)return;const c=project(x,Math.min(y,GROUND-4),z),d=p.size*c[2]*(1+(p.grow-1)*out3(q))*(add?1.15:1.5);
    if(c[0]<-d||c[0]>W+d)return;const rot=p.rot+p.spin*t;
    if(p.kind==='fire'){const k=fireColour(q),e=(1-q)**.7;sprite('smoke'+p.tex,false,c[0],c[1],d*1.65,d*1.65,rot,Math.min(1,k[0]*1.25+.05),Math.min(1,k[1]*1.15+.02),Math.min(1,k[2]*1.1+.02),.8*e);sprite('fire'+p.tex,true,c[0],c[1],d*1.5,d*1.5,rot,k[0],k[1]*.8,k[2]*.6,.3*e)}
    else{let r,g,b,a;if(p.kind==='dust'){r=.44;g=.37;b=.32;a=(z<20?.22:.4)*(1-q)*clamp(t*14)}else{r=p.dark;g=p.dark*.95;b=p.dark*.95;a=.55*(1-q)**1.2*clamp(t*9)}
      let l=0;for(const f of fires){const e=((f.x-x)**2+(f.y-y)**2)/(f.r*f.r*2);l+=f.i/(1+e)}r+=l*.34;g+=l*.15;b+=l*.05;sprite('smoke'+p.tex,false,c[0],c[1],d*1.6,d*1.6,rot,Math.min(1,r),Math.min(1,g),Math.min(1,b),a)}};
  for(const[p,t]of live)if(p.kind==='smoke'||p.kind==='dust')soft(p,t,false);
  for(const[p,t]of live)if(p.kind==='fire')soft(p,t,true);
  if(!near)return;
  for(const[p,t]of live){
    if(p.kind==='spark'){const q=t/p.life;let a=at(p,t),b=at(p,Math.max(0,t-.022));const over=a[1]>GROUND-3;if(over){const m=2*(GROUND-3);a[1]=m-(a[1]-(GROUND-3))*0-(a[1]-(GROUND-3)>40?1e4:(a[1]-(GROUND-3))*.4)-(GROUND-3);b[1]=Math.min(b[1],GROUND-3);if(a[1]<0)continue}
      const c=project(...a),d=project(...b),k=fireColour(q*.62);streak(d[0],d[1],c[0],c[1],p.size*c[2]*1.5,k[0],k[1]+.1,k[2]+.12,1-q*q)}
    else if(p.kind==='flash'){const q=t/p.life,c=project(...at(p,t));p.warm?sprite('glow',true,c[0],c[1],p.size,p.size,0,1,.55,.2,(1-q)**2*.8):sprite('glow',true,c[0],c[1],p.size*(1+q),p.size*(1+q)*.8,0,1,.93,.8,(1-q)*.95)}
    else if(p.kind==='case'){const c=at(p,t);sprite('white',false,c[0],c[1],8,3.4,p.rot+p.spin*t,.9,.7,.3,1)}}}

function drawShards(s,near){const o=[0,0,0];for(const p of shards){const t=s-p.s;if(t<0||t>2.6)continue;let x=p.x+p.vx*t,y=p.y+p.vy*t+.5*1250*t*t,z=p.z+p.vz*t;
    if(y>GROUND-5){const b=p.vy,h=(-b+Math.sqrt(Math.max(0,b*b+2500*(GROUND-5-p.y))))/1250,q=t-h;x=p.x+p.vx*h-SPEED*q*.95;y=GROUND-5-Math.max(0,170*q-625*q*q*1.3)}
    if((z<20)!==near||z<-1150)continue;const a=p.ax*t,b=p.ay*t,g=p.az*t,ca=Math.cos(a),sa=Math.sin(a),cb=Math.cos(b),sb=Math.sin(b),cg=Math.cos(g),sg=Math.sin(g);
    let n=[sb*ca,-sa,-cb*ca];if(n[2]>0)n=n.map(v=>-v);shade(...n,x,y,z,o);const e=p.hot*Math.exp(-t*2.6),P=p.t.map(([u,v],i)=>{const x1=u*cg-v*sg,y1=u*sg+v*cg,c=project(x+x1*cb,y+y1*ca+x1*sb*sa,z+x1*sb-y1*sa);return[c[0],c[1],(i===1||i===2)*.12,(i>1)*.12]});
    quad('plate',false,P,Math.min(1,o[0]*1.5+e*1.3),Math.min(1,o[1]*1.5+e*.5),Math.min(1,o[2]*1.5+e*.12),1)}}
const OCT=[[0,2,4],[2,1,4],[1,3,4],[3,0,4],[2,0,5],[1,2,5],[3,1,5],[0,3,5]],AX=[[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1]];
function drawRocks(s,near){const o=[0,0,0];for(const p of rocks){const t=s-p.s;if(t<0)continue;let x,y,z=p.z+p.vz*Math.min(t,p.hit),q=t-p.hit;
    if(q<0){x=p.x+p.vx*t;y=p.y+p.vy*t+715*t*t}else{x=p.x+p.vx*p.hit-SPEED*q;y=GROUND-5+Math.min(0,p.hop*q+715*q*q)}
    if(x<-300||z<-1000||(z<20)!==near)continue;const w=q<0?t:p.hit+q*1.6,a=p.ax*w,b=p.ay*w,ca=Math.cos(a),sa=Math.sin(a),cb=Math.cos(b),sb=Math.sin(b);
    const V=AX.map((v,i)=>{const r=p.size*p.V[i],y1=v[1]*ca-v[2]*sa,z1=v[1]*sa+v[2]*ca,X=v[0]*cb+z1*sb,Z=-v[0]*sb+z1*cb;return[x+X*r,y+y1*r,z+Z*r]}),S=V.map(v=>project(...v));use('ground',false);
    for(const f of OCT){const[A,B,C]=f.map(i=>S[i]);if((B[0]-A[0])*(C[1]-A[1])-(B[1]-A[1])*(C[0]-A[0])>0===true){const[a3,b3,c3]=f.map(i=>V[i]),u=[b3[0]-a3[0],b3[1]-a3[1],b3[2]-a3[2]],v=[c3[0]-a3[0],c3[1]-a3[1],c3[2]-a3[2]];let n=norm([u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]);if(n[2]>0)n=n.map(k=>-k);
      shade(...n,x,y,z,o);const k=p.V[0]>1.12?4.2:3;[A,B,C].forEach((c,i)=>vert(c[0],c[1],p.V[i]*.5+i*.09,p.V[3]*.5+(i>1)*.09,Math.min(1,o[0]*k*1.25),Math.min(1,o[1]*k),Math.min(1,o[2]*k*.8),1))}}}}

// ------------------------------------------------------------ the hero
const HERO={x:1470,deck:GROUND-(107-46)*CAR+3,k:2.75};
function heroState(s,ip){ // where he stands, where the arm points
  const r=robotAt(Math.min(s,HIT),ip);let x=HERO.x,lift=0,frame=4,look={x:r.x,y:r.y};
  const j=span(s,HIT+.02,.42);x+=96*ease(j);lift=Math.sin(j*Math.PI)*46;if(j>0&&j<1)frame=1;if(s>HIT){const f=flight.at(Math.min(s,HIT+4));look={x:Math.max(-300,f.x),y:Math.min(f.y,760)}}
  if(s>HIT+.6&&s<HIT+1.1){x+=26*ease(span(s,HIT+.6,.5));frame=8}else if(s>=HIT+1.1)x+=26;
  const sx=x-6,sy=HERO.deck-lift-41*HERO.k;let a=Math.atan2(look.y-sy,look.x-sx);const low=ease(span(s,HIT+2.9,.6));let d=a<0?a+6.2832:a;d=mix(d,Math.PI*.86,low);return{x,lift,frame,a:d,sx,sy}}
function heroMuzzle(s,ip){const h=heroState(s,ip);return{x:h.sx+Math.cos(h.a)*76,y:h.sy+Math.sin(h.a)*76-4,a:h.a}}
function drawHero(s,ip){const h=heroState(s,ip),k=HERO.k,o=[0,0,0];shade(-.3,-.1,-.95,h.x,HERO.deck-90,0,o);const L=o.map(v=>Math.min(1,v*1.3)),bob=Math.sin(s*41)*.8;
  const c=project(h.x,HERO.deck-1,0);sprite('glow',false,c[0],c[1]+2,120,18,0,0,0,0,.75*(1-h.lift/60));
  const recoil=shots.some(q=>!q.foe&&s>=q.s&&s<q.s+.04)?5:0;
  sprite('hero'+h.frame,false,h.x,HERO.deck-h.lift+bob-29*k,64*k,64*k,0,...L,1,true);
  const f=h.a+Math.PI,ax=h.sx+Math.cos(h.a)*(6-recoil),ay=h.sy+bob+Math.sin(h.a)*(6-recoil);
  sprite('gun',false,ax+Math.cos(h.a)*30,ay+Math.sin(h.a)*30-4,64*k,64*k,f,...L,1,true);sprite('arm',false,ax,ay,64*k,64*k,f,...L,1,true)}

function drawRobot(s,ip){if(s>HIT+.02)return;const r=robotAt(s,ip),d=s>1.45,k=robotSize,o=[0,0,0];shade(0,-.1,-1,r.x,r.y,0,o);const j=s>KILL?0:shots.reduce((a,q)=>!q.foe&&s>q.s+q.t&&s<q.s+q.t+.035?a+.4:a,0);
  const L=o.map(v=>Math.min(1,v*1.2+j*.5)),c=Math.cos(r.a),q=Math.sin(r.a),put=(n,x,y,w,h,f,a=0,m=1)=>sprite(n,false,r.x+x*c-y*q,r.y+x*q+y*c,w,h,r.a+a,L[0]*m,L[1]*m,L[2]*m,1,f);
  const jet=s<KILL?1:.3+.3*Math.sin(s*70);for(const x of[-172,172]){const X=r.x+x*c-58*q,Y=r.y+x*q+58*c;for(let i=0;i<4;i++)sprite('glow',true,X,Y+i*22,(70-i*12)*(.9+.12*Math.sin(s*90+i+x)),(92-i*10),0,.42,.66,1,.5*jet)}
  const aim=s<KILL?.42:.9;put('sweeper',-112,62,202,90,false,-.35,.8);put('sweeper',126,64,202,90,true,aim,.95);put(d?'plat_hullDamaged':'plat_hull',0,0,240*k,122*k,false);
  const e=s<KILL?.75+.25*Math.sin(s*9):.15;sprite('glow',true,r.x+0*c+30*q,r.y-30*c,120,120,0,1,.12,.06,e);sprite('glow',true,r.x+30*q,r.y-30*c,40,40,0,1,.55,.4,e)}

// ------------------------------------------------------------ the land
function drawLand(s){
  quad('sky',false,[[0,-20,.02,.0],[W,-20,.98,.0],[W,760,.98,.52],[0,760,.02,.52]],1,1,1,1);
  // the sun, low behind the hills
  sprite('glow',true,235,440,1700,1000,0,1,.6,.32,.55);sprite('glow',true,235,440,520,520,0,1,.8,.55,1);sprite('glow',true,235,440,150,150,0,1,.98,.9,1);sprite('glow',true,235,440,120,120,0,1,1,1,1);
  strip('mount',385,790,s*16+1330,1700,[1,.9,.84]);
  sprite('glow',true,235,500,1300,420,0,1,.55,.28,.34);
  for(let i=0,n=26;i<n;i++){ // the ground, a strip a row deep
    const y0=662+(H-662)*(i/n)**1.7,y1=662+(H-662)*((i+1)/n)**1.7,row=y=>{const k=(y-EYE)/(GROUND-EYE),z=FOCAL/k-FOCAL;return[z/640,(960/k)/640,k]},A=row(y0),B=row(y1),sh=(s*SPEED+960)/640%64,f=mix(.95,.72,i/n);
    use('ground',false);const p=[[0,y0,sh-A[1],-A[0]],[W,y0,sh+A[1],-A[0]],[W,y1,sh+B[1],-B[0]],[0,y1,sh-B[1],-B[0]]];
    // affine across a trapezoid: cut in columns, as the game's ground is
    for(let j=0;j<6;j++){const a=j/6,b=(j+1)/6,q=(e,g,t)=>[mix(p[e][0],p[g][0],t),p[e][1],mix(p[e][2],p[g][2],t),p[e][3]];const Q=[q(0,1,a),q(0,1,b),q(3,2,b),q(3,2,a)];for(const e of[0,1,2,0,2,3])vert(...Q[e],f*1.15,f*1.02,f*.96,1)}}
  strip('gravel',650,772,s*330+300,1500,[.95,.86,.8]);
  for(const f of fires)if(f.i>.05){const c=project(f.x,GROUND,f.z);sprite('glow',true,c[0],c[1]+10,f.r*5.2,f.r*1.15,0,1,.5,.16,Math.min(.85,f.i*.3))}
  // the track: sleepers and two rails
  const gap=78,sh=(s*SPEED)%gap;for(let x=-300-sh;x<W+400;x+=gap){const p=(X,Z)=>{const c=project(X,GROUND+3,Z);return[c[0],c[1],0,0]};quad('white',false,[p(x,95),p(x+40,95),p(x+40,-100),p(x,-100)],.055,.045,.04,.62)}
  for(const z of[52,-56]){const a=project(0,GROUND,z),b=project(0,GROUND+9,z);quad('white',false,[[0,a[1],0,0],[W,a[1],0,0],[W,b[1],0,0],[0,b[1],0,0]],.16,.15,.15,1);quad('white',false,[[0,a[1]-1,0,0],[W,a[1]-1,0,0],[W,a[1]+2,0,0],[0,a[1]+2,0,0]],.72,.6,.52,1)}
  // lamp posts behind the train
  for(let i=0;i<5;i++){const w=1250,x=((i*w-s*SPEED)%(5*w)+5*w)%(5*w)-900,b=project(x,GROUND,330),t=project(x,GROUND-560,330);if(b[0]<-200||b[0]>W+200)continue;quad('white',false,[[t[0]-4,t[1],0,0],[t[0]+7,t[1],0,0],[b[0]+9,b[1],0,0],[b[0]-6,b[1],0,0]],.07,.07,.085,.95);quad('white',false,[[t[0]-4,t[1],0,0],[t[0]+62,t[1]-8,0,0],[t[0]+62,t[1]-2,0,0],[t[0]-4,t[1]+7,0,0]],.07,.07,.085,.95);sprite('glow',true,t[0]+58,t[1]+4,230,230,0,1,.72,.42,.75);sprite('glow',true,t[0]+58,t[1]+4,44,30,0,1,.95,.85,1)}}
function drawShadow(c,m,a){ // the body's eight corners laid flat, their outline
  const P=[];for(const x of[c.L0,0,c.L1])for(const y of[c.T,c.B+30])for(const z of[-c.D,c.D]){const p=rotate([x,y,z],m),h=GROUND-p[1];P.push([...project(p[0]+h*.3,GROUND+2,p[2]-h*.12),h])}
  P.sort((a,b)=>a[0]-b[0]||a[1]-b[1]);const X=(o,a,b)=>(a[0]-o[0])*(b[1]-o[1])-(a[1]-o[1])*(b[0]-o[0]),half=L=>{const h=[];for(const p of L){while(h.length>1&&X(h[h.length-2],h[h.length-1],p)<=0)h.pop();h.push(p)}h.pop();return h},H2=[...half(P),...half([...P].reverse())];
  const cx=H2.reduce((s,p)=>s+p[0],0)/H2.length,cy=H2.reduce((s,p)=>s+p[1],0)/H2.length;use('white',false);
  H2.forEach((p,i)=>{const q=H2[(i+1)%H2.length],e=v=>[cx+(v[0]-cx)*1.08,cy+(v[1]-cy)*1.5];const A=e(p),B=e(q);vert(cx,cy,0,0,0,0,0,a);vert(p[0],p[1],0,0,0,0,0,a);vert(q[0],q[1],0,0,0,0,0,a);
    vert(p[0],p[1],0,0,0,0,0,a);vert(A[0],A[1],0,0,0,0,0,0);vert(B[0],B[1],0,0,0,0,0,0);vert(p[0],p[1],0,0,0,0,0,a);vert(B[0],B[1],0,0,0,0,0,0);vert(q[0],q[1],0,0,0,0,0,a)})}
function lamps(art,c,m,list,on){if(on<=0)return;for(const[ix,iy,w]of list){const p=rotate([(ix-art.mx)*CAR,(iy-art.my)*CAR,-c.D-2],m);if(m.cr*m.cy<.2)continue;const q=project(...p);sprite('glow',true,q[0],q[1],w*2.6,46,m.p,1,.55,.2,.62*on)}}

// ------------------------------------------------------------ a frame
const SHAKES=()=>[[KILL,.45],[KILL+.3,.25],[HIT,1.25],[flight.lift||99,.4],[flight.land||99,1.1]];
function frame(s,ip){
  triCount=0;cur=null;bn=0;wires=[];let sx=0,sy=0,zoom=1;
  for(const[t,a]of SHAKES())if(s>=t){const d=s-t,q=a*Math.exp(-d*4.2);sx+=q*30*Math.sin(d*83+t*7);sy+=q*34*Math.sin(d*71+t*3+1);zoom+=q*.035}
  if(s>HIT&&flight.lift){const d=span(s,HIT+.1,flight.lift-HIT);if(s<flight.lift+.1){sx+=Math.sin(s*190)*5*d;sy+=Math.sin(s*233)*6*d}}
  zoom+=.012;gl.uniform4f(uView,sx-960*(zoom-1),sy-540*(zoom-1),zoom,0);
  fires=[];for(const l of lights){const d=s-l.s;if(d<0||d>1.6)continue;const i=l.i*Math.exp(-d*l.fall)*(.86+.14*Math.sin(d*60));if(i>.02)fires.push({x:l.x,y:l.y,z:l.z,i,r:l.r})}
  if(s>KILL&&s<HIT){const r=robotAt(s,ip);fires.push({x:r.x,y:r.y+20,z:-90,i:.8+.2*Math.sin(s*50),r:260})}
  if(s>HIT){const f=flight.at(s),c=cars.wagon,p=rotate([c.L0+ip*(c.L1-c.L0),c.T,-90],pose(f.x,f.y,f.z,f.p,f.r,f.w));if(p[0]>-600)fires.push({x:p[0],y:p[1],z:p[2]-60,i:.95*Math.exp(-(s-HIT)*.4)+.15*Math.sin(s*47),r:250})}
  for(const q of shots)if(!q.foe&&s>=q.s&&s<q.s+.045)fires.push({x:q.x,y:q.y,z:-60,i:1.1,r:130});
  drawLand(s);
  const wp=wagonPose(s,ip),bob=Math.sin(s*39+1)*.8,jolt=s>HIT?Math.exp(-(s-HIT)*5)*Math.sin((s-HIT)*38):0;
  const fp=pose(1445,GROUND-(107-66)*CAR+bob-jolt*7,0,jolt*.012,0,0,{wheel:s*SPEED/21}),tk=1800;
  drawShadow(cars.flat,fp,.62);drawShadow(cars.wagon,wp,.62*clamp(1.25-Math.max(0,(GROUND-150-wp.y))/900));
  sprite('white',false,1097,GROUND-52,60,13,0,.1,.1,.11,1); // the coupling's stub
  sprite('tank_a',false,tk+230,GROUND-(107.5-112.5+ (105))*CAR/1+0+bob+jolt*3,495*CAR,225*CAR,0,.62,.62,.64,1);
  drawParts(s,false);drawShards(s,false);drawRocks(s,false);
  drawCar(cars.flat,fp,s);lamps({mx:283.5,my:66},cars.flat,fp,[[122,74,46],[445,74,46]],1);
  drawHero(s,ip);
  drawCar(cars.wagon,wp,s);
  if(s<HIT+.9)lamps({mx:315,my:80},cars.wagon,wp,[80,197,314,431,548].map(x=>[x,24.5,76]),s<HIT?1:(Math.sin(s*170)>0?.8:.05));
  drawRobot(s,ip);
  drawShards(s,true);drawRocks(s,true);
  for(const q of shots){const t=s-q.s;if(t<0||t>q.t)continue;const k=t/q.t,b=Math.max(0,k-(q.foe?.16:.13)),X=k=>mix(q.x,q.tx,k),Y=k=>mix(q.y,q.ty,k);if(q.foe){streak(X(b),Y(b),X(k),Y(k),13,1,.2,.1,1);sprite('glow',true,X(k),Y(k),90,90,0,1,.25,.12,.9)}else{streak(X(b),Y(b),X(k),Y(k),7,1,.75,.3,1);streak(X(b),Y(b),X(k),Y(k),2.6,1,1,.85,1)}}
  for(const q of shots)if(!q.foe&&s>=q.s&&s<q.s+.04){const m=heroMuzzle(s,ip);sprite('fire'+(q.s*50&3),true,m.x+Math.cos(m.a)*16,m.y+Math.sin(m.a)*16,104,66,m.a,1,.85,.5,1);sprite('glow',true,m.x,m.y,210,210,0,1,.6,.25,.75)}
  drawParts(s,true);
  const fl=(t,d,a)=>s>=t&&s<t+d?a*(1-(s-t)/d):0,w=Math.max(fl(HIT,.07,.85),fl(KILL,.05,.3),flight.land?fl(flight.land,.09,.5):0);if(w)quad('white',false,[[-99,-99,0,0],[W+99,-99,0,0],[W+99,H+99,0,0],[-99,H+99,0,0]],1,.96,.88,w);
  if(wire){for(const p of wires)for(let i=0;i<4;i++){const a=p[i],b=p[(i+1)%4],d=Math.hypot(b[0]-a[0],b[1]-a[1])||1,nx=-(b[1]-a[1])/d*.6,ny=(b[0]-a[0])/d*.6;quad('white',true,[[a[0]+nx,a[1]+ny,0,0],[b[0]+nx,b[1]+ny,0,0],[b[0]-nx,b[1]-ny,0,0],[a[0]-nx,a[1]-ny,0,0]],.2,.95,.85,.55)}}
  flush();return triCount|0}

// ------------------------------------------------------------ the clock
// Screen time to scene time: the blow holds the frame, the flight is slow
let clock;
function buildClock(){const rate=s=>{const l=flight.lift||99;if(s>=HIT&&s<HIT+.012)return .13;const d=ease(span(s,l-.12,.16))*(1-ease(span(s,l+.62,.28)));return mix(1,.27,d)};
  const T=[],S=[];let t=0;for(let s=0;s<=END;s+=.002){T.push(t);S.push(s);t+=.002/rate(s)}
  clock={len:t,scene(x){let a=0,b=T.length-1;while(b-a>1){const m=a+b>>1;T[m]<=x?a=m:b=m}return mix(S[a],S[b],clamp((x-T[a])/(T[b]-T[a]||1)))},screen(s){const i=clamp(s/.002,0,T.length-1);return T[i|0]}}}
function setImpact(ip){flight=simulate(ip);buildWorld(ip);buildClock()}
async function boot(cv){initGL(cv);await Promise.all(Object.entries(ART).map(([n,u])=>new Promise(r=>{const i=new Image;i.onload=()=>{
    if(['gravel','mount','ground','sky'].includes(n)){ // power of two for the repeat; mountains mirrored to close the seam
      const c=document.createElement('canvas');c.width=2048;c.height=n==='ground'?1024:512;if(n==='ground')c.width=1024;if(n==='sky')c.height=1024;const x=c.getContext('2d');
      if(n==='mount'||n==='gravel'){x.drawImage(i,0,0,1024,512);x.translate(2048,0);x.scale(-1,1);x.drawImage(i,0,0,1024,512)}else x.drawImage(i,0,0,c.width,c.height);addTexture(n,c,true,n!=='sky')}
    else addTexture(n,i,false,false);r()};i.src=u})));
  makeTextures();
  cars.wagon=buildCar('gondola',{x0:4,x1:626,y0:4,y1:107,yb:157,my:80,depth:138,nx:44,ny:7,open:1,ex0:150,ex1:246,ribs:[138.5,256,372.5,490.5],rw:9,wheels:[58,146,473,566],wr:21,wy:135});
  cars.flat=buildCar('flatcar_b',{x0:22,x1:545,y0:46,y1:86,yb:108,my:66,depth:138,nx:30,ny:3,ex0:60,ex1:150,wheels:[60,152,415,505],wr:17,wy:90});
  setImpact(.78)}
