# Notes on partitioning

On Android devices, you can’t always reshape the partition table. Sometimes, the stock bootloader will not even boot if you mess with it. I have no idea if that’s the case on the Fairphone2 but for the sake of safety, we won't mess up with it's internal partition table.

The systems you build will therefore need to be flashed inside an existing Android partition. The biggest partition available on the device is the `userdata`.


### My setup doesn't require multiple partitions

In cas you don't need to split your rootfs from your boot partition, or have a dedicated application partition mounted in read-write and your roots in read only, then you can condigure your 'genimage.cfg' as such:

```bash
image userdata.img {
    hdimage {
        partition-table-type="none"
    }

    partition rootfs {
        image = "rootfs.ext3"
    }
}
```

Since you want to simply "replace" the content on the userdata partition, your output image `userdata.img` in this example, should not have a partition table of its own. The kernel can then mount it with `root=PARTLABEL=userdata rootwait`, with the kernel, device tree and `/extlinux/extlinux.conf` inside that filesystem for U-Boot to find. There is no need for an initramfs in this case. Such an image boots only from the eMMC.

### I need to split my boot partition from my root partition or have a more complex setup

In most cases, you want something more elaborate that the previously described setup. Which means that you will create an image that has more than one partitions in it. But if there are multiple partitions, it means we will need a dedicated partition table. It therefore means that we will flash an image containing a partition table inside an existing partition, creating a set of "subpartitions". The issue it that the kernel can't read in subpartitions by default and it won't boot and mount our rootfs like previously.

In order to boot, the system then relies on a custom initramfs to map the subpartitions to “real” device files thanks to `kpartx` and then mounts them and switches to the root filesystem.

In order to know what partitions to look for, 2 command line parameters need to be passed to the kernel. The parameters `rootfs=` and `bootpart=` allow us to tell the initramfs where to look for the boot partition and the root file system partition.

When building a firmware for the fairphone 2 or a fairphone 2 powered board like the Lemon, you need to take this specificity into consideration. For instance, let's say we want to create the following image:

| Image partition table              |
|------------------------------------|
| MBR                                |
| p1*: boot partition (ext2)         |
| p2*: rootfs (ext4)                 |
| p3: Application (ext4)             |

When we flash this entire image on the userdata partition (`mmcblk0p20`), kpartx maps its partitions as `/dev/mapper/mmcblk0p20p1` (boot), `…p2` (rootfs) and `…p3` (application); the initramfs also accepts them as `rootfs=/dev/mmcblk0p20p2`.

Mounting such "subpartitions" is not something the kernel supports out of the box, and we need a tool like `kpartx` to map them to device files we can use. That's what the initramfs does. It is included in this system thanks to the [citronics-initramfs](https://github.com/Citronics/initramfs) package present in this repository.

The Fairphone 2 images (`fairphone2_lime_defconfig`, `fairphone2_defconfig`) are built this way: an MBR with a `/boot` partition (ext2) and the root (ext4), named by UUID (`rootfs=UUID=… bootpart=UUID=…`). The initramfs looks for them on a USB disk, the microSD card, then in the eMMC's userdata partition, so the same image boots from any of the three, and grows the root to the end of its disk on the first boot.

### I want to have rootfs redundency and A/B partitioning

Please check the [lemon-rauc README.md](../buildroot-external/board/lemon_rauc/README.md)
