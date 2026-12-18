# Audit Lengkap & Gap Analysis — Android 17 (LineageOS 24.0) + Linux 6.12 (`X6837`)

## 1. Ringkasan Eksekutif
Tiga repositori sumber awal dari `mt6789-transsion` (`android_kernel_devices_modules-6.12`,
`android_vendor_mediatek_kernel_modules-6.12`, `hardware_transsion`) adalah port WIP `lineage-23.2` / `lineage-23.0`
dan **tidak dapat langsung dipakai build/boot LineageOS 24.0 (`cp2a`) tanpa penyesuaian**.
Paket `drtechn27/*-6.12` ini menerapkan semua perbaikan yang sudah terverifikasi secara statis dan memisahkan
driver WIP yang membutuhkan pengujian kompilasi C di server Linux x86_64.

## 2. Perbaikan yang Sudah Diterapkan di Paket `drtechn27`

### A. `drtechn27/android_kernel_common-6.12` (fork `vlxlxlv/android-kernel-common-6.12@android16-6.12`)
- Menambahkan `arch/arm64/configs/x6837_gki_612.fragment`:
  - `CONFIG_CFG80211=m`, `CONFIG_CFG80211_WEXT=y`, `CONFIG_MAC80211=m` (dibutuhkan `wlan_drv_gen4m_6789.ko`)
  - `CONFIG_REBOOT_MODE=m`, `CONFIG_SYSCON_REBOOT_MODE=m`
  - `CONFIG_ARM_DSU_PMU=m`
  - `CONFIG_IIO_TRIGGERED_BUFFER=m`
  - `CONFIG_MMC_CQHCI=m`
  - `CONFIG_ZRAM_DEF_COMP_LZ4=y`, `CONFIG_CRYPTO_LZO=m` (`LZO_COMPRESS`/`DECOMPRESS` auto-selected)

### B. `drtechn27/android_kernel_devices_modules-6.12` (fork `mt6789-transsion@lineage-23.2`)
1. **`arch/arm64/boot/dts/mediatek/Makefile`**: mengganti target fiktif `mt6789-X6837.dtb` menjadi `mt6789-x6837_h897.dtb`.
2. **Port NXP NFC `drivers/nfc/pn560/*` (`nfc_i2c.ko`)** dari `ramabondanp/transsion-kernel_device_modules-6.1@android15-split`:
   - `common.c:L190`: `class_create(THIS_MODULE, classname)` -> `class_create(classname)` (Linux >= 6.4).
   - `i2c_drv.c:L317`: `.llseek = no_llseek,` -> `.llseek = noop_llseek,` (`no_llseek` dihapus di Linux 6.12).
3. **`connectivity/power_throttling/adapter.c`**: menambahkan `MODULE_LICENSE("GPL");` untuk `mtk_conn_pwr.ko`.
4. **`Kbuild`** (dengan `CFLAGS_*.o` terisolasi per modul agar 178 target lama tidak terganggu):
   - Speaker SmartPA: `aw87xxx_main.o` (`sound/soc/codecs/aw87xxx/`)
   - Front Flash: `ocp81375.o` (`flashlights-ocp81375.c`)
   - NFC: `nfc_i2c.o` (`drivers/nfc/pn560/`)
   - Connectivity Power Throttling: `mtk_conn_pwr.o`
   - Camera: `archcounter_timesync.o`, `camera_mem.o`, `camera_eeprom.o`, `cam_qos.o`, `camera_isp.o`, `main2af.o`, `main3af.o`, `subaf.o`, `sub2af.o`
   - Voice Wakeup: `mtk-vow.o`, `mtk-scp-vow.o`
   - Widevine DRM: `widevine_driver.o`

