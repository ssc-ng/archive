*! policytree_estat v0.4.0   estat subcommand for policytree
program define policytree_estat, eclass
	version 16
	if "`e(cmd)'" != "policytree" error 301
	syntax [anything] [, RAW *]

	local what "`anything'"
	if "`what'" == "" local what summarize

	if "`what'" == "imp" {
		if "`options'" != "" {
			di as err "options not allowed with estat imp (raw is a flag)"
			exit 198
		}
		if "`raw'" != "" {
			matrix list e(imp), noheader
		}
		else {
			policytree_cml_importance, matrix(e(imp)) title("variable importance:")
		}
		exit
	}
	if "`what'" == "summarize" {
		if "`raw'" != "" | "`options'" != "" {
			di as err "options not allowed with estat summarize"
			exit 198
		}
		di as txt "N              = " as res e(N)
		di as txt "rewards        = " as res e(rewards)
		di as txt "features       = " as res e(xlist)
		di as txt "treated        = " as res e(n_treated)
		di as txt "control        = " as res e(n_control)
		di as txt "policy value   = " as res %9.4f e(policy_value)
		di as txt "depth/minleaf  = " as res e(depth) "/" e(minleaf)
		di as txt "seed           = " as res e(seed)
		di as txt "python/econml  = " as res e(python_ver) "/" e(econml_ver)
		exit
	}
	if "`what'" == "tree" {
		if "`raw'" != "" | "`options'" != "" {
			di as err "options not allowed with estat tree"
			exit 198
		}
		if "`e(dotfile)'" == "" {
			di as err "no dotfile saved; re-run with dotfile()"
			exit 198
		}
		di as txt "Tree written to: `e(dotfile)'"
		exit
	}
	di as err "unknown estat subcommand: `what' (allowed: imp, summarize, tree)"
	exit 198
end
