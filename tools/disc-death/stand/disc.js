'use strict';
// The death of TEK-R1, a pure function of time: frame(t).
// The rim is an accelerator and the last line of the protocol is to pull the
// battlefield into it and burn it. The rim is cracked, so the field falls in
// on itself, and the only thing the protocol burns is the robot.
const T={hit:.62,still:1.5,wake:2.0,vortex:2.9,lock:4.75,fall:5.15,dark:5.42,burst:5.86,floor:7.55,look:8.65,out:9.6,end:10.5};
const DISC={x:248,y:120},SIDE=36,RIM=15.4,SPLIT=8.62,HUB=5.75,FLOOR=352,HERO={x:98},TURN=6.28318;
const sm=(t,a,b)=>ease(clamp((t-a)/(b-a))),hump=(t,a,b,c,d)=>sm(t,a,b)*(1-sm(t,c,d));
const seeded=n=>{const r=xorshift(Math.imul(n+1,0x9E3779B1));r();r();return r};
const BLUE=[.3,.72,1],WHITE=[.86,.96,1],VIOLET=[.62,.38,1],AMBER=[1,.6,.2],RED=[1,.14,.08];

// Screen time to scene time: on the crest of the wave the scene runs slow
const SLOW={from:T.burst+.08,rate:.22,lasts:.62},LOST=SLOW.lasts*(1-SLOW.rate),LEN=T.end+LOST;
const scene=x=>x<SLOW.from?x:x<SLOW.from+SLOW.lasts?SLOW.from+(x-SLOW.from)*SLOW.rate:x-LOST;
const screen=t=>t<SLOW.from?t:t<SLOW.from+SLOW.lasts*SLOW.rate?SLOW.from+(t-SLOW.from)/SLOW.rate:t+LOST;
const STRUCK=.045; // the frame of the blow: black shapes on white

// ------------------------------------------------------------- the state
// The turn of the rim, summed once: slows to nothing, then runs away
const turns=[];{let a=0;const f=t=>t<T.hit?5.2:t<T.wake?5.2*(1-sm(t,T.hit,T.still))**2:-.8-72*clamp((t-T.wake)/1.7)**2.6;for(let i=0;i<=T.end*240;i++){turns.push([a,f(i/240)]);a+=f(i/240)/240}}
const turnAt=t=>turns[clamp(Math.round(t*240),0,turns.length-1)];
function stateAt(t){
  const[spin,rate]=turnAt(t),charge=sm(t,T.wake,T.lock),gyro=sm(t,2.7,3.7),lock=sm(t,4.35,T.lock),fall=clamp((t-T.fall)/(T.dark-T.fall)),q=t-2.7;
  const shake=hump(t,T.hit,T.hit+.03,T.hit+.1,1.4)*1.3+charge**3*1.1*(1-sm(t,T.lock,T.lock+.12))+(t>T.lock&&t<T.fall?.35:0);
  const sag=7*sm(t,T.hit,T.still)-7*sm(t,T.wake,3);
  return{t,spin,rate,charge,gyro,lock,fall,x:DISC.x+Math.sin(t*97)*shake,y:DISC.y+sag+Math.sin(t*83+1)*shake+(t<T.hit?Math.sin(t*4)*2:0),
    size:1-fall**2.2,smear:clamp((Math.abs(rate)/33-.1)/.75),heat:charge**2*.75+lock*.5,
    // the two rings each on an axis of its own, then all in one plane
    outer:{tilt:mix(gyro*(1.05+.2*Math.sin(q*2.1)),1.33,lock),head:mix(gyro*q*2.3,TURN-.16,lock)},
    inner:{tilt:mix(gyro*(-1.2+.25*Math.sin(q*2.9)),1.33,lock),head:mix(-gyro*q*3.1,-TURN-.16,lock)},
    field:84*sm(t,2.95,4.2)*(1-fall**1.6)*(1+.02*Math.sin(t*40)*(1-lock)),
    power:t<T.fall?1:t<T.burst+.5?0:clamp((t-T.burst-.5)*1.4)}}
// a point of a ring: turned in its plane, the plane tilted, the tilt headed
function onRing(r,a,o,z=0){const x=r*Math.cos(a),y=r*Math.sin(a),ct=Math.cos(o.tilt),st=Math.sin(o.tilt),y1=y*ct-z*st,z1=y*st+z*ct,c=Math.cos(o.head),s=Math.sin(o.head);return[x*c-y1*s,x*s+y1*c,z1]}
const FOCUS=230,flat=(s,p)=>{const k=FOCUS/Math.max(40,FOCUS+p[2]);return[s.x+p[0]*k,s.y+p[1]*k,k]};

// ------------------------------------------------------------- strokes
function line(P,w,c,a,tex='line'){ // a soft stroke along points [x,y,share of the brightness]
  use(tex,true);for(let i=0;i+1<P.length;i++){const p=P[i],q=P[i+1],d=Math.hypot(q[0]-p[0],q[1]-p[1])||1,nx=-(q[1]-p[1])/d*w,ny=(q[0]-p[0])/d*w,A=a*(p[2]??1),B=a*(q[2]??1);
    if(A<.004&&B<.004)continue;for(const[X,Y,v,e]of[[p[0]+nx,p[1]+ny,0,A],[q[0]+nx,q[1]+ny,0,B],[q[0]-nx,q[1]-ny,1,B],[p[0]+nx,p[1]+ny,0,A],[q[0]-nx,q[1]-ny,1,B],[p[0]-nx,p[1]-ny,1,A]])vert(X,Y,.5,v,c[0],c[1],c[2],e)}}
