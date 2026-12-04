# 03. DDL Schema Implementation (D03)

## Document Control

| Item             | Information                                                                                                            |
| :--------------- | :--------------------------------------------------------------------------------------------------------------------- |
| Document Title   | D03 - DDL Schema Implementation - AutoRent                                                                             |
| Deliverable Code | D03                                                                                                                    |
| Source Scripts   | [sql/00_clean_sql_reset.sql](../sql/00_clean_sql_reset.sql), [sql/01_d03_schema_ddl.sql](../sql/01_d03_schema_ddl.sql) |

## Reset and Deployment Strategy

`00_clean_sql_reset.sql` membersihkan objek AutoRent agar instalasi dapat diulang. Skrip menjatuhkan trigger, procedure, view, indeks berdiri sendiri, lalu tabel dalam urutan child-ke-parent. Keenam tabel dihapus dengan `CASCADE CONSTRAINTS PURGE`. Kode hanya melewati kondisi objek belum ada yang memang diharapkan; error lain diteruskan.

Urutan reset yang dipakai:

1. Trigger `trg_kontrak_sync_kendaraan` dan `trg_kontrak_validasi_sewa`.
2. Procedure `sp_proses_pengembalian_kendaraan`.
3. View sementara, view laporan, view check-option, view agregat, view join, dan view simple.
4. Indeks berdiri sendiri `idx_servis_kendaraan_tgl` dan `idx_kontrak_status_tgl`.
5. Tabel child-to-parent: `riwayat_servis`, `kontrak_rental`, `kendaraan`, `bengkel_servis`, `pelanggan`, `kategori_mobil`.

Jalankan [sql/run_all.sql](../sql/run_all.sql) dari root repositori pada skema pengembangan di `FREEPDB1`, bukan sebagai `SYS` atau `SYSTEM`. Perintah reset menghapus seluruh data pada keenam tabel yang disebut, sehingga jangan jalankan pada skema berisi data penting atau produksi.

## Table Creation Order

DDL membuat tabel parent terlebih dahulu supaya foreign key dapat dibuat tanpa urutan dependensi yang terputus.

| Order | Table            | Data Utama                                                  | Integrity Summary                                                   |
| :---: | :--------------- | :---------------------------------------------------------- | :------------------------------------------------------------------ |
|   1   | `kategori_mobil` | Nama kategori, tarif harian, deskripsi                      | Identity PK, UNIQUE kategori, tarif positif                         |
|   2   | `kendaraan`      | Kategori, plat, merek/model, tahun, kilometer, status unit  | Identity PK, FK kategori, UNIQUE plat, CHECK tahun/kilometer/status |
|   3   | `pelanggan`      | Nomor identitas sintetis dan informasi kontak               | Identity PK, UNIQUE `no_ktp` dan `email`                            |
|   4   | `bengkel_servis` | Kode, nama, alamat, telepon, spesialisasi bengkel           | Identity PK, UNIQUE kode dan telepon                                |
|   5   | `kontrak_rental` | Pelanggan, kendaraan, tanggal, biaya, status kontrak        | Identity PK, dua FK, CHECK tanggal/biaya/status                     |
|   6   | `riwayat_servis` | Kendaraan, bengkel, tanggal, jenis servis, biaya, kilometer | Identity PK, dua FK, CHECK biaya dan kilometer                      |

Semua primary key menggunakan `NUMBER GENERATED ALWAYS AS IDENTITY`. Foreign key tidak menetapkan `ON DELETE CASCADE`, sehingga Oracle menolak penghapusan parent yang masih dirujuk. Semua enam tabel juga memiliki `COMMENT ON TABLE`.

## Constraint-to-BR Mapping

Tabel berikut mencatat setiap constraint bernama pada [sql/01_d03_schema_ddl.sql](../sql/01_d03_schema_ddl.sql). Aturan kategori unik berasal dari desain D02; D01 tidak memberi nomor `BR-*` khusus untuk aturan tersebut.

