#!/bin/bash
G='\033[1;32m'; B='\033[1;34m'; R='\033[1;31m'; N='\033[0m'
step(){ echo -e "${B}[+]${N} $1"; }; ok(){ echo -e "${G}[✓]${N} $1"; }
bar(){ local p=$1; local f=$((p/5)); local e=$((20-f)); printf "\r${B}[${N}"; printf "%${f}s" | tr ' ' '#'; printf "%${e}s" | tr ' ' '-'; printf "${B}]${N} %d%% %s" "$p" "$2"; }
step "Part 1 slim: Xandroid source (kernel/boot bad)"
mkdir -p /tmp/xandroid && cd /tmp/xandroid || exit 1
apt-get update -qq >/dev/null 2>&1
apt-get install -y -qq git-core gnupg flex bison build-essential zip curl zlib1g-dev gcc-multilib g++-multilib libc6-dev-i386 libncurses5 lib32ncurses5-dev x11proto-core-dev libx11-dev lib32z-dev libgl1-mesa-dev libxml2-utils xsltproc unzip fontconfig ccache python3 >/dev/null 2>&1
ok "Tools installed"
curl -s https://storage.googleapis.com/git-repo-downloads/repo > /usr/local/bin/repo && chmod +x /usr/local/bin/repo
git config --global user.email xandroid@local; git config --global user.name Xandroid
repo init -u https://github.com/crdroidandroid/android.git -b 12.1 --depth=1 --no-repo-verify < /dev/null
mkdir -p .repo/local_manifests
git clone --depth=1 -b android-12.0 https://github.com/phhusson/treble_manifest /tmp/treble_manifest
cp /tmp/treble_manifest/*.xml .repo/local_manifests/; rm -f .repo/local_manifests/replace.xml
printf '%s\n' '<?xml version="1.0" encoding="UTF-8"?>' '<manifest>' '<remote name="xandroid" fetch="https://github.com/mdjisan790p" />' '<remove-project name="crdroidandroid/android_frameworks_base" />' '<remove-project name="crdroidandroid/android_vendor_crdroid" />' '<remove-project name="crdroidandroid/android_packages_apps_crDroidSettings" />' '<remove-project name="crdroidandroid/android_packages_apps_Settings" />' '<remove-project name="crdroidandroid/android_packages_apps_Launcher3" />' '<project path="frameworks/base" name="android_frameworks_base" remote="xandroid" revision="12.1" />' '<project path="vendor/lineage" name="android_vendor_crdroid" remote="xandroid" revision="12.1" />' '<project path="packages/apps/crDroidSettings" name="android_packages_apps_crDroidSettings" remote="xandroid" revision="12.1" />' '<project path="packages/apps/Settings" name="android_packages_apps_Settings" remote="xandroid" revision="12.1" />' '<project path="packages/apps/Launcher3" name="android_packages_apps_Launcher3" remote="xandroid" revision="12.1" />' '</manifest>' > .repo/local_manifests/xandroid.xml
ok "Manifests set"
step "Downloading slim source..."
repo sync -c -j4 --no-tags --no-clone-bundle --optimized-fetch --prune --no-repo-verify > /kaggle/working/sync.log 2>&1 &
PID=$!
while kill -0 $PID 2>/dev/null; do SZ=$(du -sm . 2>/dev/null | cut -f1); P=$((10+SZ*85/80000)); [ $P -gt 95 ] && P=95; bar $P "downloading ${SZ}MB"; sleep 15; done
wait $PID; RC=$?; echo
if [ $RC -ne 0 ]; then echo -e "${R}[x] Sync error${N}"; tail -20 /kaggle/working/sync.log; exit 1; fi
ok "Source downloaded"; du -sh .
step "Cleaning kernel/boot/.repo (jaga bachano)..."
rm -rf kernel .repo/project-objects .repo/projects
ok "Cleaned"; du -sh .; df -h / | tail -1
echo -e "${G}[✓] Done - Part 1 sesh${N}"
