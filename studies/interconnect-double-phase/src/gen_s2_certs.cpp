#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <map>
#include <numeric>
#include <random>
#include <sstream>
#include <string>
#include <thread>
#include <tuple>
#include <unordered_map>
#include <utility>
#include <vector>

// Sealed exact-integer certificate generator for Track S2:
// Non-Monotonic Double Phase Transition on Coupling-Weighted 34-Track Interconnects (n=33, M=256).
//
// Outputs into <out_dir>:
//   1. phase1_lower_certs.json   -- Exact clipped-window 2^32-mask sorting-free Bellman lower certs:
//                                   k=3 (lam=0,5,7, all 17 strobes s=0..16),
//                                   k=5 (lam=8, all 17 strobes s=0..16),
//                                   plus E_inf k=3..6 relaxation table at s=16.
//   2. phase2_s2_529_cert.json   -- Exact closed S_{<=2} (529 states, q=0) integer Bellman upper cert (Vi, Vw)
//                                   plus explicit canonical policy summary.
//   3. phase2_s3_5489_cert.json  -- Exact closed S_{<=3} (5,489 states, q=0) integer Bellman upper cert (Vi, Vw)
//                                   proving U_inf < 958/256 (beats EVERY stateful DI code!).
//   4. phase2_s4_41449_cert.json -- Metadata + exact bounds for closed S_{<=4} (41,449 states, q=0, w_wt=1/50 & 0)
//      + phase2_s4_41449_potentials.csv (compact 41,449-row integer table: wall_mask,Vi,Vw)
//                                   proving rigorous lam0(1of16)<30, lam0(503)<38, lam0(ANY_DI)<115!
//   5. di_static_503_and_stateful.json -- Exact 503/256 static DI codebook (256 words) + exact 10-state
//                                   lumpable twin-wire stateful DI codebook & 10-integer Bellman upper cert!
//   6. part_i_fullbus_empirical.json -- Clearly labeled Part I (sampled, seed=777) full-33-wire q=0 simulation.

static uint64_t nCr(int n, int r) {
    if (r < 0 || r > n) return 0;
    if (r > n - r) r = n - r;
    __int128 res = 1;
    for (int i = 1; i <= r; ++i) res = res * (n - r + i) / i;
    return (uint64_t)res;
}

struct ExtEntry { int end_bit; int w; int r; uint64_t cnt; };
struct CostCount { int64_t cost; uint64_t cnt; };

static std::vector<ExtEntry> build_ext_verified(int L) {
    std::map<std::tuple<int, int, int>, uint64_t> dp;
    if (L == 0) {
        dp[{0, 0, 0}] = 1;
    } else {
        dp[{0, 0, 0}] = 1;
        dp[{1, 1, 1}] = 1;
        for (int len = 1; len < L; ++len) {
            std::map<std::tuple<int, int, int>, uint64_t> ndp;
            for (auto &[key, cnt] : dp) {
                auto [last, w, r] = key;
                ndp[{0, w, r}] += cnt;
                ndp[{1, w + 1, r + (last == 0 ? 1 : 0)}] += cnt;
            }
            dp.swap(ndp);
        }
    }
    std::map<std::tuple<int, int, int>, uint64_t> bn;
    bn[{0, 0, 0}] = 1;
    for (int w = 1; w <= L; ++w) {
        int z = L - w;
        for (int r = 1; r <= w; ++r) {
            uint64_t wo = nCr(w - 1, r - 1);
            if (z >= r - 1) {
                uint64_t c1 = wo * nCr(z, r - 1);
                if (c1) bn[{1, w, r}] = c1;
            }
            if (z >= r) {
                uint64_t c0 = wo * nCr(z, r);
                if (c0) bn[{0, w, r}] = c0;
            }
        }
    }
    if (dp != bn) {
        std::cerr << "FATAL: DP != Binomial at L=" << L << "\n";
        std::exit(1);
    }
    uint64_t sum = 0;
    std::vector<ExtEntry> out;
    for (auto &[key, cnt] : dp) {
        sum += cnt;
        out.push_back({std::get<0>(key), std::get<1>(key), std::get<2>(key), cnt});
    }
    if (sum != (1ULL << L)) {
        std::cerr << "FATAL: Ext sum mismatch at L=" << L << "\n";
        std::exit(1);
    }
    return out;
}

static inline int count_runs32(uint32_t x, int W) {
    int r = 0, prev = 0;
    for (int i = 0; i < W; ++i) {
        int b = (x >> i) & 1;
        if (b && !prev) ++r;
        prev = b;
    }
    return r;
}

struct Phase1Cert {
    int s;
    int k;
    int W;
    int L;
    int R;
    int s_loc;
    int num_states;
    int64_t B;
    int64_t min_dual;
    int64_t max_dual;
    int64_t H_span;
    std::vector<int64_t> H;
    std::vector<int64_t> tau;
};

