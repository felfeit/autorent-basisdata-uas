# AutoRent - Vehicle Rental & Maintenance Database

## Overview

AutoRent adalah proyek basis data relasional pada **Oracle AI Database 26ai Free** (*Pluggable Database* `FREEPDB1`, skema `AUTORENT_DB`) untuk mengelola operasional penyewaan kendaraan dan perawatan unit mobil. Ruang lingkup implementasi mencakup enam tabel ternormalisasi 3NF, 27 *constraint* integritas data, enam kueri analisis bisnis (`BQ-01` hingga `BQ-06`), pengendalian transaksi (`COMMIT`, `ROLLBACK`, `SAVEPOINT`), lima jenis *view*, otomasi PL/SQL (*trigger* dan *stored procedure*), optimasi kinerja kueri menggunakan indeks komposit B-tree, audit keamanan berbasis prinsip *least privilege*, serta pengujian sistem menyeluruh.

## Project Status

Seluruh komponen perancangan, implementasi skrip SQL, pengujian otomatis, dokumentasi teknis, dan bukti tangkapan layar telah **selesai dan terverifikasi**:

- **Dokumentasi (`docs/`):** Memuat 9 dokumen lengkap dari tahap analisis kebutuhan hingga laporan teknis akhir (`D01–D09`).
- **Skrip Basis Data (`sql/`):** Memuat 6 skrip modul (`00_clean_sql_reset.sql` hingga `05_d07_optimization_plsql_security.sql`) serta skrip orkestrator idempoten `run_all.sql` yang telah teruji dijalankan berulang dari skema kosong (`SISA_OBJEK = 0`) maupun skema terisi tanpa galat.
- **Pengujian Otomatis (`tests/`):** Memuat *smoke test* (`06_d08_smoke_test.sql`) dan *positive/negative/recovery test cases* (`07_d08_negative_test_cases.sql`) dengan tingkat kelulusan **`16/16 PASS`**.
- **Aset Visual & Bukti Eksekusi (`assets/`):** Memuat sumber model dan ekspor diagram ERD (`assets/diagrams/`), 7 tangkapan layar eksekusi awal tabel (`assets/images/`), serta 44 tangkapan layar bukti pengujian terverifikasi (`assets/evidence/`).

## Environment & Dependencies

- **DBMS:** Oracle AI Database 26ai Free, menggunakan skema `AUTORENT_DB` pada *Pluggable Database* `FREEPDB1`.
- **SQL Client:** Oracle SQL Developer, Oracle SQL Developer Extension for VS Code, atau SQLcl yang mendukung eksekusi skrip Oracle SQL dan PL/SQL.
- **Alat Diagram:** DBML (`dbdiagram.io`) untuk pemodelan sumber ([`assets/diagrams/schema_autorent.dbml`](assets/diagrams/schema_autorent.dbml)) dan ekspor diagram skema ([`assets/diagrams/schema.png`](assets/diagrams/schema.png)).
- **Hak Akses:** 18 hak akses standar skema pengembangan (`SESSION_PRIVS`) untuk membuat tabel, *view*, *sequence*, *trigger*, *procedure*, *index*, serta mengakses `PLAN_TABLE`.
- **Akun Eksekusi:** Gunakan akun skema pengembangan/latihan (`AUTORENT_DB`), bukan akun administrator `SYS` atau `SYSTEM`.

> **Catatan Keamanan:** Seluruh data uji pada proyek ini bersifat sintetis (menggunakan domain `.test` dan nomor identitas/plat simulasi). Jangan menyimpan kata sandi, token, data pribadi nyata, atau konfigurasi koneksi rahasia di dalam repositori.

## Repository Structure

