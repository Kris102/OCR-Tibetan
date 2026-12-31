// Gets a picture ready for reading: grey, dark text on white, enlarged, split into lines of text.
import AppKit
let a=CommandLine.arguments
// asks macOS once for permission to see the screen
if a.count>1&&a[1]=="--ask"{exit(CGPreflightScreenCaptureAccess()||CGRequestScreenCaptureAccess() ? 0:1)}
guard a.count>2,let im=NSImage(contentsOfFile:a[1]),let c0=im.cgImage(forProposedRect:nil,context:nil,hints:nil) else{exit(2)}
var c=c0
if a.count>3{let p=a[3].split(separator:",").compactMap{Int($0)};if p.count==4{c=c0.cropping(to:CGRect(x:p[0],y:p[1],width:p[2],height:p[3]))!}}
let W=c.width,H=c.height
func grey(_ g:CGImage,_ w:Int,_ h:Int)->[UInt8]{var b=[UInt8](repeating:255,count:w*h);b.withUnsafeMutableBytes{let x=CGContext(data:$0.baseAddress,width:w,height:h,bitsPerComponent:8,bytesPerRow:w,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:0)!;x.interpolationQuality = .high;x.draw(g,in:CGRect(x:0,y:0,width:w,height:h))};return b}
func save(_ b:[UInt8],_ w:Int,_ h:Int,_ p:String){var b=b;let x=CGContext(data:&b,width:w,height:h,bitsPerComponent:8,bytesPerRow:w,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:0)!;try? NSBitmapImageRep(cgImage:x.makeImage()!).representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:p))}
var g=grey(c,W,H)
// Busy picture behind the caption: keep only thin, pure white strokes and paint the rest black.
func busy(){
 var px=[UInt8](repeating:0,count:W*H*4);px.withUnsafeMutableBytes{let x=CGContext(data:$0.baseAddress,width:W,height:H,bitsPerComponent:8,bytesPerRow:W*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!;x.draw(c,in:CGRect(x:0,y:0,width:W,height:H))}
 // the weakest colour channel is high only where a pixel is white
 var m=[Int](repeating:0,count:W*H);for i in 0..<W*H{m[i]=Int(min(px[i*4],px[i*4+1],px[i*4+2]))}
 var hm=[Int](repeating:0,count:256);m.forEach{hm[$0]+=1};var s=0,T=255;while T>0{s+=hm[T];if s>W*H/100{break};T-=1}
 if T<170{return}
 let hi=T-6,lo=T-75,cut=T-55
 // white patches, one by one
 var lab=[Int](repeating:0,count:W*H),B:[(x0:Int,y0:Int,x1:Int,y1:Int,n:Int,e:Int)]=[],st:[Int]=[]
 for q in 0..<W*H where m[q]>cut&&lab[q]==0{B.append((W,H,0,0,0,0));let k=B.count;lab[q]=k;st=[q]
  while let z=st.popLast(){let x=z%W,y=z/W;var b=B[k-1];b.x0=min(b.x0,x);b.x1=max(b.x1,x);b.y0=min(b.y0,y);b.y1=max(b.y1,y);b.n+=1;var edge=false
   for dy in -1...1{for dx in -1...1 where dx != 0||dy != 0{let u=x+dx,v=y+dy;if u<0||v<0||u>=W||v>=H{continue};let w=v*W+u;if m[w]<=cut{edge=true}else if lab[w]==0{lab[w]=k;st.append(w)}}}
   if edge{b.e+=1};B[k-1]=b}}
 // the caption's height: the usual height of the patches that hold most of the ink
 let S=B.filter{$0.y1-$0.y0>=8&&$0.n>20}.sorted{$0.y1-$0.y0<$1.y1-$1.y0};guard !S.isEmpty else{return}
 let tot=S.reduce(0){$0+$1.n};var ac=0,lh=0;for b in S{ac+=b.n;if ac*2>=tot{lh=b.y1-b.y0+1;break}}
 // the row where most letters start: Tibetan letters hang from one line
 func ok(_ b:(x0:Int,y0:Int,x1:Int,y1:Int,n:Int,e:Int))->Bool{let bh=b.y1-b.y0+1;if b.n<2||bh>lh*2{return false};return Double(b.n)/Double(max(1,b.e))*2<max(5.0,Double(lh)*0.24)*1.2}
 var row=[Int](repeating:0,count:H);for b in B where ok(b)&&b.y1-b.y0>=lh/2{for y in max(0,b.y0-2)...min(H-1,b.y0+2){row[y]+=b.n}}
 let mx=row.max() ?? 0;var bands:[(Int,Int)]=[],y=0
 while y<H{if row[y]*3>mx{var e=y;while e+1<H&&row[e+1]*3>mx{e+=1};let k=(y...e).max{row[$0]<row[$1]}!;if let l=bands.last,k-l.0<lh{}else{bands.append((k,k+lh))};y=e+1}else{y+=1}}
 var keep=[Bool](repeating:false,count:B.count+1)
 for (i,b) in B.enumerated() where ok(b){for d in bands where b.y1>d.0-lh/2&&b.y0>=d.0-lh*2/3&&b.y0<d.0+lh*5/4&&b.y1<d.0+lh*9/4{keep[i+1]=true}}
 // soft edges come back only next to a kept letter
 var o=[UInt8](repeating:0,count:W*H)
 for v in 0..<H{for u in 0..<W{let w=v*W+u;if m[w]<=lo{continue};var on=keep[lab[w]];if !on&&lab[w]==0{for dy in -1...1{for dx in -1...1{let a=u+dx,d=v+dy;if a>=0&&d>=0&&a<W&&d<H&&keep[lab[d*W+a]]{on=true}}}};if on{o[w]=UInt8(max(0,min(255,(m[w]-lo)*255/(hi-lo))))}}}
 g=o}
if ProcessInfo.processInfo.environment["MODE"]=="busy"{busy()}
// the most common shade is the background; light text on dark is flipped
var hist=[Int](repeating:0,count:256);g.forEach{hist[Int($0)]+=1}
var sum=0.0;for i in 0..<256{sum+=Double(i*hist[i])};let n=Double(W*H)
var best=0.0,thr=128,wb=0.0,sb=0.0;for i in 0..<256{wb+=Double(hist[i]);if wb==0||wb==n{continue};sb+=Double(i*hist[i]);let d=sb/wb-(sum-sb)/(n-wb),v=wb*(n-wb)*d*d;if v>best{best=v;thr=i}}
func slide(_ b:[Double],_ n:Int,_ m:Int,_ R:Int,_ f:(ArraySlice<Double>)->Double,_ byRow:Bool)->[Double]{var o=b;for i in 0..<m{let l=(0..<n).map{byRow ? b[i*n+$0]:b[$0*m+i]};for j in 0..<n{let v=f(l[max(0,j-R)...min(n-1,j+R)]);if byRow{o[i*n+j]=v}else{o[j*m+i]=v}}};return o}
let R=max(6,min(14,H/6)),mx:(ArraySlice<Double>)->Double={$0.max()!},av:(ArraySlice<Double>)->Double={$0.reduce(0,+)/Double($0.count)}
func both(_ b:[Double],_ f:(ArraySlice<Double>)->Double)->[Double]{slide(slide(b,W,H,R,f,true),H,W,R,f,false)}
// light or dark letters? Letters cover less area than what is behind them, so the rarer side of the local average is the text
let gd=g.map(Double.init),ma=both(gd,av);var sk=0.0;for i in 0..<W*H{let q=gd[i]-ma[i];sk+=q*q*q}
let dark=ProcessInfo.processInfo.environment["MODE"]=="busy"||sk>0
if dark{g=g.map{255-$0};thr=255-thr}
// even out shading behind the text: compare every dot with the lightest shade near it
if ProcessInfo.processInfo.environment["MODE"] != "busy"{
 var d=g.map(Double.init)
 d=slide(d,W,H,R,mx,true);d=slide(d,H,W,R,mx,false);d=slide(d,W,H,R,av,true);d=slide(d,H,W,R,av,false)
 for i in 0..<W*H{g[i]=UInt8(max(0,min(255,Double(g[i])/max(1,d[i])*255)))}
 hist=[Int](repeating:0,count:256);g.forEach{hist[Int($0)]+=1};sum=0;for i in 0..<256{sum+=Double(i*hist[i])};best=0;wb=0;sb=0
 for i in 0..<256{wb+=Double(hist[i]);if wb==0||wb==n{continue};sb+=Double(i*hist[i]);let q=sb/wb-(sum-sb)/(n-wb),v=wb*(n-wb)*q*q;if v>best{best=v;thr=i}}}
// rows with ink, joined into lines
let ink=(0..<H).map{y in (0..<W).reduce(0){$0+(Int(g[y*W+$1])<thr ? 1:0)}}
var L:[(Int,Int)]=[],s = -1;for y in 0...H{let on=y<H&&ink[y]>0;if on&&s<0{s=y}else if !on&&s>=0{L.append((s,y));s = -1}}
let big=L.map{$0.1-$0.0}.max() ?? 0;var M:[(Int,Int)]=[]
for l in L{if let k=M.last,l.0-k.1<=max(1,big/8)||(l.1-l.0<big/3&&l.0-k.1<big/3){M[M.count-1].1=l.1}else{M.append(l)}}
M=M.filter{$0.1-$0.0>=max(8,big/3)}
// lines whose letters touch come out as one tall line: cut it where there is least ink
if M.count>=3{let med=M.map{$0.1-$0.0}.sorted()[(M.count-1)/2];M=M.flatMap{l->[(Int,Int)] in
 let h=l.1-l.0,n=Int((Double(h)/Double(med)).rounded());if n<2||Double(h)<1.6*Double(med){return [l]}
 var c=[l.0];for k in 1..<n{let m=l.0+k*h/n,w=max(1,h/n/4);c.append((m-w...m+w).min{ink[$0]<ink[$1]}!)};c.append(l.1)
 return (0..<n).map{(c[$0],c[$0+1])}}}
let target=Double(a.count>4 ? a[4]:"72")!
var i=0
var src=g;let full=CGContext(data:&src,width:W,height:H,bitsPerComponent:8,bytesPerRow:W,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:0)!.makeImage()!
for l in M{let h=l.1-l.0;let k=target/Double(h),part=full.cropping(to:CGRect(x:0,y:l.0,width:W,height:h))!,w2=Int(Double(W)*k),h2=Int(target);let b=grey(part,w2,h2)
 // contrast stretch
 let lo=Int(b.min()!),hi=max(lo+1,Int(b.max()!));var z=b.map{UInt8(max(0,min(255,(Int($0)-lo)*255/(hi-lo))))}
 var x0=w2,x1=0;for y in 0..<h2{for x in 0..<w2 where z[y*w2+x]<140{x0=min(x0,x);x1=max(x1,x)}};if x1<=x0{continue}
 let E=ProcessInfo.processInfo.environment
 // thicker strokes: each dot takes the darkest shade around it
 
 var ar=0,ed=0;for y in 1..<max(2,h2-1){for x in 1..<max(2,w2-1) where z[y*w2+x]<128{ar+=1;if z[y*w2+x-1]>=128||z[y*w2+x+1]>=128||z[(y-1)*w2+x]>=128||z[(y+1)*w2+x]>=128{ed+=1}}}
 let sw=2*Double(ar)/Double(max(1,ed))/Double(h2);if E["SHOW"] != nil{FileHandle.standardError.write("stroke \(sw) h \(h)\n".data(using:.utf8)!)}
 // thin letters are thickened to the weight the model knows best
 let fat=max(0,min(3,(0.07-sw)/2*Double(h2)));if fat>0{let s=z,q=Int(fat.rounded(.up));for y in 0..<h2{for x in 0..<w2{var d=255.0;for dy in -q...q{for dx in -q...q{let u=x+dx,v=y+dy;if u<0||v<0||u>=w2||v>=h2{continue};let k=Double(dx*dx+dy*dy).squareRoot();if k>fat+0.99{continue};d=min(d,Double(s[v*w2+u])+(k>fat ? (k-fat)*255:0))}};z[y*w2+x]=UInt8(max(0,min(255,d)))}}}
 let P=Int(E["PAD"] ?? "16")!,ow=x1-x0+1+2*P,oh=h2+2*P;var o=[UInt8](repeating:255,count:ow*oh);for y in 0..<h2{for x in x0...x1{o[(y+P)*ow+x-x0+P]=z[y*w2+x]}}
 save(o,ow,oh,a[2]+"/line\(i).png");i+=1}
print(i)