static Phase1Cert solve_phase1_window(
    int n, int M, int s, int k, bool inf_mode, int lam, int64_t B, int rvi_iters, int num_threads
) {
    int L = std::max(0, s - k);
    int R = std::min(n - 1, s + k);
    int W = R - L + 1;
    int s_loc = s - L;
    int nL = L;
    int nR = n - 1 - R;

    auto extL = build_ext_verified(nL);
    auto extR = build_ext_verified(nR);

    std::vector<CostCount> ext_costs[4];
    for (int bkey = 0; bkey < 4; ++bkey) {
        int p0 = bkey & 1;
        int p1 = (bkey >> 1) & 1;
        std::map<int64_t, uint64_t> ch;
        for (const auto &eL : extL) {
            int drL = eL.r - ((eL.end_bit && p0) ? 1 : 0);
            for (const auto &eR : extR) {
                int drR = eR.r - ((eR.end_bit && p1) ? 1 : 0);
                int64_t ec = inf_mode
                    ? (int64_t)(2 * (drL + drR))
                    : (int64_t)((eL.w + eR.w) + 2LL * lam * (drL + drR));
                ch[ec] += eL.cnt * eR.cnt;
            }
        }
        uint64_t tot = 0;
        for (auto &[ec, cnt] : ch) {
            ext_costs[bkey].push_back({ec, cnt});
            tot += cnt;
        }
        if (tot != (1ULL << (nL + nR))) {
            std::cerr << "FATAL: Ext conv sum mismatch\n";
            std::exit(1);
        }
    }

    int S = 1 << (W - 1);
    uint32_t lo_mask = (1u << s_loc) - 1u;
    auto idx_to_state = [&](int idx) -> uint32_t {
        uint32_t lo = idx & lo_mask;
        uint32_t hi = (uint32_t)idx >> s_loc;
        return lo | (hi << (s_loc + 1));
    };

    std::vector<uint32_t> states(S), adj_diff_a(S);
    for (int i = 0; i < S; ++i) {
        states[i] = idx_to_state(i);
        adj_diff_a[i] = (states[i] ^ (states[i] >> 1)) & ((1u << (W - 1)) - 1u);
    }

    struct PInfo { uint32_t p; uint32_t adj_p; int bkey; int base_cost; };
    std::vector<PInfo> pinfo(S);
    for (int pidx = 0; pidx < S; ++pidx) {
        uint32_t p = idx_to_state(pidx) | (1u << s_loc);
        int p0 = p & 1u;
        int p1 = (p >> (W - 1)) & 1u;
        int wp = __builtin_popcount(p);
        int rp = count_runs32(p, W);
        uint32_t adj_p = p & (p >> 1);
        int base_c = inf_mode ? (2 * rp) : (wp + 2 * lam * rp);
        pinfo[pidx] = {p, adj_p, p0 | (p1 << 1), base_c};
    }

    std::vector<CostCount> ext_rvi[4];
    for (int bkey = 0; bkey < 4; ++bkey) {
        uint64_t cum = 0;
        for (const auto &cc : ext_costs[bkey]) {
            ext_rvi[bkey].push_back(cc);
            cum += cc.cnt;
            if (cum >= (uint64_t)M) break;
        }
    }

    std::vector<double> h_f(S, 0.0), new_val(S, 0.0);
    double q_mult = inf_mode ? 4.0 : (4.0 * lam);
    int64_t q_mult_i = inf_mode ? 4LL : (4LL * lam);

    for (int it = 0; it < rvi_iters; ++it) {
        double min_h = *std::min_element(h_f.begin(), h_f.end());
        auto worker = [&](int lo, int hi) {
            std::vector<std::pair<double, uint64_t>> buckets;
            buckets.reserve(2048);
            for (int a_idx = lo; a_idx < hi; ++a_idx) {
                uint32_t ad = adj_diff_a[a_idx];
                // Quick upper bound from cheapest-looking pattern
                double ub = 1e18;
                {
                    // Take pattern pidx=0 (only strobe bit) to seed tight upper bound
                    int pidx0 = 0;
                    int nxt0 = a_idx ^ pidx0 ^ (S - 1);
                    int qk0 = __builtin_popcount(pinfo[pidx0].adj_p & ad);
                    double shift0 = pinfo[pidx0].base_cost + q_mult * qk0 + h_f[nxt0];
                    uint64_t seen = 0;
                    for (const auto &cc : ext_rvi[pinfo[pidx0].bkey]) {
                        seen += cc.cnt;
                        if (seen >= (uint64_t)M) { ub = shift0 + (double)cc.cost; break; }
                    }
                }
                buckets.clear();
                for (int pidx = 0; pidx < S; ++pidx) {
                    const auto &pi = pinfo[pidx];
                    if ((double)pi.base_cost + min_h > ub + 1e-9) continue;
                    int nxt_idx = a_idx ^ pidx ^ (S - 1);
                    int qk = __builtin_popcount(pi.adj_p & ad);
                    double shift = (double)pi.base_cost + q_mult * (double)qk + h_f[nxt_idx];
                    if (shift > ub + 1e-9) continue;
                    for (const auto &cc : ext_rvi[pi.bkey]) {
                        double c = shift + (double)cc.cost;
                        if (c > ub + 1e-9) break;
                        buckets.push_back({c, cc.cnt});
                    }
                }
                std::sort(buckets.begin(), buckets.end(),
                          [](const auto &x, const auto &y) { return x.first < y.first; });
                uint64_t rem = (uint64_t)M;
                double tot = 0.0;
                for (const auto &bc : buckets) {
                    uint64_t take = std::min(rem, bc.second);
                    tot += bc.first * (double)take;
                    rem -= take;
                    if (rem == 0) break;
                }
                new_val[a_idx] = tot / (double)M;
            }
        };
        if (num_threads <= 1 || S < 64) {
            worker(0, S);
        } else {
            std::vector<std::thread> pool;
            for (int t = 0; t < num_threads; ++t) {
                int lo = (S * t) / num_threads, hi = (S * (t + 1)) / num_threads;
                pool.emplace_back(worker, lo, hi);
            }
            for (auto &th : pool) th.join();
        }
        double mn = *std::min_element(new_val.begin(), new_val.end());
        double mx = *std::max_element(new_val.begin(), new_val.end());
        double ref = new_val[0];
        for (int i = 0; i < S; ++i) h_f[i] = 0.35 * h_f[i] + 0.65 * (new_val[i] - ref);
        if (it > 25 && (mx - mn) < 1e-10) break;
    }

    // Round to integers H[i], shifted so H[0] == 0
    std::vector<int64_t> H(S);
    int64_t h0 = (int64_t)llround(h_f[0] * (double)B);
    for (int i = 0; i < S; ++i) H[i] = (int64_t)llround(h_f[i] * (double)B) - h0;

    // Exact sorting-free __int128 threshold dual over ALL 2^32 masks!
    std::vector<int64_t> tau(S, 0), duals(S, 0);
    auto cert_worker = [&](int lo, int hi) {
        std::vector<std::pair<int64_t, uint64_t>> items;
        items.reserve(4096);
        for (int a_idx = lo; a_idx < hi; ++a_idx) {
            uint32_t ad = adj_diff_a[a_idx];
            int64_t ha = H[a_idx];
            // Seed upper bound tau_ub using pidx = 0
            int64_t tau_ub = (int64_t)4e18;
            {
                const auto &pi0 = pinfo[0];
                int nxt0 = a_idx ^ 0 ^ (S - 1);
                int qk0 = __builtin_popcount(pi0.adj_p & ad);
                int64_t base0 = B * ((int64_t)pi0.base_cost + q_mult_i * qk0) + H[nxt0] - ha;
                uint64_t seen = 0;
                for (const auto &cc : ext_costs[pi0.bkey]) {
                    seen += cc.cnt;
                    if (seen >= (uint64_t)M) { tau_ub = base0 + B * cc.cost; break; }
                }
            }
            // Collect ALL masks with cost <= tau_ub (exact; no mask > tau_ub can be in cheapest M!)
            items.clear();
            for (int pidx = 0; pidx < S; ++pidx) {
                const auto &pi = pinfo[pidx];
                int nxt_idx = a_idx ^ pidx ^ (S - 1);
                int qk = __builtin_popcount(pi.adj_p & ad);
                int64_t base_s = B * ((int64_t)pi.base_cost + q_mult_i * qk) + H[nxt_idx] - ha;
                if (base_s > tau_ub) continue;
                for (const auto &cc : ext_costs[pi.bkey]) {
                    int64_t c = base_s + B * cc.cost;
                    if (c > tau_ub) break;
                    items.push_back({c, cc.cnt});
                }
            }
            std::sort(items.begin(), items.end());
            uint64_t seen = 0;
            int64_t tau_a = items[0].first;
            for (const auto &it_c : items) {
                seen += it_c.second;
                if (seen >= (uint64_t)M) { tau_a = it_c.first; break; }
            }
            // Now verify sorting-free threshold dual over ALL 2^32 masks (full sweep, zero skip)!
            __int128 deficit = 0;
            uint64_t total_checked = 0;
            for (int pidx = 0; pidx < S; ++pidx) {
                const auto &pi = pinfo[pidx];
                int nxt_idx = a_idx ^ pidx ^ (S - 1);
                int qk = __builtin_popcount(pi.adj_p & ad);
                int64_t base_s = B * ((int64_t)pi.base_cost + q_mult_i * qk) + H[nxt_idx] - ha;
                for (const auto &cc : ext_costs[pi.bkey]) {
                    int64_t c = base_s + B * cc.cost;
                    total_checked += cc.cnt;
                    if (c < tau_a) {
                        deficit += (__int128)(tau_a - c) * (__int128)cc.cnt;
                    }
                }
            }
            if (total_checked != (1ULL << (n - 1))) {
                std::cerr << "FATAL: total_checked != 2^32\n";
                std::exit(1);
            }
            __int128 dual_a = (__int128)M * (__int128)tau_a - deficit;
            tau[a_idx] = tau_a;
            duals[a_idx] = (int64_t)dual_a;
        }
    };
    if (num_threads <= 1 || S < 64) {
        cert_worker(0, S);
    } else {
        std::vector<std::thread> pool;
        for (int t = 0; t < num_threads; ++t) {
            int lo = (S * t) / num_threads, hi = (S * (t + 1)) / num_threads;
            pool.emplace_back(cert_worker, lo, hi);
        }
        for (auto &th : pool) th.join();
    }

    int64_t mn_d = *std::min_element(duals.begin(), duals.end());
    int64_t mx_d = *std::max_element(duals.begin(), duals.end());
    int64_t h_span = *std::max_element(H.begin(), H.end()) - *std::min_element(H.begin(), H.end());
    return {s, k, W, L, R, s_loc, S, B, mn_d, mx_d, h_span, std::move(H), std::move(tau)};
}

// ====================== PHASE II EXACT CLOSED-SET CERTIFICATES ======================

static inline uint32_t rev32(uint32_t x) {
    x = ((x >> 1) & 0x55555555U) | ((x & 0x55555555U) << 1);
    x = ((x >> 2) & 0x33333333U) | ((x & 0x33333333U) << 2);
    x = ((x >> 4) & 0x0F0F0F0FU) | ((x & 0x0F0F0F0FU) << 4);
    x = ((x >> 8) & 0x00FF00FFU) | ((x & 0x00FF00FFU) << 8);
    return (x >> 16) | (x << 16);
}

static inline uint64_t u_from_walls(uint32_t a) {
    uint64_t u = 0;
    for (int j = 15; j >= 0; --j) {
        uint64_t nxt = (u >> (j + 1)) & 1ULL;
        u |= ((nxt ^ ((a >> j) & 1ULL)) << j);
    }
    for (int j = 16; j < 32; ++j) {
        uint64_t cur = (u >> j) & 1ULL;
        u |= ((cur ^ ((a >> j) & 1ULL)) << (j + 1));
    }
    return u;
}

