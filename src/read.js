// Turns cleaned pictures of lines into text. "lines" comes from prep.swift: {"plain/72-12": [picture, ...], "busy/40-12": [...], ...}
// Two Tibetan models read every line at several sizes. They slip in different places, so they vote, syllable by syllable.
const RUNS=[ // model, letter height, margin, Tesseract's page mode
 [["bod",56,12,7],["bod",56,20,7]],
 [["bod",72,12,13],["bod",96,12,13],["bod",96,20,13]],
 [["bod_uchen",72,12,13],["bod_uchen",72,20,13],["bod_uchen",96,12,13],["bod_uchen",96,20,13]],
 [["bod_uchen",40,12,7],["bod_uchen",56,12,7]]];
const L=s=>s.replace(/[^\u0f40-\u0fbc]/g,""),key=s=>s.replace(/[^ཀ-ྼ༸]/g,""),syl=s=>s.match(/[ཀ-ྼ༸]+[^ཀ-ྼ༸]*|^[^ཀ-ྼ༸]+/g)||[];
const dist=(a,b)=>{let p=[...Array(b.length+1).keys()];for(let i=1;i<=a.length;i++){const c=[i];for(let j=1;j<=b.length;j++)c[j]=Math.min(p[j]+1,c[j-1]+1,p[j-1]+(a[i-1]!=b[j-1]));p=c}return p[b.length]};
const alike=(a,b)=>1-dist(L(a),L(b))/Math.max(1,L(a).length,L(b).length);
// the woodblock model has its own habits with spaces, and takes the honorific sign for a letter
const tidy=(s,m)=>{s=s.replace(/\s+/g," ").trim();return m==="bod"?s.replace(/༧(?=[ཀ-ྼ])/g,"༸")/* takes the honorific sign for a 7 */:s.replace(/།\s*་/g,"། ").replace(/་{2,}/g,"་").replace(/\s+(?=[་།])/g,"").replace(/[ལའཆ](?=སྐུ|གོང་|རྒྱལ་)/g,"༸")};
// Can this be a Tibetan syllable? Checks the spelling rules: which letters may stack, and which may stand before and after.
const ok=(()=>{const c=s=>"["+s+"]",Y="[ྱ]",R="[ྲ]";
 const plain=c("ཀ-ཨ"),st=["[ཀཁགཔཕབམ]ྱ","[ཀཁགཏཐདཔཕབམསཧཤན]ྲྭ?","[ཀགབཟརས]ླ","[ཀཁགཅཉཏདཙཚཞཟརལཤསཧ]ྭ","ཕྱྭ","ར[ྐྒྔྗྙྟྡྣྦྨྩྫ]","ར[ྐྒྨ]ྱ","རྩྭ","ལ[ྐྒྔྕྗྟྡྤྦྷ]","ས[ྐྒྔྙྟྡྣྤྦྨྩ]","ས[ྐྒྤྦྨ]ྱ","ས[ྐྒྣྤྦྨ]ྲ"].join("|");
 const v="[ིེོུ]?",suf="(?:[གངདནབམའརལས]|[གངབམ]ས|[ནརལ]ད)?",tail="(?:འི|འིས|འོ|འུ|འང|འམ|འུས|འུའི|འུར|ར|ས)*";
 const pre="(?:ག(?=[ཅཉཏདནཙཞཟཡཤས])|ད(?=[ཀགངཔབམ])|བ(?=[ཀགཅཏདཙཞཟཤསརལ])|མ(?=[ཁགངཆཇཉཐདནཚཛ])|འ(?=[ཁགཆཇཐདཕབཚཛ]))?";
 const re=new RegExp("^"+pre+"(?:"+st+"|"+plain+")"+v+suf+tail+"$");return s=>re.test(s.replace(/༸/g,""))})();
