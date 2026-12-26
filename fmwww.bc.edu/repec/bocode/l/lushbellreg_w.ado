*! version 1.0.0  24dec2026
*! Solves theta*exp(theta) = exp(xb) for u = ln(theta) (Lambert W, log form)
*  usage: lushbellreg_w newvar xbvar
*  Newton on f(u) = exp(u) + u - xb, started to the right of the root;
*  f is increasing and convex, so the iterations converge monotonically.
program lushbellreg_w
    version 17
    args u xb
    quietly generate double `u' = cond(`xb' > 1, ln(max(`xb', 1)), `xb') if !missing(`xb')
    forvalues i = 1/8 {
        quietly replace `u' = `u' - (exp(`u') + `u' - `xb')/(exp(`u') + 1)
    }
end