| Constraint                     | Table            | Constraint Type | Rule / Purpose                                                                                       |
| :----------------------------- | :--------------- | :-------------- | :--------------------------------------------------------------------------------------------------- |
| `pk_kategori_mobil`            | `kategori_mobil` | PK, identity    | BR-01                                                                                                |
| `uq_kategori_nama`             | `kategori_mobil` | UNIQUE          | Nama kategori unik menurut rancangan D02; tidak memiliki ID BR tersendiri                            |
| `chk_kategori_tarif_positif`   | `kategori_mobil` | CHECK           | BR-09: `tarif_harian > 0`                                                                            |
| `pk_kendaraan`                 | `kendaraan`      | PK, identity    | BR-01                                                                                                |
| `fk_kendaraan_kategori`        | `kendaraan`      | FK              | Kategori harus valid; delete kategori yang dirujuk dibatasi oleh BR-17                               |
| `uq_kendaraan_no_plat`         | `kendaraan`      | UNIQUE          | BR-02                                                                                                |
| `chk_kendaraan_tahun_produksi` | `kendaraan`      | CHECK           | BR-20: `tahun_produksi` antara 1950 dan 2026                                                         |
| `chk_kendaraan_kilometer`      | `kendaraan`      | CHECK           | BR-10: `kilometer >= 0`                                                                              |
| `chk_kendaraan_status_unit`    | `kendaraan`      | CHECK           | BR-12: `TERSEDIA`, `DISEWA`, atau `SERVIS`                                                           |
| `pk_pelanggan`                 | `pelanggan`      | PK, identity    | BR-01                                                                                                |
| `uq_pelanggan_no_ktp`          | `pelanggan`      | UNIQUE          | BR-03; sintetiknya merupakan aturan penggunaan data, bukan validasi format SQL                       |
| `uq_pelanggan_email`           | `pelanggan`      | UNIQUE          | BR-04                                                                                                |
| `pk_bengkel_servis`            | `bengkel_servis` | PK, identity    | BR-01                                                                                                |
| `uq_bengkel_kode`              | `bengkel_servis` | UNIQUE          | BR-05                                                                                                |
| `uq_bengkel_no_telepon`        | `bengkel_servis` | UNIQUE          | BR-06                                                                                                |
| `pk_kontrak_rental`            | `kontrak_rental` | PK, identity    | BR-01                                                                                                |
| `fk_kontrak_pelanggan`         | `kontrak_rental` | FK              | BR-15; pembatasan penghapusan pelanggan BR-18                                                        |
| `fk_kontrak_kendaraan`         | `kontrak_rental` | FK              | BR-15; pembatasan penghapusan kendaraan BR-17                                                        |
| `chk_kontrak_tanggal_kembali`  | `kontrak_rental` | CHECK           | BR-07: tanggal rencana tidak mendahului tanggal sewa                                                 |
| `chk_kontrak_tanggal_aktual`   | `kontrak_rental` | CHECK           | BR-08: tanggal aktual tidak mendahului tanggal sewa; kontrak `SELESAI` wajib memiliki tanggal aktual |
| `chk_kontrak_total_biaya`      | `kontrak_rental` | CHECK           | BR-11: `total_biaya >= 0`                                                                            |
| `chk_kontrak_status`           | `kontrak_rental` | CHECK           | BR-13: `AKTIF`, `SELESAI`, atau `BATAL`                                                              |
| `pk_riwayat_servis`            | `riwayat_servis` | PK, identity    | BR-01                                                                                                |
| `fk_servis_kendaraan`          | `riwayat_servis` | FK              | BR-16; pembatasan penghapusan kendaraan BR-17                                                        |
| `fk_servis_bengkel`            | `riwayat_servis` | FK              | BR-16; pembatasan penghapusan bengkel BR-19                                                          |
| `chk_servis_biaya`             | `riwayat_servis` | CHECK           | BR-11: `biaya_servis >= 0`                                                                           |
| `chk_servis_kilometer`         | `riwayat_servis` | CHECK           | BR-10: `kilometer_saat_servis >= 0`                                                                  |

BR-14 tidak diwujudkan oleh foreign key atau CHECK constraint; validasi tersebut dikerjakan oleh `trg_kontrak_validasi_sewa` pada D07. BR-21 juga bergantung pada filter laporan: pendapatan mengambil kontrak `SELESAI`, bukan `BATAL`.

### Column-Level Nullability and Defaults

Kolom selain yang dicantumkan sebagai nullable di bawah didefinisikan `NOT NULL` pada DDL. Nilai default berikut adalah nilai aktual yang dinyatakan di DDL.

| Table            | Column                   | Nullability | Default                                                           |
| :--------------- | :----------------------- | :---------- | :---------------------------------------------------------------- |
| `kendaraan`      | `kilometer`              | NOT NULL    | `0`                                                               |
| `kendaraan`      | `status_unit`            | NOT NULL    | `'TERSEDIA'`                                                      |
| `kontrak_rental` | `tanggal_kembali_aktual` | Nullable    | Tidak dinyatakan; Oracle menghasilkan `NULL` bila tidak diberikan |
| `kontrak_rental` | `total_biaya`            | NOT NULL    | `0`                                                               |
| `kontrak_rental` | `status_kontrak`         | NOT NULL    | `'AKTIF'`                                                         |
| `riwayat_servis` | `biaya_servis`           | NOT NULL    | `0`                                                               |
| `riwayat_servis` | `keterangan`             | Nullable    | Tidak dinyatakan; Oracle menghasilkan `NULL` bila tidak diberikan |

## Verification Evidence

Folder `images/evidence/` belum ditemukan, dan belum ada output Oracle yang dapat dikutip. Status DDL, constraint, dan objek karena itu belum diklaim berhasil dieksekusi.

> **[TODO — Paste Actual Oracle DDL / `USER_CONSTRAINTS` Output or Link Screenshot in `../images/evidence/` Here]**
