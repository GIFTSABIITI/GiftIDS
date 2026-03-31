#!/usr/bin/env python3

import sys
import subprocess

# RUSTC_WRAPPER to disable coverage for external crates
# and so save disk space when running giftids-verify with many profraw files
if len(sys.argv) > 4 and sys.argv[2] == '--crate-name' and not sys.argv[3].startswith("giftids"):
    try:
        sys.argv.remove("-Cinstrument-coverage")
    except:
        pass
result = subprocess.run(sys.argv[1:])
sys.exit(result.returncode)