```text
autorent-basisdata-uas/
├── .gitignore
├── README.md
├── assets/
│   ├── diagrams/
│   │   ├── schema.png
│   │   └── schema_autorent.dbml
│   ├── evidence/
│   └── images/
│       ├── output_resetDB.PNG
│       ├── output_table_BENGKEL_SERVIS.PNG
│       ├── output_table_KATEGORI_MOBIL.PNG
│       ├── output_table_KENDARAAN.PNG
│       ├── output_table_KONTRAK_RENTAL.PNG
│       ├── output_table_PELANGGAN.PNG
│       └── output_table_RIWAYAT_SERVIS.PNG
├── docs/
│   ├── 01_requirement_analysis.md
│   ├── 02_database_design.md
│   ├── 03_ddl_schema.md
│   ├── 04_dml_and_seed_data.md
│   ├── 05_portfolio_queries.md
│   ├── 06_transaction_and_views.md
│   ├── 07_optimization_plsql_security.md
│   ├── 08_test_plan_and_evidence.md
│   └── 09_technical_report.md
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

## Database Scope & Implemented Objects

### Core Tables (3NF)

Rancangan sistem mencakup enam tabel utama dengan total **46 baris data awal (*seed data*)** yang dinormalisasi hingga tahap *Third Normal Form* (3NF):

| Tabel | Seed Rows | Fungsi |
| :--------------- | --------: | :---------------------------------------------------------------------------------- |
| `kategori_mobil` | 5 | Menyimpan jenis kendaraan dan tarif sewa dasar per hari |
| `kendaraan` | 10 | Menyimpan data unit mobil, nomor plat, jarak tempuh, dan status operasional |
| `pelanggan` | 7 | Menyimpan identitas sintetis dan informasi kontak pelanggan |
| `kontrak_rental` | 12 | Mencatat transaksi penyewaan, tanggal sewa/kembali, total biaya, dan status kontrak |
| `bengkel_servis` | 4 | Menyimpan daftar bengkel mitra dan bidang spesialisasinya |
| `riwayat_servis` | 8 | Mencatat riwayat perawatan dan biaya servis tiap unit kendaraan |

### Additional Schema Objects

- **27 Integrity Constraints (`USER_CONSTRAINTS`):** Terdiri atas 6 *Primary Key* (`GENERATED ALWAYS AS IDENTITY`), 5 *Foreign Key* dengan kebijakan referensial `NO ACTION`, 6 *Unique Constraint*, dan 10 *Check Constraint* (seluruhnya berstatus `ENABLED` dan `VALIDATED`).
- **5 Views:** `vw_kendaraan_tersedia` (*simple updatable view*), `vw_detail_kontrak_rental` (*join view*), `vw_ringkasan_pendapatan_kategori` (*aggregate view*), `vw_kendaraan_tersedia_check` (`WITH CHECK OPTION`), dan `vw_laporan_servis_readonly` (`WITH READ ONLY`).
- **2 Composite B-Tree Indexes:** `idx_kontrak_status_tgl` pada `kontrak_rental(status_kontrak, tanggal_sewa)` dan `idx_servis_kendaraan_tgl` pada `riwayat_servis(id_kendaraan, tanggal_servis)`.
- **2 PL/SQL Triggers:** `trg_kontrak_validasi_sewa` (`BEFORE INSERT`, validasi status `TERSEDIA` serta penguncian baris induk `FOR UPDATE` untuk mencegah *race condition* tanpa *mutating table*) dan `trg_kontrak_sync_kendaraan` (`AFTER INSERT OR UPDATE`, sinkronisasi status unit otomatis).
- **1 Stored Procedure:** `sp_proses_pengembalian_kendaraan` (berbasis *explicit cursor* untuk memproses pengembalian kendaraan dan pembaruan odometer).

Diagram relasional skema dapat dilihat pada [`assets/diagrams/schema.png`](assets/diagrams/schema.png) dengan definisi sumber pada [`assets/diagrams/schema_autorent.dbml`](assets/diagrams/schema_autorent.dbml).

## Execution Order & Deployment

Jalankan seluruh rangkaian instalasi, demonstrasi, dan pengujian melalui Oracle SQL Developer (`Run Script` / `F5`) atau SQLcl dari direktori utama repositori menggunakan skema pengembangan (`AUTORENT_DB` pada `FREEPDB1`):

```sql
SELECT USER AS current_schema,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb
FROM dual;

