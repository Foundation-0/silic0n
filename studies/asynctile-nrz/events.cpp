// Event-driven gate simulator with one transport delay per input pin.
// It runs the clockless tile against a two-channel sender, or a clocked tile against a clock.
// Time unit: 1000 ticks is one nominal gate arc.
#include <algorithm>
#include <cstdint>
#include <iostream>
#include <queue>
#include <random>
#include <string>
#include <vector>
using namespace std;
typedef long long ll;
enum T { AND, OR, XOR, NAND, NOR, XNOR, NOT, BUF, MUX, C2, DLAT, DFF, DFFN, ICG,
         ZERO, ONE, PASSB, MUXSWAP, LAT_OPEN, LAT_SHUT, LAT_NEG, INVQ_LAT, FF_HOLD, INVQ_FF, INVQ_FFN };
// Cell classes: datapath, control, operand storage, accumulator, zero detection, lane enables, clocking.
enum K { DP, CTL, OPER, ACC, ZD, LEN, CLK };
struct Cell { int type, cls, out, pin[3], n; int adv[2][3]; };
struct Ev { ll t; ll id; int arc, val; bool operator<(const Ev &o) const { return t != o.t ? t > o.t : id > o.id; } };
struct Tok { uint64_t a, b; };

int lanes, nn, nc, sync_, tag;
vector<Cell> cell;
vector<vector<int>> fan;        // net -> arcs, arc = 3*cell+pin
vector<char> dpnet;              // nets driven by datapath cells or operand storage
vector<int> operand, A, B, NZ, ACCP, EN;
int TNZ, REQA, REQB, ACK, CLKN, X, T0, T1;
int fixed_[2];                   // constant nets

struct Sim {
    vector<char> net, pv, ist;   // ist: internal state of clock-gate latches
    vector<ll> d, last, fall, cnt, settled;
    vector<char> mark;
    priority_queue<Ev> q;
    ll now = 0, id = 0, setup = 1000, hold = 1000, viol = 0, pops = 0;
    string err;
    bool counting = false;
    // clockless bench state
    const vector<Tok> *tok = nullptr;
    size_t cur = 0;              // index of the outstanding token
    bool out_a = false, out_b = false, live = false, quiet = false;
    uint64_t acc = 0;
    ll dpzero = 0, launch = 0, lat[2] = {0, 0}, worst[2] = {0, 0}, ntok[2] = {0, 0};
    int slow = 0, garbage = 0, relaxed = 0;
    mt19937_64 rng;
    int pulses = 0, choices = 0, samples = 0;
    vector<int> edges;
    vector<int> batch;
    vector<char> changed;
    int pending = 0;
    bool dp_arc(int arc) {
        const Cell &c = cell[arc/3];
        return c.cls == DP || (c.cls == ACC && arc%3 == 0);
    }

