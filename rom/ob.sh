#!/bin/bash
bash /mnt/c/Users/Dell/Documents/T813-Tune/build/opt.sh >/dev/null
bash /mnt/c/Users/Dell/Documents/T813-Tune/build/wififix.sh
bash /mnt/c/Users/Dell/Documents/T813-Tune/build/memfdver.sh
bash /mnt/c/Users/Dell/Documents/T813-Tune/build/rfsfix.sh
bash /mnt/c/Users/Dell/Documents/T813-Tune/build/dbgfix.sh
exec bash /mnt/c/Users/Dell/Documents/T813-Tune/build/build.sh