function bolt(x0,y0,x1,y1,seed,w,a,c=BLUE,branch=2){
  const r=seeded(seed*7+1);let P=[[x0,y0],[x1,y1]],j=Math.hypot(x1-x0,y1-y0)*.2;
  for(let n=0;n<6&&j>.35;n++){const Q=[P[0]];for(let i=0;i+1<P.length;i++){const a=P[i],b=P[i+1],d=Math.hypot(b[0]-a[0],b[1]-a[1])||1,o=(r()-.5)*2*j;Q.push([(a[0]+b[0])/2-(b[1]-a[1])/d*o,(a[1]+b[1])/2+(b[0]-a[0])/d*o],b)}P=Q;j*=.52}
  line(P,w*5,c,a*.28);line(P,w*1.6,c,a*.8);line(P,w*.6,WHITE,a);
  for(let i=0;i<branch;i++){const k=(P.length*(.2+.6*r()))|0,p=P[k],an=Math.atan2(y1-y0,x1-x0)+(r()-.5)*2,l=Math.hypot(x1-x0,y1-y0)*(.12+.2*r());bolt(p[0],p[1],p[0]+Math.cos(an)*l,p[1]+Math.sin(an)*l,seed*3+i+1,w*.55,a*.6,c,0)}}
const glow=(x,y,r,c,a)=>{if(a>.004)sprite('glow',true,x,y,r*2,r*2,0,c[0],c[1],c[2],a)};

// ------------------------------------------------------------- the disc
// A band of a disc picture, r0..r1, as a mesh in 3D with a wall for its edge
function band(L,s,tex,r0,r1,o,spin,a,light,add,thick=0){
  const N=48,u=r=>r/SIDE;for(let i=0;i<N;i++){const a0=i/N*TURN,a1=(i+1)/N*TURN,b0=a0+spin,b1=a1+spin,k=s.size,q=[[r0,a0,b0],[r1,a0,b0],[r1,a1,b1],[r0,a1,b1]];
    const P3=q.map(([r,,b])=>onRing(r*k,b,o)),P=P3.map(p=>flat(s,p)),z=(P3[0][2]+P3[2][2])/2,m=onRing(1,(b0+b1)/2,o),face=.72+.28*Math.abs(Math.cos(o.tilt))+.12*m[1]*-1;
    L.push({z:z+(add?-.05:0),f:()=>quad(tex,add,P.map((p,i)=>[p[0],p[1],.5+Math.cos(q[i][1])*u(q[i][0]),.5+Math.sin(q[i][1])*u(q[i][0])]),Math.min(1,light[0]*face),Math.min(1,light[1]*face),Math.min(1,light[2]*face),a)});
    if(thick&&Math.abs(Math.sin(o.tilt))>.08){const w=[[b0,-thick],[b1,-thick],[b1,thick],[b0,thick]].map(([b,h])=>flat(s,onRing(r1*.985*k,b,o,h*k)));const e=.24+.2*(i%8<6);L.push({z:z-.02,f:()=>quad('white',false,w.map(p=>[p[0],p[1],0,0]),e*light[0],e*light[1]*1.02,e*light[2]*1.1,a)})}}}
function drawDisc(s){
  if(s.t>=T.dark)return;const L=[],h=s.heat,lit=[.95+h*.05,.95+h*.05,1],wear=.75,flatPose={tilt:0,head:0};
  const ghosts=s.smear>.02&&s.smear<.98?7:1,step=s.rate/33/ghosts,sharp=1-s.smear**1.5;
  for(const[r0,r1,o,dir,th]of[[SPLIT,17.6,s.outer,1,1.5],[5.4,SPLIT,s.inner,-(s.gyro)+(1-s.gyro),1.1]]){
    if(s.smear>.02)band(L,s,'rimBlur',r0,r1,o,0,1,lit,false,th);
    if(sharp>.01)for(let i=0;i<ghosts;i++){const a=(ghosts===1?1:1/(i+1))*(s.smear>.02?sharp:1);band(L,s,'rim',r0,r1,o,(s.spin-i*step)*dir,a,lit,false,ghosts===1&&i===0?th:0);band(L,s,'rimDamaged',r0,r1,o,(s.spin-i*step)*dir,a*wear,lit,false)}
    if(h>.02)band(L,s,'rimBlur',r0,r1,o,0,Math.min(1,h*1.1),BLUE.map((v,i)=>mix(v,WHITE[i],h*.7)),true)}
  // the hub faces the eye all along
  const c=[s.x,s.y],hub=()=>{const e=eyeOf(s.t),k=s.size;sprite('core',false,...c,SIDE*k,SIDE*k,0,...lit,1);sprite('coreDamaged',false,...c,SIDE*k,SIDE*k,0,...lit,wear);sprite('iris',false,c[0]+e.dx*k,c[1]+e.dy*k,SIDE*k*e.open,SIDE*k*e.open,0,1,1,1,1);glow(c[0]+e.dx,c[1]+e.dy,(3.5+e.glow*7)*k,e.c,e.glow);glow(c[0]+e.dx,c[1]+e.dy,1.6*k,WHITE,e.glow*.8)};
  L.push({z:0,f:hub});L.sort((a,b)=>b.z-a.z);for(const e of L)e.f();
  // the crack the hero made: fire while it works, a blue leak when it loads
  if(s.smear<.6)for(let i=0;i<3;i++){const p=flat(s,onRing(12.6,s.spin-.42+i*.12,s.outer));glow(p[0],p[1],2.6+Math.sin(s.t*31+i*2)*.6,s.t<T.wake?AMBER:BLUE,.5*(1-s.smear))}
  // two lamps in the wide seams
  const on=s.t<T.hit?1:s.t<T.wake?(hash(s.t*24|0,3,1)>.72+.28*sm(s.t,T.hit,1.4)?.8:0):0;for(const a of[-TURN/4,TURN/4]){const p=flat(s,onRing(11.4,a+s.spin,s.outer));glow(p[0],p[1],7,RED,.75*on);glow(p[0],p[1],2,[1,.8,.7],on)}}
