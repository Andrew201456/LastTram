'use strict';
const byId=id=>document.getElementById(id);
const canvas=byId('canvas'), curtain=byId('boot');
canvas.oncontextmenu=e=>e.preventDefault();
const message=s=>{byId('label').textContent=s};
function fail(err){
  console.error(err);
  curtain.style.opacity=1;
  curtain.style.display='grid';
  message('UNABLE TO START');
  byId('help').textContent=String(err.message || err);
  document.querySelector('button').hidden=false;
}
let bytes=0,total=1;
async function part([path,size]){
  for(let tries=0; tries<3; tries++){
    try {
      const r=await fetch(path,{cache:tries?'reload':'default',signal:AbortSignal.timeout(60000)});
      if(!r.ok)throw Error('HTTP '+r.status);
      const b=await r.arrayBuffer();
      if(b.byteLength!==size)throw Error('Incomplete file');
      bytes+=size;
      const percent=Math.round(92*bytes/total)+'%';
      byId('fill').style.width=percent;
      byId('pct').textContent=percent;
      return b;
    } catch(e) {
      if(tries===2)throw new Error('Could not download '+path+'. '+e.message);
      await new Promise(r=>setTimeout(r,500*(tries+1)));
    }
  }
}
async function unpack(parts){
  let queue=0, buffers=[];
  async function next(){
    while(queue<parts.length){
      const i=queue++;
      buffers[i]=await part(parts[i]);
    }
  }
  await Promise.all([next(),next(),next(),next()]);
  return new Blob(buffers).stream().pipeThrough(new DecompressionStream('gzip'));
}
async function launch(){
  if(!('Engine' in window)||!window.WebAssembly||!window.DecompressionStream)throw Error('Use an up-to-date desktop browser with WebAssembly and WebGL 2.');
  if(!document.createElement('canvas').getContext('webgl2'))throw Error('WebGL 2 unavailable. Enable graphics acceleration and restart the browser.');
  const response=await fetch('manifest.json',{cache:'no-cache'});
  if(!response.ok)throw Error('Missing game manifest.');
  const {core,world}=await response.json();
  total=[...core,...world].reduce((sum,p)=>sum+p[1],0);
  message('LOADING DISTRICT');
  window.tramWasm=async()=>new Response(await unpack(core),{headers:{'Content-Type':'application/wasm'}});
  const engine=new Engine({canvas,executable:'game',canvasResizePolicy:2,focusCanvas:true,ensureCrossOriginIsolationHeaders:false,unloadAfterInit:true,
    onExit:code=>fail(Error('Game closed ('+code+'). Reload to play again.'))});
  await Promise.all([engine.init('game'),unpack(world).then(stream=>new Response(stream).arrayBuffer()).then(buf=>engine.preloadFile(new Uint8Array(buf),'game.pck'))]);
  message('OPENING LINE 07');
  byId('pct').textContent='97%';
  byId('fill').style.width='97%';
  await engine.start({args:['--main-pack','game.pck']});
  const until=performance.now()+180000;
  while(!window.tramMode){
    if(performance.now()>until)throw new Error('The renderer did not start. Close other tabs and retry.');
    await new Promise(r=>setTimeout(r,120));
  }
  byId('fill').style.width='100%';
  byId('pct').textContent='100%';
  curtain.style.opacity=0;
  curtain.style.pointerEvents='none';
  setTimeout(()=>curtain.style.display='none',450);
  canvas.focus();
}
canvas.addEventListener('webglcontextlost',()=>fail(Error('Graphics context lost. Reload to resume from your checkpoint.')));
launch().catch(fail);
