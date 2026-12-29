// Event-driven gate simulator. Every wire branch (arc) has its own transport delay, 1000 ticks = one arc.
// Arcs carry one net to one receiving leaf. In the datapath a leaf is a single pin. In the verifier a
// leaf is one slice, one Muller join or one capture cell. The environment is another set of leaves.
// Combinational cells see coincident arrivals together. Storage sees them in issue order.
// All transitions use transport delay. The simulator does not model analog resolution.
#include <cmath>
#include <array>
#include <algorithm>
#include <cstdint>
#include <iostream>
#include <queue>
#include <random>
#include <string>
#include <vector>
using namespace std;
typedef long long ll;
typedef uint64_t u64;
enum T { AND, OR, XOR, NAND, NOR, XNOR, NOT, BUF, MUX, NOR3, NOR4, C2, DLAT, DFF, DFFN, ICG, SAFF, STUCK0, STUCK1 };
struct Cell { int type, n, m, in[4], out[2]; };
struct Arc { int net, scope; vector<pair<int, int>> pins; };
// Queue key: time in the upper bits, issue order in the lower 27, so equal times keep their order.
struct Ev { u64 key; int arc, val; bool operator<(const Ev &o) const { return key > o.key; } };
inline Ev ev(ll t, ll id, int arc, int val) {
    if (t >> 36 || id >> 27) { cerr << "event range\n"; exit(4); }
    return {u64(t) << 27 | u64(id), arc, val};
}
const u64 M31 = (1ULL << 31) - 1;
ll CAP = 5000000;                  // event budget per phase. A stopped event queue or budget overrun while waiting is scored as a hang.

int kind_;                         // 0 proof tile, 1 reference NRZ tile, 2 clocked tile
vector<Cell> cell; vector<Arc> arc; vector<vector<int>> fan;
vector<char> net, pv, ist, touched; vector<ll> d, lastd, edge_, cnt, settled; vector<char> mark_;
int nn, KON0, KON1;
vector<int> A, B, Y, YT, YF, X0, X1, ACCIN;
vector<u64> claims;
int RSTN, REQA, REQB, ACKA, ACKB, REQF, ACKF, GO, VRST, DBL, VACK, R0, R1, R2, CLK;
// Heap of time buckets. The cache only coalesces identical times. On a cache
// collision both buckets survive, ordered by time and then first issue number.
struct Calendar {
    struct Group { vector<Ev> events; size_t head = 0; };
    vector<Group> groups;
    vector<int> freeids;
    array<int,8191> cache;
    priority_queue<pair<u64,int>, vector<pair<u64,int>>, greater<pair<u64,int>>> heap;
    void clear() {
        cache.fill(-1); heap = {}; freeids.clear();
        for (int i=0; i<int(groups.size()); ++i) freeids.push_back(i);
    }
    bool empty() const { return heap.empty(); }
    const Ev &top() const {
        const auto &g=groups[heap.top().second];
        return g.events[g.head];
    }
    void push(Ev e) {
        u64 t=e.key>>27;
        int &i=cache[t%cache.size()];
        if (i<0 || (groups[i].events.front().key>>27)!=t) {
            if (freeids.empty()) { i=groups.size(); groups.emplace_back(); }
            else { i=freeids.back(); freeids.pop_back(); }
            groups[i].events.clear(); groups[i].head=0;
            heap.emplace(e.key,i);
        }
        groups[i].events.push_back(e);
    }
    void pop() {
        int i=heap.top().second;
        auto &g=groups[i];
        if (++g.head==g.events.size()) {
            int &slot=cache[(g.events.front().key>>27)%cache.size()];
            if (slot==i) slot=-1;
            heap.pop(); freeids.push_back(i);
        }
    }
};
Calendar q; ll now_, ids, viol, pops, cap_; bool counting, isolate;
vector<int> batch;
mt19937_64 rng;

struct Batch { int n, T, w; vector<vector<u64>> a; vector<u64> b; vector<vector<int>> r; vector<u64> u, gold; } bt;

