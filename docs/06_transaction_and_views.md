# 06. Transaction and Views (D06)

## Document Control

| Item             | Information                                                                       |
| :--------------- | :-------------------------------------------------------------------------------- |
| Document Title   | D06 - Transaction and Views - AutoRent                                            |
| Deliverable Code | D06                                                                               |
| Source Script    | [sql/04_d06_transactions_and_views.sql](../sql/04_d06_transactions_and_views.sql) |

## Part 1: Transaction Control Language

Skrip D06 memperagakan `SAVEPOINT`, `ROLLBACK TO SAVEPOINT`, `ROLLBACK`, dan `COMMIT`. Row count serta data pelanggan ditampilkan pada beberapa tahap. Nilai hasil yang sebenarnya belum tersedia karena skrip belum dijalankan pada Oracle.

### Rollback Scenario

1. Query `COUNT(*)` membaca baseline pelanggan.
2. Skrip membuat `SAVEPOINT tcl_start`, memasukkan pelanggan sintetis `3674010000000888`, lalu menampilkan count saat insert belum di-commit.
3. `SAVEPOINT tcl_after_insert` dibuat setelah insert. Update alamat dilakukan, kemudian `ROLLBACK TO SAVEPOINT tcl_after_insert` membatalkan update saja. Query setelahnya membaca kembali alamat awal pelanggan yang masih ada dalam transaksi.
4. `ROLLBACK TO SAVEPOINT tcl_start` membatalkan insert dan query count memeriksa keadaan setelah rollback ke savepoint.
5. `ROLLBACK` penuh dijalankan, lalu count akhir ditampilkan.

### Commit Scenario

Skrip memeriksa bahwa pelanggan sementara `3674010000000889` belum ada, memasukkannya, dan memeriksa baris sebelum commit. Setelah `COMMIT`, query memeriksa bahwa baris sudah tersimpan. Skrip menghapus baris demonstrasi tersebut, melakukan `COMMIT` lagi, lalu memeriksa bahwa baris itu sudah tidak ada. Ini menjaga baseline seed tetap bersih.

### Execution State Summary

| Checkpoint                                   | Expected State from Script                               | Actual Result     |
| :------------------------------------------- | :------------------------------------------------------- | :---------------- |
| Sebelum insert pertama                       | Baseline pelanggan                                       | Pending Execution |
| Insert belum di-commit                       | Satu pelanggan sementara terlihat dalam transaksi        | Pending Execution |
| Rollback ke `tcl_after_insert`               | Update alamat dibatalkan, insert masih ada               | Pending Execution |
| Rollback ke `tcl_start`, kemudian `ROLLBACK` | Insert sementara dibatalkan                              | Pending Execution |
| Setelah commit scenario                      | Baris commit sempat permanen, lalu dihapus dan di-commit | Pending Execution |

## Part 2: Database Views

View dibuat oleh [sql/04_d06_transactions_and_views.sql](../sql/04_d06_transactions_and_views.sql). Query pengujian di bawah dicatat berdasarkan isi skrip, bukan bukti hasil eksekusi.

### Simple Updatable View

`vw_kendaraan_tersedia` memilih kolom dari satu tabel dasar, `kendaraan`, dengan filter `status_unit='TERSEDIA'`. Skrip mengubah kilometer melalui view, memeriksa tabel dasar, lalu melakukan `ROLLBACK` dan memeriksa nilai sesudah rollback.

```sql
UPDATE vw_kendaraan_tersedia SET kilometer=kilometer+1
WHERE no_plat='B 1001 SYN';
SELECT no_plat,kilometer AS kilometer_during_update
FROM kendaraan WHERE no_plat='B 1001 SYN';
ROLLBACK;
SELECT no_plat,kilometer AS kilometer_after_rollback
FROM kendaraan WHERE no_plat='B 1001 SYN';
```

### Join View

`vw_detail_kontrak_rental` menggabungkan `kontrak_rental`, `pelanggan`, `kendaraan`, dan `kategori_mobil`. View ini dipakai untuk membaca kontrak beserta nama pelanggan, plat, dan kategori. Skrip menguji pembacaan dengan memilih kontrak berstatus `AKTIF`.

### Aggregate View

`vw_ringkasan_pendapatan_kategori` menghitung jumlah kontrak dan total biaya per kategori. View hanya mencakup kontrak `SELESAI`, menggunakan `COUNT`, `SUM`, dan `GROUP BY`. Skrip menjalankan `SELECT` pada view setelah pembuatannya.

### WITH CHECK OPTION View

`vw_kendaraan_tersedia_check` membatasi baris view pada `status_unit='TERSEDIA'` dan dibuat dengan `WITH CHECK OPTION`.

- Update kilometer `B 1001 SYN` diterima karena baris tetap memenuhi kondisi view; blok demonstrasi kemudian me-rollback perubahan.
- Update status ke `SERVIS` harus ditolak dengan `ORA-01402`, karena baris hasil update tidak lagi memenuhi kondisi view.

Skrip menangkap `ORA-01402` dan menampilkan pesan `[PASS]` hanya jika kode error yang diharapkan terjadi. Belum ada keluaran aktual yang tersedia.

### WITH READ ONLY View

`vw_laporan_servis_readonly` menggabungkan `riwayat_servis`, `kendaraan`, dan `bengkel_servis`, lalu menetapkan `WITH READ ONLY`. Skrip membaca jumlah baris dan mencoba mengubah `biaya_servis`; DML diharapkan ditolak dengan `ORA-42399`.

### DROP VIEW and USER_VIEWS Check

Skrip membuat `vw_temp_demo_drop`, menghitung keberadaannya di `USER_VIEWS`, menjatuhkan view, kemudian melakukan query `USER_VIEWS` kembali. Berdasarkan operasi skrip, jumlah yang diharapkan sebelum drop adalah satu dan setelah drop nol; angka aktual belum diperiksa pada Oracle.

## Evidence

Belum ada file screenshot atau log eksekusi di `images/evidence/`.

> **[TODO — Paste Actual Oracle TCL and View Output / Link Screenshot in `../images/evidence/` Here]**
