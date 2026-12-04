# 04. DML and Seed Data (D04)

## Document Control

| Item             | Information                                                     |
| :--------------- | :-------------------------------------------------------------- |
| Document Title   | D04 - DML and Seed Data - AutoRent                              |
| Deliverable Code | D04                                                             |
| Source Script    | [sql/02_d04_seed_data_dml.sql](../sql/02_d04_seed_data_dml.sql) |

## Synthetic Seed Data Strategy

Data pada skrip adalah data latihan sintetis: nama, nomor identitas, telepon, alamat, email `.test`, bengkel, dan plat dibuat untuk kebutuhan demonstrasi. Nilai-nilai tersebut bukan bukti data dunia nyata. Seluruh insert mengikuti relasi parent-child: kategori dibuat sebelum kendaraan, pelanggan dan kendaraan sebelum kontrak, serta kendaraan dan bengkel sebelum riwayat servis.

Kontrak diisi lewat loop 12 baris. Dua kontrak awal berstatus `AKTIF` dan menggunakan dua unit yang memang di-seed sebagai `DISEWA`; sisanya mencakup kontrak `SELESAI` dan `BATAL`. Distribusi ini menyediakan seluruh status yang dibutuhkan D05 dan pengujian D08.

### Script-Specified Initial Row Counts

Jumlah berikut dihitung dari jumlah baris insert dan loop dalam skrip. Ini adalah baseline yang **diharapkan dari kode**, bukan hasil eksekusi Oracle yang sudah diverifikasi.

| Table            | Rows Specified by Seed Script | Basis Perhitungan                      |
| :--------------- | ----------------------------: | :------------------------------------- |
| `kategori_mobil` |                             5 | Lima pernyataan `INSERT`               |
| `kendaraan`      |                            10 | Sepuluh pernyataan `INSERT ... SELECT` |
| `pelanggan`      |                             7 | Tujuh pelanggan sintetis               |
| `bengkel_servis` |                             4 | Empat bengkel sintetis                 |
| `kontrak_rental` |                            12 | Loop `1..12`                           |
| `riwayat_servis` |                             8 | Delapan pernyataan `INSERT ... SELECT` |

Komposisi status yang dituliskan pada seed adalah enam `TERSEDIA`, dua `DISEWA`, dua `SERVIS`; untuk kontrak: dua `AKTIF`, tujuh `SELESAI`, dan tiga `BATAL`. Count aktual tetap `Pending Execution`.

## DML Operations Walkthrough

### Parent and Child Inserts

Urutan insert mencegah foreign key menunjuk baris yang belum ada. Tarif kategori ditetapkan pada `kategori_mobil`; kendaraan menunjuk kategori, kontrak menunjuk pelanggan dan kendaraan, lalu riwayat servis menunjuk kendaraan dan bengkel.

Contoh insert kategori aktual dari skrip:

```sql
INSERT INTO kategori_mobil (nama_kategori, tarif_harian, deskripsi)
VALUES ('City Car', 325000, 'Ekonomis untuk perjalanan dalam kota');
```

Kontrak memakai `CASE` dan `MOD` untuk memilih data pelanggan, kendaraan, status, biaya, dan tanggal. `tanggal_kembali_aktual` hanya diberikan untuk kontrak `SELESAI`, sesuai BR-08. Seluruh nilai status memenuhi BR-12 dan BR-13.

### INSERT Demonstration

Sebelum insert pelanggan sementara, skrip menampilkan jumlah total pelanggan. Setelah insert, skrip menampilkan jumlah kembali. Satu pelanggan uji memakai `no_ktp = '3674010000000999'` dan email sintetis domain `.test`.

```sql
SELECT COUNT(*) AS pelanggan_before FROM pelanggan;
INSERT INTO pelanggan (no_ktp,nama_pelanggan,email,no_telepon,alamat)
VALUES ('3674010000000999','Pelanggan Uji Sementara','sementara.999@example.test','080000009999','Alamat sintetis sementara');
SELECT COUNT(*) AS pelanggan_after_insert FROM pelanggan;
```

Selisih yang diharapkan dari operasi tersebut adalah satu baris, tetapi angka hasil query aktual belum tersedia.

### UPDATE Demonstration

Skrip menampilkan kilometer `B 1001 SYN`, menambah 100, menampilkan nilai yang berubah, lalu mengurangi 100 lagi. Update kedua mengembalikan nilai seed sehingga demonstrasi tidak mengubah baseline.

```sql
SELECT no_plat,kilometer FROM kendaraan WHERE no_plat='B 1001 SYN';
UPDATE kendaraan SET kilometer=kilometer+100 WHERE no_plat='B 1001 SYN';
SELECT no_plat,kilometer FROM kendaraan WHERE no_plat='B 1001 SYN';
UPDATE kendaraan SET kilometer=kilometer-100 WHERE no_plat='B 1001 SYN';
SELECT no_plat,kilometer AS kilometer_restored FROM kendaraan WHERE no_plat='B 1001 SYN';
```

Nilai seed pada source adalah `24500`; query hasil runtime belum diambil.

### DELETE Demonstration

Sebelum menghapus pelanggan sementara, skrip menghitung baris dengan `no_ktp` tersebut. Setelah `DELETE`, query yang sama dijalankan kembali. Pelanggan demonstrasi tidak memiliki kontrak child, sehingga penghapusan tidak melanggar foreign key.

```sql
SELECT COUNT(*) AS temporary_customer_before_delete
FROM pelanggan WHERE no_ktp='3674010000000999';
DELETE FROM pelanggan WHERE no_ktp='3674010000000999';
SELECT COUNT(*) AS temporary_customer_after_delete
FROM pelanggan WHERE no_ktp='3674010000000999';
```

### Commit and Baseline

Skrip diakhiri dengan `COMMIT;` untuk menyimpan seed. Baris pelanggan sementara sudah dihapus dan kilometer kendaraan sudah dikembalikan sebelum commit. Karena belum ada live run, belum ada klaim bahwa commit atau baseline sudah diverifikasi pada Oracle.

## Verification Evidence

Belum ada screenshot atau log dalam `images/evidence/`. Bukti yang perlu ditambahkan sesudah eksekusi mencakup count tiap tabel, keluaran before/after insert-update-delete, dan pesan akhir D04.

> **[TODO — Paste Actual Oracle DML Output or Link Screenshot in `../images/evidence/` Here]**