int f(const Cell &c, const char *p, int o) {
    switch (c.type) {
    case AND: return p[0] & p[1]; case OR: return p[0] | p[1]; case XOR: return p[0] ^ p[1];
    case NAND: return !(p[0] & p[1]); case NOR: return !(p[0] | p[1]); case XNOR: return !(p[0] ^ p[1]);
    case NOT: return !p[0]; case BUF: return p[0]; case MUX: return p[2] ? p[1] : p[0];
    case NOR3: return !(p[0] | p[1] | p[2]); case NOR4: return !(p[0] | p[1] | p[2] | p[3]);
    case C2: return p[0] == p[1] ? p[0] : o; case STUCK0: return 0; case STUCK1: return 1;
    }
    return o;
}
void set(int n, int v) {
    if (net[n] == v) return;
    net[n] = v;
    if (counting) cnt[n]++;
    for (int a : fan[n]) {
        ll t = now_ + d[a];
        if (isolate && arc[a].scope == 0) continue;
        q.push(ev(t, ids++, a, v));
    }
}
void drive(ll t, int n, int v) { q.push(ev(t, ids++, -1 - n, v)); }
void eval(int ci, int pin, int old) {
    const Cell &c = cell[ci]; char *p = &pv[4 * ci];
    switch (c.type) {
    case DLAT:
        if (!p[2]) { set(c.out[0], 0); return; }
        if (pin == 1 && !p[1] && old) { edge_[ci] = now_; if (now_ - lastd[ci] < 1000) viol++; }
        if (pin == 0 && !p[1] && now_ - edge_[ci] < 1000) viol++;
        if (p[1]) set(c.out[0], p[0]);
        return;
    case DFF: case DFFN: {
        int act = c.type == DFF;
        if (!p[2]) { set(c.out[0], 0); return; }
        if (pin == 1 && p[1] == act && old != act) {
            edge_[ci] = now_; if (now_ - lastd[ci] < 1000) viol++;
            set(c.out[0], p[0]);
        } else if (pin == 0 && now_ - edge_[ci] < 1000) viol++;
        return; }
    case ICG:
        if (!p[0]) ist[ci] = p[1];
        set(c.out[0], p[0] & ist[ci]); return;
    case SAFF:
        if (pin == 1 && p[1] && !old) { edge_[ci]=now_; if (now_-lastd[ci]<1000) viol++; }
        if (pin == 0 && now_-edge_[ci]<1000) viol++;
        if (pin == 1 && old != p[1]) { if (p[1]) set(c.out[p[0] ? 0 : 1], 1); else { set(c.out[0], 0); set(c.out[1], 0); } }
        return;
    default: set(c.out[0], f(c, p, net[c.out[0]]));
    }
}
bool step() {
    if (q.empty() || pops > cap_) return false;
    now_ = q.top().key >> 27;
    do {
        Ev e = q.top(); q.pop();
        pops++;
        if (e.arc < 0) { set(-1 - e.arc, e.val); continue; }
        for (auto &pr : arc[e.arc].pins) {
            int ci = pr.first; char &p = pv[4 * ci + pr.second]; int old = p;
            if (old == e.val) continue;
            p = e.val;
            if (cell[ci].type >= DLAT && cell[ci].type <= SAFF) { eval(ci, pr.second, old); if (pr.second == 0) lastd[ci] = now_; }
            else if (!touched[ci]) { touched[ci] = 1; batch.push_back(ci); }
        }
    } while (!q.empty() && ll(q.top().key >> 27) == now_);
    for (int ci : batch) { touched[ci] = 0; eval(ci, 0, 0); }
    batch.clear();
    return true;
}
// Bench supplies independent receiving buffers, even for aliased output ports.
int see(int n) { return net[n]; }
template <class P> bool wait(P p) { while (!p()) if (!step()) return false; return true; }

