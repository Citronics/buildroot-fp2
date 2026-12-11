# Bootloader

Citronics boards are built on phones whose own bootloader cannot be replaced. It loads a second bootloader from the Android `boot` partition, where it expects a kernel, and that one boots Linux.

## Fairphone 2

The second bootloader is [U-Boot](https://github.com/Citronics/u-boot), the same as for the Citronics Debian images. The Fairphone 2 images build it: `output/images/u-boot-fp2.img`, also on the [U-Boot releases page](https://github.com/Citronics/u-boot/releases).

1. Reboot the phone in fastboot mode: Volume down while powering on; on the Lime carrier, Debug mode with the `DWN` and `TRIG` pins of the FP2 connector shorted at power-up ([wiki](https://wiki.citronics.eu/w/index.php?title=Board_configurations#Fastboot_/_recovery_access)).
2. Try it once without flashing: `fastboot boot u-boot-fp2.img`
3. Flash it: `fastboot flash boot u-boot-fp2.img`

U-Boot looks for a partition holding `extlinux/extlinux.conf`, in this order: a USB disk, the microSD card, then the image written to the eMMC's userdata partition. On the Lime carrier in Default mode the phone's USB port is a host and the USB disk sits on the carrier's hub; in Debug mode, and on the phone without an OTG adapter, the port is a USB device and U-Boot skips USB disks (an OTG adapter, or `setenv usb_mode host`, makes it a host).

The image's `extlinux.conf` has one entry, `Fairphone2`, for the phone and the Lime carrier: U-Boot chooses the device tree at each boot. It reads the battery presence from the charger and scans USB; the Lime carrier's USB hub (SMSC LAN9514, `0424:9514`) on the phone's port, with no battery, selects the carrier's tree (`qcom-msm8974pro-fairphone-fp2-rig.dtb`), anything else the phone's. It turns the display off when the bootloader did not light a panel, sets the charger's input voltage floor to 4.3 V without a battery, and passes what it found on the kernel command line (`citronics.carrier=limeboard|none citronics.battery=0|1 citronics.display=0|1`). In Debug mode the carrier's port is a USB device, the hub is not seen, and the board boots as a phone, with its USB network link to the computer.

A U-Boot older than `citronics-2027.01-rc2-00138` does not choose: it boots the phone's tree (`qcom/msm8974-fairphone-fp2.dtb` in the image), which on the Lime carrier leaves the second USB-A port off. Install the U-Boot of the image, or of the [U-Boot releases page](https://github.com/Citronics/u-boot/releases), before the image.

A U-Boot installed over an older one resets the environment the older one saved, keeping `pxe_label_override`, `usb_mode` and `bootdelay`. Update U-Boot with the same `fastboot flash boot` from LK fastboot.

The Buildroot images have no package manager: update a board by flashing a newer image, which replaces everything on it, data included.

## Lemon

The Lemon board is powered by a Fairphone 2 and boots with the same U-Boot: `lemon_defconfig` and `lemon_rauc_defconfig` build it too, as `output/images/u-boot-fp2.img`. Their images are written to the eMMC's userdata partition (`fastboot flash userdata output/images/sdcard.img`). The Lemon image boots the `extlinux.conf` of its first partition; the RAUC image boots the `boot.scr` of its first partition, which chooses the A/B slot (see the [lemon_rauc README](../buildroot-external/board/lemon_rauc/README.md)).
