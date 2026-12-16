ZineROM OneUI 7 For A52s - Optional Root (Magisk v31.1)
=======================================================

This ZIP is optional. ZineROM works normally without root.

What it does
------------
- Verifies the device is Samsung Galaxy A52s 5G (SM-A528B / a52sxq).
- Backs up the current boot partition to:
    /sdcard/ZineROM_Root_Backup/boot_stock_<timestamp>.img
    /sdcard/ZineROM_Root_Backup/boot_stock.img
- Patches the current boot image with the official Magisk v31.1 boot patcher.
- Keeps the existing Zine Kernel Optimized kernel payload unchanged.
- Writes the patched boot image back to the boot partition.
- Copies the official Magisk v31.1 app to /sdcard/Download/Magisk-v31.1.apk.

How to install
--------------
1. Flash this ZIP in TWRP.
2. Reboot to Android.
3. Install /sdcard/Download/Magisk-v31.1.apk and open Magisk once.

How to restore (remove root)
----------------------------
Option A - TWRP:
  1. Copy /sdcard/ZineROM_Root_Backup/boot_stock.img to your PC if you want a copy.
  2. TWRP > Install > Install Image > select boot_stock.img > Boot.
  3. Reboot.

Option B - Restore ZIP:
  Flash ZineROM_A52s_Root_Restore.zip in TWRP. It writes the saved
  /sdcard/ZineROM_Root_Backup/boot_stock.img back to the boot partition.

Option C - Reflash the ROM:
  Reflash the ZineROM OneUI 7 For A52s ZIP. It replaces the boot image with
  the unrooted Zine Kernel Optimized boot image.

Notes
-----
- Do not flash this ZIP on another device.
- The Magisk app is the official v31.1 release from topjohnwu/Magisk
  (GPL-3.0). See LICENSE_Magisk.txt.
- The boot image is patched with KEEPVERITY=true and KEEPFORCEENCRYPT=true.
- This package was verified structurally and with the official Magisk
  boot_patch.sh on the Zine Kernel Optimized boot image, but it was not
  flashed on a physical Galaxy A52s 5G in this environment.