function eyeOf(t){ // where it looks, how it glows
  const d=[HERO.x-DISC.x,FLOOR-40-DISC.y],l=Math.hypot(...d),wake=sm(t,T.wake-.22,T.wake),off=sm(t,T.hit+.1,1.3)*(1-wake),k=.7*(1-off);
  return{dx:d[0]/l*k,dy:d[1]/l*k+off*.5,open:mix(1,.82,wake),glow:t<T.hit?.55:(1-off)*(.6+.4*wake)*(off>.05&&hash(t*30|0,1,9)>.6?.2:1),c:RED.map((v,i)=>mix(v,WHITE[i],sm(t,2.3,3.4)))}}

// ------------------------------------------------------------- the field
function drawField(s,front){ // lines of a magnet round the disc, pulses run along them
  if(s.field<1)return;const N=16,M=26,al=.85*sm(s.t,2.95,3.5)*(1-s.fall*.2),sway=.32*(1-s.lock);
  for(let i=0;i<N;i++){if(hash(i,s.t*19|0,5)<.10*(1-s.lock)+.02)continue;const az=i/N*TURN+s.t*(1.1+s.charge*2.2)*(1-s.lock)+s.lock*i*.02,big=.55+.45*((i*5)%7)/6,P=[],B=[];
    for(let j=0;j<=M;j++){const th=.16+(Math.PI-.32)*j/M,r=s.field*big*Math.sin(th)**2,x=r*Math.sin(th)*Math.cos(az),z=r*Math.sin(th)*Math.sin(az),y=r*Math.cos(th)*1.05,q=[x*Math.cos(sway)-y*Math.sin(sway),x*Math.sin(sway)+y*Math.cos(sway),z],p=flat(s,q);
      const f=((j/M*1.4-s.t*1.7+i*.37)%1+1)%1,mine=(z<0)===front?1:0;P.push([p[0],p[1],(.16+.95*f**7)*mine*(front?1:.6)]);if(mine&&f>.93)B.push([p[0],p[1],p[2]])}
    const c=i%5===0?VIOLET:BLUE;line(P,2.6,c,al*.35);line(P,.75,c.map((v,k)=>mix(v,WHITE[k],.4)),al);for(const b of B)sprite('white',true,b[0],b[1],1.5*b[2],1.5*b[2],0,...WHITE,al)}
  // orbits of pure light outside the iron
  for(const[r,o,v]of[[RIM*1.45,s.outer,1],[RIM*1.95,s.inner,-1.4],[RIM*2.6,{tilt:mix(1.2,1.33,s.lock),head:mix(s.t*1.3,-.16,s.lock)},.8]]){const P=[],g=s.gyro*s.size;for(let j=0;j<=64;j++){const a=j/64*TURN,q=onRing(r*s.size,a,o),p=flat(s,q),f=((a/TURN-s.t*v*1.6)%1+1)%1;P.push([p[0],p[1],((q[2]<0)===front?1:0)*(.12+f**3)])}line(P,2.2,BLUE,g*.4);line(P,.6,WHITE,g*.9)}}

// ------------------------------------------------------------- the vortex
const motes=[],arcs=[],bits=[],puffs=[];
{const r=xorshift(77),R=(a,b)=>a+(b-a)*r();
  for(let i=0;i<900;i++){const s=T.vortex-.3+(T.fall-T.vortex-.25)*Math.sqrt(r());motes.push({s,life:Math.min(R(.8,1.6),T.dark-.06-s),r:R(50,300),a:R(0,TURN),w:R(.35,1.1),c:r()<.13?AMBER:r()<.2?VIOLET:r()<.5?WHITE:BLUE,h:R(-1,1),k:0})}
  for(let i=0;i<110;i++){const s=T.vortex+.1+(T.fall-T.vortex-.7)*r();puffs.push({s,life:R(1,1.7),r:R(90,240),a:R(0,TURN),h:R(-1,1),tex:i%4,size:R(26,60),spin:R(-2,2)})}
  const marks=[...PADS.map(p=>[p[0]+16+R(-9,9),p[1]+1]),[200,318],[292,324],[86,336],[262,330],[330,306],[150,FLOOR],[225,FLOOR]];
  for(let s=2.55;s<T.fall-.05;s+=R(.03,.2)*mix(1.5,.45,sm(s,2.6,4.6))){const m=marks[r()*marks.length|0],d=Math.hypot(m[0]-DISC.x,m[1]-DISC.y);if(d<mix(95,330,sm(s,2.6,4.2)))arcs.push({s,life:R(.06,.17),m,a:R(0,TURN),seed:i32(r)})}
  function i32(r){return r()*1e6|0}
  for(let i=0;i<620;i++){const a=R(0,TURN),v=R(70,760);bits.push({s:T.burst+R(0,.05),vx:Math.cos(a)*v,vy:Math.sin(a)*v*.75-40,life:R(.5,1.9),w:R(.5,1.7),blue:r()<.55})}}
function spiral(s,m,u){const k=clamp(1-u**1.7),r=m.r*Math.sqrt(k)*(.06+.94*Math.sqrt(k))+1.5,a=m.a+3.1/(r/m.r+.24)-2.5,lean=mix(.62,1.33,sm(s.t,3.1,T.lock)),q=onRing(r,a,{tilt:lean,head:-.16});q[1]+=m.h*r*.2;return[flat(s,q),q[2],r]}
function drawVortex(s,front){
  if(s.t<T.vortex-.3||s.t>T.dark)return;
  for(const m of puffs){const u=(s.t-m.s)/m.life;if(u<=0||u>=1)continue;const[p,z]=spiral(s,m,u);if((z<0)!==front)continue;const d=m.size*(1-u*.75);sprite('smoke'+m.tex,false,p[0],p[1],d,d,m.spin*s.t,.13,.2,.34,.34*Math.min(1,u*5)*(1-u))}
  for(const m of motes){const u=(s.t-m.s)/m.life;if(u<=.01||u>=1)continue;const[p,z,r]=spiral(s,m,u);if((z<0)!==front)continue;const[q]=spiral(s,m,Math.max(0,u-.035));streak(q[0],q[1],p[0],p[1],m.w*(1+.5*(r<30)),...m.c,Math.min(1,u*6)*(front?1:.65))}}
