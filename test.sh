#!/bin/bash
# Reads the example pictures with the built app and shows how many letters it got right.
# Fails below 90%. Does not touch your clipboard. Run ./build.sh first.
cd "$(dirname "$0")"; APP="${1:-dist/OCR Tibetan.app}"; bad=0
for p in plain.png busy.png page.jpg; do
  "$APP/Contents/MacOS/OCR Tibetan" "examples/$p" | node -e '
    const f=require("fs"),[name,file]=process.argv.slice(1),k=s=>[...s.replace(/\s/g,"")],got=f.readFileSync(0,"utf8"),want=f.readFileSync(file,"utf8"),a=k(got),b=k(want);
    let p=[...Array(b.length+1).keys()];for(let i=1;i<=a.length;i++){const c=[i];for(let j=1;j<=b.length;j++)c[j]=Math.min(p[j]+1,c[j-1]+1,p[j-1]+(a[i-1]!==b[j-1]));p=c}
    const r=100*(1-p[b.length]/b.length);console.log((r<90?"FAIL ":"ok   ")+name+": "+r.toFixed(1)+"% right");if(p[b.length])console.log("  want: "+want.trim()+"\n  got:  "+got.trim());process.exit(r<90?1:0)' "${p%.*}" "examples/${p%.*}.txt" || bad=1
done
exit $bad
