#!/system/bin/sh
# Disables system apps that are unused on a Wi-Fi-only SM-T813 used as a streaming second screen.
# Reversible: sh debloat.sh restore   (runs pm enable on the same list)
PKGS="com.android.DeviceAsWebcam com.android.adservices.api com.android.ondevicepersonalization.services
com.android.federatedcompute.services com.android.healthconnect.controller com.android.health.connect.backuprestore
com.android.bips com.android.printservice.recommendation com.android.printspooler com.android.nfc
com.android.dreams.basic com.android.dreams.phototable com.android.egg com.android.cts.ctsshim com.android.cts.priv.ctsshim
com.android.dynsystem com.android.emergency com.android.wallpaper.livepicker com.android.systemui.plugin.globalactions.wallet
com.android.systemui.accessibility.accessibilitymenu com.stevesoltys.seedvault org.calyxos.backup.contacts
org.lineageos.updater org.lineageos.recorder org.lineageos.eleven org.lineageos.etar org.lineageos.jelly com.android.gallery3d
com.android.bookmarkprovider com.android.wallpaperbackup com.android.sharedstoragebackup com.android.hotspot2.osulogin
com.android.simappdialog com.android.bluetoothmidiservice"
for p in $PKGS; do
  if [ "$1" = restore ]; then pm enable $p; else pm disable-user --user 0 $p; fi
done