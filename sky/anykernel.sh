### AnyKernel3 Ramdisk Mod Script
## SkyNova custom build for POCO M6 Pro 5G / Redmi 12 5G (sky)
## Based on osm0sis AnyKernel3 + WildKernels gki-2.0 script

### AnyKernel setup
# global properties
properties() { '
kernel.string=SkyNova Kernel 5.10.236-sky | POCO M6 Pro 5G (sky) | SukiSU-Nova + built-in SUSFS
do.devicecheck=1
do.modules=0
do.systemless=0
do.cleanup=1
do.cleanuponabort=0
do.check_boot_version=0
device.name1=sky
device.name2=sky_p_in
device.name3=23076PC4BI
device.name4=
device.name5=
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
keycheck.timeout=10
'; } # end properties


### AnyKernel install
## boot shell variables
block=boot
is_slot_device=auto
ramdisk_compression=auto
patch_vbmeta_flag=auto
no_magisk_check=1

# import functions/variables and setup patching - see for reference (DO NOT REMOVE)
. tools/ak3-core.sh

# GKI check: SkyNova is built only for the android12-5.10 GKI branch
kernel_version=$(cat /proc/version | awk -F '-' '{print $1}' | awk '{print $3}')
case $kernel_version in
    5.10*) ksu_supported=true ;;
    *) ksu_supported=false ;;
esac

ui_print " " "  -> SkyNova Kernel for POCO M6 Pro 5G (sky) | GKI 5.10 supported: $ksu_supported"
$ksu_supported || abort "  -> Unsupported kernel base: SkyNova requires a GKI 5.10 kernel."

# boot install
split_boot

if [ -f "$SPLITIMG/ramdisk.cpio" ]; then
    unpack_ramdisk
    write_boot
else
    flash_boot
fi

ui_print " "
ui_print "SkyNova Kernel 5.10.236-sky"
ui_print "Device: POCO M6 Pro 5G / Redmi 12 5G / Redmi 12R (sky)"
ui_print "Root: SukiSU-Nova (built-in KernelSU) + built-in SUSFS"
ui_print " "
