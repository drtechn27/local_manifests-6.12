# Workflow Branch: `staging` vs `lineage-24.0` (Paket 6.12)

Seluruh repositori `drtechn27` pada paket 6.12 memakai dua track konsisten:
- **`staging`** — Branch eksperimen (porting driver WIP seperti `camera_dip_isp6s`, `fdvt`, `rsc`, `fpsgo`, uji boot, penyesuaian DTBO).
- **`lineage-24.0`** — Branch release stabil (default).

Baseline **5.10** lama di `drtechn27/local_manifests`, `drtechn27/device_infinix_X6837`, dan
`drtechn27/device_infinix_X6837-kernel` **tetap utuh** dan tidak tercampur dengan paket 6.12.

## Cara Menggunakan Track `staging`
```bash
curl -fsSL https://raw.githubusercontent.com/drtechn27/local_manifests-6.12/staging/setup_server.sh | bash
```

## Promosi dari `staging` ke `lineage-24.0`
Setelah uji build & boot pada `staging` berhasil:
```bash
git checkout lineage-24.0
git merge --ff-only staging   # atau PR di GitHub
git push origin lineage-24.0
```