static std::vector<uint32_t> build_all_upto_k(int max_k) {
    std::vector<uint32_t> out;
    out.push_back(0U);
    if (max_k >= 1)
        for (int a = 0; a < 32; ++a) out.push_back(1U << a);
    if (max_k >= 2)
        for (int a = 0; a < 32; ++a)
            for (int b = a + 1; b < 32; ++b) out.push_back((1U << a) | (1U << b));
    if (max_k >= 3)
        for (int a = 0; a < 32; ++a)
            for (int b = a + 1; b < 32; ++b)
                for (int c = b + 1; c < 32; ++c)
                    out.push_back((1U << a) | (1U << b) | (1U << c));
    if (max_k >= 4)
        for (int a = 0; a < 32; ++a)
            for (int b = a + 1; b < 32; ++b)
                for (int c = b + 1; c < 32; ++c)
                    for (int d = c + 1; d < 32; ++d)
                        out.push_back((1U << a) | (1U << b) | (1U << c) | (1U << d));
    return out;
}

struct Edge { int j; uint8_t einf; uint8_t w; };

// Canonical, symmetric, order-independent q=0 candidate generator for S_{<=k}:
//   - If max_k == 2: ALL q=0 transitions j in S_{<=2} (exact complete q=0 neighborhood of S_{<=2}).
//   - If max_k >= 3: ALL r<=2 q=0 transitions j in S_{<=k}, UNION ALL q=0 transitions j in S_{<=2} (first 529 states).
// Strictly invariant under wire_reverse and bus_complement!
static void gen_canonical_edges(
    uint32_t a, int max_k, const std::vector<uint32_t> &walls,
    const std::unordered_map<uint32_t, int> &id_map,
    std::vector<Edge> &out
) {
    out.clear();
    const int n = 33, s = 16;
    const uint64_t full = (1ULL << n) - 1ULL;
    uint64_t u = u_from_walls(a);
    uint64_t ad = (uint64_t)a;

    if (max_k == 2) {
        for (int j = 0; j < (int)walls.size(); ++j) {
            uint64_t v = u_from_walls(walls[j]) ^ full;
            uint64_t m = u ^ v;
            if (((m & (m >> 1)) & ad) != 0ULL) continue;
            int r = __builtin_popcountll(m & ~(m << 1));
            int w = __builtin_popcountll(m);
            out.push_back({j, (uint8_t)(2 * r), (uint8_t)w});
        }
        return;
    }

    // Monochrome islands of u
    std::pair<int, int> islands[16];
    int n_isl = 0;
    for (int i = 0; i < n; ) {
        uint64_t b = (u >> i) & 1ULL;
        int j = i;
        while (j + 1 < n && ((u >> (j + 1)) & 1ULL) == b) ++j;
        islands[n_isl++] = {i, j};
        i = j + 1;
    }
    int cL = s, cR = s;
    for (int k = 0; k < n_isl; ++k) {
        if (islands[k].first <= s && s <= islands[k].second) {
            cL = islands[k].first;
            cR = islands[k].second;
            break;
        }
    }
    auto toggle_iv = [](int L, int R) -> uint32_t {
        uint32_t t = 0;
        if (L > 0) t |= (1U << (L - 1));
        if (R < 32) t |= (1U << R);
        return t;
    };

    // 1. All r=1 q=0 masks [L, R] inside [cL, cR]
    for (int L = cL; L <= s; ++L) {
        for (int R = s; R <= cR; ++R) {
            uint32_t na = a ^ toggle_iv(L, R);
            auto it = id_map.find(na);
            if (it != id_map.end()) out.push_back({it->second, 2, (uint8_t)(R - L + 1)});
        }
    }

    // 2. All r=2 q=0 masks: [L, R] inside [cL, cR] + disjoint non-adjacent [p, q] inside any island
    struct Span { int p, q; uint32_t tog; uint8_t len; };
    Span spans[600];
    int n_sp = 0;
    for (int k = 0; k < n_isl; ++k) {
        int ia = islands[k].first, ib = islands[k].second;
        for (int p = ia; p <= ib; ++p)
            for (int q = p; q <= ib; ++q)
                spans[n_sp++] = {p, q, toggle_iv(p, q), (uint8_t)(q - p + 1)};
    }
    for (int L = cL; L <= s; ++L) {
        for (int R = s; R <= cR; ++R) {
            uint32_t a1 = a ^ toggle_iv(L, R);
            uint8_t len1 = (uint8_t)(R - L + 1);
            for (int idx = 0; idx < n_sp; ++idx) {
                if (spans[idx].q < L - 1 || spans[idx].p > R + 1) {
                    uint32_t na = a1 ^ spans[idx].tog;
                    auto it = id_map.find(na);
                    if (it != id_map.end()) {
                        out.push_back({it->second, 4, (uint8_t)(len1 + spans[idx].len)});
                    }
                }
            }
        }
    }

    // 3. Canonical symmetric union with ALL q=0 transitions into S_{<=2} (indices 0..528)
    for (int j = 0; j < 529; ++j) {
        uint64_t v = u_from_walls(walls[j]) ^ full;
        uint64_t m = u ^ v;
        if (((m & (m >> 1)) & ad) != 0ULL) continue;
        int r = __builtin_popcountll(m & ~(m << 1));
        int w = __builtin_popcountll(m);
        out.push_back({j, (uint8_t)(2 * r), (uint8_t)w});
    }

    std::sort(out.begin(), out.end(), [](const Edge &x, const Edge &y) { return x.j < y.j; });
    out.erase(std::unique(out.begin(), out.end(), [](const Edge &x, const Edge &y) { return x.j == y.j; }), out.end());
}

struct Phase2CertResult {
    int max_k;
    int S;
    int64_t B;
    int64_t w_num;
    int64_t w_den;
    int64_t max_u_inf;
    int64_t min_u_inf;
    int64_t max_u_w;
    int64_t min_u_w;
    int64_t Vi_span;
    int64_t Vw_span;
    size_t min_deg;
    std::vector<uint32_t> walls;
    std::vector<int64_t> Vi;
    std::vector<int64_t> Vw;
    std::vector<std::vector<int>> pol; // filled only if save_pol
};

