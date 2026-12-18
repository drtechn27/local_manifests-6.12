# local_manifests-6.12 — Infinix HOT 40 Pro (`X6837`, MT6789)

Paket **baru dan terpisah** untuk build **LineageOS 24.0 (Android 17, `cp2a`) + Kernel Linux 6.12**
pada Infinix HOT 40 Pro (`X6837`). Baseline kernel **5.10** yang lama tetap utuh di `drtechn27/local_manifests`.

> Branch aktif: **`lineage-24.0`** (`lineage-24.0` = Release, `staging` = Eksperimen)

## Daftar Lengkap Repository Paket 6.12

| Path / Peran | Repository | Branch |
| :--- | :--- | :--- |
| ROM Manifest | `drtechn27/local_manifests-6.12` | `lineage-24.0` |
| Device Tree (6.12) | `drtechn27/device_infinix_X6837-6.12` | `lineage-24.0` |
| Prebuilt Kernel Output (Skeleton) | `drtechn27/device_infinix_X6837-kernel-6.12` | `lineage-24.0` |
| Hardware Transsion | `drtechn27/hardware_transsion` | `lineage-24.0` |
| Kernel Build Manifest & Script | `drtechn27/x6837_kernel_manifest-6.12` | `lineage-24.0` |
| GKI 6.12 Source | `drtechn27/android_kernel_common-6.12` | `lineage-24.0` |
| MTK Device Modules 6.12 | `drtechn27/android_kernel_devices_modules-6.12` | `lineage-24.0` |
| MTK Vendor Modules 6.12 | `drtechn27/android_vendor_mediatek_kernel_modules-6.12` | `lineage-24.0` |
| Shared Vendor Blobs | `drtechn27/vendor_infinix_X6837` | `lineage-24.0` |
| Shared MTK IMS | `drtechn27/android_vendor_mediatek_ims` | `lineage-24.0` |
| Shared Dolby | `drtechn27/hardware_dolby_lunaris` | `lineage-24.0` |
| MTK HALs (A17) | `halcyonproject/hardware_mediatek` | `17.0` |
| MTK Vendor SEPolicy | `LineageOS/android_device_mediatek_sepolicy_vndr` | `lineage-24.0` |

## One-Liner di Build Server Linux x86_64
```bash
curl -fsSL https://raw.githubusercontent.com/drtechn27/local_manifests-6.12/lineage-24.0/setup_server.sh | bash
```

## Dokumentasi
- [docs/AUDIT_6_12_GAP_ANALYSIS.md](docs/AUDIT_6_12_GAP_ANALYSIS.md) — Temuan audit detail, driver yang sudah di-wire vs WIP, dan bug 6.12 yang diperbaiki
- [docs/KERNEL_BUILD_GUIDE.md](docs/KERNEL_BUILD_GUIDE.md) — Panduan build kernel 6.12 & toolchain (`r536225` / `rustc 1.82.0.p2`)
- [docs/WORKFLOW_STAGING_RELEASE.md](docs/WORKFLOW_STAGING_RELEASE.md) — Alur kerja branch `staging` vs `lineage-24.0`
