![OpenWrt logo](include/logo.png)

OpenWrt Project is a Linux operating system targeting embedded devices. Instead
of trying to create a single, static firmware, OpenWrt provides a fully
writable filesystem with package management. This frees you from the
application selection and configuration provided by the vendor and allows you
to customize the device through the use of packages to suit any application.
For developers, OpenWrt is the framework to build an application without having
to build a complete firmware around it; for users this means the ability for
full customization, to use the device in ways never envisioned.

Sunshine!

## Aruba AP-344 test images (this fork)

This branch adds the Aruba AP-344 (BCM4908, two BCM4366c0 radios). Both radios
run the experimental SoftMAC driver b43-next (its b67 part). brcmfmac is in the
image too. This is a test image, not for daily use, and not in OpenWrt.

**Get the images.** The workflow "Aruba AP-344 images" builds them. The
artifact `aruba-ap344-images` of a run has:

- `openwrt-bcm4908-generic-aruba_ap-344-initramfs.bin`: RAM boot. NAND stays read-only.
- `openwrt-bcm4908-generic-aruba_ap-344-nand-initramfs.bin`: RAM boot, installs to NAND.
- `openwrt-bcm4908-generic-aruba_ap-344-nand-squashfs.sysupgrade.bin`: the NAND image.
- `sha256sums`: check the files with `sha256sum -c sha256sums`.

To build them yourself: `.github/ap344/build.sh <output directory>`.

You need the serial console (9600 baud) at the `apboot>` prompt and a TFTP server
on a PC cabled to port E1.

**1. Test from RAM first.** Nothing is written to flash. At the `apboot>` prompt:

    setenv serverip <IP of the TFTP server>
    setenv autostart no
    setenv ethact eth1
    tftpboot openwrt-bcm4908-generic-aruba_ap-344-initramfs.bin
    bootm 0x8000000

Then open `http://192.168.1.1` or `ssh root@192.168.1.1` on port E1. Set a root
password. Wi-Fi is off: set your country, then a channel and a network. A power
cycle without the TFTP step starts the stock OS again.

**2. Install to NAND** only after a good RAM test, and after a full backup of the
NAND. From the RAM test, copy each partition of `/proc/mtd` to your PC, for example
`ssh root@192.168.1.1 cat /dev/mtd0 > mtd0.bin`. OpenWrt replaces the second stock OS (UBI volume `aos1`).
apboot, the first stock OS and the radio data stay.

1. RAM boot `aruba_ap-344-nand-initramfs.bin` as above.
2. Copy the sysupgrade image to `/tmp`, check its sha256, then run
   `sysupgrade -n /tmp/openwrt-bcm4908-generic-aruba_ap-344-nand-squashfs.sysupgrade.bin`.
   Stop the next boot at the `apboot>` prompt.
3. Start it once:

       setenv owrt 'ping <IP of the TFTP server>; ubi part aos && ubi read 0x8000000 aos1 && bootm 0x8000000'
       run owrt

   The `ping` makes apboot load the firmware of the 2.5G port E0. It may fail.
4. After a good start, at a fresh prompt, set `owrt` again as in step 3, then:

       setenv bootcmd 'run owrt; boot ap'
       saveenv

Upgrades: `sysupgrade /tmp/<...-nand-squashfs.sysupgrade.bin>` keeps the settings.
`sysupgrade` refuses images that would erase the stock data.

**Way back to the stock OS:** `boot ap` at the `apboot>` prompt starts it once.
`purgeenv` resets the apboot settings, so the stock OS starts by default. These
ways back were not tested. There is no boot counter: if OpenWrt crashes after the
kernel starts, the AP restarts until you stop it on the serial console.

**Radios.** `/etc/config/b43-next` lists the radios that b43-next drives (both by
default). Remove a line and reboot to give that radio to brcmfmac. The board data
and the MAC addresses come from the flash of the AP. The board data file is made
when a driver first asks for it, and is kept in `/lib/firmware/brcm/`.

**Known issues**

- b43-next is experimental. With the same driver and chip on an RT-AC86U: TCP
  downloads to clients have many retransmits at 40 and 80 MHz, and in one test 3 of
  19 downloads stopped for 20 s or more (none in 72 runs of a later test).
- Radio 0 switches its 5 GHz filter with two chip GPIOs. b43-next sets them from
  the device tree (gpio-hog). This was not tested on an AP-344 yet. If radio 0 is
  very weak on 5 GHz, report it and give radio 0 to brcmfmac.
