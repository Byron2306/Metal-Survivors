const { chromium } = require('playwright-core');
(async () => {
 const browser = await chromium.launch({executablePath:'/usr/bin/google-chrome', headless:true, args:['--enable-unsafe-swiftshader','--use-gl=angle','--use-angle=swiftshader','--disable-dev-shm-usage']});
 try {
  const page=await browser.newPage({viewport:{width:1280,height:720}});
  const errors=[],seen=new Set();
  page.on('pageerror',e=>errors.push(e.message));
  page.on('console',e=>{
    const t=e.text();
    if(/SCRIPT ERROR|Parse Error|Failed to load script|RuntimeError|Aborted\(/i.test(t))errors.push(t);
    if(/Godot Engine|WEB_CHECK|^ERROR/.test(t))console.log(t.slice(0,260));
    for (const key of ['TITLE','GARAGE'])if(t.includes('WEB_CHECK '+key))seen.add(key);
  });
  page.on('response',r=>{if(/\.pck|\.wasm|game\.js/.test(r.url()))console.log(r.status(),r.url())});
  await page.goto('http://127.0.0.1:8081/',{timeout:60000});
  await page.locator('a[href="./game.html"]').click();
  for(let i=0;i<120 && !seen.has('TITLE') && !errors.length;i++){
   await page.waitForTimeout(1500);
   if(!seen.has('TITLE'))await page.keyboard.press('Space');
  }
  if(!seen.has('TITLE')) throw Error('Title failed '+errors.slice(0,4));
  await page.waitForTimeout(1500);
  await page.screenshot({path:'title.png'});
  await page.keyboard.press('Enter');
  for(let i=0;i<30 && !seen.has('GARAGE');i++)await page.waitForTimeout(1000);
  await page.screenshot({path:'garage.png'});
  if(!seen.has('GARAGE') || errors.length)throw Error('Garage failed '+errors.slice(0,4));
  console.log('WEB_PASS Chromium WebGL title to Garage');
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
