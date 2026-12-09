# 08. Test Plan and Evidence (D08)

## Document Control

| Item             | Information                                                                                 |
| :--------------- | :------------------------------------------------------------------------------------------ |
| Document Title   | D08 - Test Plan and Evidence                                                                |
| Deliverable Code | D08                                                                                         |
| Source Script    | [`sql/run_all.sql`](../sql/run_all.sql), [`tests/06_d08_smoke_test.sql`](../tests/06_d08_smoke_test.sql), [`tests/07_d08_negative_test_cases.sql`](../tests/07_d08_negative_test_cases.sql) |

## Test Strategy & Scope

Empat ruang lingkup pengujian berikut diterapkan untuk memenuhi spesifikasi validasi sistem basis data AutoRent:

1. **Deployment & Smoke Testing:** Proses instalasi dari skema kosong, urutan eksekusi skrip berantai, validitas kompilasi seluruh objek basis data pada `USER_OBJECTS`, dan kelengkapan populasi data uji awal (*seed data*) diverifikasi secara menyeluruh.
2. **Positive & Functional Testing:** Alur operasional normal meliputi pencatatan kontrak penyewaan aktif yang secara otomatis memperbarui status unit kendaraan melalui *trigger*, operasi manipulasi data (DML), kueri analisis bisnis (DQL), dan pembaruan data dilakukan melalui *updatable view* yang divalidasi terhadap kebutuhan fungsional.
3. **Negative & Boundary Testing:** Mekanisme integritas basis data dan logika PL/SQL diuji terhadap masukan tidak valid untuk memastikan sistem menolak pelanggaran aturan bisnis beserta *error code* Oracle `ORA-00001`, `ORA-02290`, `ORA-01400`, `ORA-02291`, `ORA-02292`, `ORA-20001`, `ORA-01402`, dan `ORA-42399`.
4. **Security, Integrity & Recovery Testing:** Penerapan prinsip hak akses minimum (*least privilege*) diperiksa melalui `SESSION_PRIVS` dan `USER_TAB_PRIVS`, seluruh *constraint* divalidasi dalam status `ENABLED` dan `VALIDATED`, serta pemulihan kondisi data uji dibuktikan melalui mekanisme `SAVEPOINT` dan `ROLLBACK`.

## Clean-Schema Deployment & Reproducibility Verification

Pembersihan awal dijalankan pada skema `AUTORENT_DB` hingga tercapai status `SISA_OBJEK = 0` pada `USER_OBJECTS`. Seluruh objek basis data AutoRent kemudian dibangun kembali melalui skrip pengendali [`sql/run_all.sql`](../sql/run_all.sql) sesuai urutan ketergantungan objek berikut:

1. [`sql/00_clean_sql_reset.sql`](../sql/00_clean_sql_reset.sql) — Penghapusan seluruh objek lama secara idempoten dalam urutan tabel anak ke tabel induk.
2. [`sql/01_d03_schema_ddl.sql`](../sql/01_d03_schema_ddl.sql) — Pembuatan enam tabel utama beserta seluruh *primary key*, *foreign key*, *unique*, dan *check constraint*.
3. [`sql/02_d04_seed_data_dml.sql`](../sql/02_d04_seed_data_dml.sql) — Pengisian data uji sintetis awal dan demonstrasi siklus operasi DML sementara.
4. [`sql/03_d05_portfolio_queries.sql`](../sql/03_d05_portfolio_queries.sql) — Eksekusi enam kueri analisis untuk menjawab kebutuhan informasi bisnis (`BQ-01` hingga `BQ-06`).
5. [`sql/04_d06_transactions_and_views.sql`](../sql/04_d06_transactions_and_views.sql) — Pengujian pengendalian transaksi (`COMMIT`, `ROLLBACK`, `SAVEPOINT`) serta empat jenis *view*.
6. [`sql/05_d07_optimization_plsql_security.sql`](../sql/05_d07_optimization_plsql_security.sql) — Pembuatan *index*, evaluasi `EXPLAIN PLAN`, kompilasi *trigger* serta prosedur PL/SQL, dan audit hak akses.
7. [`tests/06_d08_smoke_test.sql`](../tests/06_d08_smoke_test.sql) — Verifikasi jumlah baris data awal, validitas objek, status *constraint*, dan keterbacaan *view*.
8. [`tests/07_d08_negative_test_cases.sql`](../tests/07_d08_negative_test_cases.sql) — Eksekusi otomatis rangkaian uji positif, negatif, dan pemulihan data (`TC-01` hingga `TC-12`).

