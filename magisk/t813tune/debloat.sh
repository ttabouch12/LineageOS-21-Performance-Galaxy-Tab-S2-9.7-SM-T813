#!/system/bin/sh
# v12 one-shot: drop full Google Play services + Play Store (microG stays), disable unused system apps on a Wi-Fi tablet.
# Reversible: pm enable <pkg>  /  reinstall APKs from backup/apks
for p in com.google.android.gms com.android.vending; do pm uninstall --user 0 $p 2>&1 | sed "s/^/$p: /"; done
for p in com.android.bips com.android.printservice.recommendation com.android.printspooler com.android.dreams.basic com.android.dreams.phototable \
  com.android.egg com.android.dynsystem com.android.DeviceAsWebcam com.android.federatedcompute.services com.android.ondevicepersonalization.services \
  com.android.healthconnect.controller com.android.health.connect.backuprestore com.android.emergency com.android.mms.service com.android.smspush \
  com.android.devicelockcontroller com.stevesoltys.seedvault org.calyxos.backup.contacts org.lineageos.updater com.android.wallpaper.livepicker \
  com.android.bookmarkprovider com.android.hotspot2.osulogin com.android.systemui.plugin.globalactions.wallet com.android.bluetoothmidiservice; do
  pm disable-user --user 0 $p >/dev/null 2>&1 && echo "disabled $p" || echo "skip $p"; done
