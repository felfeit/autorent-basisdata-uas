# AutoRent — Vehicle Rental & Maintenance Database

## Overview

AutoRent adalah proyek basis data relasional untuk mengelola operasional penyewaan kendaraan dan perawatan unit mobil. Ruang lingkup rancangan mencakup kategori mobil, unit kendaraan, pelanggan, kontrak rental, bengkel mitra, riwayat servis, kueri analisis, pengendalian transaksi, view, otomasi PL/SQL, optimasi kinerja kueri, keamanan akses, serta pengujian sistem.

## Project Status

- Direktori `docs/` berisi berkas dokumentasi sesuai tahapan (`D01–D08`), tetapi isinya masih dalam tahap penyusunan.
- Direktori `sql/` dan `tests/` berisi kerangka berkas skrip eksekusi dan pengujian yang belum diisi penuh.
- Direktori `assets/diagrams/` sudah memuat berkas sumber `schema_autorent.dbml`, sedangkan ekspor gambar diagram dan bukti pengujian di `assets/evidence/` akan ditambahkan setelah proses implementasi dan eksekusi selesai.

Karena skrip SQL belum diimplementasikan seluruhnya, basis data belum dapat direproduksi atau diuji secara menyeluruh sampai seluruh berkas pada struktur repositori dilengkapi.

## Planned Environment & Dependencies

- **DBMS:** Oracle AI Database 26ai Free, menggunakan akun skema pada *Pluggable Database* `FREEPDB1`.
- **SQL Client:** Oracle SQL Developer, SQLcl, atau klien SQL lain yang mendukung eksekusi skrip Oracle SQL dan PL/SQL.
- **Alat Diagram:** DBML (`dbdiagram.io`) untuk pemodelan dan ekspor diagram ERD.
- **Hak Akses:** Izin standar untuk membuat tabel, view, sequence, trigger, procedure, index, serta mengakses `PLAN_TABLE`.
- **Akun Eksekusi:** Gunakan akun skema pengembangan/latihan, bukan akun administrator `SYS` atau `SYSTEM`.

> **Catatan Keamanan:** Seluruh data uji pada proyek ini harus bersifat sintetis. Jangan menyimpan kata sandi, token, data pribadi nyata, atau konfigurasi koneksi rahasia di dalam repositori.

## Repository Structure

```text
autorent-basisdata-uas/
├── README.md
├── assets/
│   ├── diagrams/
│   │   └── schema_autorent.dbml
│   └── evidence/
├── docs/
│   ├── 01_requirement_analysis.md
│   ├── 02_database_design.md
│   ├── 03_ddl_schema.md
│   ├── 04_dml_and_seed_data.md
│   ├── 05_portfolio_queries.md
│   ├── 06_transaction_and_views.md
│   ├── 07_optimization_plsql_security.md
│   └── 08_test_plan_and_evidence.md
├── sql/
│   ├── 00_clean_sql_reset.sql
│   ├── 01_d03_schema_ddl.sql
│   ├── 02_d04_seed_data_dml.sql
│   ├── 03_d05_portfolio_queries.sql
│   ├── 04_d06_transactions_and_views.sql
│   ├── 05_d07_optimization_plsql_security.sql
│   └── run_all.sql
└── tests/
    ├── 06_d08_smoke_test.sql
    └── 07_d08_negative_test_cases.sql
```

## Planned Database Scope

Rancangan sistem mencakup enam tabel utama yang dinormalisasi hingga tahap 3NF:

| Tabel            | Fungsi                                                                              |
| :--------------- | :---------------------------------------------------------------------------------- |
| `kategori_mobil` | Menyimpan jenis kendaraan dan tarif sewa dasar per hari                             |
| `kendaraan`      | Menyimpan data unit mobil, nomor plat, jarak tempuh, dan status operasional         |
| `pelanggan`      | Menyimpan identitas dan informasi kontak pelanggan                                  |
| `kontrak_rental` | Mencatat transaksi penyewaan, tanggal sewa/kembali, total biaya, dan status kontrak |
| `bengkel_servis` | Menyimpan daftar bengkel mitra dan bidang spesialisasinya                           |
| `riwayat_servis` | Mencatat riwayat perawatan dan biaya servis tiap unit kendaraan                     |

Nama kolom, *constraint*, dan relasi akhir pada implementasi harus mengacu penuh pada berkas DDL dan dokumentasi rancangan di `docs/`.

## Planned Execution Order

Setelah berkas SQL dilengkapi, jalankan skrip melalui Oracle SQL Developer (Run Script / `F5`) atau SQLcl dari direktori utama repositori menggunakan akun skema pengembangan:

```sql
SELECT USER AS current_schema,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb
FROM dual;

@sql/run_all.sql
```

