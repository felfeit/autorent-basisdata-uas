# 07. Optimization, PL/SQL, and Security (D07)

## Document Control

| Item             | Information                                                                                 |
| :--------------- | :------------------------------------------------------------------------------------------ |
| Document Title   | D07 - Optimization, PL/SQL, and Security - AutoRent                                         |
| Deliverable Code | D07                                                                                         |
| Source Script    | [sql/05_d07_optimization_plsql_security.sql](../sql/05_d07_optimization_plsql_security.sql) |

## 3NF Review

Rancangan terdiri atas enam tabel sesuai D02: `kategori_mobil`, `kendaraan`, `pelanggan`, `kontrak_rental`, `bengkel_servis`, dan `riwayat_servis`. Data kategori dan tarif tidak diulang pada kendaraan; data pelanggan dan bengkel juga tidak disalin ke setiap kontrak atau servis. Satu kontrak disimpan per baris `kontrak_rental`, dan satu pekerjaan servis per baris `riwayat_servis`. Struktur tersebut memisahkan atribut entitas dan menghindari repeating group serta ketergantungan transitif yang dibahas pada D02.

## Benchmark and Statistics

Bagian benchmark pada D07 menambahkan satu pelanggan penanda `[BENCHMARK]` dan 500 kontrak sementara yang terkait ke kendaraan tersedia dengan `status_kontrak='BATAL'`. Tanggal kontrak tersebar pada 365 hari dalam 2026. Setelah pengukuran, kontrak terkait dihapus melalui `id_pelanggan`, lalu pelanggan benchmark dihapus.

`DBMS_STATS.GATHER_TABLE_STATS` dipanggil pada `KONTRAK_RENTAL` dan `RIWAYAT_SERVIS`:

1. Setelah benchmark insert dan sebelum rencana `BEFORE_IDX`.
2. Setelah indeks dibuat dan sebelum rencana `AFTER_IDX`.
3. Setelah baris benchmark dibersihkan.

Pembaruan statistik memberi optimizer informasi tabel dan indeks untuk perbandingan. Tidak ada angka biaya, cardinality, ataupun hasil rencana yang dicantumkan karena belum ada eksekusi Oracle.

## Execution Plan and Index Comparison

Query pembanding yang dijalankan sebelum dan sesudah indeks:

```sql
SELECT id_kontrak,total_biaya
FROM kontrak_rental
WHERE status_kontrak='BATAL'
  AND tanggal_sewa BETWEEN DATE '2026-01-01' AND DATE '2026-01-07';
```

Untuk fase sebelum indeks, skrip menggunakan statement ID `BEFORE_IDX` dan menampilkan plan melalui `DBMS_XPLAN.DISPLAY`:

```sql
EXPLAIN PLAN SET STATEMENT_ID='BEFORE_IDX' FOR
SELECT id_kontrak,total_biaya
FROM kontrak_rental
WHERE status_kontrak='BATAL'
  AND tanggal_sewa BETWEEN DATE '2026-01-01' AND DATE '2026-01-07';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL,'BEFORE_IDX','TYPICAL'));
```

Indeks yang dibuat adalah:

```sql
CREATE INDEX idx_kontrak_status_tgl
  ON kontrak_rental(status_kontrak,tanggal_sewa);
CREATE INDEX idx_servis_kendaraan_tgl
  ON riwayat_servis(id_kendaraan,tanggal_servis);
```

Kedua indeks adalah B-tree default Oracle dengan lebih dari satu kolom. Yang pertama mendukung filter status dan rentang tanggal; yang kedua mendukung pencarian servis per kendaraan berdasarkan tanggal. Fase sesudah indeks memakai statement ID `AFTER_IDX` dan memanggil `DBMS_XPLAN.DISPLAY` dengan format yang sama.

Optimizer tetap menentukan jalur akses berdasarkan statistik dan lingkungan. Karena itu tidak dinyatakan sebelumnya bahwa hasil aktual pasti `TABLE ACCESS FULL` atau `INDEX RANGE SCAN`.

**Before plan:** Pending Execution.

**After plan:** Pending Execution.

**Evidence:** Folder `images/evidence/` belum ditemukan.

> **[TODO — Paste Actual BEFORE_IDX and AFTER_IDX `DBMS_XPLAN` Output, Cost, Cardinality, and Screenshot in `../images/evidence/` Here]**

## PL/SQL Triggers and Transaction Safety

### Rental Validation Trigger

`trg_kontrak_validasi_sewa` adalah trigger `BEFORE INSERT` baris pada `kontrak_rental`. Untuk kontrak `AKTIF`, trigger membaca dan mengunci row induk di `kendaraan` dengan `SELECT ... FOR UPDATE`. Trigger tidak membaca tabel `kontrak_rental` yang sedang menerima insert, sehingga menghindari pola query mutating-table `ORA-04091`.

