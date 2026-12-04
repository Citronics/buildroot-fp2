# Lemon RAUC A/B example

`lemon_rauc_defconfig` builds an image for the Lemon board (a Fairphone 2)
with two complete system slots, A and B, updated with
[RAUC](https://rauc.readthedocs.io/): an update is written to the slot not
running, which boots next; a slot that fails to boot three times in a row
gives way to the other one.

It is an example of the mechanism, with test signing keys, not a product
image.

## Boot

The phone's bootloader starts the [Citronics U-Boot](https://github.com/Citronics/u-boot),
built by this configuration (`u-boot-fp2.img`). U-Boot runs the `boot.scr`
of the first partition of the image in the userdata partition. That script
([boot.cmd](boot.cmd)) chooses the slot with RAUC's U-Boot boot counting
scheme:

- `BOOT_ORDER` lists the slots by priority (`A B` or `B A`);
- `BOOT_A_LEFT` and `BOOT_B_LEFT` count the boot attempts left to each slot
  (3 for a good slot, 0 for a bad one);
- the first slot of `BOOT_ORDER` with an attempt left boots, with one
  attempt fewer; once booted, Linux marks it good (`S99rauc`), which gives it
  its 3 attempts back;
- when no slot has an attempt left, both get 3 again and the board restarts.

The state is the text file `bootstate.txt` of the first partition (FAT),
which U-Boot writes with `fatwrite` and Linux mounts on `/mnt/bootstate`; RAUC
edits it through the custom backend
`/usr/lib/rauc/bootloader-custom-backend.sh`. It is not kept in U-Boot's
environment, so that a later U-Boot does not boot with the saved environment
of an older one. Without the file, the state is `BOOT_ORDER=A B` with 3
attempts each.

The script loads the kernel, device tree and initramfs from the slot's
`/boot` partition and starts the kernel with `bootpart=` and `rootfs=` naming
the slot's partitions and `rauc.slot=` its name.

## Partitions

The image (`sdcard.img`) is written to the eMMC's userdata partition
(`/dev/mmcblk0p20`), where the initramfs maps its partitions to
`/dev/mmcblk0p20p<n>` (see [partitioning](../../../docs/partitioning.md)):

| Partition | Content | Mounted on |
|---|---|---|
| p1 `bootstate` (FAT, 16M) | `boot.scr`, `bootstate.txt`; never updated | `/mnt/bootstate` |
| p2 `boot-a` (ext2, 64M) | `/boot` of slot A | `/boot` when A runs |
| p3 `boot-b` (ext2, 64M) | `/boot` of slot B | `/boot` when B runs |
| p4 | extended partition holding p5 to p7 | |
| p5 `rootfs-a` (ext4, 300M) | root of slot A | `/` when A runs |
| p6 `rootfs-b` (ext4, 300M) | root of slot B | `/` when B runs |
| p7 `data` (ext4, 512M) | kept across updates, RAUC's slot status | `/mnt/data` |

## Build

```sh
make -C buildroot O=$PWD/output BR2_EXTERNAL=$PWD/buildroot-external lemon_rauc_defconfig
make -C output
```

The first build generates a test CA (`scripts/generate-certs.sh`) in
`overlay/etc/rauc/`: the certificate goes into the image, the key stays on
the build host and signs the bundles. Use your own CA for anything but a
test.

`output/images` then holds:

- `sdcard.img`: the A/B image, both slots holding this build;
- `update.raucb`: a RAUC bundle of this build (the `/boot` image and the
  root filesystem);
- `u-boot-fp2.img`: U-Boot.

## Install

With the phone in fastboot mode (Volume down while powering on):

```sh
fastboot flash boot output/images/u-boot-fp2.img
fastboot flash userdata output/images/sdcard.img
fastboot reboot
```

A U-Boot installed over an older one keeps the older one's saved
environment: run `env default -a; saveenv` at its prompt once (a key on the
serial console during the boot delay).

## Update

```sh
scp output/images/update.raucb root@<device>:/mnt/data/
ssh root@<device> rauc install /mnt/data/update.raucb
ssh root@<device> reboot
```

RAUC writes the bundle to the other slot and puts it first in `BOOT_ORDER`
with 3 attempts. The new slot boots and marks itself good; if it fails three
times, U-Boot boots the previous slot again.

`/etc/init.d/S99rauc status` shows RAUC's view of the slots and the boot
state. To go back to the other slot by hand:

```sh
rauc status mark-active other
reboot
```

## Files

- [boot.cmd](boot.cmd): the slot chooser, made into `boot.scr` by
  `scripts/post-image.sh`
- [genimage.cfg](genimage.cfg): the partitions
- `overlay/etc/rauc/system.conf`: the slots for RAUC
- `overlay/usr/lib/rauc/bootloader-custom-backend.sh`: RAUC's access to the
  boot state
- `overlay/etc/init.d/S99rauc`: marks the booted slot good
- `scripts/create-rauc-bundle.sh`: the bundle
- [manifest.raucm.example](manifest.raucm.example): a manifest to start a
  custom bundle from