void power_on() {
    net.assign(nn, 0); pv.assign(4 * cell.size(), 0); ist.assign(cell.size(), 0); touched.assign(cell.size(), 0);
    lastd.assign(cell.size(), -1000000000LL); edge_.assign(cell.size(), -1000000000LL);
    cnt.assign(nn, 0); settled.assign(nn, 0);
    isolate = false; q.clear(); now_ = 0; ids = 0; viol = pops = 0; counting = false; batch.clear();
    net[KON1] = 1;
    if (VRST >= 0) net[VRST] = 1;
    auto pull = [&](int i) { for (int k = 0; k < cell[i].n; k++) pv[4 * i + k] = net[cell[i].in[k]]; };
    bool ch = true;
    for (int it = 0; ch && it < 3000; it++) {
        ch = false;
        for (size_t i = 0; i < cell.size(); i++) {
            const Cell &c = cell[i];
            pull(i);
            if (c.type >= DLAT && c.type <= SAFF) continue;
            int v = f(c, &pv[4 * i], net[c.out[0]]);
            if (v != net[c.out[0]]) { net[c.out[0]] = v; ch = true; }
        }
    }
    if (ch) { cerr << "unstable initial state\n"; exit(3); }
    for (size_t i = 0; i < cell.size(); i++) pull(i);
    now_ = 1000; cap_ = CAP;
    if (RSTN >= 0) drive(now_, RSTN, 1);
    if (VRST >= 0) drive(now_ + 400000, VRST, 0);
    while (step()) {}
    // The environment may only start once reset has drained and every acknowledge is low.
    if (!q.empty() || (VACK >= 0 && see(VACK))) { cerr << "reset did not come to rest\n"; exit(3); }
    now_ = max(now_, 1000000LL);
}
u64 rd(const vector<int> &p) { u64 w = 0; for (size_t i = 0; i < p.size(); i++) w |= u64(net[p[i]]) << i; return w; }
void put(ll t, const vector<int> &p, u64 w) { for (size_t i = 0; i < p.size(); i++) drive(t, p[i], w >> i & 1); }
void settle_mark() { for (int n = 0; n < nn; n++) { settled[n] += mark_[n] != net[n]; mark_[n] = net[n]; } }

int slowenv; bool phase;
// With a slow environment the tile comes to rest between steps and settled values are sampled there.
void rest() { if (slowenv) { while (step()) {} settle_mark(); } }
// One operand token to the datapath. Returns false when the tile stops answering.
bool token(u64 a, u64 b) {
    rest();
    ll t = now_, ta = t, tb = t;
    if (slowenv) t = ta = tb = now_ + 30000000;
    else switch (rng() % 4) { case 0: ta += rng() % 40000; break; case 1: tb += rng() % 40000; break; }
    phase = !phase;
    put(ta, A, a); drive(ta, REQA, phase); put(tb, B, b); drive(tb, REQB, phase);
    return wait([&] { return see(ACKA) == phase && see(ACKB) == phase; });
}
int digit_; ll nops[2], shadow_bad;
int shadow[31];                    // software copy of the digits, checked at every serial read
bool vop(int dbl, u64 x) {
    nops[dbl]++;
    int top = shadow[30], c = 0;
    if (dbl) { for (int j = 30; j; j--) shadow[j] = shadow[j - 1]; shadow[0] = top; }
    else {
        for (int j = 0; j < 31; j++) { int v = shadow[j] + int(x >> j & 1); shadow[j] = v % 2 + c; c = v / 2; }
        shadow[0] += c;
    }
    if (dbl) drive(now_, DBL, 1); else for (int j = 0; j < 31; j++) drive(now_, (x >> j & 1) ? X1[j] : X0[j], 1);
    if (!wait([&] { return see(VACK) && (!dbl || see(R0) || see(R1) || see(R2)); })) return false;
    if (dbl) {
        if (see(R0) + see(R1) + see(R2) != 1) return false;
        digit_ = see(R1) + 2 * see(R2);
        shadow_bad += digit_ != top;
        drive(now_, DBL, 0);
    } else for (int j = 0; j < 31; j++) drive(now_, (x >> j & 1) ? X1[j] : X0[j], 0);
    return wait([&] { return !see(VACK) && !see(R0) && !see(R1) && !see(R2); });
}
u64 dot(u64 a, u64 b) { u64 s = 0; for (int k = 0; k < 8; k++) s += (a >> 8 * k & 255) * (b >> 8 * k & 255); return s; }