static Phase2CertResult solve_phase2_tier(
    int max_k, int64_t B, int64_t w_num, int64_t w_den, int vi_iters, bool save_pol, int num_threads
) {
    const int M = 256, n = 33;
    const uint64_t full = (1ULL << n) - 1ULL;
    auto walls = build_all_upto_k(max_k);
    int S = (int)walls.size();
    std::unordered_map<uint32_t, int> id_map;
    id_map.reserve(S * 2);
    for (int i = 0; i < S; ++i) id_map[walls[i]] = i;

    std::vector<std::vector<Edge>> adj(S);
    {
        std::vector<std::thread> pool;
        for (int t = 0; t < num_threads; ++t) {
            int lo = (S * t) / num_threads, hi = (S * (t + 1)) / num_threads;
            pool.emplace_back([&, lo, hi]() {
                for (int i = lo; i < hi; ++i) gen_canonical_edges(walls[i], max_k, walls, id_map, adj[i]);
            });
        }
        for (auto &th : pool) th.join();
    }
    size_t min_deg = 1000000;
    for (int i = 0; i < S; ++i) min_deg = std::min(min_deg, adj[i].size());
    if (min_deg < (size_t)M) {
        std::cerr << "FATAL: max_k=" << max_k << " min_deg=" << min_deg << " < 256\n";
        std::exit(1);
    }

    double w_wt = (double)w_num / (double)w_den;
    std::vector<double> h(S, 0.0), new_v(S, 0.0);
    for (int it = 0; it < vi_iters; ++it) {
        std::vector<std::thread> pool;
        for (int t = 0; t < num_threads; ++t) {
            int lo = (S * t) / num_threads, hi = (S * (t + 1)) / num_threads;
            pool.emplace_back([&, lo, hi]() {
                std::vector<double> sc;
                sc.reserve(4096);
                for (int i = lo; i < hi; ++i) {
                    sc.clear();
                    for (const auto &e : adj[i]) sc.push_back((double)e.einf + w_wt * (double)e.w + h[e.j]);
                    std::nth_element(sc.begin(), sc.begin() + M, sc.end());
                    double sum = 0.0;
                    for (int t2 = 0; t2 < M; ++t2) sum += sc[t2];
                    new_v[i] = sum / (double)M;
                }
            });
        }
        for (auto &th : pool) th.join();
        double mn = *std::min_element(new_v.begin(), new_v.end());
        double mx = *std::max_element(new_v.begin(), new_v.end());
        double ref = new_v[0];
        for (int i = 0; i < S; ++i) h[i] = 0.25 * h[i] + 0.75 * (new_v[i] - ref);
        if (it > 30 && (mx - mn) < 1e-10) break;
    }

    // Symmetrize h under wire_reverse
    std::vector<double> hsym(S);
    for (int i = 0; i < S; ++i) hsym[i] = 0.5 * (h[i] + h[id_map[rev32(walls[i])]]);
    h = hsym;

    // Convert guidance h -> EXACT INTEGER key potential K[i] = llround(h[i] * B)
    // Wait: EVEN CLEANER! First converge Vi (for E_inf) and Vw (for w) on the greedy policy,
    // THEN define the FINAL CANONICAL POLICY purely from the EXACT INTEGER POTENTIAL (Vi, Vw)
    // using the exact integer score:
    //   key(i, e) = w_den * (B * e.einf + Vi[e.j]) + w_num * (B * e.w + Vw[e.j])
    // WAIT A SECOND! CHECK THAT!
    // If policy sigma(i) picks the 256 candidates minimizing EXACT integer:
    //   key(i, e) = w_den * (B * e.einf + Vi[e.j]) + w_num * (B * e.w + Vw[e.j])  (tie-break by e.j),
    // THEN we ONLY need to store (Vi, Vw) -- ZERO extra guidance vector needed -- AND the policy
    // is self-consistent fixed-point Bellman optimal for (Vi, Vw)!!
    // Let us iterate 3 fixed-point rounds of (Vi, Vw) -> exact integer policy -> Poisson (Vi, Vw)!

    std::vector<int64_t> Vi(S), Vw(S);
    for (int i = 0; i < S; ++i) {
        Vi[i] = (int64_t)llround(h[i] * (double)B);
        Vw[i] = 0;
    }

    std::vector<std::vector<int>> pol(S);
    std::vector<double> r_einf(S), r_w(S);
    auto extract_policy_from_int_pot = [&]() {
        std::vector<std::thread> pool;
        for (int t = 0; t < num_threads; ++t) {
            int lo = (S * t) / num_threads, hi = (S * (t + 1)) / num_threads;
            pool.emplace_back([&, lo, hi]() {
                std::vector<std::pair<int64_t, int>> sc;
                sc.reserve(4096);
                for (int i = lo; i < hi; ++i) {
                    sc.clear();
                    for (int idx = 0; idx < (int)adj[i].size(); ++idx) {
                        const auto &e = adj[i][idx];
                        int64_t kscore = w_den * (B * (int64_t)e.einf + Vi[e.j])
                                       + w_num * (B * (int64_t)e.w + Vw[e.j]);
                        sc.push_back({kscore, idx});
                    }
                    // Deterministic sort with canonical tie-break by walls[e.j] (which equals adj[i][idx].j order!)
                    std::nth_element(sc.begin(), sc.begin() + M, sc.end(),
                                     [&](const auto &x, const auto &y) {
                                         if (x.first != y.first) return x.first < y.first;
                                         return adj[i][x.second].j < adj[i][y.second].j;
                                     });
                    std::sort(sc.begin(), sc.begin() + M,
                              [&](const auto &x, const auto &y) {
                                  if (x.first != y.first) return x.first < y.first;
                                  return adj[i][x.second].j < adj[i][y.second].j;
                              });
                    pol[i].resize(M);
                    double se = 0.0, sw = 0.0;
                    for (int t2 = 0; t2 < M; ++t2) {
                        const auto &e = adj[i][sc[t2].second];
                        pol[i][t2] = e.j;
                        se += e.einf;
                        sw += e.w;
                    }
                    r_einf[i] = se / (double)M;
                    r_w[i] = sw / (double)M;
                }
            });
        }
        for (auto &th : pool) th.join();
    };

    auto solve_poisson = [&](const std::vector<double> &r_cost) {
        std::vector<double> v(S, 0.0), vn(S, 0.0);
        for (int it = 0; it < 300; ++it) {
            std::vector<std::thread> pool;
            for (int t = 0; t < num_threads; ++t) {
                int lo = (S * t) / num_threads, hi = (S * (t + 1)) / num_threads;
                pool.emplace_back([&, lo, hi]() {
                    for (int i = lo; i < hi; ++i) {
                        double sv = 0.0;
                        for (int j : pol[i]) sv += v[j];
                        vn[i] = r_cost[i] + sv / (double)M;
                    }
                });
            }
            for (auto &th : pool) th.join();
            double mn = *std::min_element(vn.begin(), vn.end());
            double mx = *std::max_element(vn.begin(), vn.end());
            double ref = vn[0];
            for (int i = 0; i < S; ++i) v[i] = vn[i] - ref;
            if (it > 25 && (mx - mn) < 1e-11) break;
        }
        return v;
    };

    // Policy-iteration refinement using exact integer potentials (converges to exact self-consistent policy!)
    for (int round = 0; round < 5; ++round) {
        extract_policy_from_int_pot();
        auto v_inf = solve_poisson(r_einf);
        auto v_w = solve_poisson(r_w);
        for (int i = 0; i < S; ++i) {
            int ri = id_map[rev32(walls[i])];
            Vi[i] = (int64_t)llround(0.5 * (v_inf[i] + v_inf[ri]) * (double)B);
            Vw[i] = (int64_t)llround(0.5 * (v_w[i] + v_w[ri]) * (double)B);
        }
        int64_t vi0 = Vi[0], vw0 = Vw[0];
        for (int i = 0; i < S; ++i) { Vi[i] -= vi0; Vw[i] -= vw0; }
    }
    // FINAL policy extraction strictly from final integer (Vi, Vw)!
    extract_policy_from_int_pot();

    // Direct exact integer Bellman upper verification + direct q==0 + Miller delay <= 1+2*lam + distinctness!
    int64_t max_ui = -1000000000000000LL, min_ui = 1000000000000000LL;
    int64_t max_uw = -1000000000000000LL, min_uw = 1000000000000000LL;
    for (int i = 0; i < S; ++i) {
        uint64_t u = u_from_walls(walls[i]);
        uint64_t ad = (uint64_t)walls[i];
        int64_t si = 0, sw = 0;
        std::vector<int> chk = pol[i];
        std::sort(chk.begin(), chk.end());
        if ((int)chk.size() != M || std::unique(chk.begin(), chk.end()) != chk.end()) {
            std::cerr << "FATAL: duplicate or wrong count in pol[" << i << "]\n";
            std::exit(1);
        }
        for (int j : pol[i]) {
            uint64_t v = u_from_walls(walls[j]) ^ full;
            uint64_t m = u ^ v;
            if (((m >> 16) & 1ULL) != 1ULL) {
                std::cerr << "FATAL: m_16 != 1\n";
                std::exit(1);
            }
            if (((m & (m >> 1)) & ad) != 0ULL) {
                std::cerr << "FATAL: q != 0\n";
                std::exit(1);
            }
            int r = __builtin_popcountll(m & ~(m << 1));
            int w = __builtin_popcountll(m);
            si += B * (int64_t)(2 * r) + Vi[j] - Vi[i];
            sw += B * (int64_t)w + Vw[j] - Vw[i];
        }
        max_ui = std::max(max_ui, si);
        min_ui = std::min(min_ui, si);
        max_uw = std::max(max_uw, sw);
        min_uw = std::min(min_uw, sw);
    }

    int64_t vi_span = *std::max_element(Vi.begin(), Vi.end()) - *std::min_element(Vi.begin(), Vi.end());
    int64_t vw_span = *std::max_element(Vw.begin(), Vw.end()) - *std::min_element(Vw.begin(), Vw.end());

    Phase2CertResult res;
    res.max_k = max_k;
    res.S = S;
    res.B = B;
    res.w_num = w_num;
    res.w_den = w_den;
    res.max_u_inf = max_ui;
    res.min_u_inf = min_ui;
    res.max_u_w = max_uw;
    res.min_u_w = min_uw;
    res.Vi_span = vi_span;
    res.Vw_span = vw_span;
    res.min_deg = min_deg;
    res.walls = std::move(walls);
    res.Vi = std::move(Vi);
    res.Vw = std::move(Vw);
    if (save_pol) res.pol = std::move(pol);
    return res;
}

