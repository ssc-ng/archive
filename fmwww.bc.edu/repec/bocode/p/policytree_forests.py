"""Generalized random forest estimators (econml backend).

Reference parameters reproduce03_Python/run_econml_examples.py exactly:
    CausalForest(criterion='het', n_estimators=500, min_samples_leaf=5,
                 max_depth=None, max_features='auto', honest=True,
                 max_samples=0.45, subforest_size=4,
                 random_state=123, n_jobs=-1)
"""
import numpy as np
from econml.grf import CausalForest, RegressionForest, CausalIVForest
from policytree_bridge import get_vars, store_vars, store_matrix, set_scalar


def _coerce_maxfeatures(value):
    """econml accepts float or 'auto'/'sqrt'/'log2'; numeric strings -> float."""
    if not isinstance(value, str):
        return value
    v = value.strip()
    if v in ("auto", "sqrt", "log2", "None", "none"):
        return None if v.lower() == "none" else v
    try:
        f = float(v)
        return int(f) if f.is_integer() and f >= 1 else f
    except ValueError:
        return value


def _build_estimator(kind, opts):
    common = dict(
        n_estimators=opts["nestimators"],
        min_samples_leaf=opts["minleaf"],
        max_depth=None if opts["maxdepth"] <= 0 else int(opts["maxdepth"]),
        max_features=_coerce_maxfeatures(opts["maxfeatures"]),
        honest=bool(opts["honest"]),
        max_samples=opts["samprate"],
        subforest_size=opts["subforestsize"],
        random_state=opts["seed"],
        n_jobs=opts["njobs"],
    )
    # kwargs(): raw econml parameters passed through as-is, overriding named
    # options. This reproduces the author's emlgrf kwargs() exactly.
    raw = opts.get("kwargs", "")
    if raw:
        override = eval("dict(%s)" % raw, {"__builtins__": {}},
                        {"dict": dict, "None": None, "True": True, "False": False})
        common.update(override)
    if kind == "cf":
        return CausalForest(criterion="het", **common)
    if kind == "rf":
        return RegressionForest(**common)
    if kind == "ivcf":
        return CausalIVForest(**common)
    raise ValueError("unknown learner: %s" % kind)


def fit_grf(y, treat, xlist, touse, opts, zlist=None):
    """Fit forest, write CATE vars + importance matrix + scalars; return estimator."""
    Y = np.asarray(get_vars(y, touse), dtype=float).ravel()
    # Keep treatment as float: residual/propensity treatments (e.g. res_t1m1)
    # are continuous in [0,1]. econml CausalForest accepts float T; casting to
    # int would collapse them to zero. Only cast for rl/ivcf if ever needed.
    T = np.asarray(get_vars(treat, touse), dtype=float).ravel()
    X = np.asarray(get_vars(xlist, touse), dtype=float)
    if X.ndim == 1:
        X = X.reshape(-1, 1)

    est = _build_estimator(opts["learner"], opts)
    if opts["learner"] == "ivcf":
        if not zlist:
            raise ValueError("learner(ivcf) requires zlist()")
        Z = np.asarray(get_vars(zlist, touse), dtype=float)
        est.fit(X, T, Y, Z=Z)
    else:
        est.fit(X, T, Y)

    alpha = 1.0 - float(opts["level"]) / 100.0
    if opts["learner"] == "cf":
        point, lo, hi = est.predict(X, interval=True, alpha=alpha)
        point = np.asarray(point).ravel()
        lo = np.asarray(lo).ravel()
        hi = np.asarray(hi).ravel()
        prefix = opts["prefix"]
        store_vars("%s %s_lb %s_ub" % (prefix, prefix, prefix),
                   np.column_stack((point, lo, hi)), touse)
        set_scalar("cml_cate_mean", float(np.mean(point)))
        set_scalar("cml_cate_sd", float(np.std(point)))
        set_scalar("cml_ci_coverage", float(np.mean((point >= lo) & (point <= hi))))
    else:
        point = np.asarray(est.predict(X)).ravel()
        prefix = opts["prefix"]
        store_vars(prefix, point, touse)
        set_scalar("cml_cate_mean", float(np.mean(point)))
        set_scalar("cml_cate_sd", float(np.std(point)))
        set_scalar("cml_ci_coverage", float("nan"))

    imp = est.feature_importances(max_depth=4, depth_decay_exponent=2.0)
    names = xlist.split()
    store_matrix("imp", imp, rownames=names)
    set_scalar("cml_n_obs", len(Y))
    set_scalar("cml_n_features", X.shape[1])
    return est
