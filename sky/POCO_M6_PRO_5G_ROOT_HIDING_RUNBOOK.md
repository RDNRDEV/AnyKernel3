# POCO M6 Pro 5G (`sky` / `23076PC4BI`) Root & TEE Hiding Runbook

**Last verified:** 2027-01-02  
**Device / ROM:** POCO M6 Pro 5G (`sky`, `23076PC4BI`, SM4450), Android 15 (API 35), HyperOS 2 (`OS2.0.202.0.VMWINXM`), active slot `_b` (no `init_boot`)  
**Verified Duck Detector result:** `[✔ CLEAR] OK` — **`[✖] Danger: 0`**, **`[▲] Warning: 0`**, **`[✔] Ready: 22`**

---

## 1. Active Stack (Verified Live)

* **Kernel:** `5.10.236-android12-9-00020-gf997514b333d-ab13743839` (`SkyNova_v4`, safe GKI boot image `SkyNova_v4_safe_boot_b.img`, SHA256 `b4f470e71b9f04fa952fbcd4d007902a0aec0d07b91ba5b33f0156994789eb73`)
* **Root Manager:** SukiSU-Nova `com.sukisu.nova` `v3.0.1` (`35203`) / `ksud 3.0.1 (uapi: 7)`
* **SUSFS:** `v2.4.0` (`GKI`, `builtin`) with `CONFIG_KSU_SUSFS_PRIORITY_UID_FILTER=y`
* **Installed Modules (`/data/adb/modules/`):**
  * `zygisksu`: `1.5.4 (905-8e766fa-release)`
  * `zygisk_vector`: `v2.2 (3080-88f8e1fa-JingMatrix-Vector)`
  * `hma_oss_zygisk`: `future-306bb752` (CI build from `frknkrc44/HMA-OSS` `future` branch, SHA256 `14a76ecb2cc96256e9ebf0e20be6af3d62d66bc2931c86eff69f0c2ce72ffeb7`)
  * `tricky_store`: `6.0.41_MapleSU` (`TEESimulator-RS_MapleSU`, SHA256 `37536805a30b6e93dd9f3397a4f428ee6f86d31524cba3eebdb7c3b05455ff1e`)
  * `integrity-box`: `v54` (auto-backs off `TrickyStoreOSS` when `tricky_store` is active)
  * `susfs_manager`: `v3.0.0`

---

## 2. All Applied Fixes (Root-Cause & Implementation)

### A. Kernel & Boot Image (`SkyNova_v4`)
* **Fix:** Keep `CONFIG_IKCONFIG_PROC=y` enabled and keep experimental tweaks (`use_zram`, `use_bbg`, `cve_patch`) disabled in [build.yml](../.github/workflows/build.yml) and [sky-a12-5-10.yml](../.github/workflows/sky-a12-5-10.yml) (commit `d03adf9`).
* **Why:** Disabling `CONFIG_IKCONFIG_PROC` caused `system_server` bootloop (`Kernel configs could not be fetched. b/151092221`), and disabling those tweaks avoided HyperOS boot hangs while keeping SukiSU + SUSFS `v2.4.0` builtin (`0` `ksu`/`susfs` lines in `dmesg`, no `kernelsu` LKM in `lsmod`).

### B. Stale Zygisk Residue (`[✖ DANGER] Zygisk`)
* **Fix:** Removed leftover `/data/system/nyazygisk` after backing up regular files locally.
* **Result:** `Zygisk` reported `Ready` (`0` danger signals).

### C. Shell `/data/local/tmp` Inode & SUSFS Mounts (`[▲ WARNING] Native Root`)
* **Fix:**
  * Enabled `hide_sus_mounts_for_all_procs=true`, `enable_hide_bl=true`, `enable_avc_log_spoofing=true`, `auto_start_enabled=true` via `ksud susfs config`.
  * Added `/data/adb/post-fs-data.d/susfs_kstat_tmp.sh` and `/data/adb/service.d/susfs_kstat_tmp.sh` (`0755`) to apply `ksud susfs add-sus-kstat-statically /data/local/tmp 1234 ...` and pin a directory FD (`9</data/local/tmp`) in a `setsid` background shell (`/data/adb/ksu/.tmp_pin.pid`) so the VFS dentry/kstat is not evicted.