Jika kendaraan tidak ditemukan, trigger mengangkat `ORA-20002`. Jika status unit bukan `TERSEDIA`, trigger mengangkat `ORA-20001` sesuai BR-14. Penguncian row kendaraan membantu serialisasi pemesanan aktif untuk unit yang sama. Trigger tidak menjalankan `COMMIT` atau `ROLLBACK`.

### Vehicle Status Synchronization Trigger

`trg_kontrak_sync_kendaraan` berjalan `AFTER INSERT OR UPDATE` pada `kontrak_rental`, tanpa mengubah row kontrak yang sedang diproses:

| Event / Contract Transition                        | Aksi pada `kendaraan`                                            |
| :------------------------------------------------- | :--------------------------------------------------------------- |
| Insert kontrak `AKTIF`                             | Set `status_unit='DISEWA'`                                       |
| Update `status_kontrak` menjadi `AKTIF`            | Set `status_unit='DISEWA'`                                       |
| Update dari `AKTIF` menjadi `SELESAI` atau `BATAL` | Set `status_unit='TERSEDIA'` hanya jika status saat itu `DISEWA` |

Pembaruan kendaraan ke `TERSEDIA` tidak mengganti status `SERVIS`. Tidak ada `COMMIT` di trigger; kendali commit tetap menjadi tanggung jawab transaksi pemanggil.

### Trigger Demonstrations

Blok valid memilih unit `TERSEDIA` yang tidak memiliki kontrak `AKTIF`, memasukkan kontrak baru, memastikan status menjadi `DISEWA`, lalu menjalankan `ROLLBACK`. Blok invalid mencoba menggunakan `B 2001 SYN` yang seed-nya `DISEWA`; hasil yang diharapkan adalah `ORA-20001`. Bukti keluaran aktual belum tersedia.

## Explicit Cursor Procedure

`sp_proses_pengembalian_kendaraan(p_id_kontrak IN NUMBER)` menggunakan cursor eksplisit `c_kontrak(cp_id NUMBER)` untuk membaca `id_kontrak`, `id_kendaraan`, dan `status_kontrak`. Procedure menjalankan `OPEN`, `FETCH`, dan `CLOSE`.

- Jika cursor tidak menemukan baris, procedure mengangkat `NO_DATA_FOUND`, lalu menangkapnya dan menulis pesan bahwa kontrak tidak ditemukan.
- Jika status bukan `AKTIF`, procedure mengangkat dan menangkap custom exception `e_kontrak_tidak_aktif`.
- Jika kontrak aktif, procedure mengisi `tanggal_kembali_aktual=TRUNC(SYSDATE)` dan mengubah status menjadi `SELESAI`.
- `WHEN OTHERS` menulis `SQLCODE` dan `SQLERRM`, lalu meneruskan error dengan `RAISE`.

Custom exception ditangani di dalam procedure; skrip tidak mengaitkannya dengan kode `ORA-20010` atau `ORA-20011`.

Blok demonstrasi memanggil procedure pada kontrak aktif, melakukan `ROLLBACK TO SAVEPOINT`, lalu memanggilnya pada kontrak selesai dan ID yang tidak ditemukan. Semua keluaran masih `Pending Execution`.

## Integrity and Privilege Checks

Skrip membaca view kamus data berikut:

| Dictionary View    | Informasi yang Dibaca                                                    |
| :----------------- | :----------------------------------------------------------------------- |
| `USER_CONSTRAINTS` | Nama, tipe, status, dan validasi constraint enam tabel                   |
| `USER_INDEXES`     | Nama, tabel, status, dan uniqueness indeks pada tabel kontrak dan servis |
| `USER_TRIGGERS`    | Status dua trigger AutoRent                                              |
| `SESSION_PRIVS`    | Hak istimewa yang tersedia pada sesi                                     |
| `USER_TAB_PRIVS`   | Grant objek yang terlihat pada skema                                     |

Blok privilege mencari user `AUTORENT_REPORTER` di `ALL_USERS`. Jika user tidak ada, demonstrasi dilewati. Jika ada, skrip mencoba memberi `SELECT` hanya pada `vw_detail_kontrak_rental`, kemudian mencoba mencabut grant sementara tersebut. Error privilege atau user/view tidak tersedia pada skema lab terbatas dilaporkan agar demonstrasi tidak menghentikan deployment. Skrip tidak membuat user atau role.

## Evidence

Belum ada output aktual untuk benchmark, trigger, procedure, dictionary query, atau grant/revoke.

> **[TODO — Paste Actual D07 Execution Plan, PL/SQL, Integrity, and Privilege Evidence in `../images/evidence/` Here]**