void make(int n, int T, int w, u64 seed, int pz, int pl, int lo) {
    // pz: per mille of all-zero operand words, pl: per mille of zero bytes, lo: smallest nonzero byte
    mt19937_64 g(seed);
    bt = Batch(); bt.n = n; bt.T = T; bt.w = w;
    auto byte = [&] { return int(g() % 1000) < pl ? 0 : lo + g() % (256 - lo); };
    for (int t = 0; t < T; t++) {
        u64 v = 0; bool z = int(g() % 1000) < pz;
        for (int k = 0; k < 8; k++) v |= u64(z ? 0 : byte()) << 8 * k;
        bt.b.push_back(v);
    }
    bt.u.assign(8 * T, 0);
    for (int i = 0; i < n; i++) {
        vector<u64> row; u64 y = 0;
        for (int t = 0; t < T; t++) { u64 v = 0; for (int k = 0; k < 8; k++) v |= u64(g() % 256) << 8 * k; row.push_back(v); y += dot(v, bt.b[t]); }
        vector<int> pos(31); for (int j = 0; j < 31; j++) pos[j] = j;
        shuffle(pos.begin(), pos.end(), g); pos.resize(w);
        for (int t = 0; t < T; t++) for (int k = 0; k < 8; k++) for (int e : pos) bt.u[8 * t + k] = (bt.u[8 * t + k] + ((row[t] >> 8 * k & 255) << e)) % M31;
        bt.a.push_back(row); bt.gold.push_back(y); bt.r.push_back(pos);
    }
}
void hashrow() {
    int n = bt.n, T = bt.T; bt.u.assign(8 * T, 0); bt.gold.assign(n, 0);
    for (int i = 0; i < n; i++) for (int t = 0; t < T; t++) {
        bt.gold[i] += dot(bt.a[i][t], bt.b[t]);
        for (int k = 0; k < 8; k++) for (int e : bt.r[i]) bt.u[8 * t + k] = (bt.u[8 * t + k] + ((bt.a[i][t] >> 8 * k & 255) << e)) % M31;
    }
}
int xbit(int k, int e) { return bt.b[k / 8] >> (8 * (k % 8) + e) & 1; }

