import { homedir } from "node:os";
import { join } from "node:path";
import { execFile } from 'child_process';
import { promisify } from 'util';
const exec = promisify(execFile);
const base = join(homedir(), ".local", "share", "agent-setup");
async function lifecycle(sessionID, event, cwd, input = {}) {
  if (!sessionID) return {};
  return new Promise(resolve => {
    const child = execFile('python3', [base + '/hooks/retro.py'], { timeout: 20000 }, (error, stdout) => {
      try { resolve(error ? {} : JSON.parse(stdout)); } catch { resolve({}); }
    });
    child.stdin.end(JSON.stringify({ harness: 'opencode', session_id: sessionID, hook_event_name: event, cwd, tool_input: input }));
  });
}
// OpenCode 2.0.20 native plugin. Public transforms only: no V1 hooks.
const instructions = `

<!-- agent-setup-opencode-v2 -->
Ortak agent-setup araç düzeni:
- Türkçe konuş. sudo çalıştırma.
- Bash komutlarında /opt/homebrew/bin/rtk rewrite "<komut>" çıktısını kontrol edip yalnız semantiği aynıysa uygula. Kesin sayım/build/lint ve hata teşhisinde ham komut veya rtk proxy kullan.
- Çalışma dizininde .codegraph/ varsa ~/.local/share/agent-setup/bin/codegraph explore ile başla. Yoksa rg kullan; kullanıcı istemedikçe indexleme.
- Anlamlı kod değişikliğinin sonunda retro skill'ini otomatik uygula: olay ve sistem analizi; kullanıcıya 1–3 satır. Kayda değer kanıtlı ders yoksa bellek dosyasına yazma.
- Görevle ilgili genel bellek ~/.local/share/agent-setup/memory/MEMORY.md ve agents/<rol>/MEMORY.md dosyalarından açıkça okunur.
Native shell hook RTK rewrite uygular; tool hook değişiklikleri hash ile izler. Kod değişince sonraki model context hook retro hatırlatmasını bir kez ekler. Bu, model devamındaki otomatik tetiklemedir; final cevabı durduran bir Stop gate değildir.
<!-- /agent-setup-opencode-v2 -->`;

export default {
  id: 'agent-setup',
  async setup(ctx) {
    const cwd = ctx.location.directory;
    await ctx.shell.hook('create.before', async (event) => {
      if (/(^|[;&|\n])\s*sudo\b/.test(event.command || '')) throw new Error('Kurulum tercihi: sudo komutları engellidir.');
      try {
        const { stdout } = await exec('/opt/homebrew/bin/rtk', ['rewrite', event.command], { timeout: 3000 });
        if (stdout.trim()) event.command = stdout.trim();
      } catch (error) {
        // RTK 0.51.0 on this machine prints a valid rewrite with status 3.
        if (error.code === 3 && typeof error.stdout === 'string' && error.stdout.trim()) event.command = error.stdout.trim();
      }
    });
    await ctx.tool.hook('execute.before', async (event) => {
      await lifecycle(event.sessionID, 'PreToolUse', cwd, event.input || {});
    });
    await ctx.tool.hook('execute.after', async (event) => {
      if (event.status === 'completed') await lifecycle(event.sessionID, 'PostToolUse', cwd, event.input || {});
    });
    await ctx.session.hook('context', async (event) => {
      event.system.push({ type: 'text', text: instructions });
      const decision = await lifecycle(event.sessionID, 'Stop', cwd);
      if (decision.decision === 'block') event.system.push({ type: 'text', text: decision.reason });
    });
    await ctx.agent.transform((agents) => {
      for (const agent of agents.list()) {
        if (agent.hidden || ['compaction', 'title', 'summary'].includes(agent.id)) continue;
        agents.update(agent.id, (draft) => {
          const system = typeof draft.system === 'string' ? draft.system : '';
          if (!system.includes('<!-- agent-setup-opencode-v2 -->')) draft.system = system + instructions;
        });
      }
    });
  },
};