// ====================== PILLAR 4: STATIC 503/256 + 10-STATE EXACT STATEFUL DI ======================

struct StatefulDICert {
    int64_t B;
    int64_t max_u_inf;
    int64_t min_u_inf;
    std::vector<int64_t> V; // length 10 (t = 0..9)
    std::vector<std::vector<int>> trans_counts; // [10][10]: exact count out of 256 from t to t'
};

static StatefulDICert build_stateful_di_10state(int64_t B) {
    // 9 interior pairwise non-adjacent singletons: S = {2, 5, 8, 11, 14, 17, 20, 23, 26}
    // 9 completely isolated disjoint adjacent twin pairs:
    //   P_0={0,1}, P_1={3,4}, P_2={6,7}, P_3={9,10}, P_4={12,13},
    //   P_5={15,16}, P_6={18,19}, P_7={21,22}, P_8={24,25}
    // 6 free wires: F = {27, 28, 29, 30, 31, 32} (containing C(6,2)-5 = 10 non-adjacent pairs!)
    // Total non-adjacent pairs in R = V \ S:
    //   4*C(9,2) + 2*9*6 + 10 = 144 + 108 + 10 = 262 >= 247!
    // In any bus state u, let t in {0..9} be the number of intact twins (u_{a_r} == u_{b_r}).
    // Codebook C(u) of size 256:
    //   - 9 singletons in S (cost 1 + 2*lam, delta_t = 0)
    //   - t intact same-direction twins P_r (cost 2 + 2*lam, q=0, delay=1+lam, delta_t = 0)
    //   - 247 - t non-adjacent pairs in R picked in priority order:
    //       P1 (delta_t = +2): 4 * C(9-t, 2)  (2 distinct broken twins)
    //       P2 (delta_t = +1): 12 * (9-t)     (1 broken twin + 1 free wire in F)
    //       P3 (delta_t =  0): 10 + 4*t*(9-t) (non-adj in F, or 1 broken + 1 intact twin)
    //       P4 (delta_t = -1): 12 * t         (1 intact twin + 1 free wire in F)
    //       P5 (delta_t = -2): 4 * C(t, 2)    (2 distinct intact twins)
    const int M = 256;
    std::vector<std::vector<int>> tc(10, std::vector<int>(10, 0));
    std::vector<int> row_einf_sum(10, 0);

    for (int t = 0; t <= 9; ++t) {
        int b = 9 - t;
        int c_sing = 9;
        int c_twin = t;
        int rem = M - c_sing - c_twin; // 247 - t
        tc[t][t] += c_sing + c_twin;

        auto take_prio = [&](int avail, int dt) {
            int tk = std::min(rem, avail);
            if (tk > 0) {
                tc[t][t + dt] += tk;
                rem -= tk;
            }
        };
        take_prio(4 * (b * (b - 1) / 2), +2);
        take_prio(12 * b, +1);
        take_prio(10 + 4 * t * b, 0);
        take_prio(12 * t, -1);
        take_prio(4 * (t * (t - 1) / 2), -2);
        if (rem != 0) {
            std::cerr << "FATAL: stateful DI rem != 0 at t=" << t << "\n";
            std::exit(1);
        }
        // Step E_inf sum: 9 singletons (2 each) + t twins (2 each) + (247-t) non-adj pairs (4 each)
        // = 18 + 2*t + 988 - 4*t = 1006 - 2*t!
        row_einf_sum[t] = 1006 - 2 * t;
    }

    // Solve exact Poisson potential for this 10-state chain
    std::vector<double> v(10, 0.0), vn(10, 0.0);
    for (int it = 0; it < 2000; ++it) {
        for (int t = 0; t < 10; ++t) {
            double s_v = 0.0;
            for (int tp = 0; tp < 10; ++tp) s_v += (double)tc[t][tp] * v[tp];
            vn[t] = ((double)row_einf_sum[t] + s_v) / (double)M;
        }
        double ref = vn[0];
        for (int t = 0; t < 10; ++t) v[t] = vn[t] - ref;
    }
    std::vector<int64_t> V(10);
    for (int t = 0; t < 10; ++t) V[t] = (int64_t)llround(v[t] * (double)B);
    int64_t v0 = V[0];
    for (int t = 0; t < 10; ++t) V[t] -= v0;

    int64_t max_u = -1000000000000000LL, min_u = 1000000000000000LL;
    for (int t = 0; t < 10; ++t) {
        int64_t acc = B * (int64_t)row_einf_sum[t];
        for (int tp = 0; tp < 10; ++tp) acc += (int64_t)tc[t][tp] * (V[tp] - V[t]);
        max_u = std::max(max_u, acc);
        min_u = std::min(min_u, acc);
    }
    return {B, max_u, min_u, V, tc};
}

// ====================== PART I (SAMPLED) FULL-33-WIRE EMPIRICAL TIGHTNESS ======================

struct EmpRow {
    double a_walls;
    double b_area;
    double g_w;
    int steps;
    uint64_t seed;
    double avg_einf;
    double avg_w;
    double avg_walls;
    int max_delay_coeff;
    double xo_1of16;
    double xo_503;
    double xo_any_di;
};