    void fail(const string &s) { if (err.empty()) err = s; }
    int f(const Cell &c, const char *p, int q0) {
        int a = p[0], b = p[1];
        switch (c.type) {
        case AND: return a & b; case OR: return a | b; case XOR: return a ^ b;
        case NAND: return !(a & b); case NOR: return !(a | b); case XNOR: return !(a ^ b);
        case NOT: return !a; case BUF: return a; case MUX: return p[2] ? b : a;
        case MUXSWAP: return p[2] ? a : b; case PASSB: return b;
        case C2: return a == b ? a : q0; case ZERO: return 0; case ONE: return 1;
        }
        return 0;
    }
    void set(int n, int v) {
        if (net[n] == v) return;
        if (counting && !sync_ && dpnet[n]) {
            if (operand[n] >= 0 && !pv[3*operand[n]+1]) fail("closed latch changed");
        }
        net[n] = v;
        if (counting) { cnt[n]++; if (quiet && dpnet[n]) dpzero++; }
        for (int arc : fan[n]) {
            if (dp_arc(arc)) pending++;
            q.push({now + d[arc], id++, arc, v});
        }
        if (!sync_) watch(n);
    }
    uint64_t word(const vector<int> &p) { uint64_t w = 0; for (size_t i = 0; i < p.size(); i++) w |= uint64_t(net[p[i]]) << i; return w; }
    static uint64_t dot(Tok t) { uint64_t s = 0; for (int k = 0; k < lanes; k++) s += ((t.a >> 8 * k) & 255) * ((t.b >> 8 * k) & 255); return s; }
    static int flags(Tok t) { int z = 0; for (int k = 0; k < lanes; k++) z |= (((t.a >> 8 * k) & 255) && ((t.b >> 8 * k) & 255)) << k; return z; }
    void settle_mark() { for (int n = 0; n < nn; n++) { settled[n] += counting && mark[n] != net[n]; mark[n] = net[n]; } }
    void env(ll t, int n, int v) { q.push({t, id++, -1 - n, v}); }
    uint64_t ia = 0, ib = 0;
    void put(ll t, const vector<int> &p, uint64_t w) { for (size_t i = 0; i < p.size(); i++) env(t, p[i], w >> i & 1); }
    // Place the next token. ack arrived at this instant. Zero sender latency is the hard case.
    void send() {
        Tok k = (*tok)[cur];
        int z = flags(k);
        quiet = !z;
        pulses = choices = samples = 0;
        edges.assign(lanes, 0);
        uint64_t na = k.a, nb = k.b;
        if (tag) {
            na = ia; nb = ib;
            for (int i = 0; i < lanes; i++) if (z >> i & 1) {
                uint64_t m = 255ULL << 8 * i;
                na = (na & ~m) | (k.a & m); nb = (nb & ~m) | (k.b & m);
            }
        }
        ia = na; ib = nb;
        ll base = now + (slow ? 400000 : 0), ta = base, tb = base;
        if (!slow) switch (rng() % 4) {
            case 0: ta += rng() % 40000; break;
            case 1: tb += rng() % 40000; break;
            case 2: ta += rng() % 4000; tb += rng() % 4000; break;
        }
        put(ta, A, na); put(tb, B, nb);
        ll tl = max(ta, tb);
        if (tag) {
            if (garbage && tl > base)
                for (int g = 0; g < 6; g++) { ll u = base + ll(rng() % uint64_t(tl - base)); env(u, TNZ, rng() & 1); put(u, NZ, uint64_t(rng() & 255)); }
            env(tl, TNZ, z != 0); put(tl, NZ, z);
        }
        env(ta, REQA, !net[REQA]); env(tb, REQB, !net[REQB]);
        launch = tl;
    }
    void watch(int n) {
        if (!counting) return;
        if (cur >= tok->size()) {
            if (n == ACK || n == X || n == T0 || n == T1 || dpnet[n]) fail("late activity");
            return;
        }
        if (n == REQA) { out_a = true; if (slow) settle_mark(); }
        if (n == REQB) out_b = true;
        if (n == REQA || n == REQB) { if (out_a && out_b) live = flags((*tok)[cur]) != 0; }
        if (n == X && !net[X] && slow && counting) settle_mark();
        if (n == T0 || n == T1) {
            if (!out_a || !out_b || (n == T1) != live || ++choices != 1) fail("wrong select");
        }
        if (n == X && (!live || ++pulses > 2)) fail("enable glitch");
        if (!dpnet[n]) for (int i=0; i<lanes; i++) if (n == EN[i]) {
            if (!live || !(flags((*tok)[cur]) >> i & 1) || ++edges[i] > 2) fail("lane glitch");
        }
        if (n == ACK) {
            if (!(out_a && out_b)) { fail("ack without request"); return; }
            if (net[REQA] != net[ACK] || net[REQB] != net[ACK] || choices != 1 ||
                pulses != 2*live || samples != 20*live || net[X]) {fail("premature ack"); return;}
            for (int i=0; i<lanes; i++) if (net[EN[i]] || edges[i] != 2*((flags((*tok)[cur]) >> i) & 1)) {
                fail("lane not closed"); return;
            }
            if (pending) {fail("unsettled at ack"); return;}
            uint64_t want = (acc + dot((*tok)[cur])) & 0xFFFFF;
            if (word(ACCP) != want) { fail("accumulator value"); return; }
            acc = want;
            ntok[live]++; lat[live] += now - launch; worst[live] = max(worst[live], now - launch);
            out_a = out_b = live = false;
            if (++cur < tok->size()) send();
        }
    }
    void eval(int ci, int pin, int old) {
        const Cell &c = cell[ci];
        char *p = &pv[3 * ci];
        int n = c.out, a3 = 3 * ci;
        switch (c.type) {
        case LAT_OPEN:

            set(n, p[0]); return;
        case LAT_SHUT: case FF_HOLD: return;
        case DLAT: case LAT_NEG: case INVQ_LAT: {
            int en = p[1] ^ (c.type == LAT_NEG);
            if (pin == 1 && !en && old != p[1]) { fall[ci] = now; if (now - last[a3] < setup) viol++; }
            if (pin == 0 && !en && now - fall[ci] < hold) viol++;
            if (en) { int was = net[n]; set(n, p[0] ^ (c.type == INVQ_LAT));
                if (!sync_ && c.cls == OPER && net[n] != was && !live) fail("operand latch moved without a live token"); }
            return; }
        case DFF: case DFFN: case INVQ_FF: case INVQ_FFN: {
            int edge = (c.type == DFF || c.type == INVQ_FF) ? 1 : 0;
            if (pin == 1 && p[1] == edge && old != p[1]) {
                fall[ci] = now; if (now - last[a3] < setup) viol++;
                if (!sync_ && counting) samples++;
                set(n, p[0] ^ (c.type == INVQ_FF || c.type == INVQ_FFN));
            } else if (pin == 0 && now - fall[ci] < hold) viol++;
            return; }
        case ICG:
            if (!p[0]) ist[ci] = p[1];
            if (pin == 0 && p[0]) {
                if (now - last[a3 + 1] < setup) viol++;
                fall[ci] = now;
            }
            if (pin == 1 && now - fall[ci] < hold) viol++;
            set(n, p[0] & ist[ci]); return;
        default: set(n, f(c, p, net[n]));
        }
    }
    void reset(uint64_t seed) {
        net.assign(nn, 0); pv.assign(3 * nc, 0); ist.assign(nc, 0);
        last.assign(3 * nc, -1000000000LL); fall.assign(nc, -1000000000LL);
        cnt.assign(nn, 0); settled.assign(nn, 0); mark.assign(nn, 0);
        pending = 0; changed.assign(nc, 0); batch.clear();
        q = {}; now = 0; id = 0; viol = 0; pops = 0; err.clear(); counting = false;
        cur = 0; out_a = out_b = live = quiet = false; acc = 0; dpzero = 0; ia = ib = 0;
        for (int i = 0; i < 2; i++) lat[i] = worst[i] = ntok[i] = 0;
        rng.seed(seed);
        net[fixed_[1]] = 1;
        // Reset state: storage low, every other cell relaxed to its fixed point.
        for (int it = 0; it < 400; it++) {
            bool ch = false;
            for (int i = 0; i < nc; i++) {
                Cell &c = cell[i];
                for (int k = 0; k < c.n; k++) pv[3 * i + k] = net[c.pin[k]];
                if (c.type >= DLAT && c.type <= ICG) continue;
                if (c.type >= LAT_OPEN) continue;
                int v = f(c, &pv[3 * i], net[c.out]);
                if (v != net[c.out]) { net[c.out] = v; ch = true; }
            }
            if (!ch) break;
            if (it == 399) fail("no stable reset state");
        }
        for (int i = 0; i < nc; i++) for (int k = 0; k < cell[i].n; k++) pv[3 * i + k] = net[cell[i].pin[k]];
        // Release of reset exposes storage faults: evaluate each latch once.
        for (int i = 0; i < nc; i++) if (cell[i].type >= DLAT && cell[i].type != ZERO && cell[i].type != ONE && cell[i].type != PASSB && cell[i].type != MUXSWAP
                                         && cell[i].type != DFF && cell[i].type != DFFN) eval(i, 2, 0);
        mark = net;
    }
    bool step(ll limit) {
        if (q.empty() || q.top().t > limit || !err.empty()) return false;
        // Equal-time arrivals are simultaneous. Evaluate a combinational cell once per tick.
        // Storage still checks both pins for coincident data and clock changes.
        now = q.top().t;
        do {
            Ev e = q.top(); q.pop();
            pops++;
            if (e.arc < 0) { set(-1 - e.arc, e.val); continue; }
            if (dp_arc(e.arc)) pending--;
            int ci = e.arc / 3, old = pv[e.arc];
            if (old == e.val) continue;
            pv[e.arc] = e.val;
            if (cell[ci].type < C2) {
                if (!changed[ci]) { batch.push_back(ci); changed[ci] = 1; }
            } else eval(ci, e.arc % 3, old);
            last[e.arc] = now;
        } while (!q.empty() && q.top().t == now && err.empty());
        for (int ci : batch) { changed[ci] = 0; eval(ci, 0, 0); }
        batch.clear();
        return true;
    }
    // Stream of tokens through the clockless tile.
    void run(const vector<Tok> &t, uint64_t seed) {
        reset(seed);
        tok = &t;
        while (step(200000)) {}
        if (!err.empty()) return;
        if (word(ACCP) || net[ACK]) { fail("activity before the first token"); return; }
        fill(cnt.begin(), cnt.end(), 0); viol = 0;
        counting = true; mark = net;
        now = max(now, 200000LL);
        ll limit = 6000000000000LL, cap = ll(t.size()) * 2000000 + 100000;
        send();
        while (step(limit)) if (pops > cap) { fail("runaway"); break; }
        if (!err.empty()) return;
        if (cur != t.size()) { fail("deadlock"); return; }
        settle_mark();
        if (dpzero) fail("zero activity");
        if (word(ACCP) != acc) fail("accumulator moved after the last ack");
    }
    void clocked(const vector<Tok> &t, ll period) {
        reset(1);
        while (step(100000)) {}
        counting = true; mark = net;
        uint64_t want = 0;
        ll at = 200000;
        uint64_t expected = 0;
        for (size_t i = 0; i < t.size() + 2; i++) {
            Tok k = i < t.size() ? t[i] : Tok{0, 0};
            int z = flags(k);
            if (i) {
                while (step(at + 7000)) {}
                if (word(ACCP) != expected) fail("pipeline mismatch");
                expected = want;
            }
            want = (want + dot(k)) & 0xFFFFF;
            if (tag) { for (int l = 0; l < lanes; l++) if (z >> l & 1) { uint64_t m = 255ULL << 8 * l; ia = (ia & ~m) | (k.a & m); ib = (ib & ~m) | (k.b & m); } }
            else { ia = k.a; ib = k.b; }
            put(at + 8000, A, ia); put(at + 8000, B, ib);
            if (tag) { env(at + 8000, TNZ, z != 0); put(at + 8000, NZ, z); }
            env(at + period / 2, CLKN, 0);
            while (step(at + period - 1)) {}
            settle_mark();
            if (i + 1 < t.size() + 2) env(at + period, CLKN, 1);
            at += period;
        }
        while (step(at)) {}
        if (word(ACCP) != want) fail("accumulator value");
    }
};

