// The faster engine builds can't run this kind of model, so always use the plain one.
const p=require.resolve("wasm-feature-detect");require(p);require.cache[p].exports={...require.cache[p].exports,simd:async()=>false,relaxedSimd:async()=>false};
require("tesseract.js/src/worker-script/node/index.js");