Urutan pemrosesan di dalam `sql/run_all.sql` mengikuti pembagian berikut:

1. `00_clean_sql_reset.sql` — menghapus objek lama agar instalasi ulang dari awal dapat dilakukan dengan bersih.
2. `01_d03_schema_ddl.sql` — membuat seluruh tabel, *Primary Key*, *Foreign Key*, dan *constraint* validasi data.
3. `02_d04_seed_data_dml.sql` — mengisi data uji sintetis dan mendemonstrasikan operasi `INSERT`, `UPDATE`, dan `DELETE`.
4. `03_d05_portfolio_queries.sql` — menjalankan kueri laporan dan analisis kebutuhan bisnis.
5. `04_d06_transactions_and_views.sql` — mendemonstrasikan pengendalian transaksi (`COMMIT`, `ROLLBACK`, `SAVEPOINT`) serta pengujian `VIEW`.
6. `05_d07_optimization_plsql_security.sql` — membuat *index*, membandingkan `EXPLAIN PLAN`, memasang *trigger*/prosedur PL/SQL, dan memverifikasi hak akses.

Setelah seluruh skrip utama selesai, `run_all.sql` (atau eksekusi manual berikutnya) memanggil skrip pengujian berikut:

```sql
@tests/06_d08_smoke_test.sql
@tests/07_d08_negative_test_cases.sql
```

> Jangan menjalankan skrip reset pada basis data yang berisi data produksi atau data penting.

## Documentation Index

| Tahap                                | Lokasi                                                                           |
| :----------------------------------- | :------------------------------------------------------------------------------- |
| D01 - Analisis kebutuhan             | [docs/01_requirement_analysis.md](docs/01_requirement_analysis.md)               |
| D02 - Desain basis data              | [docs/02_database_design.md](docs/02_database_design.md)                         |
| D03 - Skema DDL                      | [docs/03_ddl_schema.md](docs/03_ddl_schema.md)                                   |
| D04 - DML dan data awal              | [docs/04_dml_and_seed_data.md](docs/04_dml_and_seed_data.md)                     |
| D05 - Kueri portofolio               | [docs/05_portfolio_queries.md](docs/05_portfolio_queries.md)                     |
| D06 - Transaksi dan view             | [docs/06_transaction_and_views.md](docs/06_transaction_and_views.md)             |
| D07 - Optimasi, PL/SQL, dan keamanan | [docs/07_optimization_plsql_security.md](docs/07_optimization_plsql_security.md) |
| D08 - Rencana dan bukti pengujian    | [docs/08_test_plan_and_evidence.md](docs/08_test_plan_and_evidence.md)           |

## Testing

Pengujian belum dapat dijalankan sebelum berkas SQL dan data uji diisi. Setelah implementasi selesai:

- **Smoke Test (`tests/06_d08_smoke_test.sql`):** Memvalidasi jumlah baris data awal, status `ENABLED`/`VALIDATED` pada *constraint*, serta status `VALID` untuk seluruh objek tabel, *view*, *index*, *trigger*, dan prosedur PL/SQL.
- **Negative Test (`tests/07_d08_negative_test_cases.sql`):** Memvalidasi bahwa sistem menolak input yang melanggar *constraint* atau aturan bisnis (seperti duplikasi data unik, nilai negatif, pelanggaran *foreign key*, serta penolakan oleh *trigger* dan `VIEW`).

Bukti eksekusi yang diharapkan mencakup hasil kueri, status objek, pesan error pada pengujian negatif, rencana eksekusi (`DBMS_XPLAN`), serta tangkapan layar yang disimpan di `assets/evidence/`.

## Contributors & Course Information

- **Mata Kuliah:** INF209 — Basis Data (Semester Genap 2025/2026)
- **Dosen Pengampu:** Riny Nurhajati, S.T., M.T.I.
- **Institusi:** Program Studi Informatika, Universitas Pembangunan Jaya

| Nama                 | NIM          | Pembagian Tugas Utama                                                                                                                             |
| :------------------- | :----------- | :------------------------------------------------------------------------------------------------------------------------------------------------ |
| Arya Dzikra Avicenna | `2025071003` | Analisis kebutuhan (`D01`), kueri portofolio (`D05`), optimasi & PL/SQL (`D07`), serta artikel publik (`D11`)                                     |
| Clive Richard        | `2025071036` | Desain ERD & normalisasi (`D02`), DDL/DML (`D03–D04`), transaksi & view (`D06`), keamanan & pengujian (`D07–D08`), serta slide presentasi (`D10`) |

## Publications

- **Artikel Kelompok (Medium):** *Belum tersedia — tautan akan ditambahkan setelah terbit*
- **Publikasi LinkedIn:**
  - Arya Dzikra Avicenna: *Belum tersedia*
  - Clive Richard: *Belum tersedia*