const sub=(a,b)=>{let i=0;for(const ch of b)if(ch===a[i])i++;return i===a.length};
// All readings of one line -> the text most of them support. c: [{t: text, m: 1 for the general model}]
function vote(c,old){const sim=c.map(x=>c.reduce((q,y)=>q+(y===x?0:1-dist(L(x.t),L(y.t))/Math.max(1,L(x.t).length,L(y.t).length)),0)/Math.max(1,c.length-1)+0.1*syl(x.t).filter(s=>ok(key(s))).length/Math.max(1,syl(x.t).length));const bi=sim.indexOf(Math.max(...sim));
 const M=syl(c[bi].t),V=M.map(()=>[]),G=[...M,0].map(()=>[]),J=M.map(()=>[]);
 for(const x of c){const B=syl(x.t),kB=B.map(key),kM=M.map(key),memo={},C=(i,n,j,m)=>memo[[i,n,j,m]]??=(()=>{const a=kM.slice(i-n,i).join(""),b=kB.slice(j-m,j).join("");return(a===b?0:1.2*Math.max(n,m)*dist(a,b)/Math.max(a.length,b.length,1)+.1)+(n+m-2)*.12})();
  const D=[...Array(M.length+1)].map(()=>Array(B.length+1).fill(1e9)),P=D.map(r=>r.map(()=>0));D[0][0]=0;const go=(i,j,d,p)=>{if(d<D[i][j]){D[i][j]=d;P[i][j]=p}};
  for(let i=0;i<=M.length;i++)for(let j=0;j<=B.length;j++){if(i)go(i,j,D[i-1][j]+1,[1,0]);if(j)go(i,j,D[i][j-1]+1,[0,1]);if(i&&j)go(i,j,D[i-1][j-1]+C(i,1,j,1),[1,1]);for(const n of[2,3])if(j&&i>=n)go(i,j,D[i-n][j-1]+C(i,n,j,1),[n,1]);if(i&&j>=2)go(i,j,D[i-1][j-2]+C(i,1,j,2),[1,2])}
  let i=M.length,j=B.length;while(i||j){const[n,m]=P[i][j],e=b=>[key(b),b.slice(key(b).length),x.m];if(n===1&&m===1)V[i-1].push(e(B[j-1]));else if(!m)V[i-1].push(["","",x.m]);else if(!n)G[i].push(e(B[j-1]));else if(n===2)J[i-2].push(e(B[j-1]));/* other syllables run together or cut in two do not vote */i-=n;j-=m}}
 const count=a=>{const o={};a.forEach(v=>o[v[0]]=(o[v[0]]||0)+(v[2]?1:old));for(const k in o)if(k&&!ok(k))o[k]*=0.5;return Object.entries(o).sort((p,q)=>q[1]-p[1])};
 // small marks get lost far more often than they get invented
 const pick=a=>{const e=count(a);if(!e.length)return["",0];let b=e[0];for(const x of e.slice(1))if(b[0]&&x[0].length===b[0].length+1&&sub(b[0],x[0])&&/[\u0f71-\u0fbc]/.test([...x[0]].find((ch,i)=>ch!==b[0][i])||"")&&ok(x[0])&&x[1]>=0.35*b[1]){b=x;break}return b};
 const tail=a=>{const g=a.filter(v=>v[0]),b=g.filter(v=>v[2]),o={};(b.length?b:g).forEach(v=>o[v[1]]=(o[v[1]]||0)+1);return(Object.entries(o).sort((p,q)=>q[1]-p[1])[0]||[""])[0]};
 let o="";for(let i=0;i<=M.length;i++){const g=pick(G[i]);if(g[0]&&G[i].filter(v=>v[0]===g[0]).length*(i?2:3)>c.length)o+=g[0]+tail(G[i].filter(v=>v[0]===g[0]));
  if(i<M.length){/* most readings saw these two as one */const one=pick(J[i]);if(J[i].length*2>c.length&&ok(one[0])){o+=one[0]+tail(J[i]);i++;continue}let a=V[i];const gone=a.filter(v=>!v[0]).length;if(gone*2>a.length&&a.length*2>c.length)continue;a=a.filter(v=>v[0]);const v=pick(a);o+=v[0]?v[0]+tail(a):M[i]}}
 return o.replace(/\s+/g," ").trim()}

async function readTibetan(lines){
 const workers=RUNS.map(async runs=>{const w=await Tesseract.createWorker(runs[0][0],1,{workerPath:"/worker.min.js",corePath:location.origin+"/tesseract-core-lstm.wasm.js"/* the faster builds can't run these models */,langPath:location.origin,workerBlobURL:false,gzip:false,cacheMethod:"none"});return{w,runs}});
 const readAll=async way=>{const R=RUNS.flat().map(()=>[]);/* fixed places, so the same picture always gives the same answer */await Promise.all(workers.map(async(p,k)=>{const{w,runs}=await p,at=RUNS.slice(0,k).flat().length;for(const[n,[m,h,pad,psm]]of runs.entries()){const a=R[at+n];await w.setParameters({tessedit_pageseg_mode:String(psm)});for(const x of(lines[way+"/"+h+"-"+pad]||[]).slice(0,40)){const r=(await w.recognize(x)).data;a.push({t:tidy(r.text,m),c:r.confidence,m:m==="bod"?1:0})}}}));
  const out=[];let s=0,n=0;for(let i=0;i<Math.max(0,...R.map(a=>a.length));i++){const c=R.map(a=>a[i]).filter(x=>x&&L(x.t));if(c.length<R.length/2)continue;
   const g=c.map(x=>[x,c.reduce((q,y)=>q+(y===x?0:alike(x.t,y.t)),0)/(c.length-1)]).sort((a,b)=>b[1]-a[1]||b[0].c-a[0].c)[0],v=g[1]*60+g[0].c*.4,k=L(g[0].t).length;
   if(v<(g[1]>=.75?45:55))continue;/* not text: the readings disagree or are unsure */out.push(vote(c,way==="busy"?1.5:1/* the woodblock model is the better one on thin caption letters */).replace(/[^ཀ-ྼ།༎༑༔་༌༠-༩)\]]+$/,""));s+=v*k;n+=k}
  return{out,v:n?s/n:0}};
 let best=await readAll("plain");if(best.v<82){const b=await readAll("busy");if(b.v>best.v+2)best=b}
 return best.out.join("\n").replace(/།།(?=[ཀ-ྼ])/g,"། །")}