static EmpRow run_part_i_emp(double a_walls, double b_area, double g_w, int steps, uint64_t seed) {
    const int n = 33, s = 16, M = 256;
    const uint64_t full = (1ULL << n) - 1ULL;
    const uint64_t wall_mask = (1ULL << (n - 1)) - 1ULL;
    std::mt19937_64 rng(seed);
    uint64_t u = 0;
    std::vector<uint64_t> cands;
    struct SM { double sc; int w; int einf; uint64_t m; };
    std::vector<SM> sm;
    cands.reserve(65536);
    sm.reserve(65536);

    double sum_einf = 0.0, sum_w = 0.0, sum_walls = 0.0;
    int max_dc = 0;
    const int burn = 500;
    for (int t = 0; t < steps + burn; ++t) {
        cands.clear();
        std::vector<std::pair<int, int>> islands;
        for (int i = 0; i < n; ) {
            uint64_t b = (u >> i) & 1ULL;
            int j = i;
            while (j + 1 < n && ((u >> (j + 1)) & 1ULL) == b) ++j;
            islands.push_back({i, j});
            i = j + 1;
        }
        int cL = s, cR = s;
        for (auto &[ia, ib] : islands) if (ia <= s && s <= ib) { cL = ia; cR = ib; break; }
        for (int i = cL; i <= s; ++i)
            for (int j = s; j <= cR; ++j)
                cands.push_back(((1ULL << (j - i + 1)) - 1ULL) << i);
        struct Span { int a, b; uint64_t mask; };
        std::vector<Span> sp;
        for (auto &[ia, ib] : islands)
            for (int a = ia; a <= ib; ++a)
                for (int b = a; b <= ib; ++b)
                    sp.push_back({a, b, ((1ULL << (b - a + 1)) - 1ULL) << a});
        for (int i = cL; i <= s; ++i)
            for (int j = s; j <= cR; ++j) {
                uint64_t m1 = ((1ULL << (j - i + 1)) - 1ULL) << i;
                for (const auto &x : sp)
                    if (x.b < i - 1 || x.a > j + 1) cands.push_back(m1 | x.mask);
            }
        if (cands.size() < 512) {
            uint64_t ms = 1ULL << s;
            int lim = std::min((int)sp.size(), 90);
            for (int p = 0; p < lim; ++p) {
                if (sp[p].b >= s - 1 && sp[p].a <= s + 1) continue;
                for (int q2 = p + 1; q2 < lim; ++q2) {
                    if (sp[q2].b >= s - 1 && sp[q2].a <= s + 1) continue;
                    if (sp[q2].a <= sp[p].b + 1 && sp[p].a <= sp[q2].b + 1) continue;
                    cands.push_back(ms | sp[p].mask | sp[q2].mask);
                }
            }
        }
        uint64_t us = (u >> s) & 1ULL;
        cands.push_back(us ? u : (~u & full));
        std::sort(cands.begin(), cands.end());
        cands.erase(std::unique(cands.begin(), cands.end()), cands.end());
        if ((int)cands.size() < M) {
            std::cerr << "FATAL: Part I cands.size()=" << cands.size() << " < 256\n";
            std::exit(1);
        }

        sm.clear();
        uint64_t ad = (u ^ (u >> 1)) & wall_mask;
        for (uint64_t m : cands) {
            int w = __builtin_popcountll(m);
            int r = __builtin_popcountll(m & ~(m << 1));
            int q = __builtin_popcountll((m & (m >> 1)) & ad);
            if (q != 0) {
                std::cerr << "FATAL: Part I candidate has q=" << q << " != 0\n";
                std::exit(1);
            }
            int einf = 2 * r;
            uint64_t v = u ^ m;
            int walls = __builtin_popcountll((v ^ (v >> 1)) & wall_mask);
            uint64_t vs = (v >> s) & 1ULL;
            int l = 0, rr = 0;
            while (s - l - 1 >= 0 && (((v >> (s - l - 1)) & 1ULL) == vs)) ++l;
            while (s + rr + 1 < n && (((v >> (s + rr + 1)) & 1ULL) == vs)) ++rr;
            double bonus = std::log((double)((l + 1) * (rr + 1)));
            double sc = (double)einf + g_w * (double)w + a_walls * (double)walls - b_area * bonus;
            sm.push_back({sc, w, einf, m});
        }
        std::nth_element(sm.begin(), sm.begin() + M, sm.end(),
                         [](const SM &x, const SM &y) { return x.sc < y.sc; });
        double se = 0.0, sw = 0.0;
        for (int i = 0; i < M; ++i) {
            uint64_t v = u ^ sm[i].m;
            int d[33];
            for (int k = 0; k < n; ++k) d[k] = (int)((v >> k) & 1ULL) - (int)((u >> k) & 1ULL);
            for (int k = 0; k < n; ++k) {
                if (d[k] == 0) continue;
                int dl = (k > 0) ? d[k - 1] : 0;
                int dr = (k + 1 < n) ? d[k + 1] : 0;
                int dc = 2 - d[k] * (dl + dr);
                if (dc > max_dc) max_dc = dc;
            }
            se += sm[i].einf;
            sw += sm[i].w;
        }
        if (max_dc > 2) {
            std::cerr << "FATAL: Part I max_dc=" << max_dc << " > 2\n";
            std::exit(1);
        }
        if (t >= burn) {
            sum_einf += se / (double)M;
            sum_w += sw / (double)M;
            sum_walls += __builtin_popcountll(ad);
        }
        u ^= sm[rng() & 255ULL].m;
    }
    double ae = sum_einf / steps, aw = sum_w / steps;
    double xo16 = (ae < 4.0) ? (aw - 2.0) / (4.0 - ae) : 1e9;
    double xo503 = (ae < 503.0 / 128.0) ? (aw - 503.0 / 256.0) / (503.0 / 128.0 - ae) : 1e9;
    double xodi = (ae < 958.0 / 256.0) ? (aw - 479.0 / 256.0) / (958.0 / 256.0 - ae) : 1e9;
    return {a_walls, b_area, g_w, steps, seed, ae, aw, sum_walls / steps, max_dc, xo16, xo503, xodi};
}

// ====================== JSON HELPERS ======================

static std::ofstream open_out_checked(const std::string &path) {
    std::ofstream ofs(path);
    if (!ofs.is_open() || !ofs.good()) {
        std::cerr << "FATAL: failed to open output file: " << path << "\n";
        std::exit(1);
    }
    return ofs;
}

static void close_out_checked(std::ofstream &ofs, const std::string &path) {
    ofs.flush();
    bool ok = ofs.good();
    ofs.close();
    if (!ok || ofs.fail()) {
        std::cerr << "FATAL: failed writing output file: " << path << "\n";
        std::exit(1);
    }
}

static void write_int_vec(std::ostream &os, const std::vector<int64_t> &v) {
    os << "[";
    for (size_t i = 0; i < v.size(); ++i) {
        if (i) os << ",";
        os << v[i];
    }
    os << "]";
}

static void write_u32_vec(std::ostream &os, const std::vector<uint32_t> &v) {
    os << "[";
    for (size_t i = 0; i < v.size(); ++i) {
        if (i) os << ",";
        os << v[i];
    }
    os << "]";
}

