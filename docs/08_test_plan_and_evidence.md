# 08. Test Plan and Evidence (D08)

## Document Control

| Item              | Information                                                                                                                                    |
| :---------------- | :--------------------------------------------------------------------------------------------------------------------------------------------- |
| Document Title    | D08 - Test Plan and Evidence - AutoRent                                                                                                        |
| Deliverable Code  | D08                                                                                                                                            |
| Deployment Script | [sql/run_all.sql](../sql/run_all.sql)                                                                                                          |
| Test Scripts      | [tests/06_d08_smoke_test.sql](../tests/06_d08_smoke_test.sql), [tests/07_d08_negative_test_cases.sql](../tests/07_d08_negative_test_cases.sql) |

## Test Strategy

Pengujian mencakup empat area:

- **Positive:** membuat kontrak aktif pada unit tersedia dan memeriksa sinkronisasi status.
- **Negative:** memastikan UNIQUE, CHECK, NOT NULL, foreign key, trigger, dan batasan view menolak operasi yang tidak valid.
- **Integrity and security:** memeriksa row count, status objek, status constraint, view, serta procedure. Pemeriksaan privilege dicatat pada D07.
- **Recovery:** memakai savepoint dan rollback untuk memastikan transaksi uji tidak meninggalkan row kontrak atau perubahan status.

Hasil pada kolom `Expected Result` adalah perilaku yang diharapkan dari skrip; bukan hasil yang telah diamati. Seluruh nilai `Actual Result` dan `Status` tetap `Pending Execution`.

## Clean-Schema Deployment

Skrip [sql/run_all.sql](../sql/run_all.sql) mengeksekusi tahapan berikut:

1. `sql/00_clean_sql_reset.sql`
2. `sql/01_d03_schema_ddl.sql`
3. `sql/02_d04_seed_data_dml.sql`
4. `sql/03_d05_portfolio_queries.sql`
5. `sql/04_d06_transactions_and_views.sql`
6. `sql/05_d07_optimization_plsql_security.sql`
7. `tests/06_d08_smoke_test.sql`
8. `tests/07_d08_negative_test_cases.sql`

Gunakan akun skema pengembangan pada `FREEPDB1`, bukan `SYS` atau `SYSTEM`. Dari root repositori, instruksi skrip adalah `@sql/run_all.sql`. Reset menghapus tabel AutoRent, jadi jalankan hanya pada skema yang memang boleh dibersihkan.

## Smoke Test Checks

`tests/06_d08_smoke_test.sql` melakukan:

- Memastikan setiap tabel memiliki jumlah row lebih dari nol: `kategori_mobil`, `kendaraan`, `pelanggan`, `kontrak_rental`, `bengkel_servis`, `riwayat_servis`.
- Menghitung objek pada `USER_OBJECTS` dengan `STATUS` selain `VALID` untuk objek yang memiliki nilai status.
- Memeriksa bahwa constraint enam tabel `ENABLED` dan `VALIDATED`.
- Menampilkan daftar status objek utama dan constraint.
- Menjalankan query baca pada `vw_detail_kontrak_rental` dan `vw_ringkasan_pendapatan_kategori`.

Skrip mencetak `[PASS]` atau `[FAIL]` untuk pemeriksaan yang dibungkus; keluaran belum dijalankan dan belum dapat dikutip.

## Test Case Matrix

