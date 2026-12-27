"""Fits the numbers in lib/core/scan_engine/domain/edges/quad_weights.dart.

Usage: python tool/fit_edge_weights.py MEASURED.jsonl[,MORE.jsonl] [OUTPUT.dart]
The input comes from test/scan_engine/edge_training_test.dart. Needs numpy and
scipy. Uses training scenes only: never the tuning or the held-out list.

The formula is asked one question per photo: which of these outlines is the
page, or is there none? That is why one laptop among sixty wrong outlines
counts as much as it should. A second, small formula then compares the best
outlines of a photo with each other. It must match quad_scorer.dart.
"""
import json
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from scipy.optimize import minimize

OUTPUT = 'lib/core/scan_engine/domain/edges/quad_weights.dart'
RIGHT, WRONG = 0.95, 0.93         # outlines in between teach nothing
STILL_RIGHT = 0.9                 # enough when the photo offers nothing better
NONE_WEIGHT = 1.5                 # a photo without a page counts more
HOLD_BACK, HOLD_BACK_2 = 0.002, 0.001
KEPT = 14                         # as in quad_scorer.dart
PARTS = 6

RIM = (21, 22, 23)
PAIRS = [(0, 4), (1, 5), (1, 3), (1, 6), (9, 1), (4, 6), (15, 1), (19, 6),
         (24, 1), (24, 19), (26, 27), (28, 1), (24, 15), (29, 24), (29, 4),
         (29, 27), (15, 24), (30, 24), (30, 20), (30, 3), (31, 1), (31, 27),
         (31, 7), (32, 1), (32, 24), (32, 29), (33, 1), (32, 33), (32, 4)] + [(r, k) for r in RIM for k in
                     (0, 1, 3, 4, 6, 15, 24, 25, 26, 27, 29, 30, 31, 32)]
BENT = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 12, 13, 14, 15, 17, 18, 19, 20, 24, 25,
        26, 27, 28, 29, 30, 31, 32, 33]


def terms(f, bends):
    parts = [f, f ** 2] + [f[:, [a]] * f[:, [b]] for a, b in PAIRS]
    parts += [np.maximum(0, f[:, BENT] - k) for k in bends]
    return np.hstack(parts)


def choose_one(z, photo, overlap, hold_back):
    """Weights that give the right outline, or "none", the highest share."""
    first = np.flatnonzero(np.r_[True, photo[1:] != photo[:-1]])
    best = np.repeat(np.maximum.reduceat(overlap, first),
                     np.diff(np.r_[first, len(photo)]))
    low = (best >= STILL_RIGHT) & (best < RIGHT)
    enough = np.where(low, best - 0.01, RIGHT)
    right = overlap >= enough
    keep = right | (overlap < np.where(low, best - 0.03, WRONG))
    z, photo, right = z[keep], photo[keep], right[keep]
    start = np.flatnonzero(np.r_[True, photo[1:] != photo[:-1]])
    group = np.repeat(np.arange(len(start)), np.diff(np.r_[start, len(photo)]))
    has = np.add.reduceat(right.astype(int), start) > 0
    weight = np.where(has, 1, NONE_WEIGHT)

    def loss(b):
        s = z @ b[:-1] + b[-1]
        top = np.maximum(0, np.maximum.reduceat(s, start))
        e, none = np.exp(s - top[group]), np.exp(-top)
        total = none + np.add.reduceat(e, start)
        good = np.where(right, e, 0)
        wanted = np.where(has, np.add.reduceat(good, start), none) + 1e-300
        value = (weight * (np.log(total) - np.log(wanted))).sum() / len(start)
        slope = weight[group] * (e / total[group] - np.where(
            has[group], good / wanted[group], 0)) / len(start)
        return (value + hold_back / 2 * (b[:-1] @ b[:-1]),
                np.r_[z.T @ slope + hold_back * b[:-1], slope.sum()])

    b = minimize(loss, np.zeros(z.shape[1] + 1), jac=True, method='L-BFGS-B',
                 options=dict(maxiter=250)).x
    return b[:-1], b[-1]


