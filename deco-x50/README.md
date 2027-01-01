# TP-Link Deco X50 V1.2, without offload

Backup of a working port on OpenWrt main plus pull request 19644 (RTL8367S-VB on IPQ50xx). Not meant for upstream as is.
The `deco-x50-nss` branch replaces it: same board, with hardware offload.

`config.seed` and `build.sh` run in a Debian 12 container with this tree at `/build/openwrt` and this folder at `/build/x50/port`.
Nine boots out of nine from RAM. Routed 5 GHz: 276 to 439 Mbit/s with one core at 100 %. Missing here: `pause;` on both fixed links.
