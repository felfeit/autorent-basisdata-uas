# 01. Requirement Analysis (D01)

## Document Control

| Item             | Information                           |
| :--------------- | :------------------------------------ |
| Document Title   | D01 - Requirement Analysis - AutoRent |
| Deliverable Code | D01                                   |

## Problem Statement

Operasional AutoRent mencatat unit kendaraan, pelanggan, kontrak sewa, dan perawatan pada sistem yang terpisah atau lembar kerja manual. Kondisi ini membuat status ketersediaan unit sulit dipastikan, sehingga satu unit berisiko memiliki dua kontrak aktif pada waktu yang bersamaan.

Tarif sewa yang dihitung secara manual juga dapat menghasilkan biaya yang tidak konsisten. Selain itu, jarak tempuh saat kembali belum selalu diperbarui, sedangkan biaya bengkel dan riwayat perawatan tersebar pada catatan yang berbeda. Akibatnya, pendapatan, pemakaian unit, dan biaya operasional perawatan sulit ditelusuri secara akurat.

> Diberikan enam entitas bisnis, bagaimana sistem basis data relasional dapat mencatat penyewaan dan perawatan secara konsisten, mencegah jadwal sewa berbenturan, serta menyediakan laporan operasional yang dapat diaudit?

## Stakeholders and User Roles

| Aktor                                 | Tanggung Jawab                                                                     | Kebutuhan Akses Tabel                                                                             |
| :------------------------------------ | :--------------------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------ |
| Admin Rental / Staf Layanan Pelanggan | Mendaftarkan pelanggan, membuat kontrak, dan memperbarui pengembalian              | Membaca `kendaraan` dan `kategori_mobil`; membuat serta mengubah `pelanggan` dan `kontrak_rental` |
| Koordinator Kendaraan & Perawatan     | Memantau status unit, menandai kendaraan untuk servis, dan mengelola mitra bengkel | Membaca atau mengubah `kendaraan`; mengelola `bengkel_servis` dan `riwayat_servis`                |
| Staf Bengkel Mitra                    | Melaksanakan pekerjaan servis dan mencatat biaya atau hasil pekerjaan              | Membaca kendaraan yang relevan; membuat serta membaca `riwayat_servis`                            |
| Manajer Operasional                   | Memantau pendapatan, utilisasi, biaya servis, dan kinerja bengkel                  | Membaca seluruh tabel dan menjalankan kueri laporan                                               |
| Pelanggan                             | Melakukan permintaan penyewaan dan menerima informasi kontraknya                   | Membaca kontrak miliknya; tidak mengubah tabel operasional                                        |

## Business Processes

### AS-IS vs. TO-BE

| Proses                                   | AS-IS                                                                                              | TO-BE                                                                                                                                                                    |
| :--------------------------------------- | :------------------------------------------------------------------------------------------------- | :----------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Pendaftaran pelanggan dan pemesanan sewa | Data pelanggan dicatat berulang pada formulir dan tidak ada pengecekan identitas atau email ganda  | Staf menyimpan satu profil di `pelanggan`; identitas sintetis dan email unik dicegah oleh constraint, sedangkan kendaraan valid dan tersedia dipilih untuk kontrak aktif |
| Pengembalian dan pembaruan odometer      | Tanggal kembali serta kilometer diperbarui dengan catatan manual; status unit kadang tidak sinkron | Staf mencatat tanggal aktual pada `kontrak_rental` dan kilometer pada `kendaraan`; proses PL/SQL mengubah status unit menjadi `TERSEDIA` hanya bila syarat terpenuhi     |
| Pencatatan perawatan mitra bengkel       | Bukti biaya dan kilometer servis tersebar pada dokumen bengkel                                     | Staf mencatat satu pekerjaan pada `riwayat_servis` dengan kendaraan dan bengkel yang valid; biaya dan kilometer tervalidasi oleh database                                |