function drawArcs(s){
  const e=hump(s.t,T.hit,T.hit+.05,1.2,1.7);if(e>.05)for(let i=0;i<3;i++)if(hash(s.t*22|0,i,7)<e*.8){const a=hash(s.t*22|0,i,8)*TURN,p=[s.x+Math.cos(a)*13,s.y+Math.sin(a)*13],b=a+.7;bolt(p[0],p[1],s.x+Math.cos(b)*20,s.y+Math.sin(b)*20,(s.t*22|0)*5+i,.34,.9,BLUE,1)}
  const g=sm(s.t,2.15,3)*(s.t<T.fall?1:0);if(g>.02)for(let i=0;i<5;i++)if(hash(s.t*26|0,i,17)<g*.75){const a=hash(s.t*26|0,i,18)*TURN,b=a+1+hash(i,s.t*26|0,2)*1.6,p=flat(s,onRing(RIM*1.05,a,s.outer)),q=flat(s,onRing(SPLIT*.95,b,s.inner));bolt(p[0],p[1],q[0],q[1],(s.t*26|0)*11+i,.3,g*.9,i%4===0?VIOLET:BLUE,1)}
  for(const m of arcs){const u=(s.t-m.s)/m.life;if(u<0||u>1)continue;const p=flat(s,onRing(RIM,m.a+s.t*4,s.outer)),a=(1-u)*(.7+.3*hash(s.t*60|0,m.seed,1));bolt(p[0],p[1],m.m[0],m.m[1],m.seed+(u*3|0),.5,a,m.seed%6===0?VIOLET:BLUE);glow(m.m[0],m.m[1],16,BLUE,a*.8);glow(m.m[0],m.m[1],4,WHITE,a)}
  const d=s.t-T.burst;if(d>.02&&d<.5)for(let i=0;i<11;i++){const a=i/11*TURN+hash(i,2,2),l=60+240*hash(i,4,4),k=out3(clamp(d/.16));if(hash(i,s.t*40|0,6)<1-d*1.7)bolt(DISC.x+Math.cos(a)*l*k*.25,DISC.y+Math.sin(a)*l*k*.2,DISC.x+Math.cos(a)*l*k,DISC.y+Math.sin(a)*l*k*.8,i*31+(s.t*30|0),.6,(1-d*2),i%3?BLUE:VIOLET)}
  if(d>.5&&d<2.6)for(let i=0;i<PADS.length;i++)if(hash(i,s.t*18|0,33)<.16*(1-(d-.5)/2.1)){const p=PADS[i],x=p[0]+6+20*hash(i,s.t*18|0,3);bolt(x,p[1]+2,x+14*(hash(s.t*18|0,i,4)-.5),p[1]+20,(s.t*18|0)*3+i,.26,.8,BLUE,1)}}

// ------------------------------------------------------------- the burst
// Fire and its smoke: N puffs thrown out of a point, K times the full size.
// White, then plasma with embers in it, then smoke that rises and thins
function cloud(x0,y0,d,N,K,seed){for(let pass=0;pass<2;pass++)for(let i=0;i<N;i++){const r=seeded(i*97+seed),a=r()*TURN,far=Math.sqrt(r()),v=(22+128*far)*K,s=.05*r()*K,l=(.55+1.75*r()*(1.1-far*.5))*(K<1?.55:1),e=d-s,u=e/l;if(u<=0||u>=1)continue;
    const g=1-Math.exp(-5.2*e),rag=1+.35*Math.sin(a*5+seed),x=x0+Math.cos(a)*v*g*rag,y=y0+Math.sin(a)*v*g*rag*.86-e*e*9*K-e*5,z=(30+46*r())*K*(.42+.95*g+.35*u),hot=clamp(1-e*(2.4+3*far)/(.62*l)),warm=i%3===0,cold=sm(u,.2,.62);
    const c=[.9,.96,1].map((w,q)=>mix(mix(warm?AMBER[q]:BLUE[q],w,hot),[.10,.115,.16][q],cold)),rot=r()*6+e*(r()-.5)*1.6;
    if(!pass)sprite('smoke'+i%4,false,x,y,z,z,rot,Math.min(1,c[0]*1.15),Math.min(1,c[1]*1.15),Math.min(1,c[2]*1.15),.74*(1-u)**.75);else if(cold<1)sprite('fire'+i%4,true,x,y,z*.92,z*.92,-rot,...c,mix(.42,.2,hot)*(1-u)*(1-cold))}}