| Test ID | Category                                | Test Steps                                                                                                                                  | Expected Result                                                                      | Actual Result     | Status            | Evidence                                        |
| :------ | :-------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------ | :----------------------------------------------------------------------------------- | :---------------- | :---------------- | :---------------------------------------------- |
| TC-01   | Positive: rental and status sync        | Ambil pelanggan sintetis pertama dan unit `TERSEDIA` tanpa kontrak aktif; insert kontrak `AKTIF`; baca `status_unit`; rollback ke savepoint | Insert diterima, unit menjadi `DISEWA`, dan rollback memulihkan baseline             | Pending Execution | Pending Execution | Belum ada; `../images/evidence/` belum tersedia |
| TC-02   | Negative: UNIQUE / BR-02                | Insert kendaraan dengan `no_plat='B 1001 SYN'`                                                                                              | Ditolak dengan `ORA-00001`                                                           | Pending Execution | Pending Execution | Belum ada; `../images/evidence/` belum tersedia |
| TC-03   | Negative: CHECK / BR-12                 | Update `B 1001 SYN` menjadi `status_unit='TIDAK_VALID'`                                                                                     | Ditolak dengan `ORA-02290`                                                           | Pending Execution | Pending Execution | Belum ada; `../images/evidence/` belum tersedia |
| TC-04   | Negative: NOT NULL / BR-02              | Insert kendaraan dengan `no_plat=NULL`                                                                                                      | Ditolak dengan `ORA-01400`                                                           | Pending Execution | Pending Execution | Belum ada; `../images/evidence/` belum tersedia |
| TC-05   | Negative: FK / BR-15                    | Insert kontrak `BATAL` dengan `id_kendaraan=-999999`                                                                                        | Ditolak dengan `ORA-02291`                                                           | Pending Execution | Pending Execution | Belum ada; `../images/evidence/` belum tersedia |
| TC-06   | Negative: trigger / BR-14               | Insert kontrak `AKTIF` untuk `B 2001 SYN` yang berstatus `DISEWA`                                                                           | Ditolak oleh `trg_kontrak_validasi_sewa` dengan `ORA-20001`                          | Pending Execution | Pending Execution | Belum ada; `../images/evidence/` belum tersedia |
| TC-07   | Negative: `WITH CHECK OPTION`           | Update `vw_kendaraan_tersedia_check.status_unit` menjadi `SERVIS`                                                                           | Ditolak dengan `ORA-01402`                                                           | Pending Execution | Pending Execution | Belum ada; `../images/evidence/` belum tersedia |
| TC-08   | Negative: `WITH READ ONLY`              | Update `vw_laporan_servis_readonly.biaya_servis`                                                                                            | Ditolak dengan `ORA-42399`                                                           | Pending Execution | Pending Execution | Belum ada; `../images/evidence/` belum tersedia |
| TC-09   | Procedure handling                      | Panggil `sp_proses_pengembalian_kendaraan(-999999)`                                                                                         | Procedure menangani `NO_DATA_FOUND` dan tidak meneruskan exception ke blok pemanggil | Pending Execution | Pending Execution | Belum ada; `../images/evidence/` belum tersedia |
| TC-10   | Recovery: full `ROLLBACK`               | Catat jumlah kontrak, buat kontrak aktif pada unit tersedia, jalankan `ROLLBACK`, lalu hitung lagi                                          | Jumlah kontrak sesudah rollback sama dengan sebelum insert                           | Pending Execution | Pending Execution | Belum ada; `../images/evidence/` belum tersedia |
| TC-11   | Negative: CHECK / BR-08                 | Insert kontrak `SELESAI` tanpa `tanggal_kembali_aktual`                                                                                     | Ditolak oleh check constraint dengan `ORA-02290`                                     | Pending Execution | Pending Execution | Belum ada; `../images/evidence/` belum tersedia |
| TC-12   | Negative: FK delete restriction / BR-18 | Hapus pelanggan `3674010000000001` yang sudah mempunyai kontrak                                                                             | Ditolak dengan `ORA-02292`                                                           | Pending Execution | Pending Execution | Belum ada; `../images/evidence/` belum tersedia |

## Evidence Status

Pemeriksaan workspace tidak menemukan folder atau file di `images/evidence/`; `assets/evidence/` juga tidak berisi file bukti. Tidak ada screenshot atau output Oracle yang dapat ditautkan saat ini. Simpan hasil nyata di `images/evidence/` dan perbarui kolom `Actual Result`, `Status`, serta `Evidence` setelah menjalankan skrip.

> **[TODO — Paste Actual Oracle Smoke Test, TC-01–TC-12 Output, and Screenshot Links in `../images/evidence/` Here]**
