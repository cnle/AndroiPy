#!/usr/bin/env bash
set -euo pipefail

# Python is embedded by the Chaquopy Gradle plugin during the APK build.
# No Termux archive or placeholder usr.tar is generated.
echo "Chaquopy will package CPython 3.11 and androipy_runner.py into the APK."