Untuk menguji reproduksibilitas (*idempotency*), eksekusi [`sql/run_all.sql`](../sql/run_all.sql) dijalankan sebanyak dua kali berturut-turut. Eksekusi pertama dimulai dari skema kosong, sedangkan eksekusi kedua dijalankan di atas skema yang telah terisi penuh. Kedua eksekusi selesai tanpa galat `ORA-00955` (*name is already used by an existing object*) karena mekanisme penghapusan aman pada [`sql/00_clean_sql_reset.sql`](../sql/00_clean_sql_reset.sql) bekerja secara konsisten.

## Smoke Test Verification

Hasil eksekusi skrip [`tests/06_d08_smoke_test.sql`](../tests/06_d08_smoke_test.sql) dirangkum pada tabel verifikasi berikut:

| Kelompok Verifikasi | Objek / Parameter yang Diperiksa | Hasil Aktual | Status | Evidence |
| :--- | :--- | :--- | :--- | :--- |
| Populasi Data Awal | Tabel `KATEGORI_MOBIL` | `5` baris | `[PASS]` | [DESC KATEGORI_MOBIL](../assets/evidence/d03_describe_tables_1.png), [SEEDED TABLE](../assets/evidence/d04_seeding_KATEGORI_MOBIL.PNG) |
| Populasi Data Awal | Tabel `KENDARAAN` | `10` baris | `[PASS]` | [DESC KENDARAAN](../assets/evidence/d03_describe_tables_1.png), [SEEDED TABLE](../assets/evidence/d04_seeding_KENDARAAN.PNG) |
| Populasi Data Awal | Tabel `PELANGGAN` | `7` baris | `[PASS]` | [DESC PELANGGAN](../assets/evidence/d03_describe_tables_1.png), [SEEDED TABLE](../assets/evidence/d04_seeding_PELANGGAN.PNG) |
| Populasi Data Awal | Tabel `KONTRAK_RENTAL` | `12` baris | `[PASS]` | [DESC KONTRAK_RENTAL](../assets/evidence/d03_describe_tables_2.png), [SEEDED TABLE](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_3.PNG) |
| Populasi Data Awal | Tabel `BENGKEL_SERVIS` | `4` baris | `[PASS]` | [DESC BENGKEL_SERVIS](../assets/evidence/d03_describe_tables_2.png) |
| Populasi Data Awal | Tabel `RIWAYAT_SERVIS` | `8` baris | `[PASS]` | [DESC RIWAYAT_SERVIS](../assets/evidence/d03_describe_tables_2.png) |
| Validitas Objek (`USER_OBJECTS`) | 2 *index* (`IDX_KONTRAK_STATUS_TGL`, `IDX_SERVIS_KENDARAAN_TGL`) | Seluruhnya `VALID` | `[PASS]`  | [USER OBJECTS](../assets/evidence/d08_usr_objects.PNG) |
| Validitas Objek (`USER_OBJECTS`) | 1 *procedure* (`SP_PROSES_PENGEMBALIAN_KENDARAAN`) | `VALID` | `[PASS]` | [USER OBJECTS](../assets/evidence/d08_usr_objects.PNG) |
| Validitas Objek (`USER_OBJECTS`) | 2 *trigger* (`TRG_KONTRAK_SYNC_KENDARAAN`, `TRG_KONTRAK_VALIDASI_SEWA`) | Seluruhnya `VALID` | `[PASS]` | [USER OBJECTS](../assets/evidence/d08_usr_objects.PNG) |
| Validitas Objek (`USER_OBJECTS`) | 5 *view* (`VW_DETAIL_KONTRAK_RENTAL`, `VW_KENDARAAN_TERSEDIA`, `VW_KENDARAAN_TERSEDIA_CHECK`, `VW_LAPORAN_SERVIS_READONLY`, `VW_RINGKASAN_PENDAPATAN_KATEGORI`) | Seluruhnya `VALID` | `[PASS]` | [USER OBJECTS](../assets/evidence/d08_usr_objects.PNG) |
| Integritas *Constraint* (`USER_CONSTRAINTS`) | Seluruh *constraint* pada keenam tabel utama | `27` *constraint* berstatus `ENABLED` dan `VALIDATED` | `[PASS]` | [USER CONSTRAINTS](../assets/evidence/d08_usr_constraints.PNG) |
| Keterbacaan *View* | *Join view* (`VW_DETAIL_KONTRAK_RENTAL`) | Terbaca (`12` baris) | `[PASS]` | [JOIN VIEW](../assets/evidence/d08_join_VW_DETAIL_KONTRAK_RENTAL.PNG) |
| Keterbacaan *View* | *Aggregate view* (`VW_RINGKASAN_PENDAPATAN_KATEGORI`) | Terbaca (`4` baris) | `[PASS]` | [AGGREGATE VIEW](../assets/evidence/d08_aggregate_VW_RINGKASAN_PENDAPATAN_KATEGORI.PNG) |

