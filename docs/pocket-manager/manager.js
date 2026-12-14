"use strict";
const base="https://raw.githubusercontent.com/bazset/OpenFPGA_BAZSET/main/Pocket_Manager/";
const el=id=>document.getElementById(id);
const newerOrSame=(a,b)=>{const x=a.split(".").map(Number),y=b.split(".").map(Number);for(let i=0;i<3;i++){if(x[i]!==y[i])return x[i]>y[i];}return true;};
async function refresh(){
 const jobs=await Promise.allSettled([fetch(base+"manager-release.json",{cache:"no-cache"}).then(r=>{if(!r.ok)throw Error(r.status);return r.json()}),fetch(base+"catalogue.json",{cache:"no-cache"}).then(r=>{if(!r.ok)throw Error(r.status);return r.json()})]);
 let okay=0;
 if(jobs[0].status==="fulfilled"){
  const m=jobs[0].value;const v=String(m.version);
  if(/^\d+\.\d+\.\d+$/.test(v)&&newerOrSame(v,el("release-version").textContent.replace(/^v/,""))&&m.url==="https://github.com/bazset/OpenFPGA_BAZSET/releases/download/pocket-manager-v"+v+"/BAZSET_Pocket_Manager.zip"&&/^[a-f0-9]{64}$/.test(m.sha256)&&Number.isSafeInteger(m.size)&&m.size>0){
   el("download").href=m.url;el("release-version").textContent="v"+v;el("release-size").textContent=(m.size/1000000).toFixed(2)+" MB";el("checksum").textContent=m.sha256;okay++;
  }
 }
 if(jobs[1].status==="fulfilled"){
  const c=jobs[1].value;if(c.schema===1&&Array.isArray(c.cores)&&c.cores.every(k=>Array.isArray(k.games))){el("core-count").textContent=c.cores.length;el("game-count").textContent=c.cores.reduce((n,k)=>n+k.games.length,0);okay++;}
 }
 el("live-status").textContent=okay===2?"Live release information loaded from GitHub.":"Live information unavailable or incomplete; the fallback download remains available.";
}
refresh().catch(()=>{el("live-status").textContent="Live information unavailable; use the fallback download."});
