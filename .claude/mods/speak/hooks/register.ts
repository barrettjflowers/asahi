import type { Register } from 'claude-code'

const SCRIPT = '/home/barrettjflowers/.config/hypr/scripts/voice-agent.sh'
const KEY = 'enabled'
const ENGINES = ['kokoro', 'piper', 'edge-tts', 'espeak'] as const
// The "(tab to cycle)" key hint, dropped from the line this mod adds its label to.
const CYCLE = /\([^()]*to cycle\)/g

// The TTS engine voice-agent.sh uses, read from the script itself.
async function engine($: { fs: { read: (p: string) => Promise<string> } }): Promise<string> {
  const src = (await $.fs.read(SCRIPT).catch(() => '')).toLowerCase()
  return ENGINES.find(n => src.includes(n)) ?? 'tts'
}

// Turn a markdown reply into something worth hearing.
function speakable(md: string): string {
  return md
    .split(/\n\s*Sources:\s*\n/)[0]!
    .replace(/```[\s\S]*?```/g, ' ')
    .replace(/^\s*\|.*$/gm, ' ')
    .replace(/\[([^\]]+)\]\([^)]+\)/g, '$1')
    .replace(/https?:\/\/\S+/g, ' ')
    .replace(/[`*_#>]+/g, '')
    .replace(/^\s*[-•]\s+/gm, '')
    .replace(/[ \t]+/g, ' ')
    .trim()
}

export const register: Register = on => {
  // The label shown at the end of the hint line under the prompt, while on.
  let label: string | undefined

  on('session.start', async ($, e, next) => {
    await $.command.register({
      name: 'speak',
      description: 'Toggle reading Claude replies aloud (on | off)',
    })
    $.ui.status(undefined)
    label = (await $.store.get(KEY)) === true ? `speak: \u{F057E} ${await engine($)}` : undefined
    $.ui.invalidate('ui.render')

    return next(e)
  })

  on('ui.render', { component: 'PromptHint' }, ($, e, next) => {
    if (label === undefined) return next(e)
    const parts = e.props.hint
      .replace(CYCLE, ' · ')
      .split(' · ')
      .map(part => part.trim())
      .filter(part => part !== '' && part !== label)
    return next({ ...e, props: { ...e.props, hint: [...parts, label].join(' · ') } })
  })

  on('command.run', { command: 'speak' }, async ($, e) => {
    const arg = e.args.trim().toLowerCase()
    const was = (await $.store.get(KEY)) === true
    const now = arg === 'on' ? true : arg === 'off' ? false : !was
    await $.store.set(KEY, now)
    label = now ? `speak: \u{F057E} ${await engine($)}` : undefined
    $.ui.invalidate('ui.render')
    if (!now) void $.process.run([SCRIPT, '-'], { stdin: '' }).catch(() => {})

    return { text: now ? 'Speak on: replies will be read aloud.' : 'Speak off.' }
  })

  on('turn.complete', async ($, e, next) => {
    const done = await next(e)
    const enabled = await $.store.get(KEY)
    if (e.agentId || e.reason !== 'answer' || !e.answer) return done
    if (enabled !== true) return done

    const text = speakable(e.answer)
    if (text) {
      void $.process
        .run([SCRIPT, '-'], { stdin: text })
        .then(r => {
          if (r.exitCode !== 0) $.ui.toast(`speak: exit ${r.exitCode} ${r.stderr ?? ''}`.trim())
        })
        .catch(err => $.ui.toast(`speak: ${String(err)}`))
    }

    return done
  })
}