## Master Test Case Matrix

| Test ID | Kategori | Langkah Pengujian | Expected Result | Actual Result | Status | Bukti |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `TC-01` | Positive / *Trigger* | Kontrak `AKTIF` disisipkan pada unit berstatus `TERSEDIA`, status unit diperiksa, lalu pemulihan dilakukan dengan `ROLLBACK TO SAVEPOINT tc01_start`. | Status unit berubah otomatis menjadi `DISEWA` dan dipulihkan kembali setelah *rollback*. | Status unit berubah menjadi `DISEWA` dan dipulihkan ke `TERSEDIA` oleh *rollback*. | `PASS` | [Accepted and rejected updates](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG) |
| `TC-02` | Negative / `UNIQUE` | Data `kendaraan` disisipkan dengan `no_plat = 'B 1001 SYN'` yang sudah terdaftar. | Ditolak dengan `ORA-00001: unique constraint (AUTORENT_DB.UQ_KENDARAAN_NO_PLAT) violated`. | Penyisipan ditolak dengan galat `ORA-00001` sesuai nama *constraint*. | `PASS` | [CONSTRAINT: UNIQUE](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG) |
| `TC-03` | Negative / `CHECK` | Nilai `kendaraan.status_unit` diperbarui menjadi `'INVALID'` pada unit `'B 1001 SYN'`. | Ditolak dengan `ORA-02290: check constraint (AUTORENT_DB.CHK_KENDARAAN_STATUS_UNIT) violated`. | Pembaruan ditolak dengan galat `ORA-02290` yang sesuai. | `PASS` | [CONSTRAINT: CHK_KENDARAAN_STATUS_UNIT](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG) |
| `TC-04` | Negative / `NOT NULL` | Data `kendaraan` disisipkan dengan nilai `no_plat = NULL`. | Ditolak dengan `ORA-01400: cannot insert NULL into ("AUTORENT_DB"."KENDARAAN"."NO_PLAT")`. | Penyisipan ditolak dengan galat `ORA-01400`. | `PASS` | [Vehicle seed evidence](../assets/evidence/d04_seeding_KENDARAAN.PNG) |
| `TC-05` | Negative / `FOREIGN KEY` Child | Kontrak penyewaan disisipkan dengan `id_kendaraan = -999999` yang tidak terdaftar pada tabel induk. | Ditolak dengan `ORA-02291: integrity constraint (AUTORENT_DB.FK_KONTRAK_KENDARAAN) violated - parent key not found`. | Penyisipan ditolak dengan galat `ORA-02291`. | `PASS` | Eksekusi [`tests/07_d08_negative_test_cases.sql`](../tests/07_d08_negative_test_cases.sql) (`TC-05`) |
| `TC-06` | Negative / *Trigger* Aturan Bisnis | Kontrak `AKTIF` disisipkan pada unit `'B 2001 SYN'` yang sedang berstatus `DISEWA`. | Ditolak oleh `TRG_KONTRAK_VALIDASI_SEWA` dengan `ORA-20001: Kendaraan berstatus DISEWA atau SERVIS dan tidak dapat dirental.` | Penolakan terjadi dengan galat `ORA-20001` sesuai aturan bisnis. | `PASS` | [Accepted and rejected updates](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG) |
| `TC-07` | Negative / `VIEW WITH CHECK OPTION` | Nilai `status_unit = 'SERVIS'` diperbarui pada unit `'B 1001 SYN'` melalui `vw_kendaraan_tersedia_check`. | Ditolak dengan `ORA-01402: view WITH CHECK OPTION where-clause violation`. | Pembaruan ditolak dengan galat `ORA-01402`. | `PASS` | [Check option view](../assets/evidence/d06_view_VW_KENDARAAN_TERSEDIA_CHECK_1.PNG) |
| `TC-08` | Negative / `VIEW WITH READ ONLY` | Nilai `biaya_servis = 0` diperbarui melalui `vw_laporan_servis_readonly`. | Ditolak dengan `ORA-42399: cannot perform a DML operation on a read-only view`. | Operasi DML ditolak dengan galat `ORA-42399`. | `PASS` | [Read-only view evidence 1](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_1.PNG), [evidence 2](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_2.PNG), [evidence 3](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_3.PNG), [evidence 4](../assets/evidence/d08_tc_08.PNG) |
| `TC-09` | Negative / *Procedure Exception Handling* | Prosedur `sp_proses_pengembalian_kendaraan(-999999)` dipanggil untuk nomor kontrak yang tidak tersedia. | Pengecualian `NO_DATA_FOUND` ditangani secara terkendali tanpa menghentikan eksekusi program. | Pesan `[PROCEDURE] Kontrak tidak ditemukan (NO_DATA_FOUND).` tercetak dan eksekusi berlanjut normal. | `PASS` | Eksekusi [`tests/07_d08_negative_test_cases.sql`](../tests/07_d08_negative_test_cases.sql) (`TC-09`) |
| `TC-10` | Recovery / `ROLLBACK` | Satu kontrak disisipkan ke `kontrak_rental` (dari `12` menjadi `13` baris), kemudian dijalankan `ROLLBACK` penuh. | Jumlah baris kembali pulih dari `13` menjadi `12` baris. | Jumlah baris terverifikasi pulih kembali menjadi `12` baris sesuai kondisi awal. | `PASS` | [TCL update evidence 1](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_1.PNG), [TCL update evidence 2](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_2.PNG), [TCL update evidence 3](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_3.PNG) |
| `TC-11` | Negative / `CHECK` BR-08 | Kontrak berstatus `'SELESAI'` disisipkan tanpa mengisi `tanggal_kembali_aktual`. | Ditolak dengan `ORA-02290: check constraint (AUTORENT_DB.CHK_KONTRAK_TANGGAL_AKTUAL) violated`. | Penyisipan ditolak dengan galat `ORA-02290`. | `PASS` | Eksekusi [`tests/07_d08_negative_test_cases.sql`](../tests/07_d08_negative_test_cases.sql) (`TC-11`) |
| `TC-12` | Negative / `FOREIGN KEY` Parent Delete | Data `pelanggan` dengan `no_ktp = '3674010000000001'` yang masih direferensikan oleh kontrak dihapus. | Ditolak dengan `ORA-02292: integrity constraint (AUTORENT_DB.FK_KONTRAK_PELANGGAN) violated - child record found`. | Penghapusan ditolak dengan galat `ORA-02292`. | `PASS` | [Customer seed evidence](../assets/evidence/d04_seeding_PELANGGAN.PNG) |
| `TC-13` | Functional / DML & DQL | Siklus `INSERT`–`UPDATE`–`DELETE` sementara pada [`sql/02_d04_seed_data_dml.sql`](../sql/02_d04_seed_data_dml.sql) dan enam kueri `BQ-01` hingga `BQ-06` pada [`sql/03_d05_portfolio_queries.sql`](../sql/03_d05_portfolio_queries.sql) dieksekusi. | Perubahan sementara dikembalikan ke kondisi awal dan seluruh kueri menghasilkan agregasi yang akurat. | Perubahan sementara dipulihkan serta keenam kueri menghasilkan laporan yang akurat. | `PASS` | [BQ-01](../assets/evidence/d05_bq01.PNG), [BQ-02_1](../assets/evidence/d05_bq02_1.PNG), [BQ-02_2](../assets/evidence/d05_bq02_2.PNG), [BQ-03](../assets/evidence/d05_bq03.PNG), [BQ-04](../assets/evidence/d05_bq04.PNG), [BQ-05](../assets/evidence/d05_bq05.PNG), [BQ-06](../assets/evidence/d05_bq06.PNG) |
| `TC-14` | Transaction / `SAVEPOINT` | Pengendalian transaksi bertingkat diuji pada tabel `pelanggan` melalui `SAVEPOINT` dan `ROLLBACK TO SAVEPOINT`. | Pembaruan setelah *savepoint* kedua dibatalkan, sedangkan baris sebelum *savepoint* dipertahankan hingga `ROLLBACK` penuh. | Kondisi *savepoint* terpenuhi dan pemulihan penuh berhasil mengembalikan data ke kondisi awal. | `PASS` | [Accepted and rejected updates](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG) |
| `TC-15` | Functional / *Updatable Simple View* | Kolom `kilometer` diperbarui dari `24500` menjadi `24501` melalui `vw_kendaraan_tersedia`, lalu dilakukan `ROLLBACK`. | Perubahan diteruskan ke tabel induk `kendaraan` dan dipulihkan ke `24500`. | Nilai bertambah menjadi `24501` pada tabel induk, lalu dipulihkan ke `24500` setelah *rollback*. | `PASS` | [Update evidence 1](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_1.PNG), [evidence 2](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_2.PNG), [evidence 3](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_3.PNG) |
| `TC-16` | Security & Integrity Audit | Hak akses sesi pada `SESSION_PRIVS`, `USER_TAB_PRIVS`, dan prinsip *least privilege* pada [`sql/05_d07_optimization_plsql_security.sql`](../sql/05_d07_optimization_plsql_security.sql) diperiksa. | Tidak ditemukan eskalasi hak akses berlebih dan seluruh aturan integritas terverifikasi aktif. | Tercatat `18` hak akses skema standar tanpa hak administrator `SYS`/`SYSTEM`; seluruh aturan integritas aktif. | `PASS` | Eksekusi [`sql/05_d07_optimization_plsql_security.sql`](../sql/05_d07_optimization_plsql_security.sql) |

