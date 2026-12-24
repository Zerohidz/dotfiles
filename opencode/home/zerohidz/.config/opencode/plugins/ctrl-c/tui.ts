import { Plugin } from "@opencode/plugin/tui"
import { execFileSync } from "node:child_process"

// Claude Code tarzi ctrl+c + vim-normal-mod space-leader.
//
// MIMARI (OpenCode 2.3.0 keymap sequence-advance bug'i nedeniyle keymap
// sequence'larina guvenilmiyor: pending kuruluyor, ikinci vurus ilerlemiyor):
//
// - space'e basildiginda keymap'e GITMESINE IZIN VERMIYORUZ (normal modda).
//   Mod sinyali: keymap.active() listesinde "space" girdisi normal modda
//   continues:true, insert modda continues:false (vim plugin'in normal layer'i).
//   => keymap'te hicbir zaman "space" pending'i olusmaz; sequence-miss
//      yutmalari ve eski-pending tuzaklari tamamıyla biter.
// - Leader sonrasi tuş SPACE_MAP'te ise dispatch edilir.
// - space d: 'd' ler keymap'e takilmadan vim motoruna ulasir (pending yok!) =>
//   motor dd'yi kendi siler; biz ikinci 'd' aninda snapshot'i pbcopy'ye yazariz
//   (nvim <leader>dd = satiri panoya kes). space d + baska tuus X: motor dX'i
//   kendisi yapar (nvim d{motion}).
// - plain dd/c/x: vim motoru + vim_system_clipboard_register:false => black hole.
// - ctrl+x q: host leader sequence'i da ayni bug'dan etkilenen; 'q' yakalanir.
// => cli.json normal_keybinds'teki "space X" girdileri artık ornegin shift+h/l
//    gibi host komutlari igin gerekli; space X'ler pending-archer olmaktan
//    cikti ama dursalar da zarar vermezler (artik pending kurullmuyor).

const SPACE_MAP: Record<string, string> = {
  n: "session.new",
  w: "session.tab.close",
  l: "session.list",
  y: "messages.copy",
  g: "session.timeline",
  b: "session.sidebar.toggle",
  t: "terminal.toggle",
  s: "opencode.status",
  x: "session.export",
  q: "app.exit",
  e: "prompt.editor",
  return: "prompt.queue",
  "1": "session.tab.select.1",
  "2": "session.tab.select.2",
  "3": "session.tab.select.3",
  "4": "session.tab.select.4",
  "5": "session.tab.select.5",
  "6": "session.tab.select.6",
  "7": "session.tab.select.7",
  "8": "session.tab.select.8",
  "9": "session.tab.select.9",
}

interface KeyPress {
  name?: string
  sequence?: string
  raw?: string
  ctrl?: boolean
  meta?: boolean
  super?: boolean
  option?: boolean
  shift?: boolean
  preventDefault?: () => void
  stopPropagation?: () => void
}

