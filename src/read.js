// Reads each picture prepared two ways (plain and busy background) at three sizes and three margins, then votes syllable by syllable.
// "lines" holds the cleaned pictures from prep.swift: {"plain/72-12": [picture, ...], "busy/40-30": [...], ...}
const L=s=>s.replace(/[^\u0f40-\u0fbc]/g,"");
const tidy=s=>s.replace(/\s*\n+\s*/g," ").replace(/།\s*་/g,"། ").replace(/་{2,}/g,"་").replace(/\s+(?=[་།])/g,"").replace(/།(?=[ཀ-ྼ])/g,(m,i,a)=>i==0||/[\s།]/.test(a[i-1])?m:"། ")/* the honorific sign, which it takes for a letter */.replace(/[ལའཆ](?=སྐུ|གོང་|རྒྱལ་)/g,"༸").replace(/ {2,}/g," ").replace(/^[་\s]+|\s+$/g,"");
async function readTibetan(lines){const runs=[["72","13"],["96","13"],["40","7"]],R={plain:[],busy:[]};
await Promise.all(runs.map(async([h,psm],k)=>{
 // the faster engine builds can't run this kind of model, so always name the plain one
 const w=await Tesseract.createWorker("bod_uchen",1,{workerPath:"/worker.min.js",corePath:location.origin+"/tesseract-core-lstm.wasm.js",langPath:location.origin,workerBlobURL:false,gzip:false,cacheMethod:"none"});
 await w.setParameters({tessedit_pageseg_mode:psm});
 for(const m of["plain","busy"])for(const[pi,p]of[12,20,30].entries()){const K=k*3+pi;R[m][K]=[];for(const x of(lines[m+"/"+h+"-"+p]||[]).slice(0,12)){const r=(await w.recognize(x)).data;R[m][K].push({t:tidy(r.text),c:r.confidence})}}await w.terminate()}));
const dist=(a,b)=>{let p=[...Array(b.length+1).keys()];for(let i=1;i<=a.length;i++){const c=[i];for(let j=1;j<=b.length;j++)c[j]=Math.min(p[j]+1,c[j-1]+1,p[j-1]+(a[i-1]!=b[j-1]));p=c}return p[b.length]};
// line every reading up with the most typical one and let them vote on each syllable, and on syllables it missed
const syl=s=>s.match(/[ཀ-ྼ༸]+[^ཀ-ྼ༸]*|^[^ཀ-ྼ༸]+/g)||[],key=s=>s.replace(/[^ཀ-ྼ༸]/g,"");
const vote=(m,all)=>{const M=syl(m),V=M.map(()=>({})),G=[...M,0].map(()=>({})),add=(o,k,s)=>{(o[k]=o[k]||{n:0,s}).n++};
 for(const t of all){const B=syl(t),D=[...Array(M.length+1)].map((_,i)=>[...Array(B.length+1)].map((_,j)=>i?j?0:i:j)),c=(i,j)=>{const a=key(M[i-1]),b=key(B[j-1]);return a===b?0:1.2*dist(a,b)/Math.max(a.length,b.length,1)+.1};
  for(let i=1;i<=M.length;i++)for(let j=1;j<=B.length;j++)D[i][j]=Math.min(D[i-1][j]+1,D[i][j-1]+1,D[i-1][j-1]+c(i,j));
  let i=M.length,j=B.length;while(i||j){if(i&&j&&D[i][j]===D[i-1][j-1]+c(i,j)){add(V[i-1],key(B[j-1]),B[j-1]);i--;j--}else if(i&&D[i][j]===D[i-1][j]+1){add(V[i-1],"","");i--}else{add(G[i],key(B[j-1]),B[j-1]);j--}}}
 const top=(o,own)=>Object.entries(o).sort((a,b)=>b[1].n-a[1].n||(b[0]===own)-(a[0]===own))[0];let o="";
 for(let i=0;i<=M.length;i++){const g=top(G[i]);/* the first syllable is the easiest to miss, so a third is enough there */if(g&&(i?g[1].n*2>all.length:g[1].n*3>=all.length))o+=g[1].s;if(i<M.length){/* a syllable goes only when nearly all did not see it: run together with its neighbour, it looks missing */const gone=(V[i][""]||{n:0}).n,me=key(M[i]),nx=i+1<M.length?top(V[i+1],key(M[i+1]))[0]:"";/* ...or when it is only the edge of the syllable beside it, read twice */const twice=me&&gone*2>all.length&&(key(syl(o).pop()||"").endsWith(me)||nx.startsWith(me));if(!twice&&gone*4<=all.length*3)delete V[i][""];const v=top(V[i],key(M[i]));o+=v[0]===key(M[i])?M[i]:v[1].s}}return tidy(o)};
const best=m=>{const A=R[m].filter(Boolean),out=[];let s=0,n=0;for(let i=0;i<(A[0]||[]).length;i++){const c=A.map(a=>a[i]).filter(Boolean),sc=c.map(x=>[x,c.reduce((q,y)=>q+(y===x?0:1-dist(L(x.t),L(y.t))/Math.max(1,L(x.t).length,L(y.t).length)),0)/Math.max(1,c.length-1)]).sort((a,b)=>b[1]-a[1]||b[0].c-a[0].c)[0],k=L(sc[0].t).length;if(!k)continue;/* junk: the sizes disagree or it is unsure */const v=sc[1]*100*.6+sc[0].c*.4;if(v<(sc[1]>=.75?45:55))continue;out.push(vote(sc[0].t,c.map(x=>x.t)));s+=v*k;n+=k}return{out,v:n?s/n:0,n}};
const a=best("plain"),b=best("busy"),w=b.v>a.v+2||!a.n?b:a;return w.out.join("\n").replace(/།།(?=[ཀ-ྼ])/g,"། །")}
