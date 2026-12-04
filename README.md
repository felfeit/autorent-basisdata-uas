# AutoRent - Vehicle Rental & Maintenance Database

## Overview

AutoRent adalah proyek basis data untuk mengelola penyewaan kendaraan dan perawatan armada. Ruang lingkup rancangan mencakup kategori mobil, unit kendaraan, pelanggan, kontrak rental, bengkel mitra, riwayat servis, kueri analisis, transaksi, view, PL/SQL, optimasi, keamanan, serta pengujian.

## Project Status

Repositori saat ini masih dalam tahap kerangka implementasi:

- Direktori `docs/` berisi berkas dokumentasi sesuai tahapan, tetapi isinya masih kosong.
- Direktori `sql/` berisi berkas eksekusi yang belum terisi.
- Direktori `tests/` berisi berkas pengujian yang belum terisi.
- Direktori `images/` telah disiapkan untuk diagram dan bukti pengujian, tetapi belum memiliki berkas.

Karena skrip SQL belum tersedia, basis data belum dapat direproduksi atau diuji sampai berkas pada daftar repositori diimplementasikan.

## Planned Environment

- Oracle Database, dengan akun skema pada pluggable database `FREEPDB1`.
- Oracle SQL Developer atau klien SQL yang mendukung eksekusi skrip Oracle/PL/SQL.
- Hak untuk membuat tabel, view, sequence, trigger, procedure, index, dan mengakses `PLAN_TABLE`.
- Gunakan akun skema pengembangan, bukan akun `SYS` atau `SYSTEM`.

Seluruh data uji seharusnya sintetis. Jangan menyimpan kata sandi, token, informasi pribadi nyata, atau konfigurasi koneksi rahasia di repositori.

## Repository Structure

```text
autorent-basisdata-uas/
├── README.md
├── docs/
│   ├── 01_requirement_analysis.md
│   ├── 02_database_design.md
│   ├── 03_ddl_schema.md
│   ├── 04_dml_and_seed_data.md
│   ├── 05_portfolio_queries.md
│   ├── 06_transaction_and_views.md
│   ├── 07_optimization_plsql_security.md
│   ├── 08_test_plan_and_evidence.md
│   └── 08_test_plan_and_evidence copy.md
├── images/
│   ├── diagrams/
│   └── evidence/
├── sql/
│   ├── 00_clean_sql_reset.sql
│   ├── 01_d03_schema_ddl.sql
│   ├── 02_d04_seed_data_dml.sql
│   ├── 03_d05_portfolio_queries.sql
│   ├── 04_d06_transaction_and_views.sql
│   ├── 05_d07_optimization_plsql_security.sql
│   └── run_all.sql
└── tests/
    ├── 06_d08_smoke_test.sql
    └── 07_d08_negative_test_cases.sql
```

## Planned Database Scope

Rancangan sistem mencakup enam tabel utama:

| Tabel            | Fungsi                                                  |
| :--------------- | :------------------------------------------------------ |
| `kategori_mobil` | Jenis kendaraan dan tarif sewa dasar                    |
| `kendaraan`      | Unit mobil, plat, kilometer, dan status operasional     |
| `pelanggan`      | Identitas dan informasi kontak pelanggan                |
| `kontrak_rental` | Transaksi penyewaan, tanggal, biaya, dan status kontrak |
| `bengkel_servis` | Daftar bengkel mitra                                    |
| `riwayat_servis` | Riwayat perawatan dan biaya servis tiap kendaraan       |

Nama kolom, constraint, dan relasi akhir harus mengikuti berkas DDL serta dokumentasi yang diimplementasikan.

## Planned Execution Order

Setelah berkas SQL dilengkapi, jalankan skrip dari Oracle SQL Developer atau SQLcl menggunakan akun skema pengembangan:

```sql
SELECT USER AS current_schema,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb
FROM dual;

@sql/run_all.sql
```

Urutan pemrosesan di dalam `run_all.sql` harus mengikuti pembagian berikut:

1. `00_clean_sql_reset.sql` — menghapus objek lama agar instalasi dapat diulang.
2. `01_d03_schema_ddl.sql` — membuat tabel, kunci, dan constraint.
3. `02_d04_seed_data_dml.sql` — mengisi data uji dan mendemonstrasikan operasi DML.
4. `03_d05_portfolio_queries.sql` — menjalankan kueri laporan dan analisis.
5. `04_d06_transaction_and_views.sql` — mendemonstrasikan TCL, transaksi, dan view.
6. `05_d07_optimization_plsql_security.sql` — membangun index, PL/SQL, dan pengaturan keamanan.

Berkas `run_all.sql` juga seharusnya memanggil skrip pengujian setelah implementasi selesai:

```sql
@tests/06_d08_smoke_test.sql
@tests/07_d08_negative_test_cases.sql
```

Jangan menjalankan skrip reset pada basis data yang berisi data produksi atau data penting.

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

Pengujian belum dapat dijalankan karena berkas SQL dan data uji saat ini kosong. Setelah implementasi selesai, smoke test harus memvalidasi jumlah data, pembuatan objek, dan status objek PL/SQL. Negative test harus memvalidasi penolakan data yang melanggar constraint atau aturan bisnis.

Bukti eksekusi yang diharapkan mencakup hasil kueri, status objek, pesan error negative test, rencana eksekusi, serta tangkapan layar pada `images/evidence/`.

## Contributors

| Nama                 | NIM          | Pembagian yang Direncanakan                                     |
| :------------------- | :----------- | :-------------------------------------------------------------- |
| Arya Dzikra Avicenna | `2025071003` | Analisis kebutuhan, kueri portofolio, optimasi, dan PL/SQL      |
| Clive Richard        | `2025071036` | Desain ERD, DDL/DML, transaksi, view, keamanan, serta pengujian |
