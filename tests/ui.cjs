// Optional no-dependency logic test, using a small DOM stand-in on Node 18+.
const fs = require('node:fs'), vm = require('node:vm'), assert = require('node:assert/strict')
const path = require('node:path')
const read = name => fs.readFileSync(path.join(__dirname, '../web',name),'utf8')
const now = Math.floor(Date.now()/1000)
const sample = (t, mood, cpu) => [t,cpu,40,80,0,0,2,'NA',90,mood,0,0,0,0].join(',')
function element() {
  return {dataset:{},children:[],classList:{toggle(){}},append(...nodes){this.children.push(...nodes)},
    replaceChildren(...nodes){this.children=nodes},addEventListener(){},clientWidth:450,clientHeight:145,
    getContext(){return {scale(){},fillText(){},fillRect(){},beginPath(){},moveTo(){},lineTo(){},stroke(){}}}}
}
async function run(report) {
  const ids = Object.fromEntries([...read(report?'report.html':'index.html').matchAll(/id="([^"]+)"/g)].map(m=>[m[1],element()]))
  const inputs = {'/source.csv':'student@ubuntu,5,host', '/forecast.csv':now+',Risk,CPU,10,15,95,70,13,60',
    '/history.csv':[sample(now-3700,'Scared',99),sample(now-5,'Tired',80),sample(now,'Worried',20)].join('\n'),
    '/alerts.log':Array.from({length:7},(_,i)=>(now-i)+'|CPU|sample').join('\n')}
  let error
  const ctx=vm.createContext({document:{createElement:element,getElementById:id=>ids[id]},
    window:{devicePixelRatio:1},fetch:async name=>({ok:true,text:async()=>inputs[name]}),
    console:{error:e=>{error=e}},setTimeout(){}})
  vm.runInContext(read('moods.js')+'\n'+read('app.js'),ctx)
  await new Promise(resolve=>setImmediate(resolve))
  if(error)throw error
  assert.equal(ids.identity.textContent,'student@ubuntu')
  assert.equal(ids.alerts.children.length,report?7:5)
  if (report) {
    assert.match(ids.range.textContent,/2 samples/)
    assert.equal(ids.stats.children[0].children[2].textContent,'50.00')
    assert.equal(ids.stats.children[6].children[1].textContent,'—')
    assert.equal(ids.counts.children.length,7)
  } else {
    assert.equal(ids.mood.textContent,'Worried')
    assert.equal(ids.state.textContent,'Risk')
    const faces=new Set()
    for(const name of ['Happy','Tired','Hungry','Feverish','Scared','Worried','Sleeping']){
      inputs['/history.csv']=sample(now,name,10)
      await vm.runInContext('refresh()',ctx)
      faces.add(ids.face.textContent)
    }
    assert.equal(faces.size,7)
  }
  console.log('PASS '+(report?'last hour filter, averages, missing temperature, mood counts':'seven faces, identity, forecast and five alerts'))
}
run(false).then(()=>run(true)).catch(e=>{console.error(e);process.exitCode=1})
