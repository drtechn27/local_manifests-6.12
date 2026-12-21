# Aturan & Panduan Build — LineageOS 24.0 + Linux 6.12 (`X6837`)

Dokumen ini merangkum aturan praktis saat melakukan build **LineageOS 24.0 (Android 17, `cp2a`) + Linux 6.12** untuk Infinix HOT 40 Pro (`X6837`, MT6789), berdasarkan temuan nyata pada build track `staging`.

---

## 1. Prasyarat Server & Bootstrap

- **Arsitektur & OS:** Ubuntu 24.04 `x86_64` dengan tools wajib (`repo`, `git`, `git-lfs`, `zstd`, `curl`, `ccache`, `python3`, Java 17, `clang`, `make`, `bc`, `bison`, `flex`, `lz4`, `lzop`, `xz`, `unzip`, `zip`, `rsync`, `xmlstarlet`, `jq`).
- **Cookiefile AOSP:** Pada server bersama yang memakai fork `Shra1V32/git-repo` (`/usr/bin/repo`), `http.cookiefile` untuk `android.googlesource.com` wajib dikonfigurasi secara resmi terlebih dahulu. **Jangan** mem-bypass pengecekan kredensial tersebut.
- **Batas `JOBS` saat `repo sync`:** Jangan langsung memakai `JOBS=$(nproc)` bila core sangat banyak (mis. 96 thread), karena berisiko terkena rate-limit GitHub. Gunakan nilai moderat seperti `JOBS=16`.
- **Konfigurasi `ccache`:** Jika server sudah memiliki `/etc/ccache.conf` (mis. `max_size = 300.0G`), jangan membiarkan `setup_server.sh` menurunkannya dengan `ccache -M 50G`. Cek juga apakah `CCACHE_DISABLE=1` atau `RBE_JAVAC=1` memang sengaja dipasang admin server.
- **Urutan env var saat memakai pipe:** Bila menjalankan script lewat pipe, taruh env var **di depan `bash`**, bukan di depan `curl`:
  ```bash
  # Benar (lebih aman: unduh dan periksa script dulu sebelum dieksekusi)
  curl -fsSL https://raw.githubusercontent.com/drtechn27/local_manifests-6.12/staging/setup_server.sh \
    | SKIP_BUILD=1 MANIFEST_BRANCH=staging bash

  # Salah: SKIP_BUILD=1 tidak diteruskan ke bash
  SKIP_BUILD=1 MANIFEST_BRANCH=staging curl -fsSL ... | bash
  ```

---

## 2. Aturan Menjalankan Build ROM

- **Jangan pipe `breakfast`!** Pipe menjalankan `breakfast` di dalam subshell sehingga variabel seperti `TARGET_RELEASE` (`cp2a`) tidak terbawa ke `mka bacon`.
- **Selalu aktifkan `set -o pipefail`** agar exit code mencerminkan `mka bacon` (bukan `tee`).
- **Perintah standar yang direkomendasikan:**
  ```bash
  set -o pipefail
  source build/envsetup.sh
  breakfast X6837
  mka bacon 2>&1 | tee ~/los24-x6837-build.log
  ```
- **Cara baca log yang efisien:** Simpan seluruh log ke `~/los24-x6837-build.log`, lalu saat gagal cukup filter baris `FAILED:`, `error:`, dan konteks di sekitarnya (`grep -n -A 40 "^FAILED:" ~/los24-x6837-build.log`) alih-alih membaca seluruh log dari awal.

---

## 3. Verifikasi Kernel Prebuilt & GPU Sebelum Build / Boot

1. **Kelengkapan kernel di `device/infinix/X6837-kernel/`:**
   - Pastikan `Image.gz`, `dtbo.img`, dan `dtb/mt6789-x6837_h897.dtb` ada dan tidak kosong.
   - **Header DT Table (`0xd7b7ab1e`) wajib ada pada `dtb` maupun `dtbo.img`!** Bootloader `lk.img` MT6789 (`dtbo.c`) menolak raw FDT (`0xd00dfeed`) di dalam `vendor_boot.img` dan menyebabkan rebootloop 2–4 detik tanpa recovery. Gunakan `mkdtboimg.py create` untuk membungkus `dtb/mt6789-x6837_h897.dtb`.
   - **0 hard-dependency `.ko` yang hilang!** `first_stage_init` menjalankan `LoadListedModules(strict=true)` — satu saja modul di `ramdisk/modules.load` atau `modules.load.recovery` yang gagal `insmod` akibat dependency hilang akan memicu `LOG(FATAL)` dan rebootloop 2–4 detik bahkan ke recovery.
   - `out-k612/dtbo_dtc.log` hanya terbentuk bila kernel di-compile dari source.
