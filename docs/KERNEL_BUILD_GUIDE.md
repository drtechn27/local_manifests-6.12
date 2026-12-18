# Panduan Build Kernel 6.12 + ROM LineageOS 24.0 (`X6837`)

## Mengapa Kernel 6.12 Dibuild Terpisah ke `device_infinix_X6837-kernel-6.12`?
1. `vlxlxlv/android-kernel-common-6.12` mem-pin `CLANG_VERSION=r536225` dan `RUSTC_VERSION=1.82.0.p2` di `build.config.constants`.
2. LineageOS 24.0 (`build_soong`) default ke `clang-r584948` dan `rustc 1.93.1`.
3. `vendor/lineage/build/tasks/kernel.mk` tidak mendukung chained multi-stage `Module.symvers` antar `devices_modules` dan `vendor_mediatek_kernel_modules`.

## Opsi A — Otomatis Penuh via `setup_server.sh`
```bash
curl -fsSL https://raw.githubusercontent.com/drtechn27/local_manifests-6.12/lineage-24.0/setup_server.sh | bash
```
Jika `device/infinix/X6837-kernel/Image.gz` belum tersedia (karena repo skeleton), `setup_server.sh` akan otomatis meng-init & menjalankan `drtechn27/x6837_kernel_manifest-6.12/build_kernel.sh`, lalu mengisi `device/infinix/X6837-kernel/` sebelum `breakfast X6837 && mka bacon`.

## Opsi B — Build Kernel 6.12 Manual Saja
```bash
mkdir -p ~/x6837-k612 && cd ~/x6837-k612
repo init -u https://github.com/drtechn27/x6837_kernel_manifest-6.12.git -b lineage-24.0 -m default.xml --git-lfs
repo sync -c --no-clone-bundle --no-tags -j$(nproc)
git clone -b lineage-24.0 https://github.com/drtechn27/x6837_kernel_manifest-6.12.git .build-scripts
./.build-scripts/build_kernel.sh
```
Setelah selesai dan terverifikasi boot, Anda dapat push hasil `device_infinix_X6837-kernel-6.12` (via Git LFS) agar build ROM berikutnya tidak perlu compile ulang kernel.
