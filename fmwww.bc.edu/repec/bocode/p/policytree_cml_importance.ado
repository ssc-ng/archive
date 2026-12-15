*! policytree_cml_importance v0.4.0   


program define policytree_cml_importance, rclass
    version 16
    syntax, MATrix(string) [TITle(string) RAW]

    capture confirm matrix `matrix'
    if _rc {
        di as err "matrix `matrix' not found"
        exit 301
    }

    * raw: keep the original econml order as a single column (row-by-row
    * comparison against Python). e(imp) itself is never modified.
    if "`raw'" != "" {
        matrix list `matrix', noheader
        exit
    }

    tempname disp
    mata: _policytree_cml_imp_sorttbl("`matrix'", "`disp'")
    local ttl "variable importance:"
    if "`title'" != "" local ttl "`title'"
    matlist `disp', border(row) title("`ttl'")
end

capture mata: mata drop _policytree_cml_imp_sorttbl()
mata:
void _policytree_cml_imp_sorttbl(string scalar iname, string scalar oname)
{
    real matrix M, out
    real vector v, idx, sv, acc
    real scalar n, i, run
    string matrix rs, cs

    M = st_matrix(iname)
    rs = st_matrixrowstripe(iname)
    v  = vec(M)
    n  = length(v)
    idx = order(-v, 1)
    sv  = v[idx]
    acc = J(n, 1, 0)
    run = 0
    for (i = 1; i <= n; i++) {
        run    = run + sv[i]
        acc[i] = run
    }
    out = sv, acc
    st_matrix(oname, out)
    if (rows(rs) == n) st_matrixrowstripe(oname, rs[idx, .])
    cs = (("" , "imp") \ ("" , "accum"))
    st_matrixcolstripe(oname, cs)
}
end