2. **Kecocokan GPU Mali:**
   - Selalu bandingkan versi DDK antara `vendor_dlkm/mali_kbase_mt6789.ko` dan `vendor/infinix/X6837/proprietary/vendor/lib64/egl/mt6789/libGLES_mali.so`.
   - Status pada `staging` (19 Des 2026): kernel **`r54p1-12eac0` (UK 11.46)** vs userspace **`r38p1-01eac0`** (selisih 16 rilis DDK, softdep `memory_group_manager.ko` tidak ada di tarball) — **wajib dipantau ketat saat uji boot**.

---

## 4. Aturan Perbaikan Error (Soong, SEPolicy, VINTF)

- **Rootdir / `PRODUCT_PACKAGES`:** Setiap file `.rc` yang dimasukkan ke `PRODUCT_PACKAGES` (mis. `init.mt6789.usb.rc`) wajib memiliki entri `prebuilt_etc` di `device/infinix/X6837/rootdir/Android.bp`.
- **SEPolicy (`genfs_contexts` & `property_contexts`):** Sebelum menambah atau mempertahankan entri di `device/infinix/X6837/sepolicy/vendor/`, cek duplikat terhadap `device/mediatek/sepolicy_vndr/` dan `system/sepolicy/`. Utamakan definisi upstream di `sepolicy_vndr` bila sudah ada.
- **VINTF & Kernel 6.12:**
  - Pertahankan `target-level="7"` di `configs/vintf/manifest.xml` karena vendor blob berasal dari era Android 13.
  - **Jangan** menulis `<kernel target-level="202504" />` di manifest saat `target-level >= 7` (`assemble_vintf` menolaknya: `kEnforceDeviceManifestNoKernelLevel = Level::T`).
  - `libvintf` meng-infer level FCM kernel `202504` dari format GKI release string (`6.12.x-android16-K-...`). Gunakan `CONFIG_LOCALVERSION="-android16-7-x6837"` di `x6837_gki_612.fragment` agar `PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS` tetap `true` dan `checkvintf` lolos secara native. (Hanya pakai `PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS := false` sementara jika menguji prebuilt lama tanpa tag `-android16-`.)

---

## 5. Aturan Git & Dokumentasi Hasil Build

- **Dilarang `git push` atau mengubah branch remote** tanpa persetujuan pemilik repo.
- Terapkan perbaikan seminimal mungkin di repo yang tepat.
- Saat melaporkan perubahan (`git diff`), pisahkan dengan jelas antara:
  - Perbaikan lokal pada `device/infinix/X6837`
  - Patch otomatis `fenrir` dari `vendorsetup.sh` (`system/core/fastboot/*`, `system/fs/fs_mgr/libfs_avb/util.cpp`)
  - File untracked hasil ekstraksi tarball prebuilt di `device/infinix/X6837-kernel/`

---

## 6. Referensi Error yang Pernah Terjadi (`staging`, 19 Des 2026)

