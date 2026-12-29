{smcl}
{* *! version 1.0.0 28dec2026}{...}
{viewerjumpto "Syntax" "x13seas_setup##syntax"}{...}
{viewerjumpto "Description" "x13seas_setup##description"}{...}
{viewerjumpto "Installation" "x13seas_setup##installation"}{...}
{viewerjumpto "Remarks" "x13seas_setup##remarks"}{...}

{title:x13seas_setup — Download and install X-13ARIMA-SEATS}

{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:x13seas_setup}

{marker description}{...}
{title:Description}

{pstd}
{cmd:x13seas_setup} downloads the X-13ARIMA-SEATS executable and installs
it in an {cmd:x13} subdirectory of Stata's PERSONAL directory. The
executable is required by {help x13seas} to perform seasonal adjustment.

{marker installation}{...}
{title:Installation}

{pstd}
Install the {cmd:x13seas} package first, then run:

{phang2}{cmd:. x13seas_setup}{p_end}

{pstd}
The command downloads the platform-specific distribution from the
X-13 prebuilt distribution repository. On Windows it downloads and
extracts the ZIP distribution; on macOS and Linux it downloads the
corresponding archive or executable and sets the executable permission
where required.

{pstd}
The setup command is normally run once. It can be run again if the
X-13 executable needs to be reinstalled.

{marker remarks}{...}
{title:Remarks}

{pstd}
The default installation location is the {cmd:x13} subdirectory of
Stata's PERSONAL directory. The main command checks this location
automatically, so users normally do not need to specify an executable
path manually.

{pstd}
If X-13 is installed in a different location, specify its location
using the {cmd:x13path()} option of {help x13seas}, or define the
global macro {cmd:X13PATH}.

{pstd}
An internet connection is required to download the executable.
The downloaded X-13 program is third-party software maintained by
the X-13 prebuilt distribution project; it is not bundled with this
Stata package.

{title:Author}

{pstd}
Hamid Adebayo Muili{break}
Email: {browse "mailto:hamidmuili@gmail.com":hamidmuili@gmail.com}

{title:Also see}

{psee}
{help x13seas}
