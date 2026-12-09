* Runs all orstata examples
* Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria
version 14.0
foreach f in orsimplex_examples ortransport_examples orassign_examples orqueue_examples {
    capture findfile `f'.do
    if _rc {
        di as err "`f'.do not found; place it in the working directory"
        continue
    }
    do `"`r(fn)'"'
}