| Tahap | Error | Akar Masalah | Solusi |
| :--- | :--- | :--- | :--- |
| `repo init` | `GitRequireError: Missing Cookiefile for android.googlesource.com` | Server memakai `/usr/bin/repo` (`Shra1V32/git-repo`) yang mewajibkan cookiefile AOSP | Pasang `http.cookiefile` resmi dari `https://android.googlesource.com` |
| `mka bacon` (3s) | `No release config set for target; please set TARGET_RELEASE` | `breakfast X6837 \| tee ...` jalan di subshell sehingga `TARGET_RELEASE` hilang | Jalankan `breakfast X6837` tanpa pipe, lalu pipe hanya `mka bacon` |
| Kati (2m47s) | `non-existent modules in PRODUCT_PACKAGES: init.mt6789.usb.rc` | File `.rc` ada, tetapi entri `prebuilt_etc` hilang di `rootdir/Android.bp` | Tambahkan `prebuilt_etc` `init.mt6789.usb.rc` di `device/infinix/X6837/rootdir/Android.bp` |
| SEPolicy (69%) | `duplicate entry for genfs entry (sysfs, /devices/platform/extcon_usb)` | Sudah didefinisikan di `device/mediatek/sepolicy_vndr/base/vendor/genfs_contexts:660` | Hapus baris duplikat di `device/infinix/X6837/sepolicy/vendor/genfs_contexts` |
| SEPolicy (75% sisa) | `Duplicate prefix match detected for 'ro.vendor.mtk_hdr_video_support'` | Sudah didefinisikan di `device/mediatek/sepolicy_vndr/base/vendor/property_contexts:373` (`vendor_mtk_video_prop`) | Hapus baris duplikat di `device/infinix/X6837/sepolicy/vendor/property_contexts` |
| VINTF | `No kernel entry found for kernel version 6.12 at kernel FCM version 7` | `uname -r` kernel tanpa `-android16-` sehingga gagal di-parse `libvintf` sebagai GKI | Set `PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS := false` di `device.mk` (HAL VINTF tetap `COMPATIBLE`) |
| `assemble_vintf` | `Device manifest with target-level 7 must not explicitly set kernel level` | Percobaan menambahkan `<kernel target-level="202504" />` di `manifest.xml` | Revert `manifest.xml`; pakai `CONFIG_LOCALVERSION="-android16-7-x6837"` di kernel fragment |
| Bootloop 2–4s (no recovery) | Reboot terus di logo Infinix, recovery ikut gagal | `dtb/mt6789-x6837_h897.dtb` tanpa header `0xd7b7ab1e` (`lk.img` `dtbo.c`) **dan** `ramdisk/modules.load*` kurang hard-dep `.ko` (`mm-monitor-platform-mt6789`, `mtk-mm-monitor-controller`, `rfkill`, `libarc4`, `pmic-lvsys-notify`; `vendor_dlkm`: +`mii`, `usbnet`) yang memicu `LOG(FATAL)` di `first_stage_init` | Bungkus DTB dengan `mkdtboimg.py create`, lengkapi seluruh `modules.load*`, dan pasang gate cek di CI/`build_kernel.sh` |
| Bootloop 6.12 (bisa recovery, `misc` tidak ada) | `device_links_no_driver` @ `t=11.5s`, `partition(s) not found after polling timeout: boot_a, metadata, super, vbmeta_*`, `exitcode=0x7f00`, recovery gagal membuka `/dev/block/by-name/misc` | `CONFIG_RESET_TI_SYSCON` tidak aktif sehingga `infracfg_rst` (`ti,syscon-reset`) tanpa driver memblokir probe `ufshci@11270000` (dan `lvts@1100B000`); `mt635x-efuse.ko` & `mtk-mbox.ko` juga belum lengkap di `ramdisk/modules.load*` | Aktifkan `CONFIG_RESET_TI_SYSCON=y` di `x6837_gki_612.fragment`; tambahkan `mt635x-efuse.ko` ke `ramdisk/modules.load` & `.recovery`, dan `mtk-mbox.ko` ke `ramdisk/modules.load` |
| UFS `-22` & USB `-19` di 6.12 | `ufshcd_init: failed to initialize (legacy doorbell mode not supported)` (`-22`); `mt_usb 11200000.usb0: fail to getting usb-phy -19` (ADB recovery mati) | `dm-6.12/drivers/ufs/ufs-mediatek.c` hanya set `UFSHCD_QUIRK_BROKEN_LSDBS_CAP` bila `UFS_MTK_CAP_DISABLE_MCQ` (padahal `common-6.12` set unconditional untuk MT6789); `CONFIG_NOP_USB_XCEIV` mati sehingga `usb_phy_generic` dari `musb_core.c` tidak punya driver | Set `hba->quirks |= UFSHCD_QUIRK_BROKEN_LSDBS_CAP;` unconditional di `dm-6.12/drivers/ufs/ufs-mediatek.c` dan aktifkan `CONFIG_NOP_USB_XCEIV=y` di `x6837_gki_612.fragment` |

---

## 7. Catatan Temuan Pra-Ada (Non-Blocker Build)

- **Typo USB gadget (sudah diperbaiki di `staging`):** `device/infinix/X6837/rootdir/etc/init/hw/init.mt6789.usb.rc` baris 32 membuat `ncm.gs9`, sedangkan baris 34 sebelumnya menulis ke `ncm.gs6/ifname`.
- **4 warning `overriding commands` Kati:** `android.hardware.biometrics.fingerprint@2.1-service.xml`, `android.hardware.biometrics.fingerprint@2.1-service.rc`, `libmnl.so`, dan `wpa_supplicant.conf`.
- **SD card (`mmc@11240000`):** `mtk-sd.c` belum memiliki compatible `mediatek,mt6789-mmc` (penyimpanan internal memakai UFS via `ufs-mediatek-mod.ko`).
