*! version 1.04  Jeremy Ferwerda / Hainmueller / Hazlett 12/17/2026

program kpredict
version 13
	syntax name(name=newvarname) [if] [, Fitted Se Residuals]
	
	if ("`e(cmd)'" != "krls") error 301

	confirm new var `newvarname'
	
	local nopts : word count `fitted' `se' `residuals'
	if (`nopts' > 1) {
		display as error "only one of fitted, se, or residuals may be specified"
		exit 198
	}
	
	// Training data saved by krls, in the same row order as the coefficients
	capture confirm matrix k9tmp_Xtrain
	if _rc {
		display as error "krls training data not found; re-run krls before kpredict"
		exit 301
	}
	
	// Predict for every observation selected by [if], in or out of sample
	tempvar topredict
	mark `topredict' `if'
	
	if ("`se'" == "se") local seflag = 1
	else local seflag = 0 // default fitted
	
	mata: m_krls_predict_wrapper("`topredict'","`newvarname'",`seflag')

	if ("`residuals'" == "residuals") {
		quietly replace `newvarname' = `e(depvar)' - `newvarname'
	}
		
end


version 13
mata:
mata set matastrict on
mata set matafavor speed

// KRLS Predict Function  - Command Line
//
// Evaluates f(x) = K(x, Xtrain) * c for each selected observation. Xtrain is
// the standardized training matrix saved by krls in estimation order, so row j
// of Xtrain always belongs to row j of Coeffs (and Vcov). The training rows
// must not be re-read from the dataset: it may have been sorted, edited, or
// subset since estimation.
void m_krls_predict_wrapper(string scalar topredict, ///
					        string scalar newvarname, ///
					        real scalar seflag){
							     
	real matrix X, Xtrain, K
	real colvector complete, rowid, result, pred
	
	Xtrain = st_matrix("k9tmp_Xtrain")
	if (rows(Xtrain) != rows(st_matrix("Coeffs"))) {
		errprintf("krls training data and coefficients do not match; re-run krls before kpredict\n")
		exit(498)
	}
	
	X = st_data(., tokens(st_global("xname")), topredict)
	result = J(rows(X), 1, .)
	
	// Observations with missing covariates get a missing prediction
	complete = (rowmissing(X) :== 0)
	
	if (sum(complete) > 0) {
		rowid = select((1::rows(X)), complete)
		X = select(X, complete)
		
		// Rescale
		X = (X :- st_matrix("meanx")) :/ st_matrix("sdx")
		
		K = exp(-1 :* m_cross_distance_sq(X, Xtrain) :/ st_numscalar("k9tmp_sigma"))
		
		if (seflag == 1) {
			// Diagonal of K * Vcov * K'
			pred = sqrt(rowsum((K * st_matrix("Vcov")) :* K))
		} else {
			pred = (K * st_matrix("Coeffs")) :* st_numscalar("sdy") :+ st_numscalar("meany")
		}
		result[rowid] = pred
	}
	
	(void) st_addvar("double", newvarname)
	if (rows(result) > 0) st_store(., newvarname, topredict, result)
}				
		
// Squared Euclidean distances between the rows of X and the rows of Z.
// Vectorized via ||x_i - z_j||^2 = ||x_i||^2 + ||z_j||^2 - 2 x_i' z_j.
// J()-products are needed because Mata's ':+' does not broadcast n x 1 vs 1 x m.
// The (sq :> 0) mask floors tiny negative results from floating point at zero.
real matrix m_cross_distance_sq(real matrix X, real matrix Z){
		real matrix sq

		sq = rowsum(X :^ 2) * J(1, rows(Z), 1) :+ J(rows(X), 1, 1) * rowsum(Z :^ 2)' :- 2 :* (X * Z')
		return(sq :* (sq :> 0))
}
end
