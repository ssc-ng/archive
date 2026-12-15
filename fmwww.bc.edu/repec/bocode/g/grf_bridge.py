"""sfi bridge: the ONLY module that touches Stata data/matrices/scalars."""
import numpy as np
from sfi import Data, Matrix, Scalar


def get_vars(varnames, touse):
    """Read a space-separated variable list from Stata into a float array.

    Returns 1-D array for one variable, 2-D (n, k) for several.
    """
    raw = Data.get(var=varnames, selectvar=touse)
    arr = np.asarray(raw, dtype=float)
    if arr.ndim == 1:
        return arr.ravel()
    return arr


def store_vars(names, values, touse):
    """Write a (n, k) array to k Stata variables, respecting touse."""
    values = np.asarray(values, dtype=float)
    if values.ndim == 1:
        values = values.reshape(-1, 1)
    if isinstance(names, str):
        names = names.split()
    if len(names) != values.shape[1]:
        raise ValueError("store_vars: variable count mismatch")
    Data.store(" ".join(names), None, values, selectvar=touse)


def store_matrix(name, mat, rownames=None):
    """Write a numpy matrix to a Stata matrix."""
    mat = np.asarray(mat, dtype=float)
    if mat.ndim == 1:
        mat = mat.reshape(-1, 1)
    Matrix.store(name, mat)
    if rownames is not None:
        Matrix.setRowNames(name, list(rownames))


def set_scalar(name, value):
    Scalar.setValue(name, float(value))


def scalar_names(prefix):
    """Return the list of scalar names written by set_scalar."""
    keys = ["cate_mean", "cate_sd", "ci_coverage", "n_obs", "n_features",
            "value_mean", "n_treated", "n_control", "policy_value"]
    return ["%s_%s" % (prefix, k) for k in keys]
