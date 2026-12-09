# Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria (yusuf.yusuf@kwasu.edu.ng)
# Optional large-scale engine for the orstata commands (orsimplex, ortransport, orassign).
# Called by Stata 16+ through:  python script orstata_engine.py, args(lp|transport|assign)
# Data are exchanged through Mata global matrices named _orpy_*.
# Requires NumPy and SciPy (HiGHS solvers, scipy >= 1.6).

import sys


def _status(code):
    from sfi import Mata
    Mata.store("_orpy_status", [[float(code)]])


def _get(name):
    import numpy as np
    from sfi import Mata
    return np.array(Mata.get(name), dtype=float)


def _put(name, arr):
    import numpy as np
    from sfi import Mata
    a = np.atleast_2d(np.asarray(arr, dtype=float))
    Mata.store(name, a.tolist())


def _map_status(s):
    # scipy: 0 optimal, 1 iteration limit, 2 infeasible, 3 unbounded, 4 numerical
    return {0: 1, 1: 4, 2: 3, 3: 2}.get(int(s), 4)


def solve_lp():
    import numpy as np
    from scipy.optimize import linprog
    from scipy import sparse
    A = _get("_orpy_A")
    b = _get("_orpy_b").ravel()
    c = _get("_orpy_c").ravel()
    t = _get("_orpy_t").ravel().astype(int)
    ismin = bool(_get("_orpy_sense").ravel()[0])
    m, n = A.shape
    ub = [i for i in range(m) if t[i] != 3]
    eq = [i for i in range(m) if t[i] == 3]
    rs = np.array([1.0 if t[i] == 1 else -1.0 for i in ub])
    A_ub = sparse.csr_matrix(A[ub, :] * rs[:, None]) if ub else None
    b_ub = b[ub] * rs if ub else None
    A_eq = sparse.csr_matrix(A[eq, :]) if eq else None
    b_eq = b[eq] if eq else None
    obj = c if ismin else -c
    res = linprog(obj, A_ub=A_ub, b_ub=b_ub, A_eq=A_eq, b_eq=b_eq,
                  bounds=(0, None), method="highs")
    st = _map_status(res.status)
    if st != 1:
        _status(st)
        return
    x = np.asarray(res.x, dtype=float)
    x[np.abs(x) < 1e-11] = 0.0
    sobj = 1.0 if ismin else -1.0
    y = np.zeros(m)
    if ub:
        y[ub] = sobj * rs * np.asarray(res.ineqlin.marginals)
    if eq:
        y[eq] = sobj * np.asarray(res.eqlin.marginals)
    d = sobj * np.asarray(res.lower.marginals)
    sl = np.abs(b - A @ x)
    _put("_orpy_x", x.reshape(1, -1))
    _put("_orpy_y", y.reshape(1, -1))
    _put("_orpy_d", d.reshape(1, -1))
    _put("_orpy_s", sl.reshape(1, -1))
    _status(1)


def solve_transport():
    import numpy as np
    from scipy.optimize import linprog
    from scipy import sparse
    ei = _get("_orpy_ei").ravel().astype(int) - 1
    ej = _get("_orpy_ej").ravel().astype(int) - 1
    ec = _get("_orpy_ec").ravel()
    s = _get("_orpy_sup").ravel()
    d = _get("_orpy_dem").ravel()
    m, n, k = len(s), len(d), len(ec)
    rows = np.concatenate([ei, m + ej])
    cols = np.concatenate([np.arange(k), np.arange(k)])
    A = sparse.csr_matrix((np.ones(2 * k), (rows, cols)), shape=(m + n, k))
    res = linprog(ec, A_eq=A, b_eq=np.concatenate([s, d]), bounds=(0, None), method="highs")
    st = _map_status(res.status)
    if st != 1:
        _status(st)
        return
    f = np.asarray(res.x, dtype=float)
    f[np.abs(f) < 1e-9] = 0.0
    mu = np.asarray(res.eqlin.marginals, dtype=float)
    u, v = mu[:m].copy(), mu[m:].copy()
    shift = u[0]
    u -= shift
    v += shift
    _put("_orpy_flow", f.reshape(-1, 1))
    _put("_orpy_u", u.reshape(-1, 1))
    _put("_orpy_v", v.reshape(-1, 1))
    _status(1)


def solve_assign():
    import numpy as np
    from scipy.optimize import linear_sum_assignment
    ei = _get("_orpy_ei").ravel().astype(int) - 1
    ej = _get("_orpy_ej").ravel().astype(int) - 1
    ec = _get("_orpy_ec").ravel()
    dim = _get("_orpy_dim").ravel().astype(int)
    m, n = int(dim[0]), int(dim[1])
    C = np.full((m, n), np.inf)
    C[ei, ej] = ec
    try:
        r, c = linear_sum_assignment(C)
    except ValueError:
        _status(3)
        return
    arow = np.zeros(m)
    arow[r] = c + 1
    _put("_orpy_arow", arow.reshape(-1, 1))
    _status(1)


def main():
    mode = sys.argv[-1].strip().lower() if len(sys.argv) > 1 else ""
    try:
        import numpy  # noqa: F401
        import scipy  # noqa: F401
    except ImportError:
        print("orstata engine: NumPy and SciPy are required (pip install numpy scipy)")
        _status(5)
        return
    try:
        if mode == "lp":
            solve_lp()
        elif mode == "transport":
            solve_transport()
        elif mode == "assign":
            solve_assign()
        else:
            print("orstata engine: unknown mode " + mode)
            _status(5)
    except Exception as err:  # report and let Stata handle the status
        print("orstata engine error: " + str(err))
        _status(4)


main()
