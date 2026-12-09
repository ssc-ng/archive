* Certification script for the orstata umbrella command and shared helpers
* Author: Dr. Yusuf Toyin Yusuf, Kwara State University, Malete, Nigeria
cscript "orstata certification" adofile orstata _or_engine _or_fileopt _or_noopts
version 14.0

* ---------- 1. all files of the suite are installed ----------
foreach f in orstata.ado orsimplex.ado ortransport.ado orassign.ado orqueue.ado ///
    _or_engine.ado _or_fileopt.ado _or_noopts.ado orstata_engine.py ///
    orstata.sthlp orsimplex.sthlp ortransport.sthlp orassign.sthlp orqueue.sthlp {
    findfile `f'
}
orstata

* ---------- 2. built-in self-test ----------
orstata, selftest
assert r(failed) == 0
assert r(passed) >= 40

* ---------- 3. Python engine check (optional) ----------
orstata, checkpython
assert inlist(r(python_ok), 0, 1)
if r(python_ok) == 1 {
    orstata, selftest python
    assert r(failed) == 0
}

* ---------- 4. shared helpers ----------
_or_fileopt myfile, replace
assert `"`s(file)'"' == "myfile" & "`s(replace)'" == "replace"
_or_fileopt myfile
assert `"`s(file)'"' == "myfile" & "`s(replace)'" == ""
_or_fileopt "my results", dta
assert `"`s(file)'"' == "my results.dta"
_or_fileopt results.dta, replace dta
assert `"`s(file)'"' == "results.dta"
_or_engine
assert "`s(engine)'" == "mata"
_or_engine MATA
assert "`s(engine)'" == "mata"
rcof "_or_engine cplex" == 198
if c(stata_version) < 16 {
    rcof "_or_engine python" == 198
}

* ---------- 5. saving() leaves the data in memory untouched ----------
sysuse auto, clear
datasignature set
tempfile f
matrix c = (5, 4)
matrix A = (6, 4 \ 1, 2 \ -1, 1 \ 0, 1)
matrix b = (24 \ 6 \ 1 \ 2)
orsimplex, c(c) a(A) b(b) nosteps saving(`"`f'"', replace)
datasignature confirm
* without replace, an existing file is not overwritten
capture orsimplex, c(c) a(A) b(b) nosteps saving(`"`f'"')
assert _rc == 602
datasignature confirm

di as res "orstata certification completed successfully"