## Defect & Issue Resolution Log

### PL/SQL Declaration Block Ordering (`PLS-00103` / `ORA-06550`)

Pada versi awal [`tests/07_d08_negative_test_cases.sql`](../tests/07_d08_negative_test_cases.sql), deklarasi variabel lokal ditempatkan setelah deklarasi subprogram lokal `PROCEDURE report(...)` di dalam blok `DECLARE`. Berdasarkan aturan sintaks PL/SQL Oracle, seluruh deklarasi variabel wajib ditempatkan sebelum subprogram lokal. Sebagai tindak lanjut, seluruh deklarasi variabel dipindahkan ke bagian awal blok `DECLARE`, sehingga proses kompilasi dan eksekusi berjalan tanpa galat.

### Data Type Length Validation Precedence over Check Constraint in TC-03 (`ORA-12899`)

Nilai uji awal `'TIDAK_VALID'` sepanjang `11` karakter melampaui kapasitas kolom `KENDARAAN.STATUS_UNIT` yang bertipe `VARCHAR2(10)`. Oleh karena itu, Oracle membangkitkan galat `ORA-12899` sebelum mengevaluasi *check constraint* `CHK_KENDARAAN_STATUS_UNIT` sehingga `ORA-02290` tidak tercapai. Nilai uji kemudian diubah menjadi `'INVALID'` sepanjang `7` karakter agar berada dalam batas panjang kolom dan memicu `ORA-02290` secara tepat.

