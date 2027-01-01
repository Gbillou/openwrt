# TP-Link Deco X50 V1.2 with NSS offload

Backup of a working port on top of `kuncy7/openwrt-nss-edma`, tag `ipq50xx-2026.12.31`. Not meant for upstream as is.

Hardware: IPQ5018 (2.4 GHz 2x2), QCN6122 (5 GHz 2x2, channels 36 to 64 only), RTL8367S-VB switch at MDIO address 29
(reset GPIO 39, active low), three gigabit jacks (switch ports 0, 1, 2, CPU port 6 at 2.5G), 128 MiB SPI-NAND, 512 MB RAM.

State: runs from RAM on one unit. Six boots out of six, both radios and the wired side on the NSS path. Routed with NAT, phone on
5 GHz to a PC on a gigabit jack: 606 to 785 Mbit/s down at 80 MHz, 729 to 856 at 160 MHz, CPU under 6 %. Without offload the same
unit did 276 to 439 with one core at 100 %. Not tested yet: permanent install, long uptime, mesh, roaming.

## Files

- `config.seed`, `build.sh`: the build, run in a Debian 12 container with this tree at `/build/nss` and this folder at `/build/x50/port-nss`.
- `reuse-toolchain.sh OLD NEW`: copies a finished cross compiler from another tree when its sources and settings are identical.
- `verify.sh`, `verify-nss.sh`, `ubivol.py`: checks on the built images (some paths expect the layout above).
- `trial-overlay/`: put it in `files/` for a RAM trial. LAN on 192.168.77.1, all jacks in the LAN (it serves DHCP on them), automatic
  reboot after 10 minutes unless `/tmp/keep` exists. Add your own `etc/dropbear/authorized_keys` and change the Wi-Fi password in `trial-wifi`.

## Boot notes

- The stock boot loader takes an unsigned FIT image from a slot. OpenWrt goes to `rootfs_1` only; `rootfs` keeps the stock firmware.
- One try, then stock again: `tp_boot_idx=1` and `bootcmd=setenv bootcmd; setenv tp_boot_idx; saveenv; bootipq`. `boot-guard` re-arms
  this after each healthy boot of an installed system (not tested on hardware yet).
- The stock `ubiformat` needs `-S <size>` and a file longer than that, or it writes one block and still returns 0.
- Never write `0:APPSBL`, `0:ART`, `factory_data` or `runtime_data`.
- Kernel flow offload stays off with the switch tagger used here, and the clock is capped at 1008 MHz.
