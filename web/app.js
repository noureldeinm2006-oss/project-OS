const el = id => document.getElementById(id)
const report = !!el('stats')
const period = report ? 3600 : 600
const clock = t => new Date(t * 1000).toLocaleTimeString('en-GB')
const number = (n, places = 1) => Number(n).toFixed(places)
function node(tag, text, cls = '') {
  const item = document.createElement(tag)
  item.textContent = text
  item.className = cls
  return item
}
function bar(value, max = 100) {
  const meter = node('progress', '')
  meter.max = max
  meter.value = value
  return meter
}
function metric(label, value, amount) {
  const box = node('div', label, 'metric')
  box.append(node('b', value))
  if (amount !== undefined) box.append(bar(amount))
  return box
}
function monitor(row, forecast, now, interval) {
  const [, cpu, ram, free, net, load, cores, temp, tasks, mood, rx, tx, idle] = row
  const view = moods[mood] || ['...', 'Unrecognised mood']
  el('pet').dataset.mood = mood
  el('pet').classList.toggle('busy', +net > 64)
  el('mood').textContent = mood
  el('face').textContent = view[0]
  el('speech').textContent = view[1]
  el('interval').textContent = 'Every ' + interval + ' s'
  el('meters').replaceChildren(
    metric('CPU used', number(cpu) + '%', cpu),
    metric('RAM used', number(ram) + '%', ram),
    metric('Disk free', number(free, 2) + '%', free))
  el('readings').replaceChildren(
    metric('Load · 1 min', load + ' / ' + cores),
    metric('CPU temp', temp === 'NA' ? 'No sensor' : temp + ' °C'),
    metric('Tasks', tasks), metric('In · KiB/s', number(rx)),
    metric('Out · KiB/s', number(tx)), metric('Idle time', idle + ' s'))
  const [t, state, key, old, recent, prediction, limit, count, span] = forecast
  const fresh = t && now - t <= 3 * interval + 5
  el('state').textContent = fresh ? state : 'Waiting'
  el('state').classList.toggle('risk', fresh && state === 'Risk')
  let reason = 'Waiting for an up-to-date prediction.'
  if (fresh && state === 'Learning') {
    reason = count + ' samples over ' + span + ' s. I need at least 8 samples and 60 seconds of history.'
  } else if (fresh) {
    reason = (state === 'Risk' ? 'Possible crossing. ' : 'No new crossing expected. ') +
      key.replace('_', ' ') + ' averaged ' + number(old, 2) + '% then ' + number(recent, 2) +
      '%. At this rate, ' + number(prediction, 2) + '% in 30 min. Limit ' + +limit + '%.'
  }
  el('why').textContent = reason
}
function summary(rows, now, alerts) {
  el('range').textContent = new Date(now * 1000).toLocaleDateString('en-GB') +
    ' · ' + clock(now - 3600) + ' – ' + clock(now) + ' · ' + rows.length + ' samples'
  el('total').textContent = alerts.length + ' events'
  const labels = ['CPU %', 'RAM %', 'Disk free %', 'Network KiB/s', 'Load (1m)', 'Cores', 'Temp °C', 'Tasks']
  el('stats').replaceChildren()
  labels.forEach((name, index) => {
    const values = rows.map(r => Number(r[index + 1])).filter(Number.isFinite)
    const tr = node('tr', '')
    tr.append(node('td', name))
    const avg = values.reduce((sum, v) => sum + v, 0) / values.length
    for (const v of [Math.min(...values), avg, Math.max(...values)]) {
      tr.append(node('td', values.length ? number(v, 2) : '—'))
    }
    el('stats').append(tr)
  })
  el('counts').replaceChildren()
  for (const name of Object.keys(moods)) {
    const n = rows.filter(row => row[9] === name).length
    const line = node('div', '', 'row')
    line.append(node('span', name), bar(n, rows.length || 1), node('b', n))
    el('counts').append(line)
  }
}
function chart(rows, now, interval) {
  const canvas = el('chart')
  const ctx = canvas.getContext('2d')
  const w = canvas.clientWidth, h = canvas.clientHeight, ratio = window.devicePixelRatio || 1
  canvas.width = w * ratio
  canvas.height = h * ratio
  ctx.scale(ratio, ratio)
  ctx.font = '11px monospace'
  for (const level of [0, 25, 50, 75, 100]) {
    const y = h - 9 - (h - 18) * level / 100
    ctx.fillStyle = '#536966'
    ctx.fillText(level + '%', 0, y + 4)
    ctx.fillStyle = '#dfe6e1'
    ctx.fillRect(36, y, w - 40, 1)
  }
  for (const [i, color] of [[1, '#08786c'], [2, '#c95a28']]) {
    ctx.lineWidth = 2
    ctx.strokeStyle = ctx.fillStyle = color
    ctx.beginPath()
    let previous = 0
    for (const row of rows) {
      const x = w - 5 - (now - row[0]) * (w - 41) / period
      const y = h - 9 - row[i] * (h - 18) / 100
      if (row[0] - previous > interval * 3 + 5) ctx.moveTo(x, y)
      else ctx.lineTo(x, y)
      ctx.fillRect(x - 1, y - 1, 2, 2)
      previous = row[0]
    }
    ctx.stroke()
  }
}
async function read(name) {
  const response = await fetch('/' + name, {cache: 'no-store'})
  if (!response.ok) throw Error(name)
  return (await response.text()).trim()
}
async function refresh() {
  try {
    const [history, log, source, forecast] = await Promise.all(
      ['history.csv', 'alerts.log', 'source.csv', 'forecast.csv'].map(read))
    const [host, seconds, scope] = source.split(',')
    const interval = Number(seconds) || 5
    const now = Math.floor(Date.now() / 1000)
    const all = history.split('\n').map(line => line.split(',')).filter(row => row.length === 14 && +row[0] > 0)
    const rows = all.filter(row => +row[0] >= now - period && +row[0] <= now)
    const last = all.at(-1)
    const stale = !last || now - last[0] > 3 * interval + 5 || last[0] - now > 5
    el('identity').textContent = host || 'Waiting for collector'
    el('scope').textContent = 'Network · ' + (scope || 'unknown')
    el('live').classList.toggle('stale', stale)
    el('live').textContent = last ? (stale ? 'Stale · ' : 'Live · ') + clock(last[0]) : 'No samples yet'
    let alerts = log.split('\n').filter(Boolean).map(line => line.split('|')).reverse()
    if (report) {
      alerts = alerts.filter(a => +a[0] >= now - 3600 && +a[0] <= now)
      summary(rows, now, alerts)
    } else {
      alerts = alerts.slice(0, 5)
      if (last) monitor(last, forecast.split(','), now, interval)
    }
    el('alerts').replaceChildren()
    if (!alerts.length) el('alerts').append(node('p', 'No alerts recorded.', 'empty'))
    for (const [time, key, detail] of alerts) {
      const line = node('div', '', 'alert')
      const message = node('span', '')
      message.append(node('b', key.replaceAll('_', ' ')), detail)
      line.append(node('time', clock(time)), message)
      el('alerts').append(line)
    }
    chart(rows, now, interval)
  } catch (error) {
    el('live').classList.add('stale')
    el('live').textContent = 'Connection lost · retrying'
    console.error(error)
  } finally {
    setTimeout(refresh, 2500)
  }
}
if (report) el('print').addEventListener('click', () => window.print())
refresh()