### Customer Registration and Rental Booking

1. Admin membuat atau mencari profil pelanggan.
2. Sistem menolak `no_ktp` atau `email` yang sudah terdaftar.
3. Admin memilih kategori dan unit kendaraan yang berstatus `TERSEDIA`.
4. Sistem membuat kontrak dengan status awal `AKTIF`.
5. Sistem menolak unit yang berstatus `DISEWA` atau `SERVIS`, sehingga tidak terjadi tumpang tindih kontrak aktif.

### Vehicle Return and Odometer Update

1. Admin mencatat tanggal pengembalian aktual pada kontrak.
2. Sistem memastikan tanggal aktual tidak mendahului tanggal sewa.
3. Admin memperbarui kilometer terkini unit kendaraan.
4. Untuk kontrak `SELESAI`, sistem memperbarui status unit menjadi `TERSEDIA` bila kendaraan tidak sedang masuk servis.

### Partner Workshop Maintenance Logging

1. Koordinator memilih bengkel mitra yang sudah terdaftar.
2. Koordinator mencatat kendaraan, tanggal, jenis servis, kilometer, biaya, dan keterangan.
3. Sistem memvalidasi kendaraan serta bengkel sebagai induk yang benar.
4. Data digunakan untuk menghitung biaya per bengkel dan membandingkan biaya servis dengan pendapatan unit.

## Information Needs and Business Questions

| ID    | Business Question                                                                                     | SQL Capability                                  |
| :---- | :---------------------------------------------------------------------------------------------------- | :---------------------------------------------- |
| BQ-01 | Berapa pendapatan kontrak pada setiap kategori mobil dalam rentang periode tertentu?                  | `JOIN`, `SUM`, `GROUP BY`                       |
| BQ-02 | Kendaraan mana yang paling sering disewa dan kendaraan mana yang paling jarang dipakai?               | `JOIN`, `COUNT`, subquery, pengurutan           |
| BQ-03 | Bagaimana perbandingan biaya servis dengan pendapatan sewa untuk setiap unit kendaraan?               | Agregasi independen, `JOIN`, subquery atau view |
| BQ-04 | Siapa pelanggan dengan total biaya sewa tertinggi dan berapa jumlah kontraknya?                       | `JOIN`, `SUM`, `COUNT`, `GROUP BY`, `HAVING`    |
| BQ-05 | Bengkel mana yang menerima pengeluaran servis terbesar dan berapa rata-rata biaya kunjungan?          | `JOIN`, `SUM`, `AVG`, `GROUP BY`, `HAVING`      |
| BQ-06 | Kendaraan mana yang tersedia atau perlu dijadwalkan servis berdasarkan status dan kilometer terakhir? | `JOIN`, `WHERE`, subquery                       |

## Business Rules

