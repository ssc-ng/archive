"""Policy learning estimators (econml backend).

PolicyTree reproduces the R policytree::policy_tree workflow when the two
double-robust score columns (control / treated) are supplied as rewards.
Reference parameters reproduce03_Python/run_econml_examples.py:
    PolicyTree(max_depth=1, min_samples_leaf=5, honest=False, random_state=123)
"""
import os
import numpy as np
from econml.policy import PolicyTree, PolicyForest
from econml.policy import DRPolicyTree, DRPolicyForest
from policytree_bridge import get_vars, store_vars, store_matrix, set_scalar


def fit_policytree(rewards, xlist, touse, opts):
    """Fit a policy tree on a reward matrix; write assignment/value vars."""
    G = np.asarray(get_vars(rewards, touse), dtype=float)
    X = np.asarray(get_vars(xlist, touse), dtype=float)
    if G.ndim == 1:
        raise ValueError("rewards() must contain exactly two variables")
    if G.shape[1] != 2:
        raise ValueError("rewards() must contain exactly two variables")
    if X.ndim == 1:
        X = X.reshape(-1, 1)

    est = PolicyTree(
        max_depth=int(opts["depth"]),
        min_samples_leaf=int(opts["minleaf"]),
        honest=bool(opts["honest"]),
        random_state=int(opts["seed"]),
    )
    est.fit(y=G, X=X)
    rec = np.asarray(est.predict(X)).ravel().astype(int)
    pv = np.asarray(est.predict_value(X), dtype=float)
    if pv.ndim == 1:
        pv = pv.reshape(-1, 1)
    prob = np.asarray(est.predict_proba(X), dtype=float)
    # predict_value() returns expected reward per treatment (n, n_treatments).
    # _value stores the reward under the recommended arm; _v0/_v1 store the
    # full matrix, and _p0/_p1 store the treatment probabilities.
    val = pv[np.arange(len(rec)), rec]

    prefix = opts["prefix"]
    names = "%s %s_value %s_v0 %s_v1 %s_p0 %s_p1" % (
        prefix, prefix, prefix, prefix, prefix, prefix)
    store_vars(names, np.column_stack((rec, val, pv[:, 0], pv[:, 1],
                                       prob[:, 0], prob[:, 1])), touse)
    imp = np.asarray(est.feature_importances_, dtype=float)
    store_matrix("imp", imp, rownames=xlist.split())
    set_scalar("cml_n_obs", len(rec))
    set_scalar("cml_n_features", X.shape[1])
    set_scalar("cml_n_treated", int(np.sum(rec == 1)))
    set_scalar("cml_n_control", int(np.sum(rec == 0)))
    set_scalar("cml_policy_value", float(np.mean(val)))

    dotfile = opts.get("dotfile", "")
    if dotfile:
        dot = est.export_graphviz(
            feature_names=xlist.split(),
            treatment_names=rewards.split(),
            max_depth=int(opts.get("dotmaxdepth", 3)),
        )
        with open(dotfile, "w", encoding="utf-8") as fh:
            fh.write(dot)
    return est


def fit_drpolicy(y, treat, xlist, touse, opts):
    """DRPolicyTree/DRPolicyForest fit on raw (Y, T, X), like author's
    emlpolicyforest learner("drpt"). kwargs() are passed to econml as-is.
    Writes assignment / full reward matrix / probabilities / welfare and
    exports the tree in dot format when requested."""
    Y = np.asarray(get_vars(y, touse), dtype=float).ravel()
    T = np.asarray(get_vars(treat, touse), dtype=float).ravel()
    X = np.asarray(get_vars(xlist, touse), dtype=float)
    if X.ndim == 1:
        X = X.reshape(-1, 1)

    raw = opts.get("kwargs", "")
    override = eval("dict(%s)" % raw, {"__builtins__": {}},
                    {"dict": dict, "None": None, "True": True, "False": False}) if raw else {}

    kind = opts.get("learner", "drpt")
    cls = DRPolicyForest if kind == "drpf" else DRPolicyTree
    est = cls(**override)
    est.fit(Y, T, X=X)

    rec = np.asarray(est.predict(X)).ravel().astype(int)
    pv = np.asarray(est.predict_value(X), dtype=float)
    if pv.ndim == 1:
        pv = pv.reshape(-1, 1)
    prob = np.asarray(est.predict_proba(X), dtype=float)
    if prob.ndim == 1:
        prob = prob.reshape(-1, 1)
    # predict_value may be (n, n_treatments) or (n, 1) = value of chosen arm.
    if pv.shape[1] >= 2:
        ridx = np.clip(rec, 0, pv.shape[1] - 1)
        val = pv[np.arange(len(rec)), ridx]
        v0, v1 = pv[:, 0], pv[:, 1]
    else:
        val = pv[:, 0]
        v0 = np.where(rec == 0, val, np.nan)
        v1 = np.where(rec == 1, val, np.nan)
    p0 = prob[:, 0] if prob.shape[1] >= 1 else np.full(len(rec), np.nan)
    p1 = prob[:, 1] if prob.shape[1] >= 2 else np.full(len(rec), np.nan)

    prefix = opts["prefix"]
    names = "%s %s_value %s_p0 %s_p1" % (prefix, prefix, prefix, prefix)
    store_vars(names, np.column_stack((rec, val, p0, p1)), touse)
    imp = np.asarray(est.feature_importances_, dtype=float)
    store_matrix("imp", imp, rownames=xlist.split())
    set_scalar("cml_n_obs", len(rec))
    set_scalar("cml_n_features", X.shape[1])
    set_scalar("cml_n_treated", int(np.sum(rec == 1)))
    set_scalar("cml_n_control", int(np.sum(rec == 0)))
    set_scalar("cml_policy_value", float(np.mean(val)))

    dotfile = opts.get("dotfile", "")
    if dotfile and kind == "drpt":
        try:
            codes = [str(int(c)) for c in np.unique(T)]
            dot = est.export_graphviz(
                feature_names=xlist.split(), treatment_names=codes,
                max_depth=int(opts.get("dotmaxdepth", 4)))
            with open(dotfile, "w", encoding="utf-8") as fh:
                fh.write(dot)
        except Exception:
            pass
    return est