const blowAt=i=>.62+i*.13,plateAt=([vx,vy,vz],d)=>{const e=(1-Math.exp(-.7*d))/.7,f=flat({x:DISC.x+vx*e,y:DISC.y+vy*e+75*d*d},[0,0,vz*e]);return[f[0],f[1]]};
const WAVE=300,waveAt=t=>{const d=t-T.burst;return d<0?-1:WAVE*2.1*(1-Math.exp(-1.5*d))+4};
function drawBurst(t){
  const d=t-T.burst;if(t>=T.fall+.18&&d<0){ // a tube switched off: a line, a dot, nothing
    const k=clamp((t-T.fall-.18)/.13),w=170*(1-k)**2+1.2,a=t<T.dark+.25?1:.8+.2*Math.sin(t*90);sprite('glow',true,DISC.x,DISC.y,w*2.2,5,0,...WHITE,(1-k)*.9);sprite('glow',true,DISC.x,DISC.y,w*1.6,1.4,0,1,1,1,1-k);glow(DISC.x,DISC.y,5+4*(1-k),BLUE,a*.8);glow(DISC.x,DISC.y,1.6,[1,1,1],a);return}
  if(d<0)return;const R=waveAt(t),fade=(1-clamp(d/1.25))**1.5;
  // rays: the light gets out between the plates before the fire does
  if(d<.7)for(let i=0;i<30;i++){const a=i/30*TURN+hash(i,1,9)*.3+d*.25*(i%2?1:-1),l=(120+330*hash(i,2,9))*out3(clamp(d/.12)),w=(3+11*hash(i,3,9))*(1-d/.7),c=Math.cos(a),n=Math.sin(a),k=(1-d/.7)**1.6*.5;
    use('line',true);const q=[[0,-.6,k],[l,-w,0],[l,w,0],[0,.6,k]].map(([x,y,e],h)=>[DISC.x+c*x-n*y,DISC.y+n*x+c*y,.5,h<2?.1:.9,e]);for(const h of[0,1,2,0,2,3])vert(...q[h].slice(0,4),.7,.88,1,q[h][4])}
  // two beams out of the poles; the lower one finds the ground
  const ax=onRing(0,0,{tilt:1.33,head:-.16},1),bw=d<.85?(1-d/.85)**1.4*(1+.18*Math.sin(d*95)):0,foot=(FLOOR-DISC.y)/-ax[1];
  if(bw>0)for(const[g,l]of[[1,420],[-1,foot]]){const L=l*out3(clamp(d/.05)),P=[[DISC.x,DISC.y],[DISC.x+ax[0]*g*L,DISC.y+ax[1]*g*L]];line(P,34*bw,BLUE,.45);line(P,14*bw,BLUE,.9);line(P,6*bw,[1,1,1],1)}
  const fx=DISC.x-ax[0]*foot,burn=Math.exp(-d*1.1);if(d>.04){glow(fx,FLOOR-4,70*bw+18*burn,d<.5?WHITE:AMBER,Math.min(1,bw+burn*.7));for(let i=0;i<46;i++){const r=seeded(i*71+2),s=.04+.7*r(),e=d-s,l=.3+.7*r(),v=(r()-.5)*300,u=-70-210*r();if(e<0||e>l)continue;const p=e=>[fx+v*e,FLOOR-4+u*e+190*e*e];if(p(e)[1]>FLOOR)continue;streak(...p(Math.max(0,e-.03)),...p(e),1,1,.8,.5,1-e/l)}}
  if(d<.75){glow(DISC.x,DISC.y,330*(1+d),WHITE,(1-d/.75)**3);glow(DISC.x,DISC.y,150,[1,1,1],(1-d/.75)**4)}
  cloud(DISC.x,DISC.y,d,150,1,97);
  // a storm left inside the smoke
  if(d>.45&&d<2.4)for(let i=0;i<4;i++){const f=t*13|0;if(hash(f,i,41)<.42*(1-(d-.45)/2)){const a=hash(f,i,42)*TURN,q=14+46*hash(f,i,43),x=DISC.x+Math.cos(a)*q,y=DISC.y-10*d+Math.sin(a)*q*.8;glow(x,y,34,i%3?BLUE:VIOLET,.55);bolt(x,y,x+60*(hash(f,i,44)-.5),y+60*(hash(f,i,45)-.5),f*9+i,.34,.8,i%3?BLUE:VIOLET,1)}}
  // three of the plates go off on their way
  PLATES.forEach((p,i)=>{if(i%2)return;const s=blowAt(i),e=d-s;if(e<0||e>1.5)return;const c=plateAt(p,s);glow(...c,70,WHITE,(1-clamp(e/.22))**2);cloud(c[0],c[1],e,16,.36,300+i*40)});
  // dust off the ground, driven by the wave
  for(let i=0;i<34;i++){const r=seeded(i*13+700),x=70+276*r(),s=.2+Math.abs(x-DISC.x)/620,e=d-s,l=.8+1.1*r(),u=e/l;if(u<=0||u>=1)continue;const g=x<fx?-1:1,z=(16+26*r())*(1+u*1.4);sprite('smoke'+i%4,false,x+g*(26+70*r())*(1-Math.exp(-2.4*e))*.8,FLOOR-5-u*13*r(),z,z*.6,r()*6,.34,.36,.42,.38*(1-u)*Math.min(1,u*8))}
  // the wave in the plane the rings had locked in
  if(fade>0){const o={tilt:1.33,head:-.16},c={x:DISC.x,y:DISC.y},P=[],Q=[];for(let j=0;j<=90;j++){const a=j/90*TURN,p=flat(c,onRing(R,a,o)),q=flat(c,onRing(R*.94,a,o)),f=.65+.35*Math.sin(a*9+hash(j,1,1)*3);P.push([p[0],p[1],f]);Q.push([q[0],q[1],f])}line(Q,26,BLUE,fade*.6);line(P,8,BLUE,fade);line(P,2.2,[1,1,1],fade)}
  for(const b of bits){const e=t-b.s;if(e<0||e>b.life)continue;const at=e=>[DISC.x+b.vx*(1-Math.exp(-2*e))/2,DISC.y+b.vy*(1-Math.exp(-2*e))/2+70*e*e],p=at(e),q=at(Math.max(0,e-.03)),k=e/b.life;if(p[1]>FLOOR&&p[0]>64&&p[0]<352)continue;streak(q[0],q[1],p[0],p[1],b.w,...(b.blue?BLUE:AMBER).map((v,i)=>mix(1,v,Math.min(1,k*3))),1-k*k)}}