export default Plugin.define({
  id: "local.ctrl-c-interrupt",
  setup(context) {
    // --- ctrl+c: interrupt (esc ile yer degisti: cli.json session.interrupt=ctrl+c,
    // prompt.clear=escape). Host'un interrupt kapisi iki-asamali ("again to
    // interrupt"): tek dispatch yalniz armed ediyor. Ilk vurusu gercekten
    // kesmek icin arm + ates olarak uste uste iki dispatch atilir.
    // Cikis artik ctrl+c'de degil: space q veya ctrl+x q. ---
    context.keymap.layer(() => ({
      priority: 900,
      commands: [
        {
          id: "local.ctrlC.interrupt",
          title: "Interrupt session",
          bind: "ctrl+c",
          run: () => {
            context.keymap.dispatch("session.interrupt")
            setTimeout(() => {
              try {
                context.keymap.dispatch("session.interrupt")
              } catch {}
            }, 80)
            context.ui.toast.show({
              message: "Interrupt",
              duration: 1000,
            })
          },
        },
      ],
    }))

    const km = context.keymap as unknown as {
      pending?: () => Array<{ key?: string }>
      active?: () => Array<{ key?: string; continues?: boolean }>
    }

    // vim NORMAL mod sinyali: active() listesinde space devam eden bir sequence
    // basligiyla (vim plugin normal layer'i) gorunur; insert modda boyle degil.
    const vimNormalActive = (): boolean => {
      try {
        const list = km.active?.()
        return Array.isArray(list) && list.some((e) => e?.key === "space" && e?.continues === true)
      } catch {
        return false
      }
    }
    // host leader (ctrl+x) pending'i henuz kurulu mu (advance bozuk, q'yu biz yakalariz)
    const leaderXPending = (): boolean => {
      try {
        const p = km.pending?.()
        return Array.isArray(p) && p.length > 0 && p[p.length - 1]?.key === "ctrl+x"
      } catch {
        return false
      }
    }

    // satirin icerigini (imlecin oldugu satir) dondurur — salt okunur, editor'e dokunmaz
    const currentLineText = (): string | null => {
      try {
        const rd = context.renderer as any
        const raw = rd.currentFocusedEditor
        const ed = typeof raw === "function" ? raw() : raw
        if (!ed || typeof ed.plainText !== "string") return null
        const text: string = ed.plainText
        if (!text.length) return null
        const pos = Math.min(Number(ed.cursorOffset ?? 0), text.length)
        const start = text.lastIndexOf("\n", Math.max(0, pos - 1)) + 1
        let end = text.indexOf("\n", start)
        if (end === -1) end = text.length
        return text.slice(start, end)
      } catch {
        return null
      }
    }

    const copyToClipboard = (line: string) => {
      try {
        execFileSync("pbcopy", { input: line, timeout: 1500 })
      } catch {}
    }

    let lastSpaceAt = 0
    let lastEscAt = 0 // normal mod esc vurusu: 1200ms icinde ikincisi => app.exit
    let lastAnyEsc = 0 // burst filtresi: 250ms icinde gelen esc'ler arm yapmaz
                       // (insert'te aliskanlik esc-esc-esc spam'i cikisa yolacmasin)
    let leaderArmed = false // space bizden tuketildi, lider sonrasi tuus bekleniyor
    let dArmedAt = 0 // space+d yasandi: 'd' motor'a gitti, ikinci 'd' panoya kescek
    let dArmedLine: string | null = null
    let lastLeaderXAt = 0

    const onKey = (event: KeyPress) => {
      const now = Date.now()
      if (event.ctrl && !event.meta && !event.super && !event.option && event.name === "x") {
        lastLeaderXAt = now
        return // gecsin; host pending'i kursun (q'yu biz yakalayacagiz)
      }
      if (event.ctrl || event.meta || event.super || event.option) return
      const key = event.name
      if (!key) return

      // --- esc: NORMAL modda cift vurus = cikis (ilk vurus gecirilir:
      // operator iptali / prompt.clear host'ta kalir). INSERT moddaki esc
      // (insert->normal) SAYMAZ; insert-esc hemen sonrasi normal-esc sadece
      // toast gosterir, yanlislikla cikilmaz. ---
      if (key === "escape") {
        dArmedAt = 0
        dArmedLine = null
        leaderArmed = false
        if (vimNormalActive()) {
          if (lastEscAt && now - lastEscAt < 1200) {
            // ikinci kasitli vurus: cikis
            lastEscAt = 0
            event.preventDefault?.()
            event.stopPropagation?.()
            setTimeout(() => {
              try {
                context.keymap.dispatch("app.exit")
              } catch {}
            }, 0)
            return
          }
          if (now - lastAnyEsc >= 250) {
            lastEscAt = now
            context.ui.toast.show({ message: "cıkış için tekrar esc", duration: 1000 })
          } else {
            lastEscAt = 0 // spam burst: kol kurulu kalmasin
          }
        }
        lastAnyEsc = now
        return // ilk esc'a dokunma — motor/host tuketsin
      }

      // --- ctrl+x q: cikis (host sequence-advance bug'i) ---
      if (key === "q" && now - lastLeaderXAt < 1500 && leaderXPending()) {
        lastLeaderXAt = 0
        event.preventDefault?.()
        event.stopPropagation?.()
        setTimeout(() => {
          try {
            context.keymap.dispatch("app.exit")
          } catch {}
        }, 0)
        return
      }

      // --- space ---
      if (key === "space") {
        lastSpaceAt = now
        if (vimNormalActive()) {
          // NORMAL mod: leader baslat, space'i tuket (keymap pending KURULMAZ,
          // vim motoru da space'i gormez — salt kursor-sag kaybi, onemsiz).
          leaderArmed = true
          event.preventDefault?.()
          event.stopPropagation?.()
        } else {
          leaderArmed = false // INSERT: space normal bosluk olarak gecsin
        }
        return
      }

      // --- space-d sonrasi ikinci tuus ---
      if (dArmedAt) {
        if (now - dArmedAt > 1500) {
          dArmedAt = 0
          dArmedLine = null
        } else if (key === "d") {
          // dd tamamlandi: satiri panoya yaz, silmeyi vim motoruna birak.
          dArmedAt = 0
          const line = dArmedLine ?? currentLineText()
          dArmedLine = null
          if (line) copyToClipboard(line)
          return // bu 'd' de motor'a gitsin => motor dd siler
        } else {
          dArmedAt = 0
          dArmedLine = null
          // baska tuus: motor'da operator 'd' bekliyor; SPACE_MAP eslesmesi
          // varsa operator'u iptal edip komutu calistir, yoksa motor dX yapar.
          const cmdX = SPACE_MAP[key]
          if (cmdX) {
            event.preventDefault?.()
            event.stopPropagation?.()
            // motor'daki bekleyen 'd' operator'unu gercek Escape vurusuyla iptal et
            // (motor saglikli oldugu icin Escape'i o tuketir; host unfocus etmez)
            try {
              context.renderer.keyInput.emit("keypress", {
                name: "escape", sequence: "\x1b", raw: "\x1b",
                ctrl: false, meta: false, super: false, option: false, shift: false,
                preventDefault: () => {}, stopPropagation: () => {},
              })
            } catch {}
            setTimeout(() => {
              try {
                context.keymap.dispatch(cmdX)
              } catch {}
            }, 0)
            return
          }
          // dX (or. dw): motor kendi halleder; bu tuusu serbest birak.
        }
      }

      // --- leader sonrasi tuus ---
      if (!leaderArmed || now - lastSpaceAt > 1500) return
      // leader hala gecerli mi: normal mod devam ediyor mu?
      if (!vimNormalActive()) return
      if (key === "d") {
        // space+d: 'd'yi motor'a birak (black-hole delete operator), ikinci 'd'
        // icin satiri simdiden kasala.
        leaderArmed = false
        dArmedAt = now
        dArmedLine = currentLineText()
        return // 'd' motor'a gitsin
      }
      const cmd = SPACE_MAP[key]
      leaderArmed = false
      if (!cmd) return // eslesmeyen tus normal vim davranisina duser
      event.preventDefault?.()
      event.stopPropagation?.()
      setTimeout(() => {
        try {
          context.keymap.dispatch(cmd)
        } catch {}
      }, 0)
    }
    context.renderer.keyInput.prependListener("keypress", onKey)
    return () => {
      try {
        context.renderer.keyInput.removeListener("keypress", onKey)
      } catch {}
    }
  },
})
