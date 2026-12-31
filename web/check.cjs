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
    for (const key of ['TITLE','GARAGE','SANDBOX','CAREER','ACCESS','MOUNT','RACK','EQUIPPED','EDITOR','RESUME','TAB_EVO','TAB_UNION','GRANT_0','GRANT_20','GRANT_19'])if(t.includes('WEB_CHECK '+key))seen.add(key);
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
  async function expectMark(key) {
   for(let i=0;i<150 && !seen.has(key) && !errors.length;i++)await page.waitForTimeout(200);
   if(!seen.has(key)||errors.length)throw Error('Failed '+key+' '+errors.slice(0,4));
   seen.delete(key);
  }
  for(const [code,key] of [['666','SANDBOX'],['000','CAREER'],['999','ACCESS']]){
   for(const d of code)await page.keyboard.press('Digit'+d,{delay:80});
   await expectMark(key);
  }
  await page.keyboard.press('Enter');
  for(let i=0;i<30 && !seen.has('GARAGE');i++)await page.waitForTimeout(1000);
  await page.screenshot({path:'garage.png'});
  if(!seen.has('GARAGE') || errors.length)throw Error('Garage failed '+errors.slice(0,4));
  await page.waitForTimeout(800);
  const rect=await page.locator('canvas').boundingBox();
  const click=(x,y)=>page.mouse.click(rect.x+rect.width*x/640,rect.y+rect.height*y/360);
  await click(560,56); // Last Chord
  await page.waitForTimeout(800);
  await click(300,228); // Start finale
  await expectMark('MOUNT');
  await expectMark('RACK');
  for(let i=0;i<3;i++)await page.keyboard.press('Enter',{delay:100});
  await expectMark('EQUIPPED');
  for(const key of ['F3','i']){
   await page.keyboard.press(key);
   await expectMark('EDITOR');
   if(key==='F3'){
    // Select The Rapture, combine it into Apocalypse, then add a fresh union.
    for(const [x,y,mark] of [[202,55,'TAB_EVO'],[215,120,'GRANT_0'],
       [252,55,'TAB_UNION'],[215,154,'GRANT_20'],[215,120,'GRANT_19']]){
     await page.waitForTimeout(350);
     await click(x,y);
     await expectMark(mark);
    }
   }
   await page.keyboard.press(key);
   await expectMark('RESUME');
  }
  console.log('WEB_PASS 666 000 999 Garage finale F3 I evolution and two unions');
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
