#!/bin/bash
# run_k.sh <script>: kernel build in t813los (no Docker), python2 first in PATH
export PATH=/w/pybin:$PATH
nice -n 5 bash /out/scripts/$1 > /root/${1%.sh}.log 2>&1; echo "EXIT=$?" >> /root/${1%.sh}.log