### C. `drtechn27/android_vendor_mediatek_kernel_modules-6.12` (fork `mt6789-transsion@lineage-23.2`)
1. Mengaktifkan kembali `connectivity/gps/gps_pwr/Kbuild` (`gps_pwr.o`, memakai `conn_pwr_*` dari `mtk_conn_pwr.ko`).
2. Menambahkan top-level `Makefile` + `build_vendor_modules.sh` untuk symlink `TOP/vendor/mediatek/kernel_modules` sementara dan chaining `KBUILD_EXTRA_SYMBOLS` (`devices_modules` -> `wmt_drv` -> `wlan_adaptor`/`wlan_gen4m`/`bt`/`fmradio`/`gps_stp`/`gps_pwr`/`gpu`).

### D. `drtechn27/hardware_transsion` (fork `mt6789-transsion@lineage-23.0`)
- Didokumentasikan secara eksplisit modul mana yang dipakai di `X6837` 6.12 (`aidl/light` & `aidl/sensors`) vs di-exclude (`aidl/vibrator` karena `vibrator_single`, `DSPVolumeSynchronizer` karena no-op pada `audio.primary.mediatek.so`, dan `vintf/` opsional).

### E. `drtechn27/device_infinix_X6837-6.12` (berbasis `device_infinix_X6837@lineage-24.0`)
- `init.mt6789.power.rc`: `reflex` -> `schedutil`, hapus `sched_pelt_multiplier` & `sched_*_ns`.
- `init.mt6789.rc`: hapus `sched_lib_name` & `sched_lib_mask_force`.
- `init.project.rc` & `sepolicy/vendor/file_contexts`: adaptasi `regulator-vibrator` (`/sys/devices/platform/soc/regulator_vibrator/leds/vibrator`, trigger `transient`), perluas regex `hal_sensors_default_exec` ke `(\.multihal|\.transsion)?`.
- `device.mk`: tambah `hardware/transsion` ke `PRODUCT_SOONG_NAMESPACES`, gunakan `android.hardware.lights-service.transsion` & `android.hardware.sensors-service.transsion`, pertahankan `android.hardware.vibrator-service.mediatek`, tanpa `DSPVolumeSynchronizer`.
- `configs/vintf/framework_compatibility_matrix.xml`: deduplikasi `vendor.dolby.hardware.dms`.
- `configs/properties/vendor.prop`: `persist.vendor.kernel.version=6`.

## 3. Komponen WIP / Belum Terverifikasi Kompilasi & Hardware
Status jujur: semua perubahan di atas diverifikasi **secara statis** (GitHub API, Kconfig, Makefile, C includes, XML, `bash -n`). Item berikut wajib diuji di **server build Linux x86_64** dan **device fisik**:
1. **DTBO overlay (`mt6789-x6837_h897-overlay.dts`)**: file hasil dekompilasi (tanpa `/plugin/;`, phandle `0x00` di `fragment@9`, `__fixups__`/`__local_fixups__` mentah). Cek hasil `dtc` di `out-k612/dtbo_dtc.log`.
2. **Driver WIP belum di-wire di `Kbuild`**:
   - `camera_dip_isp6s` (`camera_dip.c` masih unguarded `#include <ion.h>`, `<mtk/ion_drv.h>`, `<mtk/mtk_ion.h>`)
   - `camera_fdvt_isp51` (`camera_fdvt.c`: `struct file_operations` -> `struct proc_ops` + `cmdq_sec_*`)
   - `camera_rsc_isp60` (`camera_rsc.c`: `struct file_operations` -> `struct proc_ops` + `m4u`)
   - `fpsgo_v3`, `device-apc-*`, `isee`, `mtk_disp_sec`, `cmdq-sec-drv`
3. **Kompilasi penuh 6.12.119** (`clang-r536225` + `rustc 1.82.0.p2`) untuk seluruh modul OOT baru.
4. **Runtime `libion_mtk.so`** (dengan `libion legacy_impl=true`), **`mali_kbase_mt6789` (`r54p1-12eac0`)**, **`init.connfem.rc`**, dan **`odm:tran_battery/OTG_CTL`**.