## Execution Log Summary & Evidence Index

Cuplikan keluaran akhir yang terverifikasi pada pengujian disajikan pada blok berikut:

```text
[PASS] KATEGORI_MOBIL contains 5 rows.
[PASS] KENDARAAN contains 10 rows.
[PASS] PELANGGAN contains 7 rows.
[PASS] KONTRAK_RENTAL contains 12 rows.
[PASS] BENGKEL_SERVIS contains 4 rows.
[PASS] RIWAYAT_SERVIS contains 8 rows.
[PASS] All status-bearing USER_OBJECTS are VALID.
[PASS] AutoRent constraints are ENABLED and VALIDATED.
[PASS] Join view readable; rows=12.
[PASS] Aggregate view readable; rows=4.
[PASS] TC-01 - valid active rental created; resulting status=DISEWA
[PASS] TC-02 - expected ORA-00001; actual ORA-00001
[PASS] TC-03 - expected ORA-02290; actual ORA-02290
[PASS] TC-04 - expected ORA-01400; actual ORA-01400
[PASS] TC-05 - expected ORA-02291; actual ORA-02291
[PASS] TC-06 - expected ORA-20001; actual ORA-20001
[PASS] TC-07 - expected ORA-01402; actual ORA-01402
[PASS] TC-08 - expected ORA-42399; actual ORA-42399
[PROCEDURE] Kontrak tidak ditemukan (NO_DATA_FOUND).
[PASS] TC-09 - procedure handled missing contract input
[PASS] TC-10 - full ROLLBACK restored contract count from 12 to 12
[PASS] TC-11 - expected ORA-02290; actual ORA-02290
[PASS] TC-12 - expected ORA-02292; actual ORA-02292
AutoRent deployment and verification done
```

