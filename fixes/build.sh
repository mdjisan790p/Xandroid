#!/bin/bash
set -x
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a
ST=$HOME/.xa-state; mkdir -p "$ST"
SRC=$HOME/xandroid
JOBS=${JOBS:-4}
CCACHE_MAX=${CCACHE_MAX:-30G}
die() { echo "FAILED at: $1"; exit 1; }
done_step() { touch "$ST/$1"; }
is_done() { [ -f "$ST/$1" ]; }
if ! is_done deps; then
  if ! swapon --show | grep -q swapfile; then
    [ -f /swapfile ] || { fallocate -l 16G /swapfile && chmod 600 /swapfile && mkswap /swapfile; }
    swapon /swapfile
  fi
  apt-get update -qq
  for p in git-core gnupg flex bison build-essential zip curl zlib1g-dev gcc-multilib g++-multilib libc6-dev-i386 lib32ncurses-dev x11proto-core-dev libx11-dev lib32z-dev libgl1-mesa-dev libxml2-utils xsltproc unzip fontconfig ccache python3 python-is-python3 libncurses5 libtinfo5; do
    apt-get install -y -qq "$p" > /dev/null || echo "SKIPPED package: $p"
  done
  for l in ncurses tinfo; do
    [ -e /lib/x86_64-linux-gnu/lib$l.so.5 ] || ln -s /lib/x86_64-linux-gnu/lib$l.so.6 /lib/x86_64-linux-gnu/lib$l.so.5
  done
  curl -s https://storage.googleapis.com/git-repo-downloads/repo > /usr/local/bin/repo && chmod +x /usr/local/bin/repo
  git config --global user.email xandroid@local; git config --global user.name Xandroid
  done_step deps
fi
if ! is_done sync; then
  mkdir -p "$SRC" && cd "$SRC" || die sync
  [ -d .repo ] || repo init -u https://github.com/crdroidandroid/android.git -b 12.1 --depth=1 --no-repo-verify < /dev/null
  mkdir -p .repo/local_manifests
  rm -rf /tmp/treble_manifest /tmp/xa-scripts
  git clone --depth=1 -b android-12.0 https://github.com/phhusson/treble_manifest /tmp/treble_manifest || die treble_manifest
  cp /tmp/treble_manifest/*.xml .repo/local_manifests/; rm -f .repo/local_manifests/replace.xml
  git clone --depth=1 https://github.com/mdjisan790p/Xandroid /tmp/xa-scripts || die xa-scripts
  cp /tmp/xa-scripts/xandroid.xml .repo/local_manifests/xandroid.xml
  sed -i '/external\/exfat/d' .repo/local_manifests/manifest.xml
  ok=0
  for i in 1 2 3 4 5; do
    repo sync -c -j8 --no-tags --no-clone-bundle --optimized-fetch --prune --no-repo-verify && { ok=1; break; }
    sleep 30
  done
  [ $ok = 1 ] || die "repo sync"
  done_step sync
fi
if ! is_done patch; then
  cd "$SRC" || die patch
  rm -rf /tmp/patches-repo
  git clone --depth=1 -b 12.1 https://github.com/mdjisan790p/crDroid_gsi /tmp/patches-repo || die patches-repo
  bash /tmp/patches-repo/patches/apply-patches.sh /tmp/patches-repo || true
  cp /tmp/patches-repo/crDroid.mk device/phh/treble/
  (cd device/phh/treble && bash generate.sh crDroid) || die generate
  grep -q BUILD_BROKEN_DUP_RULES device/phh/treble/BoardConfig.mk || echo 'BUILD_BROKEN_DUP_RULES := true' >> device/phh/treble/BoardConfig.mk
  M=device/phh/treble/treble_arm64_bgN.mk
  grep -q 'LINEAGE_BUILD := treble' $M || echo 'LINEAGE_BUILD := treble' >> $M
  grep -q 'vendor/lineage/build/soong' $M || echo 'PRODUCT_SOONG_NAMESPACES += vendor/lineage/build/soong hardware/lineage/interfaces vendor/lineage' >> $M
  rm -rf external/chromium-webview
  sed -i '/health_charging_control_defaults/d' hardware/lineage/interfaces/health/aidl/default/Android.bp
  done_step patch
fi
cd "$SRC" || die cd
find vendor/partner_gms -name google.xml -delete 2>/dev/null
rm -rf vendor/partner_gms/etc/sysconfig vendor/partner_gms/etc/preferred-apps
[ -f vendor/partner_gms/apps/Velvet/Android.mk ] && sed -i '/usr\/srec/d' vendor/partner_gms/apps/Velvet/Android.mk
sed -i /SearchLauncherQuickStep/d vendor/partner_gms/products/gms.mk vendor/partner_gms/products/gms_eea_type4c.mk vendor/partner_gms/products/gms_eea_v2_type4c.mk
export USE_CCACHE=1 CCACHE_DIR=$HOME/ccache CCACHE_MAXSIZE=$CCACHE_MAX CCACHE_COMPRESS=1
CCACHE_EXEC=$(command -v ccache) || die "ccache not installed"; export CCACHE_EXEC
ccache -M "$CCACHE_MAX"
df -h "$HOME" | tail -1; free -g | head -2
source build/envsetup.sh
lunch treble_arm64_bgN-userdebug || die lunch
build/soong/soong_ui.bash --make-mode -j"$JOBS" systemimage || { tail -n 60 out/error.log; die build; }
ls -lh out/target/product/*/system.img
echo "BUILD_DONE. Download the image (scp), then DELETE the Linode: powered-off Linodes are still billed."
