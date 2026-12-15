*! grf_estat v0.4.0   estat subcommand for grf
program define grf_estat, eclass
	version 16
	if "`e(cmd)'" != "grf" error 301
	syntax [anything] [, RAW *]

	local what "`anything'"
	if "`what'" == "" local what imp

	if "`what'" == "imp" {
		if "`options'" != "" {
			di as err "options not allowed with estat imp (raw is a flag)"
			exit 198
		}
		if "`raw'" != "" {
			matrix list e(imp), noheader
		}
		else {
			grf_cml_importance, matrix(e(imp)) title("variable importance:")
		}
		exit
	}
	if "`what'" == "summarize" {
		if "`raw'" != "" | "`options'" != "" {
			di as err "options not allowed with estat summarize"
			exit 198
		}
		di as txt "N              = " as res e(N)
		di as txt "learner        = " as res e(learner)
		di as txt "CATE mean      = " as res %9.4f e(cate_mean)
		di as txt "CATE SD        = " as res %9.4f e(cate_sd)
		di as txt "CI coverage    = " as res %6.4f e(ci_coverage)
		di as txt "seed           = " as res e(seed)
		di as txt "python/econml  = " as res e(python_ver) "/" e(econml_ver)
		exit
	}
	di as err "unknown estat subcommand: `what' (allowed: imp, summarize)"
	exit 198
end
