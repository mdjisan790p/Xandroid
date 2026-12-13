#!/bin/bash
G='\033[1;32m'; B='\033[1;34m'; R='\033[1;31m'; N='\033[0m'
step(){ echo -e "${B}[+]${N} $1"; }; ok(){ echo -e "${G}[✓]${N} $1"; }
cd /tmp/xandroid || exit 1
step "Part 2 fix: treble device + build"
export USE_CCACHE=1 CCACHE_DIR=/kaggle/working/ccache CCACHE_MAXSIZE=15G; mkdir -p $CCACHE_DIR
if [ ! -d device/phh/treble ]; then
 step "Downloading treble manifest..."
 git clone --depth=1 https://github.com/phhusson/treble_manifest -b android-12.0 /tmp/treble_manifest
 cp /tmp/treble_manifest/*.xml .repo/local_manifests/ 2>/dev/null; rm -f .repo/local_manifests/replace.xml
 step "Syncing treble projects..."
 repo sync -c -j4 --no-tags --no-clone-bundle device/phh/treble vendor/hardware_overlay vendor/partner_gms vendor/vndk-tests vendor/interfaces 2>&1 | tail -5
fi
ls device/phh/treble/generate.sh && ok "Treble device ready"
cp /tmp/patches-repo/crDroid.mk device/phh/treble/ 2>/dev/null || curl -sL https://raw.githubusercontent.com/mdjisan790p/crDroid_gsi/12.1/crDroid.mk -o device/phh/treble/crDroid.mk
cd device/phh/treble && bash generate.sh crDroid; cd /tmp/xandroid
ok "Product generated"
source build/envsetup.sh > /dev/null 2>&1
lunch treble_arm64_bgN-userdebug > /kaggle/working/lunch.log 2>&1
if [ $? -eq 0 ]; then ok "Lunch done"; tail -5 /kaggle/working/lunch.log; else echo -e "${R}[x] Lunch error${N}"; tail -30 /kaggle/working/lunch.log; exit 1; fi
step "Building system image..."
make -j4 systemimage > /kaggle/working/build.log 2>&1 &
PID=$!
while kill -0 $PID 2>/dev/null; do PCT=$(grep -oE '\[[0-9]+% [0-9]+/[0-9]+\]' /kaggle/working/build.log | tail -1); echo -ne "\r${B}[+]${N} Building $PCT   "; sleep 20; done
wait $PID; RC=$?; echo
if [ $RC -eq 0 ]; then ok "Build done"; ls -lh out/target/product/*/system.img; cp out/target/product/*/system.img /kaggle/working/Xandroid-12.1-arm64_ab.img; ok "Image saved"; else echo -e "${R}[x] Build error${N}"; tail -40 /kaggle/working/build.log; exit 1; fi
echo -e "${G}[✓] Done - Part 2 sesh${N}"