// six plates of the armour, thrown out whole: white, then red, then iron
const PLATES=[[-250,-70,-60,1.3],[-150,-190,40,-2],[95,-215,-95,1.7],[250,-95,60,-1.4],[190,20,-150,2.3],[-190,35,-40,-1.8]];
function drawPlates(t){const d=t-T.burst;if(d<0||d>3.4)return;PLATES.forEach(([vx,vy,vz,w],i)=>{if(i%2===0&&d>blowAt(i)+.03)return;const e=(1-Math.exp(-.7*d))/.7;let x=DISC.x+vx*e,y=DISC.y+vy*e+75*d*d,z=vz*e,a=w*d*3.2;if(z<-190)return;
    const mid=i*TURN/6+TURN/12-TURN/4,tl=w*d*2.4,o={tilt:tl,head:a},s={x,y},heat=Math.exp(-d*2.1),N=8,k=Math.max(0,.3+.7*Math.abs(Math.cos(tl))),c=[Math.min(1,k*.8+heat*1.2),Math.min(1,k*.8+heat*.75),Math.min(1,k*.85+heat*.6)];
    for(let j=0;j<N;j++){const b=[mid-.5+j/N,mid-.5+(j+1)/N],q=[[SPLIT,b[0]],[17,b[0]],[17,b[1]],[SPLIT,b[1]]],off=[Math.cos(mid)*12.5,Math.sin(mid)*12.5],P=q.map(([r,g])=>{const X=r*Math.cos(g)-off[0],Y=r*Math.sin(g)-off[1],p=onRing(Math.hypot(X,Y),Math.atan2(Y,X),o);p[2]+=z;const f=flat(s,p);return[f[0],f[1],.5+r*Math.cos(g)/SIDE,.5+r*Math.sin(g)/SIDE]});quad('rimDamaged',false,P,...c,1);if(heat>.05)quad('rimDamaged',true,P,1,.75,.5,heat)}
    const f=flat(s,[0,0,z]);glow(f[0],f[1],16*f[2],AMBER,heat*.7)})}

// ------------------------------------------------------------- the eye
// It drops, hits the pad, hops to the floor and rolls to the hero's feet
const HOPS=(()=>{const g=620,L=[],y0=DISC.y,pad=192-HUB,fl=FLOOR-HUB;let t=T.burst+.22;const add=(x0,y0,x1,y1,up)=>{const v=-up,h=y1-y0,dt=(-v+Math.sqrt(v*v+2*g*h))/g;L.push({t,dt,x0,y0,vx:(x1-x0)/dt,v});t+=dt};
  add(DISC.x,y0,232,pad,60);add(232,pad,172,fl,115);add(172,fl,152,fl,70);add(152,fl,141,fl,34);return{L,roll:t,g}})();
function hubAt(t){if(t<HOPS.L[0].t)return null;const h=HOPS.L.find(h=>t<h.t+h.dt);if(h){const d=t-h.t;return[h.x0+h.vx*d,h.y0+h.v*d+HOPS.g/2*d*d,(h.x0+h.vx*d)/HUB]}const k=out3(clamp((t-HOPS.roll)/.5));const x=141-13*k;return[x,FLOOR-HUB,x/HUB]}
function drawHub(t){const p=hubAt(t);if(!p)return;const rest=HOPS.roll+.5,roll=p[2]*(1),hot=Math.exp(-(t-T.burst)*1.6),wake=sm(t,T.look,T.look+.12),off=t>T.out?1:0;let g=t<rest?.35*(hash(t*20|0,2,2)>.5):wake*(1-off);if(t>T.out-.55&&t<T.out)g*=hash(t*22|0,5,5)>.45?1:.1;
  sprite('coreDamaged',false,p[0],p[1],SIDE,SIDE,roll,Math.min(1,.8+hot),.8+hot*.2,.8,1);const l=t>rest-.1?[-.75,-.7]:[Math.cos(roll)*.5,Math.sin(roll)*.5],k=wake*(1-off)+(t<rest?.5:0);
  sprite('iris',false,p[0]+l[0]*k,p[1]+l[1]*k,SIDE*mix(.8,1,wake),SIDE*mix(.8,1,wake),0,1,1,1,1);if(hot>.03)glow(p[0],p[1],13,AMBER,hot*.8);glow(p[0]+l[0]*k,p[1]+l[1]*k,14,RED,g);glow(p[0]+l[0]*k,p[1]+l[1]*k,5,RED,g);glow(p[0]+l[0]*k,p[1]+l[1]*k,2,[1,.8,.7],g)}

// ------------------------------------------------------------- the arena
function sway(x,y,t){ // a pad: drawn to the disc, struck by the wave, swings back
  const dx=DISC.x-x,dy=DISC.y-y,d=Math.hypot(dx,dy)||1,pull=sm(t,3,T.lock)*(1-sm(t,T.fall,T.fall+.15))*9*Math.exp(-d/190),arrive=T.burst-Math.log(Math.max(.05,1-(d-4)/(WAVE*2.1)))/1.5,q=t-arrive,kick=q>0?Math.exp(-q*1.35)*Math.sin(q*7.5)*40*Math.exp(-d/210):0,b=Math.sin(t*1.5+x)*1,k=pull-kick;
  return[x+dx/d*k+Math.sin(t*71+x)*pull*.05,y+dy/d*k+b+Math.sin(t*67+y)*pull*.05,(dx/d)*k*.022]}
function heroAt(t){const brace=sm(t,3.1,4.5)*(1-sm(t,T.fall,T.burst)),w=t-T.burst-.17,slide=w>0?-20*out3(clamp(w/.55)):0,hop=w>0&&w<.5?Math.sin(w/.5*Math.PI)*13:0;let x=HERO.x+brace*7+slide,frame=4;if(t>3.2&&t<T.fall||w>0&&w<.7)frame=1;
  const p=hubAt(t),aim=t<T.burst+1.2||!p?[DISC.x,DISC.y]:[p[0],p[1]],lean=brace*.07-(w>0?Math.exp(-w*3)*.3*Math.min(1,w*12):0),sx=x+6+lean*32,sy=FLOOR-41;let a=Math.atan2(aim[1]-sy,aim[0]-sx);a=mix(a,1.05,sm(t,T.out+.25,T.out+.75));return{x,frame,a,hop,sx,sy:sy-hop,lean}}
