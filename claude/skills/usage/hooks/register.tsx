import type { Register } from 'claude-code'

type Limit = { kind: string; percentUsed: number; resetsAt?: string }

const PIE = ['○', '◔', '◑', '◕', '●']
const pie = (p: number) => PIE[Math.min(4, Math.round(p / 25))]
const bar = (p: number) => {
  const n = Math.min(5, Math.round(p / 20))
  return '▰'.repeat(n) + '▱'.repeat(5 - n)
}

const left = (iso?: string) => {
  if (!iso) return ''
  const m = Math.max(0, Math.round((Date.parse(iso) - Date.now()) / 60000))
  return ` ↻${m >= 60 ? `${Math.floor(m / 60)}h${String(m % 60).padStart(2, '0')}` : `${m}m`}`
}

const fmt = (l: Limit) =>
  `${pie(l.percentUsed)} ${l.percentUsed}% ${bar(l.percentUsed)}${left(l.resetsAt)}${l.percentUsed >= 80 ? ' ⚠' : ''}`

// 5h always; 7d only once it starts to matter
const line = (ls: Limit[]) => {
  const parts = ls
    .filter(l => l.kind !== 'seven_day' || l.percentUsed >= 50)
    .map(l => (l.kind === 'five_hour' ? fmt(l) : `7d ${fmt(l)}`))
  return parts.length ? parts.join('  ┃  ') : undefined
}

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    $.ui.status(line((await $.session.usage()).rateLimits))
    return next(e)
  })
  on('session.measure', ($, e, next) => {
    $.ui.status(line(e.rateLimits))
    return next(e)
  })
}