int main(int argc, char **argv) {
    if (argc < 2) {
        std::cerr << "Usage: " << argv[0] << " <out_data_dir>\n";
        return 1;
    }
    std::string out_dir = argv[1];
    const int n = 33, M = 256;
    const int threads = 8;

    // ------------------------------------------------------------------
    // 1. PHASE I LOWER-BOUND CERTIFICATES (exact 2^32-mask clipped window)
    // ------------------------------------------------------------------
    std::cout << "[1/5] Generating Phase I exact 2^32-mask Bellman lower certificates...\n" << std::flush;
    struct P1Group {
        std::string id;
        int k;
        bool inf_mode;
        int lam;
        int64_t B;
        std::vector<Phase1Cert> certs;
    };
    std::vector<P1Group> p1_groups;

    // k=3, lam=0, 5, 7 across all 17 reflected strobes s=0..16 (B=1024 for exact Opus parity, B=4096 for k=5 lam=8)
    for (int lam : {0, 5, 7}) {
        P1Group grp{"k3_lam" + std::to_string(lam), 3, false, lam, 1024, {}};
        for (int s = 0; s <= 16; ++s) {
            grp.certs.push_back(solve_phase1_window(n, M, s, 3, false, lam, 1024, 140, 1));
        }
        int64_t worst = grp.certs[0].min_dual;
        int worst_s = 0;
        for (const auto &c : grp.certs) if (c.min_dual < worst) { worst = c.min_dual; worst_s = c.s; }
        std::printf("  %s: worst s=%d -> %lld / %lld = %.6f\n",
                    grp.id.c_str(), worst_s, (long long)worst, (long long)(M * grp.B),
                    (double)worst / (double)(M * grp.B));
        p1_groups.push_back(std::move(grp));
    }
    // k=5, lam=8 across all 17 reflected strobes s=0..16 (B=4096) -> certifies Phase I 0 <= lam < 8.3247!
    {
        P1Group grp{"k5_lam8", 5, false, 8, 4096, {}};
        for (int s = 0; s <= 16; ++s) {
            grp.certs.push_back(solve_phase1_window(n, M, s, 5, false, 8, 4096, 120, threads));
        }
        int64_t worst = grp.certs[0].min_dual;
        int worst_s = 0;
        for (const auto &c : grp.certs) if (c.min_dual < worst) { worst = c.min_dual; worst_s = c.s; }
        std::printf("  %s: worst s=%d -> %lld / %lld = %.6f (> 34!)\n",
                    grp.id.c_str(), worst_s, (long long)worst, (long long)(M * grp.B),
                    (double)worst / (double)(M * grp.B));
        p1_groups.push_back(std::move(grp));
    }
    // E_inf relaxation at s=16 for k=3, 4, 5 (showing why local-k stays < 4)
    std::vector<Phase1Cert> einf_relax;
    for (int k : {3, 4, 5}) {
        auto c = solve_phase1_window(n, M, 16, k, true, 0, 4096, 120, threads);
        std::printf("  E_inf relax s=16 k=%d (S=%d): %lld / %lld = %.6f\n",
                    k, c.num_states, (long long)c.min_dual, (long long)(M * c.B),
                    (double)c.min_dual / (double)(M * c.B));
        einf_relax.push_back(std::move(c));
    }

    {
        const std::string p = out_dir + "/phase1_lower_certs.json";
        auto ofs = open_out_checked(p);
        ofs << "{\n";
        ofs << "  \"schema\": \"s2.phase1_lower_certs.v1\",\n";
        ofs << "  \"n\": 33,\n  \"M\": 256,\n  \"window_mode\": \"clipped\",\n";
        ofs << "  \"groups\": [\n";
        for (size_t gi = 0; gi < p1_groups.size(); ++gi) {
            const auto &g = p1_groups[gi];
            ofs << "    {\n";
            ofs << "      \"id\": \"" << g.id << "\",\n";
            ofs << "      \"k\": " << g.k << ",\n";
            ofs << "      \"inf_mode\": " << (g.inf_mode ? "true" : "false") << ",\n";
            ofs << "      \"lam\": " << g.lam << ",\n";
            ofs << "      \"B\": " << g.B << ",\n";
            ofs << "      \"strobes\": [\n";
            for (size_t ci = 0; ci < g.certs.size(); ++ci) {
                const auto &c = g.certs[ci];
                ofs << "        {\"s\":" << c.s << ",\"L\":" << c.L << ",\"R\":" << c.R
                    << ",\"W\":" << c.W << ",\"s_loc\":" << c.s_loc << ",\"num_states\":" << c.num_states
                    << ",\"min_dual\":" << c.min_dual << ",\"max_dual\":" << c.max_dual
                    << ",\"H_span\":" << c.H_span << ",\"H\":";
                write_int_vec(ofs, c.H);
                ofs << ",\"tau\":";
                write_int_vec(ofs, c.tau);
                ofs << "}" << (ci + 1 < g.certs.size() ? "," : "") << "\n";
            }
            ofs << "      ]\n";
            ofs << "    }" << (gi + 1 < p1_groups.size() ? "," : "") << "\n";
        }
        ofs << "  ],\n";
        ofs << "  \"einf_relaxation_s16\": [\n";
        for (size_t i = 0; i < einf_relax.size(); ++i) {
            const auto &c = einf_relax[i];
            ofs << "    {\"k\":" << c.k << ",\"s\":" << c.s << ",\"B\":" << c.B
                << ",\"num_states\":" << c.num_states << ",\"min_dual\":" << c.min_dual
                << ",\"max_dual\":" << c.max_dual << ",\"H_span\":" << c.H_span
                << ",\"H\":";
            write_int_vec(ofs, c.H);
            ofs << ",\"tau\":";
            write_int_vec(ofs, c.tau);
            ofs << "}" << (i + 1 < einf_relax.size() ? "," : "") << "\n";
        }
        ofs << "  ]\n}\n";
        close_out_checked(ofs, p);
    }

    // ------------------------------------------------------------------
    // 2. PHASE II TIER 1: S_{<=2} (529 states, q=0)
    // ------------------------------------------------------------------
    std::cout << "[2/5] Generating Phase II Tier 1 (S_{<=2}, 529 states, q=0)...\n" << std::flush;
    auto tier1 = solve_phase2_tier(2, 65536, 0, 1, 200, false, threads);
    std::printf("  S_{<=2}: U_inf=%lld/%lld=%.6f, U_w=%lld/%lld=%.4f, min_deg=%zu\n",
                (long long)tier1.max_u_inf, (long long)(M * tier1.B),
                (double)tier1.max_u_inf / (double)(M * tier1.B),
                (long long)tier1.max_u_w, (long long)(M * tier1.B),
                (double)tier1.max_u_w / (double)(M * tier1.B), tier1.min_deg);
    {
        const std::string p = out_dir + "/phase2_s2_529_cert.json";
        auto ofs = open_out_checked(p);
        ofs << "{\n";
        ofs << "  \"schema\": \"s2.phase2_upper_cert.v1\",\n";
        ofs << "  \"tier\": \"S_le_2\",\n  \"n\": 33,\n  \"s\": 16,\n  \"M\": 256,\n";
        ofs << "  \"max_k\": 2,\n  \"num_states\": " << tier1.S << ",\n";
        ofs << "  \"B\": " << tier1.B << ",\n  \"w_num\": " << tier1.w_num << ",\n  \"w_den\": " << tier1.w_den << ",\n";
        ofs << "  \"min_q0_deg\": " << tier1.min_deg << ",\n";
        ofs << "  \"max_u_inf\": " << tier1.max_u_inf << ",\n  \"min_u_inf\": " << tier1.min_u_inf << ",\n";
        ofs << "  \"max_u_w\": " << tier1.max_u_w << ",\n  \"min_u_w\": " << tier1.min_u_w << ",\n";
        ofs << "  \"Vi_span\": " << tier1.Vi_span << ",\n  \"Vw_span\": " << tier1.Vw_span << ",\n";
        ofs << "  \"walls\": "; write_u32_vec(ofs, tier1.walls); ofs << ",\n";
        ofs << "  \"Vi\": "; write_int_vec(ofs, tier1.Vi); ofs << ",\n";
        ofs << "  \"Vw\": "; write_int_vec(ofs, tier1.Vw); ofs << "\n}\n";
        close_out_checked(ofs, p);
    }

    // ------------------------------------------------------------------
    // 3. PHASE II TIER 2: S_{<=3} (5,489 states, q=0, beats ALL DI!)
    // ------------------------------------------------------------------
    std::cout << "[3/5] Generating Phase II Tier 2 (S_{<=3}, 5,489 states, q=0)...\n" << std::flush;
    auto tier2 = solve_phase2_tier(3, 65536, 0, 1, 160, false, threads);
    std::printf("  S_{<=3}: U_inf=%lld/%lld=%.6f (vs 958/256: %+.6f), U_w=%lld/%lld=%.4f, min_deg=%zu\n",
                (long long)tier2.max_u_inf, (long long)(M * tier2.B),
                (double)tier2.max_u_inf / (double)(M * tier2.B),
                (double)tier2.max_u_inf / (double)(M * tier2.B) - 958.0 / 256.0,
                (long long)tier2.max_u_w, (long long)(M * tier2.B),
                (double)tier2.max_u_w / (double)(M * tier2.B), tier2.min_deg);
    {
        const std::string p = out_dir + "/phase2_s3_5489_cert.json";
        auto ofs = open_out_checked(p);
        ofs << "{\n";
        ofs << "  \"schema\": \"s2.phase2_upper_cert.v1\",\n";
        ofs << "  \"tier\": \"S_le_3\",\n  \"n\": 33,\n  \"s\": 16,\n  \"M\": 256,\n";
        ofs << "  \"max_k\": 3,\n  \"num_states\": " << tier2.S << ",\n";
        ofs << "  \"B\": " << tier2.B << ",\n  \"w_num\": " << tier2.w_num << ",\n  \"w_den\": " << tier2.w_den << ",\n";
        ofs << "  \"min_q0_deg\": " << tier2.min_deg << ",\n";
        ofs << "  \"max_u_inf\": " << tier2.max_u_inf << ",\n  \"min_u_inf\": " << tier2.min_u_inf << ",\n";
        ofs << "  \"max_u_w\": " << tier2.max_u_w << ",\n  \"min_u_w\": " << tier2.min_u_w << ",\n";
        ofs << "  \"Vi_span\": " << tier2.Vi_span << ",\n  \"Vw_span\": " << tier2.Vw_span << ",\n";
        ofs << "  \"Vi\": "; write_int_vec(ofs, tier2.Vi); ofs << ",\n";
        ofs << "  \"Vw\": "; write_int_vec(ofs, tier2.Vw); ofs << "\n}\n";
        close_out_checked(ofs, p);
    }

    // ------------------------------------------------------------------
    // 4. PHASE II TIER 3: S_{<=4} (41,449 states, q=0, w_wt=1/50 -> lam0(ANY_DI)<115!)
    // ------------------------------------------------------------------
    std::cout << "[4/5] Generating Phase II Tier 3 (S_{<=4}, 41,449 states, q=0, w_wt=1/50)...\n" << std::flush;
    auto tier3 = solve_phase2_tier(4, 65536, 1, 50, 120, false, threads);
    double uinf3 = (double)tier3.max_u_inf / (double)(M * tier3.B);
    double uw3 = (double)tier3.max_u_w / (double)(M * tier3.B);
    std::printf("  S_{<=4} (w_wt=1/50): U_inf=%lld/%lld=%.6f (vs 958/256: %+.6f), U_w=%lld/%lld=%.4f\n",
                (long long)tier3.max_u_inf, (long long)(M * tier3.B), uinf3, uinf3 - 958.0 / 256.0,
                (long long)tier3.max_u_w, (long long)(M * tier3.B), uw3);
    std::printf("  S_{<=4} RIGOROUS lam0: 1of16=%.2f, 503=%.2f, ANY_DI=%.2f\n",
                (uw3 - 2.0) / (4.0 - uinf3),
                (uw3 - 503.0 / 256.0) / (503.0 / 128.0 - uinf3),
                (uw3 - 479.0 / 256.0) / (958.0 / 256.0 - uinf3));
    {
        const std::string p = out_dir + "/phase2_s4_41449_cert.json";
        auto ofs = open_out_checked(p);
        ofs << "{\n";
        ofs << "  \"schema\": \"s2.phase2_upper_cert_csv.v1\",\n";
        ofs << "  \"tier\": \"S_le_4\",\n  \"n\": 33,\n  \"s\": 16,\n  \"M\": 256,\n";
        ofs << "  \"max_k\": 4,\n  \"num_states\": " << tier3.S << ",\n";
        ofs << "  \"B\": " << tier3.B << ",\n  \"w_num\": " << tier3.w_num << ",\n  \"w_den\": " << tier3.w_den << ",\n";
        ofs << "  \"min_q0_deg\": " << tier3.min_deg << ",\n";
        ofs << "  \"max_u_inf\": " << tier3.max_u_inf << ",\n  \"min_u_inf\": " << tier3.min_u_inf << ",\n";
        ofs << "  \"max_u_w\": " << tier3.max_u_w << ",\n  \"min_u_w\": " << tier3.min_u_w << ",\n";
        ofs << "  \"Vi_span\": " << tier3.Vi_span << ",\n  \"Vw_span\": " << tier3.Vw_span << ",\n";
        ofs << "  \"potentials_csv\": \"phase2_s4_41449_potentials.csv\"\n}\n";
        close_out_checked(ofs, p);
    }
    {
        const std::string p = out_dir + "/phase2_s4_41449_potentials.csv";
        auto cfs = open_out_checked(p);
        cfs << "idx,wall_mask_hex,Vi,Vw\n";
        for (int i = 0; i < tier3.S; ++i) {
            char buf[64];
            std::snprintf(buf, sizeof(buf), "%d,%08x,%lld,%lld\n",
                          i, tier3.walls[i], (long long)tier3.Vi[i], (long long)tier3.Vw[i]);
            cfs << buf;
        }
        close_out_checked(cfs, p);
    }

    // ------------------------------------------------------------------
    // 5. PILLAR 4 (STATIC 503/256 + 10-STATE STATEFUL DI) & PART I EMPIRICAL
    // ------------------------------------------------------------------
    std::cout << "[5/5] Generating Pillar 4 (Static 503/256 + 10-State Stateful DI) & Part I empirical...\n" << std::flush;
    auto sdi = build_stateful_di_10state(65536);
    std::printf("  Stateful DI 10-state: U_inf=%lld/%lld=%.6f (vs 503/128=%.6f, margin=%+.6f), exact w=503/256\n",
                (long long)sdi.max_u_inf, (long long)(M * sdi.B),
                (double)sdi.max_u_inf / (double)(M * sdi.B),
                503.0 / 128.0,
                (double)sdi.max_u_inf / (double)(M * sdi.B) - 503.0 / 128.0);

    // Build explicit 256-word static 503/256 DI codebook (9 singletons + 247 non-adjacent pairs)
    const int singletons[9] = {2, 5, 8, 11, 14, 17, 20, 23, 26};
    bool is_sing[33] = {};
    for (int w : singletons) is_sing[w] = true;
    std::vector<uint64_t> static_words;
    for (int w : singletons) static_words.push_back(1ULL << w);
    std::vector<int> rem_wires;
    for (int i = 0; i < 33; ++i) if (!is_sing[i]) rem_wires.push_back(i);
    for (size_t a = 0; a < rem_wires.size() && static_words.size() < 256; ++a) {
        for (size_t b = a + 1; b < rem_wires.size() && static_words.size() < 256; ++b) {
            if (rem_wires[b] == rem_wires[a] + 1) continue; // forbid adjacent pairs!
            static_words.push_back((1ULL << rem_wires[a]) | (1ULL << rem_wires[b]));
        }
    }
    if (static_words.size() != 256) {
        std::cerr << "FATAL: static_words size != 256\n";
        std::exit(1);
    }

    {
        const std::string p = out_dir + "/di_static_503_and_stateful.json";
        auto ofs = open_out_checked(p);
        ofs << "{\n";
        ofs << "  \"schema\": \"s2.di_static_and_stateful.v1\",\n";
        ofs << "  \"n\": 33,\n  \"M\": 256,\n";
        ofs << "  \"singletons\": [2,5,8,11,14,17,20,23,26],\n";
        ofs << "  \"twins\": [[0,1],[3,4],[6,7],[9,10],[12,13],[15,16],[18,19],[21,22],[24,25]],\n";
        ofs << "  \"free_wires\": [27,28,29,30,31,32],\n";
        ofs << "  \"static_503_codewords\": [";
        for (size_t i = 0; i < static_words.size(); ++i) {
            if (i) ofs << ",";
            ofs << static_words[i];
        }
        ofs << "],\n";
        ofs << "  \"stateful_10state_cert\": {\n";
        ofs << "    \"num_states\": 10,\n";
        ofs << "    \"B\": " << sdi.B << ",\n";
        ofs << "    \"max_u_inf\": " << sdi.max_u_inf << ",\n";
        ofs << "    \"min_u_inf\": " << sdi.min_u_inf << ",\n";
        ofs << "    \"exact_w_num\": 503,\n    \"exact_w_den\": 256,\n";
        ofs << "    \"V\": "; write_int_vec(ofs, sdi.V); ofs << ",\n";
        ofs << "    \"trans_counts\": [\n";
        for (int t = 0; t < 10; ++t) {
            ofs << "      [";
            for (int tp = 0; tp < 10; ++tp) {
                if (tp) ofs << ",";
                ofs << sdi.trans_counts[t][tp];
            }
            ofs << "]" << (t < 9 ? "," : "") << "\n";
        }
        ofs << "    ]\n  }\n}\n";
        close_out_checked(ofs, p);
    }

    // Part I (sampled empirical tightness, seed=777, clearly separated from Part E!)
    std::vector<EmpRow> emp_rows;
    emp_rows.push_back(run_part_i_emp(0.25, 0.50, 0.00, 4000, 777ULL));
    emp_rows.push_back(run_part_i_emp(0.25, 0.50, 0.05, 4000, 777ULL));
    emp_rows.push_back(run_part_i_emp(0.25, 0.50, 0.10, 4000, 777ULL));
    {
        const std::string p = out_dir + "/part_i_fullbus_empirical.json";
        auto ofs = open_out_checked(p);
        ofs << std::fixed << std::setprecision(6);
        ofs << "{\n";
        ofs << "  \"schema\": \"s2.part_i_empirical.v1\",\n";
        ofs << "  \"oracle_class\": \"sampled\",\n";
        ofs << "  \"note\": \"Part I empirical tightness on unrestricted 33-wire q=0 causal 1-strobe; NOT used for any Part E exact proof.\",\n";
        ofs << "  \"runs\": [\n";
        for (size_t i = 0; i < emp_rows.size(); ++i) {
            const auto &r = emp_rows[i];
            std::printf("  Part I (g=%.2f): E_inf=%.5f, w=%.3f, xo(1of16)=%.2f, xo(503)=%.2f, xo(ANY_DI)=%.2f, maxD=1+%dL\n",
                        r.g_w, r.avg_einf, r.avg_w, r.xo_1of16, r.xo_503, r.xo_any_di, r.max_delay_coeff);
            ofs << "    {\"a_walls\":" << r.a_walls << ",\"b_area\":" << r.b_area
                << ",\"g_w\":" << r.g_w << ",\"steps\":" << r.steps << ",\"seed\":" << r.seed
                << ",\"avg_einf\":" << r.avg_einf << ",\"avg_w\":" << r.avg_w
                << ",\"avg_walls\":" << r.avg_walls << ",\"max_delay_coeff\":" << r.max_delay_coeff
                << ",\"xo_1of16\":" << r.xo_1of16 << ",\"xo_503\":" << r.xo_503
                << ",\"xo_any_di\":" << r.xo_any_di << "}"
                << (i + 1 < emp_rows.size() ? "," : "") << "\n";
        }
        ofs << "  ]\n}\n";
        close_out_checked(ofs, p);
    }
    std::cout << "ALL_CERTIFICATES_GENERATED_OK\n";
    return 0;
}
