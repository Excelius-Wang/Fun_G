"""Retune only Quaternius Walk_Loop in PMX space. One 24-cel stride."""
from pathlib import Path
import numpy as np

root = Path(__file__).resolve().parent
src = np.fromfile(root / 'original.bin', dtype='<f4').reshape(96, 22, 12)
out = src.copy()
walk = out[48:72]
hip = walk[:, 0, 9:]
# Keep weight transfer and heel-strike timing. Lower the apex more than the
# contact to avoid straightening the planted knee at full stride.
hip[:, 0] = hip[:, 0].mean() + .50 * (hip[:, 0] - hip[:, 0].mean())
hip[:, 1] = hip[:, 1].min() + .68 * (hip[:, 1] - hip[:, 1].min()) + .004

def rotation(m):
    # Polar projection keeps the frames orthogonal, including at the loop seam.
    u, _, vt = np.linalg.svd(m)
    r = u @ vt
    assert np.allclose(np.linalg.det(r), 1, atol=1e-5)
    return r

def soften(j, amount, follow=0.):
    # World-space deltas. Preserve each limb's neutral bearing and its own phase.
    track = walk[:, j, :9].astype(float).reshape(-1, 3, 3)
    center = rotation(track.mean(axis=0))
    lag = track + follow * (np.roll(track, 1, axis=0) - track)
    walk[:, j, :9] = rotation(center + amount * (lag - center)).reshape(-1, 9)

for j, weight in enumerate([.84, .68, .53, .42, .38, .36]):
    soften(j, weight)
for clavicle in [6, 14]:
    soften(clavicle, .43)
    soften(clavicle+1, .55)
    soften(clavicle+2, .54, .35)
    soften(clavicle+3, .54, .55)

assert np.isfinite(out).all()
assert np.array_equal(src[:48], out[:48]) and np.array_equal(src[72:], out[72:])
for j in [10, 18]:
    assert np.array_equal(src[:, j:j+4], out[:, j:j+4])
if out.tobytes() != (root / 'ual.bin').read_bytes():
    raise ValueError('Regenerated motion differs from the approved version')
print('Reproduced all 96 samples of exploration-v1')
