#!/bin/bash
G='\033[1;32m'; B='\033[1;34m'; Y='\033[1;33m'; R='\033[1;31m'; N='\033[0m'
step(){ echo -e "${B}[+]${N} $1"; }; ok(){ echo -e "${G}[✓]${N} $1"; }
cd /tmp/xandroid || exit 1
step "Part 2: patch + build"
export USE_CCACHE=1 CCACHE_DIR=/kaggle/working/ccache CCACHE_MAXSIZE=15G
mkdir -p $CCACHE_DIR
step "Downloading GSI patches..."
rm -rf /tmp/patches-repo
git clone --depth=1 -b 12.1 https://github.com/mdjisan790p/crDroid_gsi /tmp/patches-repo
ok "Patches downloaded"
step "Applying patches..."
bash /tmp/patches-repo/patches/apply-patches.sh /tmp/patches-repo > /kaggle/working/patch.log 2>&1
if [ $? -eq 0 ]; then ok "Patches applied"; else echo -e "${R}[x] Patch error${N}"; tail -30 /kaggle/working/patch.log; exit 1; fi
step "Build setup..."
source build/envsetup.sh > /dev/null 2>&1
lunch treble_arm64_bgN-userdebug > /kaggle/working/lunch.log 2>&1
if [ $? -eq 0 ]; then ok "Lunch done"; tail -5 /kaggle/working/lunch.log; else echo -e "${R}[x] Lunch error${N}"; tail -30 /kaggle/working/lunch.log; exit 1; fi
step "Building system image... onek somoy lagbe"
make -j4 systemimage > /kaggle/working/build.log 2>&1 &
PID=$!
while kill -0 $PID 2>/dev/null; do PCT=$(grep -oE '\[[0-9]+% [0-9]+/[0-9]+\]' /kaggle/working/build.log | tail -1); echo -ne "\r${B}[+]${N} Building $PCT   "; sleep 20; done
wait $PID; RC=$?; echo
if [ $RC -eq 0 ]; then ok "Build done"; ls -lh out/target/product/*/system.img; cp out/target/product/*/system.img /kaggle/working/Xandroid-12.1-arm64_ab.img; ok "Image saved /kaggle/working"; else echo -e "${R}[x] Build error${N}"; tail -40 /kaggle/working/build.log; exit 1; fi
echo -e "${G}[✓] Done - Part 2 sesh${N}"