| Rule ID | Testable Rule                                                                                                                                     |
| :------ | :------------------------------------------------------------------------------------------------------------------------------------------------ |
| BR-01   | Setiap tabel menggunakan integer surrogate primary key melalui `GENERATED ALWAYS AS IDENTITY`.                                                    |
| BR-02   | `no_plat` pada `kendaraan` wajib diisi dan unik.                                                                                                  |
| BR-03   | `no_ktp` pada `pelanggan` wajib diisi, unik, dan bersifat sintetis.                                                                               |
| BR-04   | `email` pada `pelanggan` wajib diisi dan unik.                                                                                                    |
| BR-05   | `kode_bengkel` pada `bengkel_servis` wajib diisi dan unik.                                                                                        |
| BR-06   | `no_telepon` pada `bengkel_servis` wajib diisi dan unik.                                                                                          |
| BR-07   | `tanggal_kembali_rencana` harus lebih besar atau sama dengan `tanggal_sewa`.                                                                      |
| BR-08   | Jika `tanggal_kembali_aktual` diisi, nilainya harus lebih besar atau sama dengan `tanggal_sewa`; kontrak `SELESAI` wajib memiliki tanggal aktual. |
| BR-09   | `tarif_harian` pada `kategori_mobil` harus bernilai positif.                                                                                      |
| BR-10   | `kilometer` dan `kilometer_saat_servis` harus bernilai tidak negatif.                                                                             |
| BR-11   | `total_biaya` dan `biaya_servis` harus bernilai tidak negatif.                                                                                    |
| BR-12   | `status_unit` hanya boleh `TERSEDIA`, `DISEWA`, atau `SERVIS`.                                                                                    |
| BR-13   | `status_kontrak` hanya boleh `AKTIF`, `SELESAI`, atau `BATAL`.                                                                                    |
| BR-14   | Kendaraan berstatus `DISEWA` atau `SERVIS` tidak boleh digunakan pada kontrak aktif baru.                                                         |
| BR-15   | Setiap kontrak wajib merujuk satu pelanggan dan satu kendaraan yang valid.                                                                        |
| BR-16   | Setiap riwayat servis wajib merujuk satu kendaraan dan satu bengkel yang valid.                                                                   |
| BR-17   | Penghapusan kategori atau kendaraan yang masih dirujuk dibatasi.                                                                                  |
| BR-18   | Penghapusan pelanggan yang masih memiliki kontrak dibatasi.                                                                                       |
| BR-19   | Penghapusan bengkel yang masih memiliki riwayat servis dibatasi.                                                                                  |
| BR-20   | `tahun_produksi` pada `kendaraan` berada pada rentang 1950 sampai tahun operasional 2026.                                                         |
| BR-21   | Kontrak `BATAL` tidak dihitung sebagai pendapatan, sedangkan kontrak `SELESAI` dihitung setelah data biaya tervalidasi.                           |

## System Scope and Boundaries

### In Scope

- Enam tabel inti yang dinormalisasi hingga 3NF.
- Data sintetis pelanggan, kendaraan, kontrak, dan bengkel.
- Primary key, foreign key, unique, check, default, dan not-null constraint.
- Kueri `JOIN`, agregasi, `GROUP BY`, `HAVING`, dan subquery.
- Transaksi, view, indeks, `EXPLAIN PLAN`, PL/SQL, dan pengendalian akses.
- Pengujian positif dan negatif pada data serta constraint.

### Out of Scope

- Antarmuka web atau aplikasi desktop.
- Pembayaran, gateway pembayaran, faktur pajak, dan akuntansi eksternal.
- GPS, telemetri, atau perangkat keras sensor.
- Penyimpanan dokumen identitas nyata atau data pribadi aktual.
- Manajemen gaji, penggajian staf, atau inventaris suku cadang.

## Data Requirements Specification

| Entity           | Purpose                                        | Key Attributes                                         | Oracle Data Type / Format    |
| :--------------- | :--------------------------------------------- | :----------------------------------------------------- | :--------------------------- |
| `kategori_mobil` | Mengelompokkan unit dan menyimpan tarif harian | Nama kategori, tarif, deskripsi                        | `NUMBER`, `VARCHAR2`         |
| `kendaraan`      | Menyimpan satu unit armada                     | Plat, kategori, merek, model, tahun, kilometer, status | `NUMBER`, `VARCHAR2`         |
| `pelanggan`      | Menyimpan profil pelanggan sintetis            | Identitas, nama, email, telepon, alamat                | `NUMBER`, `VARCHAR2`         |
| `kontrak_rental` | Mencatat transaksi penyewaan                   | Pelanggan, kendaraan, tanggal, biaya, status           | `NUMBER`, `DATE`, `VARCHAR2` |
| `bengkel_servis` | Menyimpan mitra bengkel                        | Kode, nama, alamat, telepon, spesialisasi              | `NUMBER`, `VARCHAR2`         |
| `riwayat_servis` | Mencatat pekerjaan dan biaya perawatan         | Kendaraan, bengkel, tanggal, jenis, biaya, kilometer   | `NUMBER`, `DATE`, `VARCHAR2` |