// Runs one batch. what: bit 0 datapath, bit 1 verifier, bit 2 recompute on rejection, bit 3 use golden rows
// as claims, bit 4 corrupt claims, bit 5 explicit claims, bit 6 exact row check.
void run(int what, u64 seed, int senv) {
    rng.seed(seed); slowenv = senv; phase = false; nops[0] = nops[1] = shadow_bad = 0; fill(shadow, shadow + 31, 1);
    power_on();
    cap_ = pops + CAP;
    fill(cnt.begin(), cnt.end(), 0); fill(settled.begin(), settled.end(), 0); mark_ = net; counting = true; viol = 0;
    int n = bt.n; vector<u64> y(n, 0); bool hang = false; ll t0 = now_, tp = 0, tv = 0, tl = 0; int wrong = 0;
    if (what & 1) {
        u64 run20 = 0;
        for (int i = 0; i < n && !hang; i++) {
            for (int t = 0; t < bt.T && !hang; t++) hang = !token(bt.a[i][t], bt.b[t]);
            if (hang) break;
            rest();
            if (kind_ == 0) {
                drive(now_, REQF, 1);
                if (!wait([&] { return see(ACKF) == 1; })) { hang = true; break; }
                rest();
                drive(now_, GO, 1);
                if (!wait([&] { for (int j = 0; j < 31; j++) if (!see(YT[j]) && !see(YF[j])) return false; return true; })) { hang = true; break; }
                for (int j = 0; j < 31; j++) y[i] |= u64(see(YT[j])) << j;
                drive(now_, GO, 0); drive(now_, REQF, 0);
                if (!wait([&] { if (see(ACKF)) return false; for (int j = 0; j < 31; j++) if (see(YT[j]) || see(YF[j])) return false; return true; })) { hang = true; break; }
                rest();
                wrong += y[i] != bt.gold[i];
            } else { run20 = (run20 + bt.gold[i]) & 0xFFFFF; y[i] = rd(Y); wrong += y[i] != run20; }
        }
        tp = now_ - t0;
    } else if (what & 32) {
        y=claims;
        if (int(y.size())!=n) exit(2);
        for (int i=0;i<n;++i) wrong += y[i]!=bt.gold[i];
    } else if (what & 8) {
        y = bt.gold;
        if (what & 16) for (int i = 0, k = 1 + rng() % n; i < k; i++) { int j = rng() % n; y[j] = (rng() & 1) ? (y[j] ^ (1ULL << rng() % 31)) % M31 : rng() % M31; }
        for (int i = 0; i < n; i++) wrong += y[i] != bt.gold[i];
    }
    int verdict = -1, broken = 0, algebra = -1; int lifewrong = 0, life = 0;
    // A trusted supervisor abandons a nonresponding producer. Do not
    // charge arbitrary continued oscillation of an isolated producer to recovery.
    isolate = hang;
    bool canonical = all_of(y.begin(), y.end(), [](u64 v){return v < M31;});
    if ((what & 2) && !hang && (what & 64)) {
        // Exact mode: a separate residue for every row. No gold value in the decision.
        t0=now_;
        cap_=pops+CAP;
        bool ok=true;
        verdict=canonical;
        for (int i=0; i<n && ok && verdict; ++i) {
            for (int e=7; e>=0 && ok; --e) {
                if (e<7) ok=vop(1,0);
                for (int k=0;k<8*bt.T && ok;++k)
                    if (xbit(k,e)) ok=vop(0, bt.a[i][k/8] >> (8*(k%8)) & 255);
            }
            if (ok) ok=vop(0,M31 ^ y[i]);
            for (int j=0;j<31 && ok;++j) { ok=vop(1,0); verdict &= digit_==1; }
        }
        if (!ok) { broken=1; verdict=-1; }
        algebra=wrong==0;
        tv=now_-t0;
    } else if ((what & 2) && !hang) {
        t0 = now_;
        cap_ = pops + CAP;
        bool ok = true;
        for (int e = 30; e >= 0 && ok; e--) {
            if (e < 30) ok = vop(1, 0);
            for (int i = 0; i < n && ok; i++) for (int p : bt.r[i]) if (p == e && ok) ok = vop(0, M31 ^ y[i]);
            if (e < 8) for (int k = 0; k < 8 * bt.T && ok; k++) if (xbit(k, e)) ok = vop(0, bt.u[k]);
        }
        verdict = canonical;
        for (int j = 0; j < 31 && ok; j++) { ok = vop(1, 0); verdict &= digit_ == 1; }
        if (!ok) { broken = 1; verdict = -1; }
        u64 s = 0;
        for (int i = 0; i < n; i++) for (int p : bt.r[i]) s = (s + (((bt.gold[i] + M31 - y[i]) % M31) << p) % M31) % M31;
        algebra = canonical && s == 0;
        tv = now_ - t0;
    }
    if ((what & 4) && (hang || verdict == 0)) {
        life = 1; t0 = now_;
        // Restart the verifier, then compute every row on it. The datapath is ignored from here on.
        // Reset is one more four-phase operation: every slice answers it through the join.
        cap_ = pops + CAP;
        drive(now_, VRST, 1); bool up = wait([&] { return see(VACK) == 1; });
        drive(now_, VRST, 0); up = up && wait([&] { return see(VACK) == 0; });
        fill(shadow, shadow + 31, 1);
        bool ok = up;
        for (int i = 0; i < n && ok; i++) {
            for (int e = 7; e >= 0 && ok; e--) {
                if (e < 7) ok = vop(1, 0);
                for (int k = 0; k < 8 * bt.T && ok; k++) if (xbit(k, e)) ok = vop(0, bt.a[i][k / 8] >> 8 * (k % 8) & 255);
            }
            for (int j = 0; j < 31 && ok; j++) ok = vop(0, 0);
            u64 v = 0;
            for (int j = 0; j < 31 && ok; j++) { ok = vop(1, 0) && digit_ < 2; v = 2 * v + digit_; }
            v %= M31;  // canonical output, including a row of zeros
            if (ok) ok = vop(0, M31 ^ v);
            lifewrong += !ok || v != bt.gold[i];
        }
        if (!ok) broken = 1;
        tl = now_ - t0;
    }
    if (slowenv && !hang && !broken) rest();
    counting = false;
    cout << hang << " " << wrong << " " << verdict << " " << algebra << " " << broken << " " << life << " " << lifewrong << " "
         << viol << " " << tp << " " << tv << " " << tl << " " << nops[0] << " " << nops[1] << " " << pops << " " << shadow_bad << "\n";
}
// Clocked tile at a fixed period. Row results are read one cycle after the last operand is retired.
void clocked(ll period) {
    phase = false; power_on(); cap_ = pops + CAP;
    fill(cnt.begin(), cnt.end(), 0); fill(settled.begin(), settled.end(), 0); mark_ = net; counting = true; viol = 0;
    ll at = max(now_, 2000000LL); u64 want = 0; int wrong = 0;
    auto cycle = [&](u64 a, u64 b) {
        put(at + 8000, A, a); put(at + 8000, B, b);
        drive(at + period / 2, CLK, 0); drive(at + period, CLK, 1);
        while (!q.empty() && ll(q.top().key >> 27) < at + period) if (!step()) break;
        settle_mark();
        at += period;
    };
    for (int i = 0; i < bt.n; i++) {
        for (int t = 0; t < bt.T; t++) cycle(bt.a[i][t], bt.b[t]);
        cycle(0, 0); cycle(0, 0);
        want = (want + bt.gold[i]) & 0xFFFFF; wrong += rd(Y) != want;
    }
    counting = false;
    cout << (pops > cap_) << " " << wrong << " -1 -1 0 0 0 " << viol << " " << (ll)bt.n * (bt.T + 2) * period << " 0 0 0 0 " << pops << " 0\n";
}

