# Buildroot for Citronics boards

This repository builds Buildroot images for the Citronics supported devices:
* [Fairphone 2](./docs/fairphone2.md), on the Lime carrier board (`fairphone2_lime_defconfig`) or as a phone (`fairphone2_defconfig`)
* Lemon (`lemon_defconfig`), and an A/B update example with RAUC (`lemon_rauc_defconfig`, see its [README](./buildroot-external/board/lemon_rauc/README.md))

All of them boot with the Citronics U-Boot, which they build.

These images are examples to start a product from, not products: they log in as `root` with the password `root`, over SSH too. Change the password, or the login, before putting a board on a network you do not control.

The Fairphone 2 images run the same kernel (6.12, [linux-msm8x74](https://github.com/mlainez/linux-msm8x74) `6.12/release`), initramfs and U-Boot as the Citronics Debian images. The [bootloader documentation](./docs/bootloader.md) explains how the phone starts them, the [partitioning documentation](./docs/partitioning.md) how the eMMC is used.

Built images are published on the [releases page](https://github.com/Citronics/buildroot-fp2/releases): `nightly` from `main`, and one release per `v*` tag.

## Build a Fairphone 2 image

```sh
git clone --recurse-submodules https://github.com/Citronics/buildroot-fp2.git
cd buildroot-fp2
make -C buildroot O=$PWD/output BR2_EXTERNAL=$PWD/buildroot-external fairphone2_lime_defconfig
make -C output
```

`output/images` then holds:

* `buildroot-lime-fp2.img` (`buildroot-fp2.img` for `fairphone2_defconfig`): the disk image, a `/boot` partition and the root, both found by UUID
* `u-boot-fp2.img`: U-Boot, built from [Citronics/u-boot](https://github.com/Citronics/u-boot), as the boot image the phone's bootloader loads

## Install

1. Install U-Boot once: with the phone in fastboot mode, `fastboot flash boot u-boot-fp2.img` ([details](./docs/bootloader.md)). Over an older U-Boot, run `env default -a; saveenv` at its prompt once, or its saved environment keeps the old boot order.
2. Decompress a downloaded image (`xz -d buildroot-lime-fp2.img.xz`) and write it to one of:
   * a USB disk or a microSD card, the whole disk and not a partition: `dd if=buildroot-lime-fp2.img of=/dev/sdX bs=4M conv=fsync`. When the phone's USB port is a host (the Lime in Default mode, or an OTG adapter), U-Boot boots a USB disk first; then the microSD card, then the eMMC.
   * the eMMC, as a sparse image (`img2simg` is in Debian's `android-sdk-libsparse-utils`), with the phone in fastboot mode:
     ```sh
     img2simg buildroot-lime-fp2.img sparse-buildroot-lime-fp2.img
     fastboot flash userdata sparse-buildroot-lime-fp2.img
     ```
3. Boot. The first boot grows the root filesystem to the end of its disk.

Log in on the serial console (`ttyMSM0`, 115200) or with `ssh root@<address>`, password `root`. When the phone's USB port is a USB device (always on the phone, in Debug mode on the Lime), the phone is a USB network adapter: it takes the first address of a /30 in 10.250.0.0/16 derived from its eMMC serial, and gives the computer the second by DHCP (`ip addr` on the computer shows it).

## Standard buildroot README

Buildroot is a simple, efficient and easy-to-use tool to generate embedded
Linux systems through cross-compilation.

The documentation can be found in docs/manual. You can generate a text
document with 'make manual-text' and read output/docs/manual/manual.text.
Online documentation can be found at http://buildroot.org/docs.html

To build and use the buildroot stuff, do the following:

1) run 'make menuconfig'
2) select the target architecture and the packages you wish to compile
3) run 'make'
4) wait while it compiles
5) find the kernel, bootloader, root filesystem, etc. in output/images

You do not need to be root to build or run buildroot.  Have fun!

Buildroot comes with a basic configuration for a number of boards. Run
'make list-defconfigs' to view the list of provided configurations.

Please feed suggestions, bug reports, insults, and bribes back to the
buildroot mailing list: buildroot@buildroot.org
You can also find us on #buildroot on OFTC IRC.

If you would like to contribute patches, please read
https://buildroot.org/manual.html#submitting-patches