## Requirements Traceability Matrix

| Rule / Question ID  | Description                                              | Tables Involved                                              | Planned Technical Implementation                     |
| :------------------ | :------------------------------------------------------- | :----------------------------------------------------------- | :--------------------------------------------------- |
| BR-01               | Kunci surrogat stabil pada semua tabel                   | Semua tabel                                                  | `GENERATED ALWAYS AS IDENTITY` dan constraint `pk_*` |
| BR-02               | Nomor plat sintetis tidak ganda                          | `kendaraan`                                                  | `uq_kendaraan_no_plat`                               |
| BR-03               | Nomor identitas pelanggan unik                           | `pelanggan`                                                  | `uq_pelanggan_no_ktp`                                |
| BR-04               | Email pelanggan unik                                     | `pelanggan`                                                  | `uq_pelanggan_email`                                 |
| BR-05, BR-06        | Kode dan telepon bengkel unik                            | `bengkel_servis`                                             | `uq_bengkel_kode`, `uq_bengkel_no_telepon`           |
| BR-07, BR-08        | Rentang tanggal kontrak valid                            | `kontrak_rental`                                             | Check tanggal rencana dan tanggal aktual             |
| BR-09               | Tarif harian positif                                     | `kategori_mobil`                                             | `chk_kategori_tarif_positif`                         |
| BR-10, BR-11        | Kilometer dan biaya tidak negatif                        | `kendaraan`, `kontrak_rental`, `riwayat_servis`              | Constraint `chk_*`                                   |
| BR-12, BR-13        | Status kendaraan dan kontrak dibatasi                    | `kendaraan`, `kontrak_rental`                                | Enumerated `CHECK` constraint                        |
| BR-14               | Kendaraan tidak dirental aktif saat disewa atau diservis | `kendaraan`, `kontrak_rental`                                | Trigger PL/SQL dan pengecekan status                 |
| BR-15, BR-16        | Transaksi memiliki induk yang valid                      | `kontrak_rental`, `riwayat_servis`                           | Named foreign key constraints                        |
| BR-17, BR-18, BR-19 | Penghapusan induk historis dibatasi                      | `kategori_mobil`, `kendaraan`, `pelanggan`, `bengkel_servis` | Oracle foreign key `NO ACTION`                       |
| BR-20               | Tahun produksi masuk rentang valid                       | `kendaraan`                                                  | `chk_kendaraan_tahun_produksi`                       |
| BR-21               | Status menentukan pengakuan pendapatan                   | `kontrak_rental`                                             | Filter status pada kueri dan validasi PL/SQL         |
| BQ-01               | Pendapatan per kategori                                  | `kategori_mobil`, `kendaraan`, `kontrak_rental`              | `JOIN`, `SUM`, `GROUP BY`                            |
| BQ-02               | Kendaraan paling sering atau paling jarang disewa        | `kendaraan`, `kontrak_rental`                                | `COUNT`, agregasi, subquery                          |
| BQ-03               | Pendapatan versus biaya servis per unit                  | `kendaraan`, `kontrak_rental`, `riwayat_servis`              | Agregasi independen, `JOIN`, subquery atau view      |
| BQ-04               | Pelanggan dengan total sewa tertinggi                    | `pelanggan`, `kontrak_rental`                                | `JOIN`, `SUM`, `COUNT`, `GROUP BY`, `HAVING`         |
| BQ-05               | Bengkel dengan pengeluaran terbesar                      | `bengkel_servis`, `riwayat_servis`                           | `JOIN`, `SUM`, `AVG`, `GROUP BY`, `HAVING`           |
| BQ-06               | Ketersediaan dan kebutuhan servis                        | `kendaraan`, `riwayat_servis`                                | `JOIN`, `WHERE`, subquery                            |
