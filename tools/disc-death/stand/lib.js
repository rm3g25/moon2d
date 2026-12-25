'use strict';
// The stand's renderer: only what SDL_RenderGeometry can do - triangles with a
// texture, a colour in each corner, blend or add, and a render target.
// Coordinates are the game's units, 512 x 384.
const W=512,H=384;
const clamp=(x,a=0,b=1)=>x<a?a:x>b?b:x,mix=(a,b,k)=>a+(b-a)*k,span=(s,a,d)=>clamp((s-a)/d);
const ease=x=>x*x*(3-2*x),out3=x=>1-(1-x)**3;
const bell=(x,c,w)=>Math.exp(-(((x-c)/w)**2));
function xorshift(seed){let x=seed|0||1;return()=>{x^=x<<13;x^=x>>>17;x^=x<<5;return(x>>>0)/4294967296}}
const hash=(a,b,c)=>{let h=Math.imul(a*73+7|0,374761393)^Math.imul(b*31+3|0,668265263)^Math.imul(c+11|0,2147483647);h=Math.imul(h^h>>>13,1274126177);return((h^h>>>16)>>>0)/4294967296};

// ---------------------------------------------------------------- renderer
let gl,texs={},prog,vbo,batch=[],cur=null,triCount=0,wire=false;
const VS='attribute vec2 p;attribute vec2 t;attribute vec4 c;uniform vec4 v;varying vec2 q;varying vec4 k;void main(){q=t;k=c;vec2 a=(p*v.z+v.xy)/vec2(256.,-192.)+vec2(-1.,1.);gl_Position=vec4(a,0.,1.);}';
const FS='precision mediump float;varying vec2 q;varying vec4 k;uniform sampler2D s;void main(){gl_FragColor=texture2D(s,q)*k;}';
let uView;
function initGL(cv){
  gl=cv.getContext('webgl',{alpha:false,antialias:true,preserveDrawingBuffer:true});
  const sh=(t,s)=>{const o=gl.createShader(t);gl.shaderSource(o,s);gl.compileShader(o);return o};
  prog=gl.createProgram();gl.attachShader(prog,sh(gl.VERTEX_SHADER,VS));gl.attachShader(prog,sh(gl.FRAGMENT_SHADER,FS));
  gl.linkProgram(prog);gl.useProgram(prog);vbo=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,vbo);
  [['p',2,0],['t',2,8],['c',4,16]].forEach(([n,z,o])=>{const l=gl.getAttribLocation(prog,n);gl.enableVertexAttribArray(l);gl.vertexAttribPointer(l,z,gl.FLOAT,false,32,o)});
  uView=gl.getUniformLocation(prog,'v');gl.enable(gl.BLEND);gl.viewport(0,0,1440,1080)}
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


let target;
function makeTarget(){const t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,1440,1080,0,gl.RGBA,gl.UNSIGNED_BYTE,null);
  for(const[a,b]of[[gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE],[gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE],[gl.TEXTURE_MIN_FILTER,gl.LINEAR],[gl.TEXTURE_MAG_FILTER,gl.LINEAR]])gl.texParameteri(gl.TEXTURE_2D,a,b);
  target=gl.createFramebuffer();gl.bindFramebuffer(gl.FRAMEBUFFER,target);gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.TEXTURE_2D,t,0);gl.bindFramebuffer(gl.FRAMEBUFFER,null);texs.scene={t}}
const into=f=>{flush();gl.bindFramebuffer(gl.FRAMEBUFFER,f);gl.clearColor(0,0,0,1);gl.clear(gl.COLOR_BUFFER_BIT)};
const view=(x,y,z)=>{flush();gl.uniform4f(uView,x,y,z,0)};