@sql/run_all.sql
```

Urutan pemrosesan berantai di dalam [`sql/run_all.sql`](sql/run_all.sql) mencakup 8 tahap berikut:

1. [`sql/00_clean_sql_reset.sql`](sql/00_clean_sql_reset.sql) — menghapus objek lama secara idempoten dalam urutan *child-to-parent* agar instalasi ulang berjalan bersih.
2. [`sql/01_d03_schema_ddl.sql`](sql/01_d03_schema_ddl.sql) — membuat keenam tabel utama beserta seluruh *Primary Key*, *Foreign Key*, *Unique*, dan *Check Constraint*.
3. [`sql/02_d04_seed_data_dml.sql`](sql/02_d04_seed_data_dml.sql) — mengisi 46 baris data uji sintetis awal dan mendemonstrasikan siklus sementara `INSERT`, `UPDATE`, dan `DELETE`.
4. [`sql/03_d05_portfolio_queries.sql`](sql/03_d05_portfolio_queries.sql) — menjalankan enam kueri analisis bisnis (`BQ-01` hingga `BQ-06`).
5. [`sql/04_d06_transactions_and_views.sql`](sql/04_d06_transactions_and_views.sql) — mendemonstrasikan pengendalian transaksi (`COMMIT`, `ROLLBACK`, `SAVEPOINT`) serta pengujian lima *view* operasional.
6. [`sql/05_d07_optimization_plsql_security.sql`](sql/05_d07_optimization_plsql_security.sql) — menjalankan *benchmark* 500 baris sintetis (`BEFORE_IDX` vs `AFTER_IDX` via `DBMS_XPLAN.DISPLAY`), memasang indeks, mengompilasi *trigger* dan *stored procedure*, serta mengaudit hak akses.
7. [`tests/06_d08_smoke_test.sql`](tests/06_d08_smoke_test.sql) — memvalidasi jumlah baris awal, status `ENABLED`/`VALIDATED` pada seluruh 27 *constraint*, serta status `VALID` untuk seluruh objek skema.
8. [`tests/07_d08_negative_test_cases.sql`](tests/07_d08_negative_test_cases.sql) — menjalankan rangkaian pengujian otomatis positif, negatif, dan pemulihan transaksi (`TC-01` hingga `TC-12`).

> Jangan menjalankan skrip reset pada basis data yang berisi data produksi atau data penting.

## Documentation Index

| Tahap | Lokasi | Status |
| :------------------------------------- | :----------------------------------------------------------------------------------- | :---------------------- |
| D01 - Analisis kebutuhan | [docs/01_requirement_analysis.md](docs/01_requirement_analysis.md) | Selesai |
| D02 - Desain basis data | [docs/02_database_design.md](docs/02_database_design.md) | Selesai |
| D03 - Skema DDL | [docs/03_ddl_schema.md](docs/03_ddl_schema.md) | Selesai |
| D04 - DML dan data awal | [docs/04_dml_and_seed_data.md](docs/04_dml_and_seed_data.md) | Selesai & Terverifikasi |
| D05 - Kueri portofolio | [docs/05_portfolio_queries.md](docs/05_portfolio_queries.md) | Selesai & Terverifikasi |
| D06 - Transaksi dan view | [docs/06_transaction_and_views.md](docs/06_transaction_and_views.md) | Selesai & Terverifikasi |
| D07 - Optimasi, PL/SQL, dan keamanan | [docs/07_optimization_plsql_security.md](docs/07_optimization_plsql_security.md) | Selesai & Terverifikasi |
| D08 - Rencana dan bukti pengujian | [docs/08_test_plan_and_evidence.md](docs/08_test_plan_and_evidence.md) | Selesai (`16/16 PASS`) |
| D09 - Laporan teknis komprehensif | [docs/09_technical_report.md](docs/09_technical_report.md) | Selesai |

## Verification & Testing

Seluruh rangkaian verifikasi pada [`tests/06_d08_smoke_test.sql`](tests/06_d08_smoke_test.sql) dan [`tests/07_d08_negative_test_cases.sql`](tests/07_d08_negative_test_cases.sql) telah dieksekusi penuh dan tercatat lulus **`16/16 PASS`** (`TC-01` hingga `TC-16`):

- **Smoke Test (`tests/06_d08_smoke_test.sql`):** Memvalidasi populasi 46 baris data awal (`5` kategori, `10` kendaraan, `7` pelanggan, `12` kontrak rental, `4` bengkel servis, `8` riwayat servis), `27` *constraint* berstatus `ENABLED` dan `VALIDATED` ([`d08_usr_constraints.PNG`](assets/evidence/d08_usr_constraints.PNG)), `10` objek tambahan berstatus `VALID` ([`d08_usr_objects.PNG`](assets/evidence/d08_usr_objects.PNG)), serta keterbacaan *join view* (`12` baris) dan *aggregate view* (`4` baris).
- **Functional, Negative & Recovery Test (`tests/07_d08_negative_test_cases.sql`):** Memvalidasi sinkronisasi status otomatis oleh *trigger*, penolakan masukan tidak valid beserta kode galat Oracle yang diharapkan (`ORA-00001`, `ORA-02290`, `ORA-01400`, `ORA-02291`, `ORA-02292`, `ORA-20001`, `ORA-01402`, `ORA-42399`), penanganan `NO_DATA_FOUND` pada prosedur, pemulihan data melalui `SAVEPOINT` dan `ROLLBACK`, serta audit `18` hak akses sesi standar.

Rincian matriks kasus uji, log eksekusi akhir, dan indeks lengkap 44 berkas bukti tangkapan layar tersedia di [`docs/08_test_plan_and_evidence.md`](docs/08_test_plan_and_evidence.md) dan [`evidence/`](assets/evidence/).

## Contributors & Course Information

- **Mata Kuliah:** INF209 — Basis Data (Semester Genap 2025/2026)
- **Dosen Pengampu:** Riny Nurhajati, S.T., M.T.I.
- **Institusi:** Program Studi Informatika, Universitas Pembangunan Jaya

| Nama | NIM | Pembagian Tugas Utama |
| :------------------- | :----------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Arya Dzikra Avicenna | `2025071003` | Analisis kebutuhan (`D01`), kueri portofolio (`D05`), optimasi & PL/SQL (`D07`), laporan teknis (`D09`), serta artikel publik (`D11`) |
| Clive Richard | `2025071036` | Desain ERD & normalisasi (`D02`), DDL/DML (`D03–D04`), transaksi & *view* (`D06`), keamanan & pengujian (`D07–D08`), laporan teknis (`D09`), serta slide (`D10`) |

## Publications

- **Artikel Kelompok (Medium):** *Belum tersedia — tautan akan ditambahkan setelah terbit*
- **Publikasi LinkedIn:**
  - Arya Dzikra Avicenna: *Belum tersedia*
  - Clive Richard: *Belum tersedia*