def compare(quads, own):
    """The measures of `scoreQuads` for the best outlines of one photo."""
    order = np.argsort(-own, kind='stable')[:KEPT]
    q, s, n = np.array([quads[i] for i in order], float), own[order], len(order)
    p = 1 / (1 + np.exp(-s))
    x, y = q[:, :, 0], q[:, :, 1]
    area = np.abs((x * np.roll(y, -1, 1) - np.roll(x, -1, 1) * y).sum(1)) / 2
    u, v = [m.ravel() for m in np.meshgrid(*[(np.arange(5) + .5) / 5] * 2,
                                           indexing='ij')]
    mix = np.stack([(1 - u) * (1 - v), u * (1 - v), u * v, (1 - u) * v], 1)
    grid = np.einsum('gk,qkd->qgd', mix, q)
    a, b = q[None, :, None], np.roll(q, -1, 1)[None, :, None]
    g = grid[:, None, :, None]
    share = (((b[..., 0] - a[..., 0]) * (g[..., 1] - a[..., 1]) -
              (b[..., 1] - a[..., 1]) * (g[..., 0] - a[..., 0])) >= 0
             ).all(-1).mean(-1)
    out = np.zeros((n, 11))
    for i in range(n):
        ik, ki, size = share[i], share[:, i], area / max(1, area[i])
        other = np.arange(n) != i

        def most(which):
            return p[other & which].max() if (other & which).any() else 0

        def lead(which):
            near = other & which
            return (np.clip((s[near] - s[i]).max(), -4, 4) / 4
                    if near.any() else -1)

        larger = (ik > .9) & (size > 1.02) & (size <= 1.12)
        smaller = (ki > .9) & (size < .98) & (size >= .89)
        holder = (ik > .9) & (size > 1.12)
        held = ~holder & (ki > .9) & (size < .89)
        apart = ~holder & ~held & (ik < .15) & (ki < .15)
        same = (ik > .9) & (ki > .9)
        out[i] = [np.clip(s[i], -8, 8) / 4, most(holder), most(held),
                  most(apart), most(apart & (size > 1.35)),
                  most(~holder & ~held & ~apart & ~same),
                  s[i] >= s.max() - 1e-9,
                  most(larger), most(smaller), lead(larger), lead(smaller)]
    return order, out


def dart_list(name, values, kind='double', doc=''):
    lines, line = [], ' '
    for v in values:
        text = (f'{v:.6g}' if kind == 'double' else str(int(v))) + ','
        if len(line) + 1 + len(text) > 78:
            lines.append(line)
            line = ' '
        line += ' ' + text
    lines.append(line)
    body = '\n'.join(lines)
    return f'{doc}const List<{kind}> {name} = <{kind}>[\n{body}\n];\n\n'


def main():
    photos = [json.loads(line) for name in sys.argv[1].split(',')
              for line in open(name)]
    # x and y are generated for training; real is the tuning part of the real set.
    if any(p['id'].split('-')[0] not in ('x', 'y', 'real') for p in photos):
        sys.exit('Only training scenes may be used.')
    photos = [p for p in photos if p['overlaps']]
    f = [np.array(p['measures']) for p in photos]
    overlap = [np.array(p['overlaps']) for p in photos]
    bends = np.quantile(np.vstack(f)[:, BENT], [.2, .4, .6, .8, .93], axis=0)
    t = [terms(m, bends) for m in f]
    everything = np.vstack(t)
    mean, spread = everything.mean(0), everything.std(0) + 1e-3
    z = [((m - mean) / spread) for m in t]

    def fit(which):
        return choose_one(
            np.vstack([z[i] for i in which]),
            np.repeat(which, [len(z[i]) for i in which]),
            np.hstack([overlap[i] for i in which]), HOLD_BACK)

    every = np.arange(len(photos))
    own, own_bias = fit(every)
    # The second formula learns from scores of photos the first did not see.
    # Shuffled, because the scene list has a pattern: with every third photo in
    # one part, all laptops of the photos without a page would be in one part.
    part_of = np.random.default_rng(1).permutation(len(photos)) % PARTS
    compared = {}
    with ThreadPoolExecutor(PARTS) as pool:
        fits = list(pool.map(lambda k: fit(every[part_of != k]), range(PARTS)))
    for i in every:
        w, bias = fits[part_of[i]]
        compared[i] = compare(photos[i]['quads'], z[i] @ w + bias)
    second, second_bias = choose_one(
        np.vstack([compared[i][1] for i in every]),
        np.repeat(every, [len(compared[i][0]) for i in every]),
        np.hstack([overlap[i][compared[i][0]] for i in every]), HOLD_BACK_2)

    text = ('// Fitted numbers. Do not edit by hand: run tool/fit_edge_weights'
            '.py.\n// Fitted on generated training scenes and the tuning part of the real photos.\n\n')
    text += dart_list('kPairs', [i for p in PAIRS for i in p], 'int',
                      '/// Measures that count together, two by two.\n')
    text += dart_list('kBent', BENT, 'int',
                      '/// Measures whose effect may bend, and where, one row '
                      'after the other.\n')
    text += dart_list('kBends', bends.ravel())
    text += dart_list('kOwnMean', mean) + dart_list('kOwnWeights', own / spread)
    text += f'const double kOwnBias = {own_bias:.6g};\n\n'
    text += dart_list('kCompareWeights', second, doc='/// Weights for comparing'
                      ' the outlines of one photo with each other.\n')
    text += f'const double kCompareBias = {second_bias:.6g};\n'
    out = sys.argv[2] if len(sys.argv) > 2 else OUTPUT
    open(out, 'w', newline='\n').write(text)


if __name__ == '__main__':
    main()