### Evidence Index

| Berkas Bukti | Isi Tangkapan Layar |
| :--- | :--- |
| [d03_describe_tables_1.png](../assets/evidence/d03_describe_tables_1.png) | Struktur dan deskripsi tabel DDL (`DESCRIBE`), bagian pertama |
| [d03_describe_tables_2.png](../assets/evidence/d03_describe_tables_2.png) | Struktur dan deskripsi tabel DDL (`DESCRIBE`), bagian kedua |
| [d04_seeding_KATEGORI_MOBIL.PNG](../assets/evidence/d04_seeding_KATEGORI_MOBIL.PNG) | Bukti populasi 5 baris pada `KATEGORI_MOBIL` |
| [d04_seeding_KENDARAAN.PNG](../assets/evidence/d04_seeding_KENDARAAN.PNG) | Bukti populasi 10 unit pada `KENDARAAN` beserta status awal |
| [d04_seeding_PELANGGAN.PNG](../assets/evidence/d04_seeding_PELANGGAN.PNG) | Bukti populasi 7 data sintetis pada `PELANGGAN` |
| [d04_seeding_BENGKEL_SERVIS.PNG](../assets/evidence/d04_seeding_BENGKEL_SERVIS.PNG) | Bukti populasi 4 bengkel mitra pada `BENGKEL_SERVIS` |
| [d04_seeding_RIWAYAT_SERVIS.PNG](../assets/evidence/d04_seeding_RIWAYAT_SERVIS.PNG) | Bukti populasi pada `RIWAYAT_SERVIS` |
| [d05_bq01.PNG](../assets/evidence/d05_bq01.PNG) | Hasil eksekusi kueri analisis bisnis `BQ-01` |
| [d05_bq02_1.PNG](../assets/evidence/d05_bq02_1.PNG) | Hasil eksekusi kueri analisis bisnis `BQ-02` bagian 1|
| [d05_bq02_2.PNG](../assets/evidence/d05_bq02_2.PNG) | Hasil eksekusi kueri analisis bisnis `BQ-02` bagian 2|
| [d05_bq03.PNG](../assets/evidence/d05_bq03.PNG) | Hasil eksekusi kueri analisis bisnis `BQ-03` |
| [d05_bq04.PNG](../assets/evidence/d05_bq04.PNG) | Hasil eksekusi kueri analisis bisnis `BQ-04` |
| [d05_bq05.PNG](../assets/evidence/d05_bq05.PNG) | Hasil eksekusi kueri analisis bisnis `BQ-05` |
| [d05_bq06.PNG](../assets/evidence/d05_bq06.PNG) | Hasil eksekusi kueri analisis bisnis `BQ-06` |
| [d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG) | Bukti operasi pembaruan yang diterima dan ditolak |
| [d06_transaksi_UPDATE_KILOMETER_1.PNG](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_1.PNG) | Nilai kilometer unit kendaraan sebelum pembaruan transaksi |
| [d06_transaksi_UPDATE_KILOMETER_2.PNG](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_2.PNG) | Nilai kilometer unit kendaraan sesudah pembaruan transaksi |
| [d06_transaksi_UPDATE_KILOMETER_3.PNG](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_3.PNG) | Pemulihan nilai kilometer setelah perintah `ROLLBACK` |
| [d06_view_VW_DETAIL_KONTRAK_RENTAL_1.PNG](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_1.PNG) | Keterbacaan *join view* `VW_DETAIL_KONTRAK_RENTAL`, bagian pertama |
| [d06_view_VW_DETAIL_KONTRAK_RENTAL_2.PNG](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_2.PNG) | Keterbacaan *join view* `VW_DETAIL_KONTRAK_RENTAL`, bagian kedua |
| [d06_view_VW_DETAIL_KONTRAK_RENTAL_3.PNG](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_3.PNG) | Keterbacaan *join view* `VW_DETAIL_KONTRAK_RENTAL`, bagian ketiga |
| [d06_view_VW_KENDARAAN_TERSEDIA.PNG](../assets/evidence/d06_view_VW_KENDARAAN_TERSEDIA.PNG) | Keterbacaan *simple view* `VW_KENDARAAN_TERSEDIA` |
| [d06_view_VW_KENDARAAN_TERSEDIA_CHECK_1.PNG](../assets/evidence/d06_view_VW_KENDARAAN_TERSEDIA_CHECK_1.PNG) | Verifikasi penolakan `WITH CHECK OPTION` pada `VW_KENDARAAN_TERSEDIA_CHECK` |
| [d06_view_VW_LAPORAN_SERVIS_READ_ONLY_1.PNG](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_1.PNG) | Keterbacaan *read-only view* `VW_LAPORAN_SERVIS_READONLY`, bagian pertama |
| [d06_view_VW_LAPORAN_SERVIS_READ_ONLY_2.PNG](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_2.PNG) | Verifikasi *read-only view* `VW_LAPORAN_SERVIS_READONLY`, bagian kedua |
| [d06_view_VW_LAPORAN_SERVIS_READ_ONLY_3.PNG](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_3.PNG) | Verifikasi penolakan DML pada *read-only view*, bagian ketiga |
| [d06_view_VW_RINGKASAN_PENDAPATAN_KATEGORI_1.PNG](../assets/evidence/d06_view_VW_RINGKASAN_PENDAPATAN_KATEGORI_1.PNG) | Hasil kueri pada *aggregate view* `VW_RINGKASAN_PENDAPATAN_KATEGORI` |
| [d06_view_VW_TEMP_DEMO_DROP_1.PNG](../assets/evidence/d06_view_VW_TEMP_DEMO_DROP_1.PNG) | Keberadaan *view* temporer sebelum penghapusan |
| [d06_view_VW_TEMP_DEMO_DROP_2.PNG](../assets/evidence/d06_view_VW_TEMP_DEMO_DROP_2.PNG) | Eksekusi penghapusan *view* temporer (`DROP VIEW`) |
| [d06_view_VW_TEMP_DEMO_DROP_3.PNG](../assets/evidence/d06_view_VW_TEMP_DEMO_DROP_3.PNG) | Verifikasi katalog `USER_VIEWS` setelah penghapusan |
| [d06_view_VW_TEMP_DEMO_DROP_4.PNG](../assets/evidence/d06_view_VW_TEMP_DEMO_DROP_4.PNG) | Konfirmasi akhir status *view* temporer |