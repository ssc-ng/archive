*! _xtvol_load 1.1.0  13dec2026
*! Authors: Muktar Sabi Adamu and Yusuf Toyin Yusuf, Kwara State University
*! Loads the Mata engine of the xtvol suite once per session.
program define _xtvol_load
    version 15
    * xv__loaded() is the last function defined in xtvol.mata: if it can be
    * called, the whole engine is already in memory and nothing is reloaded.
    capture mata: xv__loaded()
    if _rc {
        * clear anything left over from an earlier, interrupted load
        capture mata: mata drop xv__S
        capture mata: mata drop xv__D
        capture mata: mata drop xv_*()
        capture mata: mata drop xv_*()
        quietly findfile xtvol.mata
        quietly run `"`r(fn)'"'
    }
end