- No radar detection (DFS): b43-next does not transmit on channels 52 to 144.
- 40 and 80 MHz only on channels 36 to 48. Channels 149 to 165: 20 MHz only.
- Reading the board data and the MAC addresses from flash is new and was not
  tested on an AP-344.
- Real output power was not measured. Bluetooth is off.

**What to report** (in the issues of this repository): the commit of the image
(`/etc/openwrt_release`), which radio, band, channel and width, what you did and
what happened, `dmesg` and `logread` (remove MAC addresses, network names and
keys), `iw dev`, the output of `cat /sys/kernel/debug/gpio`, whether
`/lib/firmware/brcm/brcmfmac4366c-pcie.aruba,ap-344.txt` exists, and speed tests
(for example iperf3) with the client's signal level.

## Download

Built firmware images are available for many architectures and come with a
package selection to be used as WiFi home router. To quickly find a factory
image usable to migrate from a vendor stock firmware to OpenWrt, try the
*Firmware Selector*.

* [OpenWrt Firmware Selector](https://firmware-selector.openwrt.org/)

If your device is supported, please follow the **Info** link to see install
instructions or consult the support resources listed below.

##

An advanced user may require additional or specific package. (Toolchain, SDK, ...) For everything else than simple firmware download, try the wiki download page:

* [OpenWrt Wiki Download](https://openwrt.org/downloads)

## Development

To build your own firmware you need a GNU/Linux, BSD or macOS system (case
sensitive filesystem required). Cygwin is unsupported because of the lack of a
case sensitive file system.

### Requirements

You need the following tools to compile OpenWrt, the package names vary between
distributions. A complete list with distribution specific packages is found in
the [Build System Setup](https://openwrt.org/docs/guide-developer/build-system/install-buildsystem)
documentation.

```
binutils bzip2 diff find flex gawk gcc-6+ getopt grep install libc-dev libz-dev
make4.1+ perl python3.8+ rsync subversion unzip which
```

### Quickstart

1. Run `./scripts/feeds update -a` to obtain all the latest package definitions
   defined in feeds.conf / feeds.conf.default

2. Run `./scripts/feeds install -a` to install symlinks for all obtained
   packages into package/feeds/

3. Run `make menuconfig` to select your preferred configuration for the
   toolchain, target system & firmware packages.

4. Run `make` to build your firmware. This will download all sources, build the
   cross-compile toolchain and then cross-compile the GNU/Linux kernel & all chosen
   applications for your target system.

### Related Repositories

The main repository uses multiple sub-repositories to manage packages of
different categories. All packages are installed via the OpenWrt package
manager called `opkg`. If you're looking to develop the web interface or port
packages to OpenWrt, please find the fitting repository below.

* [LuCI Web Interface](https://github.com/openwrt/luci): Modern and modular
  interface to control the device via a web browser.

* [OpenWrt Packages](https://github.com/openwrt/packages): Community repository
  of ported packages.

* [OpenWrt Routing](https://github.com/openwrt/routing): Packages specifically
  focused on (mesh) routing.

* [OpenWrt Video](https://github.com/openwrt/video): Packages specifically
  focused on display servers and clients (Xorg and Wayland).

## Support Information

For a list of supported devices see the [OpenWrt Hardware Database](https://openwrt.org/supported_devices)

### Documentation

* [Quick Start Guide](https://openwrt.org/docs/guide-quick-start/start)
* [User Guide](https://openwrt.org/docs/guide-user/start)
* [Developer Documentation](https://openwrt.org/docs/guide-developer/start)
* [Technical Reference](https://openwrt.org/docs/techref/start)

### Support Community

* [Forum](https://forum.openwrt.org): For usage, projects, discussions and hardware advise.
* [Support Chat](https://webchat.oftc.net/#openwrt): Channel `#openwrt` on **oftc.net**.

### Developer Community

* [Bug Reports](https://bugs.openwrt.org): Report bugs in OpenWrt
* [Dev Mailing List](https://lists.openwrt.org/mailman/listinfo/openwrt-devel): Send patches
* [Dev Chat](https://webchat.oftc.net/#openwrt-devel): Channel `#openwrt-devel` on **oftc.net**.

## License

OpenWrt is licensed under GPL-2.0