### D. TEE & KeyMint VINTF (`[✖ DANGER] TEE`: Soter + KeyMint `300 vs 100`)
* **Fix 1 (Soter):** Installed `TEESimulator-RS_MapleSU v6.0.41` (`tricky_store`), avoiding `integrity-box` conflict (`detect_conflict` automatically disables `TrickyStoreOSS`). `Soter` check is skipped cleanly (`Treble service was not reachable`).
* **Fix 2 (`KeyMint VINTF: 300 vs 100`):**
  * `/vendor/etc/vintf/manifest/android.hardware.security.keymint-service-qti-rkp.xml` declares `android.hardware.security.keymint/IKeyMintDevice/default` as AIDL v1 (`100`) without a `<version>` tag, causing `TEESimulator` to fall back to `300` (`0x12c`) for Android 15 (SDK 35).
  * Patched `/data/adb/modules/tricky_store/classes.dex` in `Lz4/f;-><clinit>` at offset `0x25bdc0` (`13 02 2c 01` → `13 02 64 00`, i.e., `300` → `100`) and updated DEX SHA-1 and Adler-32 (`sha256sum`: `af49ae47254720deb759e99f7cc7a132180f91a4d42555f8113c1377fca4df38`).
* **Result:** `TEE` → `[✔ CLEAR] TEE` (`Score: 0`, `KeyMint VINTF: kind=NONE keymasterVersion=100 attestationVersion=100`).

### E. USB Config Property (`[▲ WARNING] System Properties`)
* **Fix:** Commented out `check_reset_prop "persist.sys.usb.config" "none"` (line 140) in `/data/adb/modules/tricky_store/hide_bootloader.sh`.
* **Result:** `persist.sys.usb.config` stays `mtp`.

### F. Property Area Hole (`[▲ WARNING] Custom ROM`: `dalvik_config_prop`)
* **Cause:** Deleted `dalvik.vm.dex2oat-flags` left a hole at `@0x1960+120`, and `integrity-box/service.sh` calls `resetprop --compact` (unsupported on KernelSU's `resetprop`, which uses `-c`).
* **Fix:** Rebuilt with `/data/adb/ksu/bin/resetprop -c` (`bytes_used` shrank `0x19d8` → `0x193c`) and created `/data/adb/service.d/compact_props.sh` (`0755`) to run `resetprop -c` after `sys.boot_completed=1` on every boot.
* **Result:** `Custom ROM` → `[✔ CLEAR]` (`Prop area layout: Clean`).

### G. HMA Concealment Leak-Free Hiding (`Dangerous Apps` + `Root Managers` → `0` Warnings)
* **Fixes combined:**
  1. Upgraded `HMA-OSS` from `oss-179` (`release` signature `0578dc3eadd23062`) to `future-306bb752` (`debug` signature `b33e98108e687369`; fixes `PackageInstaller` `MODE_INHERIT_EXISTING` side-channel via commit `969ab24` / PRs `#218` & `#219` plus Android 15–17 framework side-channels).
  2. Configured `/data/misc/hide_my_applist_<rand>/config.json` (`0600`, `system:system`) cleanly with `ROOT HIDE` (removing self-reference) and added target detector/banking apps to `scope`.
  3. Set SUSFS `priority_uid_filter` (`ksud susfs config set priority_uid_filter ...` + `susfs_manager`) to include every installed background-capable package hidden in `HMA` (`org.frknkrc44.hma_oss`, `com.sevtinge.hyperceiler`, `com.sukisu.nova`, `com.termux`, etc.) so none leak via `getpriority()`.
* **Result:** `Dangerous Apps` (`Hits: 0 | Hidden: 0`, `PackageInstaller` & `getpriority` consistent) and `Root Managers` (`Matches: 0 | Concealed: 0`) both passed cleanly.

---

## 3. Maintenance Notes

* **If upgrading `tricky_store` (`TEESimulator-MapleSU`)**: Re-check `KeyMint VINTF` (`300` vs `100` in `Lz4/f;-><clinit>`) and `hide_bootloader.sh` (`persist.sys.usb.config` `"none"`).
* **If adding new apps to `HMA-OSS` (`ROOT HIDE`)**: Also add their package names to `ksud susfs config set priority_uid_filter` and reinstall `susfs_manager` (`ksud susfs module install`) if they run background processes, otherwise `getpriority()` will expose their UIDs.
