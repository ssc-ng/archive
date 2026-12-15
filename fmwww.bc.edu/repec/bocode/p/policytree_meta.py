"""Version and audit metadata for the policytree package; no Stata side effects.

Formerly cmlpy/__init__.py held __version__; that file was removed in the
SSC filename-collision fix (v0.4.0) and the version constant moved here.
"""
import sys
import platform
import numpy as np
import sklearn
import econml

__version__ = "0.4.0"


def versions():
    return {
        "policytree": __version__,
        "python": sys.version.split()[0],
        "numpy": np.__version__,
        "sklearn": sklearn.__version__,
        "econml": econml.__version__,
        "platform": platform.platform(),
    }
