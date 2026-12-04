# Slot chooser of the RAUC A/B image, RAUC's U-Boot boot counting scheme:
# BOOT_ORDER lists the slots by priority and BOOT_<slot>_LEFT counts the
# attempts left to each. The first slot of BOOT_ORDER with an attempt left
# boots, one attempt fewer; Linux marks it good (3 attempts again) once
# booted. The state lives in /bootstate.txt of this partition, not in
# U-Boot's environment, and the RAUC backend of Linux edits the same file.
#
# Run by boot_userdata of the Citronics U-Boot, ud_dev being the userdata
# partition as a block device. Partitions: 1 this one, 2 and 3 /boot of
# slots A and B, 5 and 6 their root filesystems, 7 the data.

setenv BOOT_ORDER "A B"
setenv BOOT_A_LEFT 3
setenv BOOT_B_LEFT 3
if load blkmap ${ud_dev}:1 ${kernel_addr_r} /bootstate.txt; then
	env import -t ${kernel_addr_r} ${filesize} BOOT_ORDER BOOT_A_LEFT BOOT_B_LEFT
fi

setenv rauc_slot
for slot in ${BOOT_ORDER}; do
	if test -z "${rauc_slot}" && test "${slot}" = A && test ${BOOT_A_LEFT} -gt 0; then
		setexpr BOOT_A_LEFT ${BOOT_A_LEFT} - 1
		setenv rauc_slot A
		setenv rauc_boot 2
		setenv rauc_root 5
	elif test -z "${rauc_slot}" && test "${slot}" = B && test ${BOOT_B_LEFT} -gt 0; then
		setexpr BOOT_B_LEFT ${BOOT_B_LEFT} - 1
		setenv rauc_slot B
		setenv rauc_boot 3
		setenv rauc_root 6
	fi
done

if test -z "${rauc_slot}"; then
	echo "RAUC: no attempt left on any slot, giving both 3 again"
	setenv BOOT_A_LEFT 3
	setenv BOOT_B_LEFT 3
fi

env export -t ${kernel_addr_r} BOOT_ORDER BOOT_A_LEFT BOOT_B_LEFT
fatwrite blkmap ${ud_dev}:1 ${kernel_addr_r} /bootstate.txt ${filesize}

if test -z "${rauc_slot}"; then
	reset
fi

echo "RAUC: booting slot ${rauc_slot} (A: ${BOOT_A_LEFT} left, B: ${BOOT_B_LEFT} left)"
load blkmap ${ud_dev}:${rauc_boot} ${kernel_addr_r} /zImage
load blkmap ${ud_dev}:${rauc_boot} ${fdt_addr_r} /qcom-msm8974pro-fairphone-fp2.dtb
load blkmap ${ud_dev}:${rauc_boot} ${ramdisk_addr_r} /initramfs.gz
setenv bootargs "earlycon=msm_serial_dm,0xf991e000 console=ttyMSM0,115200 console=tty1 msm.vram=192m msm.allow_vram_carveout=1 fbcon=rotate:1 fbcon=font:TER16x32 bootpart=/dev/mmcblk0p20p${rauc_boot} rootfs=/dev/mmcblk0p20p${rauc_root} rauc.slot=${rauc_slot}"
bootz ${kernel_addr_r} ${ramdisk_addr_r}:${filesize} ${fdt_addr_r}