const SHOTS=[.05,.14,.23,.32,.41,.5].map(s=>{const h=heroAt(s),m=[h.sx+Math.cos(h.a)*27,h.sy+Math.sin(h.a)*27],t=.12;return{s,m,t}});
function drawHero(t,l){const h=heroAt(t),r=SHOTS.some(q=>t>=q.s&&t<q.s+.045)?2:0,L=[.8,.82,.88].map((v,i)=>Math.min(1,v+l*BLUE[i]*.6));sprite('glow',false,h.x,FLOOR+.5,40,6,0,0,0,0,.7);
  sprite('hero'+h.frame,false,h.x+h.lean*20,FLOOR-29-h.hop,64,64,h.lean,...L,1);const ax=h.sx+Math.cos(h.a)*(2-r),ay=h.sy+Math.sin(h.a)*(2-r);sprite('gun',false,ax+Math.cos(h.a)*11,ay+Math.sin(h.a)*11-1.5,64,64,h.a,...L,1);sprite('arm',false,ax,ay,64,64,h.a,...L,1)}
function drawArena(s){const t=s.t,l=lightOf(t);quad('arena',false,[[0,0,0,0],[W,0,1,0],[W,H,1,1],[0,H,0,1]],1,1,1,1);
  if(l>.02){quad('arena',true,[[0,0,0,0],[W,0,1,0],[W,H,1,1],[0,H,0,1]],.45,.75,1,Math.min(1,l));if(l>1)quad('arena',true,[[0,0,0,0],[W,0,1,0],[W,H,1,1],[0,H,0,1]],.6,.8,1,Math.min(1,l-1))}
  // the living rock answers: its violet wakes with the field
  const v=sm(t,3,T.lock)*(1-sm(t,T.fall,T.dark))*(.6+.4*Math.sin(t*9))+(t>T.burst+.3?1.3*Math.exp(-(t-T.burst-.3)*1.3):0);for(const[x,y,r]of[[80,338,26],[262,336,24],[343,316,22],[330,368,22],[262,349,14]])glow(x,y,r,VIOLET,Math.min(.9,v*.6));
  for(const[x,y,n]of PADS){const p=sway(x+16,y+16,t),b=n==='s16_platform'?1:.4,q=Math.min(1,.86+l*.3),on=s.power*(t>T.burst&&t<T.burst+1.6&&hash(x,t*20|0,1)>.6?.1:1);sprite(n,false,p[0],p[1],32,32,p[2],q,q,Math.min(1,q+l*.2),1);const jx=p[0]-Math.sin(p[2])*10,jy=p[1]+10;
    if(on<.9)quad('white',false,[[jx-5,jy-1.5,0,0],[jx+5,jy-1.5,0,0],[jx+5,jy+1.5,0,0],[jx-5,jy+1.5,0,0]],.02,.04,.05,(1-on)*.85*b);for(let i=0;i<4;i++)sprite('glow',true,jx-Math.sin(p[2])*i*4,jy+3+i*4.5,11-i*1.6,15-i,0,.25,.7,1,.34*on*b*(1-i*.2)*(.9+.1*Math.sin(t*50+x)))}
  drawHero(t,l)}
const lightOf=t=>t<T.hit?0:t<T.fall?sm(t,2.3,T.lock)*.75*(.85+.15*Math.sin(t*57)):t<T.burst?0:3*Math.exp(-(t-T.burst)*2.1)*(.9+.1*Math.sin(t*61));

// The finished arena goes on the screen as a grid of triangles whose points
// look a little aside: the field bends it, the wave rolls through it
function drawBent(s){const NX=72,NY=54,t=s.t,m=s.t<T.dark?sm(t,3,T.lock)*(1-.2*s.fall):0,R=waveAt(t),wa=R>0?34*Math.exp(-(t-T.burst)*1.5):0,R2=waveAt(t-.17),wb=R2>0?20*Math.exp(-(t-T.burst-.17)*1.7):0,g=[];
  for(let j=0;j<=NY;j++)for(let i=0;i<=NX;i++){const x=i/NX*W,y=j/NY*H,dx=x-DISC.x,dy=y-DISC.y,r=Math.hypot(dx,dy)+.01;let k=1,a=0;
      if(m>0){k-=m*Math.min(.9,620/(r*r+260))*1.0;a=m*1.15*Math.exp(-((r/78)**2))+m*.3*Math.exp(-r/120)}
      if(s.fall>0&&s.t<T.dark)k+=s.fall*.9*Math.exp(-r/120);if(wa>.05){const q=(r-R)/26;k-=wa*Math.exp(-q*q)*-q*1.6/(r+14)}if(wb>.05){const q=(r-R2)/18;k-=wb*Math.exp(-q*q)*-q*1.6/(r+14)}
      const c=Math.cos(a),n=Math.sin(a),e=Math.min(1,Math.min(x,W-x,y,H-y)/26);g.push([x,y,clamp((mix(x,DISC.x+(dx*c-dy*n)*k,e))/W),1-clamp((mix(y,DISC.y+(dx*n+dy*c)*k,e))/H)])}
  use('scene',false);for(let j=0;j<NY;j++)for(let i=0;i<NX;i++){const a=j*(NX+1)+i;quad('scene',false,[g[a],g[a+1],g[a+NX+2],g[a+NX+1]],1,1,1,1)}}