// One-of-four reference. Drive each token only from done and the observed
// result/spacer. Independent branch delays can strand an unacknowledged input.
void dual() {
    power_on(); cap_=pops+CAP; counting=true;
    auto code=[](unsigned x,int n) {
        u64 v=0;
        for(int j=0; j<n; ++j) v |= 1ULL << (4*j+((x>>(2*j))&3));
        return v;
    };
    int wrong=0; bool hang=false; unsigned acc=0; ll start=now_;
    for (int i=0;i<bt.n && !hang;i++) for(int t=0;t<bt.T && !hang;t++)
      for (int k=0;k<8 && !hang;k++) {
        unsigned a=(bt.a[i][t]>>(8*k))&255, b=(bt.b[t]>>(8*k))&255;
        put(now_,A,code(a,4)); put(now_,B,code(b,4)); put(now_,ACCIN,code(acc,8));
        acc=(acc+a*b)&65535;
        hang=!wait([&]{
            if (!see(ACKF)) return false;
            u64 y=rd(Y);
            for (int j=0;j<8;j++) if (!(y>>(4*j)&15)) return false;
            return true;
        });
        if(hang) break;
        wrong+=rd(Y)!=code(acc,8);
        put(now_,A,0); put(now_,B,0); put(now_,ACCIN,0);
        hang=!wait([&]{return !see(ACKF) && !rd(Y);});
    }
    counting=false;
    cout<<hang<<" "<<wrong<<" -1 -1 0 0 0 0 "<<now_-start<<" 0 0 0 0 "<<pops<<" 0\n";
}

