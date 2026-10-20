// Chawan 0.5 public cursor API. Session-only, per-buffer jumplists.
// Pending snapshots avoid adding canceled searches or no-op jumps.
(() => {
    const histories = new WeakMap();
    const active = new Set();
    let clock = 0;
    const point = () => ({ x: buffer.cursorx, y: buffer.cursory, stamp: ++clock });
    const same = (a, b) => a && b && a.x === b.x && a.y === b.y;
    function state() {
        if (!histories.has(buffer)) histories.set(buffer, { list: [], index: -1, pending: null });
        return histories.get(buffer);
    }
    function cap() {
        let all = [];
        for (const s of active) for (const p of s.list) all.push({ s, p });
        all.sort((a, b) => a.p.stamp - b.p.stamp);
        for (const { s, p } of all.slice(0, Math.max(0, all.length - 100))) {
            const i = s.list.indexOf(p);
            if (i >= 0) { s.list.splice(i, 1); if (s.index >= i) s.index--; }
        }
        for (const s of active) if (!s.list.length) active.delete(s);
    }
    function settle(s) {
        if (!s.pending) return;
        const from = s.pending;
        s.pending = null;
        if (same(from, point())) return;
        // A new successful jump branches from the actual current position.
        s.list.splice(s.index + 1);
        if (!same(s.list[s.list.length - 1], from)) s.list.push(from);
        s.index = s.list.length;
        active.add(s);
        cap();
    }
    globalThis.jumps = {
        run(name, n) {
            const s = state();
            settle(s);
            s.pending = point();
            const result = cmd[name](n);
            return result;
        },
        normal(name, n) {
            settle(state());
            return cmd[name](n);
        },
        move(direction, n = 1) {
            const s = state();
            settle(s);
            n = n || 1;
            if (direction > 0 && s.index === s.list.length) return;
            const current = point();
            if (direction < 0 && s.index >= 0 && s.index < s.list.length && !same(s.list[s.index], current)) {
                s.list[s.index] = current;
            }
            if (direction < 0 && s.index === s.list.length) {
                if (!s.list.length) return;
                if (!same(s.list[s.list.length - 1], current)) s.list.push(current);
                s.index = s.list.length - 1;
                cap();
            }
            let target = Math.max(0, Math.min(s.list.length - 1, s.index + direction * n));
            if (!s.list.length || target === s.index) return;
            s.index = target;
            buffer.setCursorXY(s.list[target].x, s.list[target].y);
        }
    };
})();