// ------------------------------------------------------------- a frame
let camera=true;
function struck(){ // no light, no half-tones: only what stands and what is torn
  into(null);view(0,0,1);const box=(x0,y0,x1,y1,k,g,b)=>quad('white',false,[[x0,y0,0,0],[x1,y0,0,0],[x1,y1,0,0],[x0,y1,0,0]],k,g,b,1);box(0,0,W,H,.93,.98,1);
  for(let i=0;i<46;i++){const a=i/46*TURN+hash(i,7,7)*.12,r0=60+120*hash(i,8,7),w=.6+3.4*hash(i,9,7)**2,c=Math.cos(a),n=Math.sin(a);quad('white',false,[[DISC.x+c*r0,DISC.y+n*r0,0,0],[DISC.x+c*700-n*w*5,DISC.y+n*700+c*w*5,0,0],[DISC.x+c*700+n*w*5,DISC.y+n*700-c*w*5,0,0]].concat([[DISC.x+c*r0,DISC.y+n*r0,0,0]]),.02,.05,.11,1)}
  box(64,FLOOR,352,H,.02,.04,.08);for(const[x,y,n]of PADS)sprite(n,false,x+16,y+16,32,32,0,.02,.04,.08,1);
  const h=heroAt(T.burst),k=[.02,.04,.08,1];sprite('hero'+h.frame,false,h.x,FLOOR-29,64,64,0,...k);sprite('gun',false,h.sx+Math.cos(h.a)*13,h.sy+Math.sin(h.a)*13-1.5,64,64,h.a,...k);
  for(let i=0;i<6;i++){const a=i/6*TURN+.4,P=[];for(const b of[a-.42,a+.42])for(const r of[SPLIT,18])P.push([DISC.x+Math.cos(a)*9+Math.cos(b)*r,DISC.y+Math.sin(a)*9+Math.sin(b)*r,0,0]);quad('white',false,[P[0],P[1],P[3],P[2]],...k)}sprite('core',false,DISC.x,DISC.y,SIDE*1.1,SIDE*1.1,0,...k);flush();return triCount|0}
function frame(t){triCount=0;cur=null;bn=0;if(t>=T.burst&&t<T.burst+STRUCK)return struck();const s=stateAt(t);
  into(target);view(0,0,1);gl.viewport(0,0,1440,1080);drawArena(s);
  into(null);let z=1,q=0;if(camera)z+=.32*sm(t,2.0,T.lock)*(1-sm(t,T.burst-.02,T.burst+.22))+.1*s.fall*(t<T.burst?1:0);
  if(t>T.hit)q+=1.6*Math.exp(-(t-T.hit)*6);q+=s.charge**2*1.2*(t<T.lock?1:0);if(t>T.burst)q+=17*Math.exp(-(t-T.burst)*2.3);z+=q*.0045+.004+(t>T.burst?.10*Math.exp(-(t-T.burst)*5):0);
  const fx=200,fy=262; // the hero stays in the frame
  view(fx*(1-z)+Math.sin(t*83)*q,fy*(1-z)+Math.sin(t*71+1)*q,z);
  drawBent(s);
  const dark=t<T.dark?.62*sm(t,2.6,T.lock)+.2*s.fall:t<T.burst?.93:.93*(1-clamp((t-T.burst)/.05));
  if(dark>.01)quad('white',false,[[-20,-20,0,0],[W+20,-20,0,0],[W+20,H+20,0,0],[-20,H+20,0,0]],0,.004,.015,dark);
  if(t<T.dark){const h=s.heat*s.size;glow(s.x,s.y,95,BLUE,h*.55);glow(s.x,s.y,40,WHITE,h*.5)}
  // the well: nothing comes back from right behind the disc
  if(s.charge>.3&&t<T.dark)sprite('glow',false,s.x,s.y,74*s.size,74*s.size,0,0,0,.02,.75*sm(t,3,T.lock));
  drawVortex(s,false);drawField(s,false);drawDisc(s);drawVortex(s,true);drawField(s,true);
  for(const p of SHOTS){const d=t-p.s;if(d<0)continue;const k=d/p.t,X=k=>[mix(p.m[0],DISC.x,k),mix(p.m[1],DISC.y+4,k)];if(k<1){const a=X(Math.max(0,k-.2)),b=X(k*.94);streak(...a,...b,2,1,.75,.3,1)}else if(d<p.t+.08)glow(DISC.x-8,DISC.y+9,9,AMBER,1);if(d<.045){glow(...p.m,22,AMBER,.8);sprite('fire'+((p.s*50)&3),true,...p.m,26,18,-.9,1,.85,.5,1)}}
  const h=t-T.hit;if(h>0&&h<1.4){glow(s.x-8,s.y+6,60,AMBER,(1-clamp(h/.3))**2);for(let i=0;i<16;i++){const r=seeded(i*31+9),l=.35+.8*r(),u=h/l,a=r()*TURN,v=26*r()*(1-Math.exp(-4*h));if(u<1){const c=clamp(1-u*1.8),d=(10+12*r())*(1+u);sprite('smoke'+i%4,false,s.x-8+Math.cos(a)*v,s.y+6+Math.sin(a)*v-h*12,d,d,r()*6+h,.16+c*.84,.15+c*.45,.16+c*.05,.8*(1-u))}}
    for(let i=0;i<40;i++){const r=seeded(i*53+3),a=r()*TURN,v=40+130*r(),l=.3+.6*r();if(h<l){const f=e=>[s.x-8+Math.cos(a)*v*e,s.y+6+Math.sin(a)*v*e+110*e*e];streak(...f(Math.max(0,h-.025)),...f(h),.8,1,.75,.35,1-h/l)}}}
  drawArcs(s);drawBurst(t);drawPlates(t);drawHub(t);
  const w=t>T.burst?Math.max(0,1-(t-T.burst-STRUCK)/.12)*.95:0;if(w)quad('white',false,[[-99,-99,0,0],[W+99,-99,0,0],[W+99,H+99,0,0],[-99,H+99,0,0]],.88,.96,1,w);
  flush();return triCount|0}
async function boot(cv){initGL(cv);await Promise.all(Object.entries(ART).map(([n,u])=>new Promise(r=>{const i=new Image;i.onload=()=>{addTexture(n,i,false,false);r()};i.src=u})));makeTextures();
  const c=document.createElement('canvas');c.width=4;c.height=32;const x=c.getContext('2d'),d=x.createImageData(4,32);for(let i=0;i<128;i++){const v=((i>>2)-15.5)/16;d.data.set([255,255,255,255*(1-v*v)**2.2],i*4)}x.putImageData(d,0,0);addTexture('line',c);makeTarget()}