int main() {
    ios::sync_with_stdio(false);
    auto one = [] { int x; if (!(cin >> x)) exit(2); return x; };
    auto vec = [&] { vector<int> v(one()); for (int &x : v) x = one(); return v; };
    kind_ = one(); nn = one(); KON0 = one(); KON1 = one();
    cell.resize(one());
    for (Cell &c : cell) { c.type = one(); c.n = one(); for (int k = 0; k < c.n; k++) c.in[k] = one(); c.m = one(); for (int k = 0; k < c.m; k++) c.out[k] = one(); }
    arc.resize(one()); fan.resize(nn);
    for (size_t i = 0; i < arc.size(); i++) { Arc &a = arc[i]; a.net = one(); a.scope = one(); int k = one(); while (k--) { int c = one(), p = one(); a.pins.push_back({c, p}); } fan[a.net].push_back(i); }
    A = vec(); B = vec(); Y = vec(); YT = vec(); YF = vec(); X0 = vec(); X1 = vec(); ACCIN = vec();
    for (int *p : {&RSTN, &REQA, &REQB, &ACKA, &ACKB, &REQF, &ACKF, &GO, &VRST, &DBL, &VACK, &R0, &R1, &R2, &CLK}) *p = one();
    d.assign(arc.size(), 1000);
    string c;
    array<ll,1001> loggrid;
    for (int j=0;j<=1000;++j) loggrid[j]=llround(1000*pow(100.0,j/1000.0));
    if (loggrid[0]!=1000 || loggrid[1000]!=100000) return 2;

    while (cin >> c) {
        if (c == "B") { int n, T, w, pz, pl, lo; u64 s; cin >> n >> T >> w >> s >> pz >> pl >> lo; make(n, T, w, s, pz, pl, lo); }
        else if (c == "S") {                                                                                 // explicit batch
            bt = Batch(); cin >> bt.n >> bt.T >> bt.w; bt.b.resize(bt.T); for (u64 &x : bt.b) cin >> x;
            bt.a.assign(bt.n, vector<u64>(bt.T)); for (auto &r : bt.a) for (u64 &x : r) cin >> x;
            bt.r.assign(bt.n, vector<int>(bt.w)); for (auto &r : bt.r) for (int &x : r) cin >> x;
            hashrow();
        } else if (c == "U") { fill(d.begin(), d.end(), 1000); }
        else if (c == "A") { int a; ll x; cin >> a >> x; d[a] = x; }                       // one arc
        else if (c == "J") { u64 s; ll sc, mis; cin >> s >> sc >> mis; mt19937_64 g(s); for (ll &x : d) x = sc * (1000 - mis + ll(g() % (2 * mis + 1))) / 1000; }
        else if (c == "H") {                                                                                 // share of arcs at 100x
            u64 s; int ppm, scope; cin >> s >> ppm >> scope; mt19937_64 g(s);
            for (size_t i = 0; i < d.size(); i++) d[i] = (scope >> arc[i].scope & 1) && int(g() % 1000000) < ppm ? 100000 : 1000;
        } else if (c == "L") {                                                                               // log-uniform 1x..100x
            u64 s; int scope; cin >> s >> scope; mt19937_64 g(s);
            for (size_t i=0;i<d.size();++i) { ll x=loggrid[g()%1001]; d[i]=(scope>>arc[i].scope&1)?x:1000; }
        } else if (c == "G") {
            // Independent 128x gate and wire delays. One shared driver
            // delay per output, then a distinct branch delay per receiving leaf.
            u64 seed; cin >> seed; mt19937_64 g(seed);
            auto delay=[&](){return g()%2 ? 500LL : 64000LL;};
            vector<ll> common(nn,0);
            for (auto &z:cell) { ll x=delay(); for (int j=0;j<z.m;++j) common[z.out[j]]=x; }
            for(size_t i=0;i<d.size();++i) d[i]=common[arc[i].net]+delay();
        } else if (c == "Y") { claims.resize(bt.n); for(auto &x:claims) cin>>x; }
        else if (c == "D") dual();
        else if (c == "R") { if(bt.T<1 || bt.T>4128) return 2; int w, e; u64 s; cin >> w >> s >> e; run(w, s, e); }
        else if (c == "C") { ll p; cin >> p; clocked(p); }
        else if (c == "Q") cin >> CAP;
        else if (c == "K") { int i, t; cin >> i >> t; int old = cell[i].type; cell[i].type = t; cout << old << "\n"; }
        else if (!cin) return 2;
        else if (c == "N") for (auto *v : {&cnt, &settled}) { for (int i = 0; i < nn; i++) cout << (*v)[i] << (i + 1 < nn ? " " : "\n"); }
        else return 2;
    }
}