int main() {
    ios::sync_with_stdio(false);
    auto rd = []() { int x = 0; if (!(cin >> x)) exit(2); return x; };
    auto vec = [&]() { vector<int> v(rd()); for (int &x : v) x = rd(); return v; };
    nn = rd(); nc = rd(); sync_ = rd(); tag = rd(); fixed_[0] = rd(); fixed_[1] = rd();
    operand.assign(nn,-1); cell.resize(nc); fan.resize(nn); dpnet.assign(nn, 0);
    for (int i = 0; i < nc; i++) {
        Cell &c = cell[i];
        c.type = rd(); c.cls = rd(); c.out = rd(); c.n = rd();
        dpnet[c.out] = c.cls == DP || c.cls == OPER || c.cls == ACC;
        if (c.cls == OPER && c.type == DLAT) operand[c.out] = i;
        for (int k = 0; k < c.n; k++) { c.pin[k] = rd(); c.adv[0][k] = rd(); c.adv[1][k] = rd(); fan[c.pin[k]].push_back(3 * i + k); }
    }
    A = vec(); lanes = A.size()/8; B = vec(); NZ = vec(); ACCP = vec(); EN = vec();
    auto one = [&]() { return rd(); };
    TNZ = one(); REQA = one(); REQB = one(); ACK = one(); CLKN = one(); X = one(); T0 = one(); T1 = one();
    vector<vector<Tok>> sets(rd());
    for (auto &s : sets) { s.resize(rd()); for (Tok &t : s) cin >> t.a >> t.b; }
    Sim s;
    s.d.assign(3 * nc, 1000);
    string cmd;
    while (cin >> cmd) {
        if (cmd == "D") {
            // seed scale(permille) mismatch(permille) kind dataratio(permille)
            // kinds: 0 uniform, 1 random corner, 2 setup adversary, 3 hold adversary
            uint64_t seed; ll sc, mis, kind, ratio; cin >> seed >> sc >> mis >> kind >> ratio;
            mt19937_64 r(seed);
            for (int i = 0; i < nc; i++) for (int k = 0; k < cell[i].n; k++) {
                ll dev = kind == 0 ? ll(r() % uint64_t(2 * mis + 1)) - mis : kind == 1 ? (r() & 1 ? mis : -mis) : cell[i].adv[kind - 2][k] * mis;
                ll x = sc * (1000 + dev) / 1000;
                if (cell[i].cls == DP || (cell[i].cls == ACC && k == 0)) x = x * ratio / 1000;
                s.d[3 * i + k] = x;
            }
            s.setup = s.hold = sc * (1000 + mis) / 1000;
        } else if (cmd == "R") {
            // token-set seed slow garbage -> summary line
            int set; uint64_t seed; cin >> set >> seed >> s.slow >> s.garbage;
            s.run(sets[set], seed);
            string e = s.err.empty() ? "ok" : s.err;
            replace(e.begin(), e.end(), ' ', '_');
            cout << e << " " << s.viol << " " << s.cur << " " << s.pops << " " << s.dpzero;
            for (int i = 0; i < 2; i++) cout << " " << s.ntok[i] << " " << s.lat[i] << " " << s.worst[i];
            cout << "\n";
        } else if (cmd == "C") {
            int set; ll period; cin >> set >> period;
            s.clocked(sets[set], period);
            string e = s.err.empty() ? "ok" : s.err;
            replace(e.begin(), e.end(), ' ', '_');
            cout << e << " " << s.viol << "\n";
        } else if (cmd == "N") {     // per-net transition and settled counts of the last run
            for (int n = 0; n < nn; n++) cout << s.cnt[n] << (n + 1 < nn ? " " : "\n");
            for (int n = 0; n < nn; n++) cout << s.settled[n] << (n + 1 < nn ? " " : "\n");
        } else if (cmd == "A") {     // extra delay on one arc
            int c, k; ll extra; cin >> c >> k >> extra; s.d[3 * c + k] += extra;
        } else if (cmd == "M") {     // mutate a cell, run, restore: verdict line
            int c, ty, set; cin >> c >> ty >> set;
            int keep = cell[c].type; cell[c].type = ty;
            s.slow = 0; s.garbage = 1;
            s.run(sets[set], 7);
            string e = !s.err.empty() ? s.err : s.viol ? "timing violation" : "ok";
            replace(e.begin(), e.end(), ' ', '_');
            cout << e << "\n";
            cell[c].type = keep;
        }
    }
}
