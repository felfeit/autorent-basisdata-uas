# LAPORAN TEKNIS PERANCANGAN, IMPLEMENTASI, DAN PENGUJIAN SISTEM BASIS DATA MANAJEMEN RENTAL MOBIL AUTORENT MENGGUNAKAN ORACLE AI DATABASE 26ai

**D09 - Laporan Teknis AutoRent**

---

## Metadata Proyek

| Komponen | Keterangan |
| :--- | :--- |
| Mata Kuliah | INF209 Basis Data |
| Semester | Genap 2025/2026 |
| Program Studi | Informatika |
| Institusi | Universitas Pembangunan Jaya |
| Dosen Pengampu | Riny Nurhajati, S.T., M.T.I. |
| DBMS | Oracle AI Database 26ai Free |
| Lingkungan PDB | `FREEPDB1` |
| Skema | `AUTORENT_DB` |
| Repositori | [https://github.com/felfeit/autorent-basisdata-uas](https://github.com/felfeit/autorent-basisdata-uas) |

## Tim Penyusun

| Nama | NIM | Peran |
| :--- | :--- | :--- |
| Arya Dzikra Avicenna | 2025071003 | *Lead Database Architect & PL/SQL Developer* |
| Clive Richard | 2025071036 | *Data Modeler & QA / Security Engineer* |

<div style="page-break-after: always;"></div>

# Ringkasan Eksekutif (*Executive Summary*)

AutoRent merupakan studi kasus pengelolaan armada kendaraan, penyewaan unit, pelanggan, bengkel mitra, serta riwayat perawatan. Permasalahan operasional utama yang ditangani meliputi risiko jadwal sewa ganda pada satu unit kendaraan, pencatatan kontrak manual, inkonsistensi pencatatan tarif dan tanggal pengembalian, pembaruan jarak tempuh yang tidak sinkron, serta pemantauan biaya servis yang terpisah dari pendapatan sewa per unit.

Solusi direalisasikan dalam bentuk basis data relasional pada Oracle AI Database 26ai Free (*Pluggable Database* `FREEPDB1`, skema `AUTORENT_DB`). Rancangan skema mencakup enam tabel inti yang telah dinormalisasi hingga tahap *Third Normal Form* (3NF), lima relasi *foreign key* dengan kebijakan integritas referensial `NO ACTION`, pembuatan kunci surrogat otomatis (`GENERATED ALWAYS AS IDENTITY`), aturan domain berbasis `CHECK` dan `UNIQUE`, dua indeks komposit B-tree, lima *view* operasional, dua *trigger* otomatisasi bisnis, serta satu prosedur penyimpanan (*stored procedure*) berbasis *explicit cursor* untuk memproses pengembalian kendaraan.

Seluruh implementasi telah diverifikasi melalui populasi data sintetis, enam *query* analisis bisnis (`BQ-01` hingga `BQ-06`), pengendalian transaksi (`COMMIT`, `ROLLBACK`, `SAVEPOINT`), evaluasi rencana eksekusi *query* (`EXPLAIN PLAN`), pengujian integritas positif/negatif, serta audit hak akses berbasis prinsip *least privilege*. Hasil akhir pengujian mencatat tingkat kelulusan penuh **`16/16 PASS`**, dengan seluruh kasus uji negatif menghasilkan kode *error* Oracle yang diharapkan dan kondisi *baseline* data berhasil dipulihkan secara konsisten.

<div style="page-break-after: always;"></div>

# BAB I - Analisis Kebutuhan Sistem

## A. Latar Belakang dan *Problem Statement*

Operasional penyewaan kendaraan memerlukan pencatatan terintegrasi untuk setiap unit armada, profil pelanggan, transaksi kontrak penyewaan, serta riwayat perawatan berkala maupun perbaikan. Pencatatan yang tersebar pada berkas atau lembar kerja terpisah berisiko menyebabkan satu unit kendaraan dialokasikan pada dua kontrak aktif secara bersamaan, perhitungan biaya tidak konsisten, serta status ketersediaan unit dan jarak tempuh tidak diperbarui secara sinkron. Selain itu, perbandingan antara pendapatan sewa dan pengeluaran perawatan bengkel per unit sulit ditelusuri secara akurat tanpa relasi data yang terstruktur.

Permasalahan tersebut dirumuskan dalam pertanyaan perancangan berikut:

> *Diberikan enam entitas bisnis utama, bagaimana sistem basis data relasional dapat mencatat transaksi penyewaan dan perawatan secara konsisten, mencegah benturan jadwal sewa pada unit yang tidak tersedia, serta menyediakan laporan operasional yang akurat dan dapat diaudit?*

Solusi diwujudkan melalui satu skema relasional terpadu yang mengikat setiap transaksi kontrak maupun servis pada entitas induk yang valid, disertai validasi aturan bisnis pada tingkat skema DDL dan lapisan otomasi PL/SQL.

## B. Identifikasi Pengguna dan Proses Bisnis

Berdasarkan analisis kebutuhan pengguna (`D01`), terdapat lima kelompok aktor yang berinteraksi dengan sistem basis data AutoRent sesuai batas tanggung jawab dan kebutuhan akses masing-masing:

| Peran Aktor | Tanggung Jawab Utama | Kebutuhan Akses Tabel |
| :--- | :--- | :--- |
| *Admin Rental / Staf Layanan Pelanggan* | Mendaftarkan profil pelanggan baru, memeriksa ketersediaan unit, membuat kontrak penyewaan, dan memproses pengembalian kendaraan | Membaca `KENDARAAN` dan `KATEGORI_MOBIL`; membuat serta memperbarui `PELANGGAN` dan `KONTRAK_RENTAL` |
| *Koordinator Kendaraan & Perawatan* | Memantau status operasional armada, menandai unit untuk perawatan, dan mengelola daftar bengkel mitra | Membaca dan memperbarui `KENDARAAN`; mengelola `BENGKEL_SERVIS` dan `RIWAYAT_SERVIS` |
| *Staf Bengkel Mitra* | Melaksanakan pekerjaan perawatan/perbaikan dan mencatat jenis pekerjaan, kilometer servis, serta biaya | Membaca data unit `KENDARAAN` terkait; mencatat serta membaca `RIWAYAT_SERVIS` |
| *Manajer Operasional* | Mengevaluasi pendapatan per kategori, tingkat utilisasi armada, rasio pendapatan terhadap biaya servis, serta kinerja bengkel | Akses baca (*read-only*) terhadap seluruh tabel dan *view* laporan |
| *Pelanggan* | Mengajukan penyewaan dan menerima rincian kontrak penyewaan miliknya | Membaca informasi kontrak terkait tanpa hak ubah terhadap tabel operasional |

Tiga alur proses bisnis utama yang dimodelkan meliputi:

1. **Pendaftaran Pelanggan dan Pemesanan Sewa:** Staf memeriksa atau mendaftarkan profil pelanggan pada `PELANGGAN` dengan validasi keunikan `no_ktp` dan `email`, memilih unit berstatus `TERSEDIA` pada `KENDARAAN`, lalu mencatat kontrak baru berstatus `AKTIF` pada `KONTRAK_RENTAL`. *Trigger* validasi menolak unit yang berstatus `DISEWA` atau `SERVIS`, sedangkan *trigger* sinkronisasi otomatis mengubah status unit menjadi `DISEWA` setelah kontrak aktif tersimpan.
2. **Pengembalian Kendaraan dan Pembaruan Odometer:** Staf mencatat `tanggal_kembali_aktual` (yang tidak boleh mendahului `tanggal_sewa`), memperbarui odometer terkini pada `KENDARAAN`, dan memanggil prosedur PL/SQL `SP_PROSES_PENGEMBALIAN_KENDARAAN` untuk mengubah status kontrak menjadi `SELESAI` sekaligus mengembalikan status unit menjadi `TERSEDIA` secara sinkron.
3. **Pencatatan Perawatan Bengkel Mitra:** Koordinator memilih unit kendaraan dan bengkel mitra yang terdaftar, lalu menyimpan catatan tanggal servis, jenis pekerjaan, kilometer saat servis, biaya, dan keterangan pada `RIWAYAT_SERVIS` untuk kebutuhan pemantauan armada dan analisis biaya.

## C. Kebutuhan Informasi, Aturan Bisnis, dan Batasan

Kebutuhan informasi operasional dirumuskan ke dalam enam pertanyaan bisnis (`BQ-01` hingga `BQ-06`), mencakup pendapatan berdasarkan kategori kendaraan, frekuensi penyewaan per unit, perbandingan pendapatan sewa terhadap biaya servis, identifikasi pelanggan bernilai tinggi, total serta rata-rata pengeluaran per bengkel mitra, dan deteksi unit yang memerlukan tindak lanjut perawatan.

| Kelompok Aturan | Cakupan Aturan Bisnis | Mekanisme Implementasi |
| :--- | :--- | :--- |
| Identitas dan keunikan | `BR-01` s.d. `BR-06`: kunci surrogat otomatis serta keunikan nomor plat, nomor identitas sintetis, email, kode bengkel, dan telepon bengkel | `GENERATED ALWAYS AS IDENTITY`, `PRIMARY KEY`, `UNIQUE`, dan `NOT NULL` |
| Validasi tanggal dan domain status | `BR-07` s.d. `BR-08` (konsistensi tanggal rencana dan tanggal aktual) serta `BR-12` s.d. `BR-13` (domain status unit dan status kontrak) | *Named* `CHECK` *constraint* dan nilai *default* |
| Nilai finansial dan odometer | `BR-09` s.d. `BR-11`: tarif harian bernilai positif; kilometer, biaya kontrak, dan biaya servis bernilai tidak negatif | *Named* `CHECK` *constraint* (`> 0` dan `>= 0`) |
| Ketersediaan armada dan tahun unit | `BR-14` (larangan menyewakan unit `DISEWA`/`SERVIS` pada kontrak aktif) dan `BR-20` (rentang tahun produksi `1950–2026`) | *Trigger* `BEFORE INSERT` dengan penguncian baris (`FOR UPDATE`) serta `CHECK` tahun |
| Integritas referensial | `BR-15` s.d. `BR-19`: validitas entitas induk pada transaksi serta larangan penghapusan induk yang masih dirujuk | *Named* `FOREIGN KEY` dengan kebijakan bawaan Oracle `NO ACTION` |
| Pengakuan pendapatan | `BR-21`: hanya kontrak berstatus `SELESAI` yang dihitung sebagai pendapatan; kontrak `BATAL` dikecualikan | Filter status eksplisit pada kueri laporan, *aggregate view*, dan validasi prosedur |

**Batasan Ruang Lingkup Sistem:** Sistem berfokus pada perancangan, implementasi, optimasi, keamanan, dan pengujian basis data relasional menggunakan data sintetis. Pengembangan tidak mencakup antarmuka aplikasi web/mobile, integrasi *payment gateway*, perhitungan pajak, perangkat keras sensor/GPS telemetri, penyimpanan dokumen identitas dunia nyata, manajemen inventaris suku cadang, maupun penggajian karyawan.

<div style="page-break-after: always;"></div>

# BAB II - Perancangan Basis Data

## A. Model Konseptual dan Logikal

Model basis data AutoRent terdiri atas enam entitas inti dengan lima relasi satu-ke-banyak (`1:N`):

- `KATEGORI_MOBIL` mengelompokkan banyak unit `KENDARAAN` (`1:N`).
- `PELANGGAN` dapat membuat satu atau banyak transaksi `KONTRAK_RENTAL` (`1:N`).
- `KENDARAAN` dapat disewakan melalui banyak transaksi `KONTRAK_RENTAL` (`1:N`) dan dapat memiliki banyak catatan `RIWAYAT_SERVIS` (`1:N`).
- `BENGKEL_SERVIS` menangani satu atau banyak catatan pekerjaan `RIWAYAT_SERVIS` (`1:N`).

![Logical Schema AutoRent](../assets/diagrams/schema.png)

Setiap entitas menggunakan kolom kunci surrogat bertipe `NUMBER` dengan pola penamaan `id_*`, sementara atribut identitas alami (`nama_kategori`, `no_plat`, `no_ktp`, `email`, `kode_bengkel`, dan `no_telepon`) dilindungi secara terpisah menggunakan *constraint* `UNIQUE`.

Notasi skema relasional final adalah sebagai berikut:

- `KATEGORI_MOBIL(id_kategori, nama_kategori, tarif_harian, deskripsi)`
- `KENDARAAN(id_kendaraan, id_kategori, no_plat, merk, model, tahun_produksi, kilometer, status_unit)`
- `PELANGGAN(id_pelanggan, no_ktp, nama_pelanggan, email, no_telepon, alamat)`
- `KONTRAK_RENTAL(id_kontrak, id_pelanggan, id_kendaraan, tanggal_sewa, tanggal_kembali_rencana, tanggal_kembali_aktual, total_biaya, status_kontrak)`
- `BENGKEL_SERVIS(id_bengkel, kode_bengkel, nama_bengkel, alamat_bengkel, no_telepon, spesialisasi)`
- `RIWAYAT_SERVIS(id_servis, id_kendaraan, id_bengkel, tanggal_servis, jenis_servis, biaya_servis, kilometer_saat_servis, keterangan)`

## B. Normalisasi 1NF hingga 3NF

Proses normalisasi dilakukan secara bertahap dari bentuk tidak ternormalisasi (*Unnormalized Form* / UNF) hingga *Third Normal Form* (3NF):

1. **UNF ke 1NF (Atomisitas dan Eliminasi *Repeating Group*):** Pada bentuk awal, daftar riwayat penyewaan dan riwayat servis yang melekat pada satu kendaraan merupakan kelompok berulang (*repeating group*). Seluruh atribut dipecah menjadi nilai atomik dan dipisahkan ke tabel transaksi tersendiri (`KONTRAK_RENTAL` untuk satu kontrak per baris dan `RIWAYAT_SERVIS` untuk satu pekerjaan servis per baris) dengan *primary key* tunggal pada setiap tabel.
2. **1NF ke 2NF (Eliminasi Ketergantungan Parsial):** Seluruh enam tabel menggunakan kunci surrogat tunggal (`id_*`), sehingga tidak terdapat *composite primary key*. Setiap atribut non-kunci pada masing-masing tabel bergantung sepenuhnya (*fully functionally dependent*) pada kunci utamanya.
3. **2NF ke 3NF (Eliminasi Ketergantungan Transitif):** Atribut deskriptif milik entitas referensi dipisahkan ke tabel induknya masing-masing-yakni nama kategori dan `tarif_harian` ke `KATEGORI_MOBIL`, identitas dan kontak pelanggan ke `PELANGGAN`, serta detail bengkel ke `BENGKEL_SERVIS`. Tabel transaksi hanya menyimpan kunci asing (`id_kategori`, `id_pelanggan`, `id_kendaraan`, `id_bengkel`), sehingga tidak ada atribut non-kunci yang menentukan atribut non-kunci lainnya.

## C. Kamus Data dan Integritas

| Tabel | Kolom Utama | Tipe Data Oracle | Kunci, *Default*, dan Aturan Integritas |
| :--- | :--- | :--- | :--- |
| `KATEGORI_MOBIL` | `id_kategori`, `nama_kategori`, `tarif_harian`, `deskripsi` | `NUMBER`, `VARCHAR2(50)`, `NUMBER(12,2)`, `VARCHAR2(255)` | `pk_kategori_mobil` (Identity); `uq_kategori_nama`; `chk_kategori_tarif_positif` (`> 0`) |
| `KENDARAAN` | `id_kendaraan`, `id_kategori`, `no_plat`, `merk`, `model`, `tahun_produksi`, `kilometer`, `status_unit` | `NUMBER`, `VARCHAR2(20/50)`, `NUMBER(4/10)`, `VARCHAR2(10)` | `pk_kendaraan` (Identity); `fk_kendaraan_kategori`; `uq_kendaraan_no_plat`; `DEFAULT 0` & `CHK >= 0` (`kilometer`); `DEFAULT 'TERSEDIA'` & `CHK` domain status; `CHK` tahun `1950–2026` |
| `PELANGGAN` | `id_pelanggan`, `no_ktp`, `nama_pelanggan`, `email`, `no_telepon`, `alamat` | `NUMBER`, `VARCHAR2(20/100/150/20/255)` | `pk_pelanggan` (Identity); `uq_pelanggan_no_ktp`; `uq_pelanggan_email` |
| `KONTRAK_RENTAL` | `id_kontrak`, `id_pelanggan`, `id_kendaraan`, `tanggal_sewa`, `tanggal_kembali_rencana`, `tanggal_kembali_aktual`, `total_biaya`, `status_kontrak` | `NUMBER`, `DATE`, `NUMBER(12,2)`, `VARCHAR2(10)` | `pk_kontrak_rental` (Identity); `fk_kontrak_pelanggan`; `fk_kontrak_kendaraan`; `CHK` tanggal rencana & aktual (`BR-07`, `BR-08`); `DEFAULT 0` & `CHK >= 0` (`total_biaya`); `DEFAULT 'AKTIF'` & `CHK` status |
| `BENGKEL_SERVIS` | `id_bengkel`, `kode_bengkel`, `nama_bengkel`, `alamat_bengkel`, `no_telepon`, `spesialisasi` | `NUMBER`, `VARCHAR2(20/100/255/20/100)` | `pk_bengkel_servis` (Identity); `uq_bengkel_kode`; `uq_bengkel_no_telepon` |
| `RIWAYAT_SERVIS` | `id_servis`, `id_kendaraan`, `id_bengkel`, `tanggal_servis`, `jenis_servis`, `biaya_servis`, `kilometer_saat_servis`, `keterangan` | `NUMBER`, `DATE`, `VARCHAR2(100/255)`, `NUMBER(12,2/10)` | `pk_riwayat_servis` (Identity); `fk_servis_kendaraan`; `fk_servis_bengkel`; `DEFAULT 0` & `CHK >= 0` (`biaya_servis`); `CHK >= 0` (`kilometer_saat_servis`) |

Seluruh kolom wajib diisi (`NOT NULL`), kecuali `tanggal_kembali_aktual` pada `KONTRAK_RENTAL` (yang bernilai `NULL` selama kontrak belum selesai) dan `keterangan` pada `RIWAYAT_SERVIS`. Kebijakan penghapusan pada seluruh relasi *foreign key* menggunakan perilaku bawaan Oracle `NO ACTION` sehingga penghapusan entitas induk ditolak apabila masih memiliki baris transaksi anak.

<div style="page-break-after: always;"></div>

# BAB III - Implementasi Skema DDL dan Data Uji

## A. Implementasi DDL

Pembuatan objek skema dilakukan melalui skrip `sql/01_d03_schema_ddl.sql` mengikuti urutan ketergantungan dari tabel induk ke tabel anak (`KATEGORI_MOBIL` $\rightarrow$ `KENDARAAN` $\rightarrow$ `PELANGGAN` $\rightarrow$ `BENGKEL_SERVIS` $\rightarrow$ `KONTRAK_RENTAL` $\rightarrow$ `RIWAYAT_SERVIS`). Penamaan seluruh *constraint* eksplisit menerapkan konvensi `pk_*`, `fk_*`, `uq_*`, dan `chk_*`, disertai dokumentasi tingkat tabel melalui perintah `COMMENT ON TABLE`.

Berdasarkan inspeksi katalog sistem Oracle (`USER_CONSTRAINTS`), tercatat sebanyak **65 *constraint* total** pada keenam tabel utama, yang terdiri atas **27 *named constraint* eksplisit** (`6` *Primary Key*, `5` *Foreign Key*, `6` `UNIQUE`, dan `10` `CHECK`) serta **38 *constraint* `NOT NULL` sistem** (`SYS_C*`). Seluruh *constraint* berada dalam status `ENABLED` dan `VALIDATED`.

Bukti struktur tabel hasil perintah `DESCRIBE` tersedia pada tangkapan layar [D03 struktur tabel bagian 1](../assets/evidence/d03_describe_tables_1.png) dan [D03 struktur tabel bagian 2](../assets/evidence/d03_describe_tables_2.png).

## B. Pengisian Data Uji dan DML

Populasi data sintetis dijalankan melalui `sql/02_d04_seed_data_dml.sql` dengan komposisi awal (*canonical baseline*):

- **`KATEGORI_MOBIL` (5 baris):** `City Car`, `Sedan`, `MPV`, `SUV`, dan `Luxury`.
- **`KENDARAAN` (10 baris):** 6 unit berstatus `TERSEDIA`, 2 unit berstatus `DISEWA` (`B 2001 SYN`, `B 3002 SYN`), dan 2 unit berstatus `SERVIS` (`B 3003 SYN`, `B 4003 SYN`).
- **`PELANGGAN` (7 baris):** Pelanggan sintetis berdomain email `.test` dan nomor KTP sintetis `3674010000000001` s.d. `3674010000000007`.
- **`BENGKEL_SERVIS` (4 baris):** `BGK-001` s.d. `BGK-004` dengan spesialisasi *General Repair*, *Engine and Transmission*, *Tire and Suspension*, dan *Electrical*.
- **`KONTRAK_RENTAL` (12 baris):** 2 kontrak `AKTIF`, 7 kontrak `SELESAI`, dan 3 kontrak `BATAL`.
- **`RIWAYAT_SERVIS` (8 baris):** Catatan perawatan berkala dan perbaikan untuk unit armada terdaftar.

Skrip DML juga mendemonstrasikan siklus manipulasi data sementara sebelum perintah `COMMIT`: penyisipan dan penghapusan pelanggan uji `3674010000000999`, serta pembaruan odometer unit `B 1001 SYN` dari `24500` menjadi `24600` lalu dikembalikan ke `24500` agar *baseline* awal tetap terjaga.

| Tabel | Jumlah Baris *Baseline* | Bukti Tangkapan Layar |
| :--- | ---: | :--- |
| `KATEGORI_MOBIL` | 5 | [Bukti populasi kategori](../assets/evidence/d04_seeding_KATEGORI_MOBIL.PNG) |
| `KENDARAAN` | 10 | [Bukti populasi kendaraan](../assets/evidence/d04_seeding_KENDARAAN.PNG) |
| `PELANGGAN` | 7 | [Bukti populasi pelanggan](../assets/evidence/d04_seeding_PELANGGAN.PNG) |
| `KONTRAK_RENTAL` | 12 | [Bukti data kontrak](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_3.PNG) |
| `BENGKEL_SERVIS` | 4 | [Bukti populasi bengkel](../assets/evidence/d04_seeding_BENGKEL_SERVIS.PNG) |
| `RIWAYAT_SERVIS` | 8 | [Bukti riwayat servis 1](../assets/evidence/d04_seeding_RIWAYAT_SERVIS_1.PNG), [Bukti riwayat servis 2](../assets/evidence/d04_seeding_RIWAYAT_SERVIS_2.PNG) |

> **Catatan Metodologis Data Bukti D04–D05:** Tangkapan layar populasi riwayat servis dan eksekusi kueri `BQ-01` s.d. `BQ-05` diambil pada sesi pengujian interaktif setelah skrip DML dijalankan sebanyak tiga siklus kumulatif (`24` baris riwayat servis dan `21` kontrak berstatus `SELESAI`), sebelum dilakukan pembersihan dan instalasi ulang idempoten melalui `sql/run_all.sql` yang mengembalikan jumlah baris akhir tepat ke *baseline* `5, 10, 7, 12, 4, 8`.

<div style="page-break-after: always;"></div>

# BAB IV - Portofolio Kueri Analisis Bisnis

Seluruh enam kueri analisis diimplementasikan pada skrip `sql/03_d05_portfolio_queries.sql` untuk menjawab kebutuhan informasi manajemen (`BQ-01` hingga `BQ-06`).

## BQ-01 - Pendapatan Berdasarkan Kategori

**Pertanyaan Bisnis:** Berapa pendapatan kontrak pada setiap kategori mobil dalam rentang tahun 2026?

```sql
SELECT km.nama_kategori,
       COUNT(kr.id_kontrak) AS jumlah_kontrak_selesai,
       SUM(kr.total_biaya) AS total_pendapatan
FROM kategori_mobil km
JOIN kendaraan k ON k.id_kategori = km.id_kategori
JOIN kontrak_rental kr ON kr.id_kendaraan = k.id_kendaraan
WHERE kr.status_kontrak = 'SELESAI'
  AND kr.tanggal_sewa >= DATE '2026-01-01'
  AND kr.tanggal_sewa < DATE '2027-01-01'
GROUP BY km.nama_kategori
ORDER BY total_pendapatan DESC;
```

| Nama Kategori | Jumlah Kontrak Selesai | Total Pendapatan (Rp) |
| :--- | ---: | ---: |
| City Car | 9 | 5.850.000 |
| SUV | 6 | 3.900.000 |
| MPV | 3 | 1.950.000 |
| Luxury | 3 | 1.950.000 |

Filter `status_kontrak = 'SELESAI'` menerapkan aturan pengakuan pendapatan `BR-21`. Hasil menunjukkan kontribusi pendapatan tertinggi berasal dari kategori **`City Car`** sebesar `Rp5.850.000` (`9` kontrak selesai), diikuti oleh kategori **`SUV`** sebesar `Rp3.900.000` (`6` kontrak selesai). Kategori `Sedan` tidak muncul pada tabel agregat karena seluruh kontrak pada unit `Sedan` (`B 2001 SYN`) masih berstatus `AKTIF`.

Bukti eksekusi: [BQ-01](../assets/evidence/d05_bq01.PNG).

## BQ-02 - Frekuensi Penyewaan Unit

**Pertanyaan Bisnis:** Kendaraan mana yang paling sering disewa dan kendaraan mana yang paling jarang digunakan?

```sql
SELECT k.no_plat, k.merk, k.model, COUNT(kr.id_kontrak) AS jumlah_sewa
FROM kendaraan k
LEFT JOIN kontrak_rental kr ON kr.id_kendaraan = k.id_kendaraan
GROUP BY k.no_plat, k.merk, k.model
ORDER BY jumlah_sewa DESC, k.no_plat;

WITH jumlah_sewa AS (
  SELECT k.id_kendaraan, k.no_plat, COUNT(kr.id_kontrak) AS jumlah
  FROM kendaraan k
  LEFT JOIN kontrak_rental kr ON kr.id_kendaraan = k.id_kendaraan
  GROUP BY k.id_kendaraan, k.no_plat
)
SELECT no_plat, jumlah
FROM jumlah_sewa
WHERE jumlah = (SELECT MIN(jumlah) FROM jumlah_sewa)
ORDER BY no_plat;
```

| Kelompok Frekuensi | Nomor Plat | Jumlah Sewa |
| :--- | :--- | ---: |
| Paling sering disewa | `B 1001 SYN` (Toyota Agya), `B 1002 SYN` (Honda Brio) | masing-masing 6 |
| Paling jarang disewa | `B 2001 SYN`, `B 3001 SYN`, `B 3002 SYN`, `B 3003 SYN`, `B 4001 SYN`, `B 4002 SYN`, `B 4003 SYN`, `B 5001 SYN` | masing-masing 3 |

Penggunaan `LEFT JOIN` memastikan unit yang belum memiliki kontrak tetap dihitung bernilai nol, sementara klausa `WHERE jumlah = (SELECT MIN(jumlah) FROM jumlah_sewa)` pada CTE menampilkan seluruh unit yang berada pada frekuensi minimum secara adil tanpa mengabaikan hasil seri (*tie*).

Bukti eksekusi: [BQ-02](../assets/evidence/d05_bq02.PNG).

## BQ-03 - Pendapatan versus Biaya Servis

**Pertanyaan Bisnis:** Bagaimana perbandingan pendapatan sewa dan biaya servis pada setiap unit kendaraan?

```sql
WITH pendapatan AS (
  SELECT id_kendaraan, SUM(total_biaya) AS total_pendapatan
  FROM kontrak_rental
  WHERE status_kontrak = 'SELESAI'
  GROUP BY id_kendaraan
),
biaya AS (
  SELECT id_kendaraan, SUM(biaya_servis) AS total_biaya_servis
  FROM riwayat_servis
  GROUP BY id_kendaraan
)
SELECT k.no_plat, k.merk, k.model,
       NVL(p.total_pendapatan, 0) AS total_pendapatan,
       NVL(b.total_biaya_servis, 0) AS total_biaya_servis,
       NVL(p.total_pendapatan, 0) - NVL(b.total_biaya_servis, 0) AS selisih
FROM kendaraan k
LEFT JOIN pendapatan p ON p.id_kendaraan = k.id_kendaraan
LEFT JOIN biaya b ON b.id_kendaraan = k.id_kendaraan
ORDER BY selisih DESC, k.no_plat;
```

| Nomor Plat | Merek & Model | Pendapatan (Rp) | Biaya Servis (Rp) | Selisih Bersih (Rp) |
| :--- | :--- | ---: | ---: | ---: |
| `B 3001 SYN` | Toyota Innova | 1.950.000 | 0 | 1.950.000 |
| `B 1001 SYN` | Toyota Agya | 3.900.000 | 2.550.000 | 1.350.000 |
| `B 4002 SYN` | Honda CR-V | 0 | 0 | 0 |
| `B 5001 SYN` | Mercedes-Benz E-Class | 1.950.000 | 1.950.000 | 0 |
| `B 1002 SYN` | Honda Brio | 1.950.000 | 2.340.000 | -390.000 |
| `B 4003 SYN` | Hyundai Santa Fe | 1.950.000 | 2.925.000 | -975.000 |
| `B 4001 SYN` | Toyota Fortuner | 1.950.000 | 3.750.000 | -1.800.000 |
| `B 3002 SYN` | Honda BR-V | 0 | 2.700.000 | -2.700.000 |
| `B 2001 SYN` | Toyota Camry | 0 | 4.350.000 | -4.350.000 |
| `B 3003 SYN` | Suzuki XL7 | 0 | 6.300.000 | -6.300.000 |

Pemisahan agregasi menjadi dua *Common Table Expression* (`pendapatan` dan `biaya`) sebelum digabungkan ke `KENDARAAN` mencegah terjadinya *fan-out* atau penggandaan baris akibat relasi banyak-ke-banyak antara kontrak dan riwayat servis pada satu unit. Unit dengan selisih negatif menjadi prioritas evaluasi biaya perawatan dan penyesuaian tarif sewa.

Bukti eksekusi: [BQ-03](../assets/evidence/d05_bq03.PNG).

## BQ-04 - Pelanggan Bernilai Tertinggi

**Pertanyaan Bisnis:** Siapa pelanggan dengan total biaya sewa tertinggi dan berapa jumlah kontraknya?

```sql
SELECT p.nama_pelanggan, p.email,
       COUNT(kr.id_kontrak) AS jumlah_kontrak,
       SUM(kr.total_biaya) AS total_biaya_sewa
FROM pelanggan p
JOIN kontrak_rental kr ON kr.id_pelanggan = p.id_pelanggan
WHERE kr.status_kontrak = 'SELESAI'
GROUP BY p.id_pelanggan, p.nama_pelanggan, p.email
HAVING SUM(kr.total_biaya) > 0
ORDER BY total_biaya_sewa DESC, p.nama_pelanggan;
```

| Nama Pelanggan | Email | Jumlah Kontrak Selesai | Total Biaya Sewa (Rp) |
| :--- | :--- | ---: | ---: |
| Salsa Maheswari | `salsa.maheswari@example.test` | 6 | 3.900.000 |
| Aulia Pratama | `aulia.pratama@example.test` | 3 | 1.950.000 |
| Bagas Wijaya | `bagas.wijaya@example.test` | 3 | 1.950.000 |
| Dimas Nugraha | `dimas.nugraha@example.test` | 3 | 1.950.000 |
| Nadia Kusuma | `nadia.kusuma@example.test` | 3 | 1.950.000 |
| Raka Setiawan | `raka.setiawan@example.test` | 3 | 1.950.000 |

Pengelompokan menyertakan `p.id_pelanggan` untuk menjamin keunikan entitas meskipun terdapat kemiripan nama, sementara klausa `HAVING SUM(kr.total_biaya) > 0` menyaring pelanggan dengan transaksi bernilai positif.

Bukti eksekusi: [BQ-04](../assets/evidence/d05_bq04.PNG).

## BQ-05 - Pengeluaran Bengkel Mitra

**Pertanyaan Bisnis:** Bengkel mana yang menerima pengeluaran servis terbesar dan berapa rata-rata biaya per kunjungan?

```sql
SELECT bs.nama_bengkel, bs.spesialisasi,
       COUNT(rs.id_servis) AS jumlah_kunjungan,
       SUM(rs.biaya_servis) AS total_pengeluaran,
       ROUND(AVG(rs.biaya_servis), 2) AS rata_rata_biaya
FROM bengkel_servis bs
JOIN riwayat_servis rs ON rs.id_bengkel = bs.id_bengkel
GROUP BY bs.id_bengkel, bs.nama_bengkel, bs.spesialisasi
HAVING SUM(rs.biaya_servis) > 0
ORDER BY total_pengeluaran DESC, bs.nama_bengkel;
```

| Nama Bengkel | Spesialisasi | Kunjungan | Total Pengeluaran (Rp) | Rata-Rata Biaya (Rp) |
| :--- | :--- | ---: | ---: | ---: |
| Prima Karet Motor | *Tire and Suspension* | 6 | 10.050.000 | 1.675.000,00 |
| Bengkel Mitra Utama | *General Repair* | 9 | 7.590.000 | 843.333,33 |
| Sentra Listrik Mobil | *Electrical* | 6 | 4.875.000 | 812.500,00 |
| Sinar Karya Auto | *Engine and Transmission* | 3 | 4.350.000 | 1.450.000,00 |

Hasil menunjukkan bahwa `Prima Karet Motor` mencatat total pengeluaran sekaligus rata-rata biaya per kunjungan tertinggi (`Rp1.675.000`), sedangkan `Bengkel Mitra Utama` menangani frekuensi kunjungan tertinggi (`9` kali).

Bukti eksekusi: [BQ-05](../assets/evidence/d05_bq05.PNG).

## BQ-06 - Ketersediaan dan Tindak Lanjut Servis

**Pertanyaan Bisnis:** Kendaraan mana yang tersedia atau perlu dijadwalkan untuk servis berdasarkan status dan kilometer?

```sql
SELECT k.no_plat, k.status_unit, k.kilometer,
       (SELECT MAX(rs.tanggal_servis)
        FROM riwayat_servis rs
        WHERE rs.id_kendaraan = k.id_kendaraan) AS servis_terakhir
FROM kendaraan k
WHERE k.status_unit IN ('TERSEDIA', 'SERVIS')
  AND (k.status_unit = 'SERVIS'
       OR k.kilometer >= 50000
       OR NOT EXISTS (
         SELECT 1
         FROM riwayat_servis rs
         WHERE rs.id_kendaraan = k.id_kendaraan
           AND rs.tanggal_servis >= TRUNC(SYSDATE) - 180
       ))
ORDER BY k.kilometer DESC, k.no_plat;
```

| Nomor Plat | Status Unit | Kilometer | Servis Terakhir | Indikator Tindak Lanjut |
| :--- | :--- | ---: | :--- | :--- |
| `B 4003 SYN` | `SERVIS` | 61.000 | `20-SEP-26` | Sedang berada dalam perawatan bengkel (`SERVIS`) dan odometer $\ge 50.000$ km |
| `B 3003 SYN` | `SERVIS` | 52.000 | `18-SEP-26` | Sedang berada dalam perawatan bengkel (`SERVIS`) dan odometer $\ge 50.000$ km |
| `B 3001 SYN` | `TERSEDIA` | 39.000 | `(null)` | Belum memiliki riwayat servis dalam 180 hari terakhir |
| `B 4002 SYN` | `TERSEDIA` | 19.800 | `(null)` | Belum memiliki riwayat servis dalam 180 hari terakhir |

Kueri ini berfungsi sebagai indikator penjadwalan preventif bagi koordinator armada berdasarkan ambang jarak tempuh dan jendela waktu perawatan 180 hari, bukan sebagai diagnosis kerusakan teknis.

Bukti eksekusi: [BQ-06](../assets/evidence/d05_bq06.PNG).

<div style="page-break-after: always;"></div>

# BAB V - Manajemen Transaksi, View, Optimasi, PL/SQL, dan Keamanan

## A. Pengendalian Transaksi (*Transaction Control Language*)

Skrip `sql/04_d06_transactions_and_views.sql` menguji isolasi dan pemulihan transaksi melalui dua skenario terstruktur:

1. **Skenario `SAVEPOINT` dan `ROLLBACK` Bertingkat:** Setelah menetapkan `SAVEPOINT tcl_start`, sistem menyisipkan pelanggan sementara (`3674010000000888`), menetapkan `SAVEPOINT tcl_after_insert`, lalu memperbarui kolom `alamat`. Perintah `ROLLBACK TO SAVEPOINT tcl_after_insert` berhasil membatalkan pembaruan alamat tanpa menghapus baris pelanggan baru; selanjutnya `ROLLBACK TO SAVEPOINT tcl_start` dan `ROLLBACK` penuh memulihkan jumlah baris `PELANGGAN` ke kondisi awal (`7` baris).
2. **Skenario `COMMIT` dan Pembersihan *Baseline*:** Pelanggan sementara `3674010000000889` disisipkan dan disimpan permanen menggunakan `COMMIT`, diverifikasi keberadaannya, lalu dihapus kembali diikuti `COMMIT` kedua agar *seed baseline* tetap bersih.

## B. Implementasi dan Pengujian *View*

Lima jenis *view* diimplementasikan untuk menyediakan abstraksi akses data serta pembatasan modifikasi:

| Nama *View* | Jenis *View* | Fungsi dan Hasil Verifikasi |
| :--- | :--- | :--- |
| `VW_KENDARAAN_TERSEDIA` | *Simple Updatable View* | Memilih unit berstatus `TERSEDIA`. Pembaruan `kilometer` pada `B 1001 SYN` dari `24500` menjadi `24501` berhasil diteruskan ke tabel dasar `KENDARAAN`, lalu dibatalkan melalui `ROLLBACK` ke `24500`. |
| `VW_DETAIL_KONTRAK_RENTAL` | *Join View* | Menggabungkan `KONTRAK_RENTAL`, `PELANGGAN`, `KENDARAAN`, dan `KATEGORI_MOBIL`. Menampilkan `12` kontrak awal (`2` baris saat difilter `status_kontrak = 'AKTIF'`). |
| `VW_RINGKASAN_PENDAPATAN_KATEGORI` | *Aggregate View* | Menghitung jumlah kontrak dan total pendapatan kontrak `SELESAI` per kategori (`COUNT`, `SUM`, `GROUP BY`). Menghasilkan `4` baris kategori yang memiliki pendapatan. |
| `VW_KENDARAAN_TERSEDIA_CHECK` | `WITH CHECK OPTION` | Menerima pembaruan `kilometer` karena baris tetap memenuhi `status_unit = 'TERSEDIA'`, namun menolak perubahan `status_unit = 'SERVIS'` dengan galat `ORA-01402`. |
| `VW_LAPORAN_SERVIS_READONLY` | `WITH READ ONLY` | Menyajikan gabungan laporan servis (`8` baris pada *baseline*) secara baca-saja dan menolak operasi `UPDATE` pada `biaya_servis` dengan galat `ORA-42399`. |

Selain kelima *view* utama tersebut, siklus hidup *view* temporer `VW_TEMP_DEMO_DROP` juga diuji melalui pembuatan objek, verifikasi pada katalog `USER_VIEWS` (`1` baris), penghapusan menggunakan `DROP VIEW`, dan verifikasi ulang pada `USER_VIEWS` (`0` baris).

Bukti eksekusi: [simple view](../assets/evidence/d06_view_VW_KENDARAAN_TERSEDIA.PNG), [join view 1](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_1.PNG), [join view 2](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_2.PNG), [join view 3](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_3.PNG), [aggregate view](../assets/evidence/d06_view_VW_RINGKASAN_PENDAPATAN_KATEGORI_1.PNG), [check option](../assets/evidence/d06_view_VW_KENDARAAN_TERSEDIA_CHECK_1.PNG), serta [read-only view 1](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_1.PNG), [read-only view 2](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_2.PNG), dan [read-only view 3](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_3.PNG).

## C. Optimasi dan *Execution Plan*

Pada skrip `sql/05_d07_optimization_plsql_security.sql`, dua indeks komposit B-tree dibuat untuk mendukung pola pencarian berdasarkan status/entitas dan rentang tanggal:

```sql
CREATE INDEX idx_kontrak_status_tgl
  ON kontrak_rental(status_kontrak, tanggal_sewa);

CREATE INDEX idx_servis_kendaraan_tgl
  ON riwayat_servis(id_kendaraan, tanggal_servis);
```

Untuk mengevaluasi perilaku *Cost-Based Optimizer* (CBO) Oracle, skrip menyisipkan `1` pelanggan penanda (`BENCHMARK-2026`) dan `500` baris kontrak sintetis (`status_kontrak = 'BATAL'`) yang tersebar sepanjang 365 hari pada tahun 2026 (total `512` baris pada `KONTRAK_RENTAL`). Pengumpulan statistik dilakukan secara eksplisit melalui `DBMS_STATS.GATHER_TABLE_STATS` pada tiga titik: setelah pemuatan data *benchmark* (`BEFORE_IDX`), setelah pembuatan indeks (`AFTER_IDX`), dan setelah penghapusan data *benchmark*.

Pada kueri uji rentang tanggal 1–7 Januari 2026, CBO Oracle memilih jalur akses `TABLE ACCESS FULL` dengan nilai `Cost = 3` pada fase `BEFORE_IDX` maupun `AFTER_IDX`. Karena keseluruhan 512 baris berada dalam jumlah blok data yang sangat kecil, pembacaan blok tabel secara berurutan (*multiblock I/O*) memiliki biaya lebih rendah daripada pembacaan blok indeks yang diikuti akses tabel melalui `ROWID`. Setelah pengujian selesai, seluruh 500 baris kontrak dan pelanggan *benchmark* dihapus dan statistik tabel diperbarui kembali.

## D. Otomasi PL/SQL

1. **`TRG_KONTRAK_VALIDASI_SEWA` (`BEFORE INSERT` Row-Level Trigger):** Berjalan pada `KONTRAK_RENTAL` khusus untuk kontrak baru berstatus `AKTIF`. *Trigger* mengunci baris induk pada tabel `KENDARAAN` menggunakan `SELECT status_unit INTO v_status FROM kendaraan WHERE id_kendaraan = :NEW.id_kendaraan FOR UPDATE` untuk mencegah kondisi balap (*race condition*) sekaligus menghindari pembacaan tabel `KONTRAK_RENTAL` yang sedang dimodifikasi (*mutating table* `ORA-04091`). Jika unit tidak ditemukan, *trigger* membangkitkan `ORA-20002`; jika status unit bukan `TERSEDIA`, *trigger* membangkitkan `ORA-20001` (`BR-14`).
2. **`TRG_KONTRAK_SYNC_KENDARAAN` (`AFTER INSERT OR UPDATE` Row-Level Trigger):** Menyelaraskan `KENDARAAN.STATUS_UNIT` secara otomatis tanpa mengendalikan transaksi (`COMMIT`/`ROLLBACK` tetap pada pemanggil). Pembuatan atau aktivasi kontrak mengubah status unit menjadi `DISEWA`, sedangkan perubahan kontrak `AKTIF` menjadi `SELESAI` atau `BATAL` mengembalikan status unit menjadi `TERSEDIA` hanya apabila status unit saat itu adalah `DISEWA` (status `SERVIS` tidak ditimpa).
3. **`SP_PROSES_PENGEMBALIAN_KENDARAAN` (*Stored Procedure* dengan *Explicit Cursor*):** Menggunakan kursor eksplisit `c_kontrak(cp_id NUMBER)` dengan siklus lengkap `OPEN`, `FETCH`, dan `CLOSE`. Prosedur menangani input kontrak yang tidak ditemukan melalui pengecualian `NO_DATA_FOUND`, menolak kontrak berstatus non-`AKTIF` melalui *custom exception* `e_kontrak_tidak_aktif`, memperbarui kontrak aktif menjadi `SELESAI` dengan `tanggal_kembali_aktual = TRUNC(SYSDATE)`, serta mencatat galat tak terduga (`SQLCODE` dan `SQLERRM`) pada blok `WHEN OTHERS` sebelum diteruskan dengan `RAISE`.

## E. Audit Keamanan

Audit keamanan memeriksa hak akses sesi melalui `SESSION_PRIVS` dan hak akses objek melalui `USER_TAB_PRIVS`. Hasil verifikasi mencatat **18 hak akses skema standar** (seperti `CREATE SESSION`, `CREATE TABLE`, `CREATE VIEW`, `CREATE TRIGGER`, dan `CREATE PROCEDURE`) tanpa eskalasi hak administrator `SYS` atau `SYSTEM`.

Pada demonstrasi prinsip *least privilege*, skrip memeriksa keberadaan akun `AUTORENT_REPORTER` pada `ALL_USERS` dan menguji pemberian serta pencabutan hak `SELECT` terbatas hanya pada *view* `VW_DETAIL_KONTRAK_RENTAL` (bukan akses langsung ke tabel inti). Skrip tidak membuat akun atau *role* baru; apabila akun `AUTORENT_REPORTER` belum tersedia atau skema berjalan pada lingkungan dengan hak akses terbatas, blok demonstrasi melewati proses `GRANT`/`REVOKE` secara aman dan informatif tanpa menghentikan eksekusi skrip utama.

<div style="page-break-after: always;"></div>

# BAB VI - Pengujian dan Verifikasi Sistem

## A. Strategi dan Reproduksibilitas

Pengujian mencakup empat aspek utama: (1) *deployment* dan *smoke test* dari skema kosong, (2) pengujian fungsional positif, (3) pengujian negatif dan batas domain/referensial, serta (4) audit keamanan, integritas *constraint*, dan pemulihan transaksi. Pembersihan awal menjamin kondisi `SISA_OBJEK = 0`, sedangkan skrip pengendali `sql/run_all.sql` mengeksekusi delapan skrip secara berurutan dan idempoten.

Untuk membuktikan reproduksibilitas penuh, `sql/run_all.sql` dijalankan sebanyak dua kali berturut-turut: eksekusi pertama dimulai dari skema kosong, sedangkan eksekusi kedua dijalankan di atas skema yang telah terisi penuh. Skrip `sql/00_clean_sql_reset.sql` menghapus *trigger*, prosedur, *view*, indeks, dan tabel dalam urutan anak-ke-induk dengan menangkap galat objek tidak ditemukan secara selektif, sehingga kedua eksekusi selesai tanpa galat `ORA-00955`.

## B. Hasil *Smoke Test*

Eksekusi `tests/06_d08_smoke_test.sql` memverifikasi kelengkapan populasi *baseline*, validitas kompilasi objek non-tabel, dan status seluruh *constraint*:

| Kelompok Verifikasi | Parameter dan Hasil Aktual | Status | Bukti Tangkapan Layar |
| :--- | :--- | :--- | :--- |
| Populasi data awal (*baseline*) | `KATEGORI_MOBIL` (`5`), `KENDARAAN` (`10`), `PELANGGAN` (`7`), `KONTRAK_RENTAL` (`12`), `BENGKEL_SERVIS` (`4`), `RIWAYAT_SERVIS` (`8`) | `PASS` | [D03 tabel 1](../assets/evidence/d03_describe_tables_1.png), [D03 tabel 2](../assets/evidence/d03_describe_tables_2.png) |
| Validitas objek non-tabel (`USER_OBJECTS`) | `2` indeks, `1` prosedur, `2` *trigger*, dan `5` *view* (total `10` objek) seluruhnya berstatus `VALID` | `PASS` | [d08_usr_objects.PNG](../assets/evidence/d08_usr_objects.PNG) |
| Integritas *constraint* (`USER_CONSTRAINTS`) | `65` total *constraint* (`27` *named constraint* eksplisit + `38` `NOT NULL` sistem) seluruhnya `ENABLED` dan `VALIDATED` | `PASS` | [d08_usr_constraints.PNG](../assets/evidence/d08_usr_constraints.PNG) |
| Keterbacaan *view* utama | `VW_DETAIL_KONTRAK_RENTAL` terbaca (`12` baris); `VW_RINGKASAN_PENDAPATAN_KATEGORI` terbaca (`4` baris) | `PASS` | [Join view D08](../assets/evidence/d08_join_VW_DETAIL_KONTRAK_RENTAL.PNG), [Aggregate view D08](../assets/evidence/d08_aggregate_VW_RINGKASAN_PENDAPATAN_KATEGORI.PNG) |

## C. Matriks Kasus Uji

| ID | Skenario & *Expected Result* | *Actual Result* | Status | Bukti |
| :--- | :--- | :--- | :--- | :--- |
| `TC-01` | Penyisipan kontrak `AKTIF` pada unit `TERSEDIA` mengubah status unit menjadi `DISEWA` via *trigger*, lalu dipulihkan oleh `ROLLBACK TO SAVEPOINT` | Status berubah menjadi `DISEWA` dan pulih ke `TERSEDIA` setelah *rollback* | `PASS` | [Bukti trigger & update](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG) |
| `TC-02` | Penyisipan nomor plat duplikat `'B 1001 SYN'` ditolak dengan galat `ORA-00001` (`UQ_KENDARAAN_NO_PLAT`) | Ditolak dengan `ORA-00001: unique constraint (AUTORENT_DB.UQ_KENDARAAN_NO_PLAT) violated` | `PASS` | [d08_tc_02.PNG](../assets/evidence/d08_tc_02.PNG) |
| `TC-03` | Pembaruan `status_unit` menjadi `'INVALID'` ditolak dengan galat `ORA-02290` (`CHK_KENDARAAN_STATUS_UNIT`) | Ditolak dengan galat `ORA-02290` sesuai *check constraint* | `PASS` | [Bukti check constraint](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG) |
| `TC-04` | Penyisipan `no_plat = NULL` pada `KENDARAAN` ditolak dengan galat `ORA-01400` | Ditolak dengan galat `ORA-01400` (*cannot insert NULL*) | `PASS` | [Bukti skema kendaraan](../assets/evidence/d04_seeding_KENDARAAN.PNG) |
| `TC-05` | Penyisipan kontrak dengan `id_kendaraan = -999999` ditolak dengan galat `ORA-02291` (`FK_KONTRAK_KENDARAAN`) | Ditolak dengan galat `ORA-02291` (*parent key not found*) | `PASS` | `tests/07_d08_negative_test_cases.sql` |
| `TC-06` | Penyisipan kontrak `AKTIF` pada unit `'B 2001 SYN'` (`DISEWA`) ditolak oleh *trigger* dengan `ORA-20001` (`BR-14`) | Ditolak oleh `TRG_KONTRAK_VALIDASI_SEWA` dengan `ORA-20001` | `PASS` | [Bukti penolakan bisnis](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG) |
| `TC-07` | Pembaruan `status_unit = 'SERVIS'` melalui `VW_KENDARAAN_TERSEDIA_CHECK` ditolak dengan `ORA-01402` (`WITH CHECK OPTION`) | Ditolak dengan `ORA-01402: view WITH CHECK OPTION where-clause violation` | `PASS` | [d08_tc_07.PNG](../assets/evidence/d08_tc_07.PNG) |
| `TC-08` | Pembaruan `biaya_servis = 0` melalui `VW_LAPORAN_SERVIS_READONLY` ditolak dengan `ORA-42399` (`WITH READ ONLY`) | Ditolak dengan `ORA-42399: cannot perform a DML operation on a read-only view` | `PASS` | [d08_tc_08.PNG](../assets/evidence/d08_tc_08.PNG), [Read-only 3](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_3.PNG) |
| `TC-09` | Pemanggilan `SP_PROSES_PENGEMBALIAN_KENDARAAN(-999999)` menangani `NO_DATA_FOUND` secara terkendali | Pesan `[PROCEDURE] Kontrak tidak ditemukan (NO_DATA_FOUND).` tercetak tanpa *crash* | `PASS` | `tests/07_d08_negative_test_cases.sql` |
| `TC-10` | Penyisipan satu kontrak sementara (`12` $\rightarrow$ `13` baris) diikuti `ROLLBACK` penuh memulihkan jumlah baris menjadi `12` | Jumlah baris terverifikasi pulih dari `13` kembali menjadi `12` | `PASS` | [TCL 1](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_1.PNG), [TCL 2](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_2.PNG), [TCL 3](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_3.PNG) |
| `TC-11` | Penyisipan kontrak berstatus `'SELESAI'` tanpa `tanggal_kembali_aktual` ditolak dengan `ORA-02290` (`BR-08`) | Ditolak dengan galat `ORA-02290` (`CHK_KONTRAK_TANGGAL_AKTUAL`) | `PASS` | `tests/07_d08_negative_test_cases.sql` |
| `TC-12` | Penghapusan pelanggan yang masih dirujuk oleh kontrak ditolak dengan galat `ORA-02292` (`FK_KONTRAK_PELANGGAN`) | Ditolak dengan galat `ORA-02292` (*child record found*) | `PASS` | [Bukti integritas pelanggan](../assets/evidence/d04_seeding_PELANGGAN.PNG) |
| `TC-13` | Siklus DML sementara (`INSERT`–`UPDATE`–`DELETE`) pulih ke *baseline* dan kueri `BQ-01` s.d. `BQ-06` menghasilkan laporan akurat | Perubahan sementara pulih dan seluruh enam kueri berjalan akurat | `PASS` | [BQ-01](../assets/evidence/d05_bq01.PNG) s.d. [BQ-06](../assets/evidence/d05_bq06.PNG) |
| `TC-14` | Pengendalian transaksi bertingkat menggunakan `SAVEPOINT` dan `ROLLBACK TO SAVEPOINT` membatalkan perubahan secara selektif | Kondisi *savepoint* terpenuhi dan `ROLLBACK` penuh memulihkan data awal | `PASS` | [Bukti transaksi & view](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG) |
| `TC-15` | Pembaruan `kilometer` dari `24500` menjadi `24501` melalui *simple view* diteruskan ke tabel induk lalu dipulihkan oleh `ROLLBACK` | Nilai berubah menjadi `24501` dan pulih kembali menjadi `24500` | `PASS` | [KM 1](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_1.PNG), [KM 2](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_2.PNG), [KM 3](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_3.PNG) |
| `TC-16` | Audit *least privilege* pada `SESSION_PRIVS` dan `USER_TAB_PRIVS` tanpa hak `SYS`/`SYSTEM` serta seluruh aturan integritas aktif | Tercatat `18` hak standar tanpa `SYS`/`SYSTEM`; seluruh aturan integritas aktif | `PASS` | `sql/05_d07_optimization_plsql_security.sql` |

<div style="page-break-after: always;"></div>

# BAB VII - Analisis Masalah, Kendala Teknis, dan Solusi

## Kendala 1 - Urutan Deklarasi Blok PL/SQL

Pada penyusunan awal skrip pengujian `tests/07_d08_negative_test_cases.sql`, deklarasi variabel lokal ditempatkan setelah deklarasi subprogram lokal `PROCEDURE report(...)` di dalam blok `DECLARE`. Kompilator PL/SQL Oracle menolak struktur tersebut dengan galat `PLS-00103` / `ORA-06550` karena aturan sintaks PL/SQL mewajibkan seluruh deklarasi variabel dan tipe ditempatkan sebelum deklarasi subprogram lokal. Pemindahan seluruh deklarasi variabel ke bagian awal blok `DECLARE` menyelesaikan galat kompilasi sepenuhnya.

## Kendala 2 - Prioritas Validasi Panjang Tipe Data pada `TC-03`

Pada pengujian *check constraint* `CHK_KENDARAAN_STATUS_UNIT` (`TC-03`), nilai uji awal `'TIDAK_VALID'` sepanjang `11` karakter melampaui kapasitas kolom `KENDARAAN.STATUS_UNIT` (`VARCHAR2(10)`). Akibatnya, mesin eksekusi Oracle membangkitkan galat ukuran nilai `ORA-12899` sebelum mengevaluasi aturan `CHECK`. Nilai uji disesuaikan menjadi `'INVALID'` (`7` karakter) sehingga validasi panjang kolom terpenuhi dan galat `ORA-02290` dapat diverifikasi secara tepat.

## Kendala 3 - Pencegahan *Mutating Table* (`ORA-04091`)

Pengecekan ketersediaan kendaraan dengan melakukan kueri `SELECT` terhadap tabel `KONTRAK_RENTAL` di dalam *row-level trigger* `BEFORE INSERT` berisiko memicu galat *mutating table* (`ORA-04091`). Permasalahan ini diatasi dengan memisahkan tanggung jawab menjadi dua *trigger*: `TRG_KONTRAK_VALIDASI_SEWA` (`BEFORE INSERT`) hanya membaca dan mengunci baris induk pada tabel `KENDARAAN` menggunakan `SELECT ... FOR UPDATE`, sedangkan `TRG_KONTRAK_SYNC_KENDARAAN` (`AFTER INSERT OR UPDATE`) memperbarui status pada `KENDARAAN` setelah transaksi baris kontrak selesai divalidasi.

## Kendala 4 - Perilaku *Cost-Based Optimizer* (CBO) pada Dataset Kecil

Evaluasi rencana eksekusi pada `KONTRAK_RENTAL` menunjukkan bahwa Oracle AI Database tetap memilih `TABLE ACCESS FULL` dengan `Cost = 3` baik sebelum (`BEFORE_IDX`) maupun sesudah (`AFTER_IDX`) pembuatan indeks komposit `IDX_KONTRAK_STATUS_TGL`. Pada dataset uji berjumlah `512` baris, seluruh data tersimpan dalam jumlah blok yang sangat kecil sehingga pembacaan blok tabel secara berurutan dinilai oleh CBO lebih murah dibandingkan pembacaan blok indeks dan akses tabel berdasarkan `ROWID`.

### Evaluasi Perilaku CBO dan Implikasi Skala Produksi

Hasil tersebut membuktikan bahwa indeks `IDX_KONTRAK_STATUS_TGL` dan `IDX_SERVIS_KENDARAAN_TGL` telah terbentuk dan berstatus `VALID` di dalam katalog sistem, namun secara rasional tidak dipilih oleh CBO pada skala data kecil. Pada lingkungan produksi ketika tabel `KONTRAK_RENTAL` menampung puluhan ribu hingga ratusan ribu baris transaksi historis, biaya *full table scan* akan meningkat secara signifikan sehingga CBO beralih memanfaatkan indeks komposit (`INDEX RANGE SCAN`) untuk menekan latensi pembacaan.

## Kendala 5 - Penguatan Verifikasi Keberadaan Objek pada *Smoke Test*

Pemeriksaan awal pada `tests/06_d08_smoke_test.sql` yang hanya menghitung baris `USER_OBJECTS` dengan status bukan `'VALID'` berpotensi meloloskan skenario apabila suatu objek gagal dibuat dan tidak tercatat sama sekali pada katalog. Verifikasi diperkuat dengan memeriksa keberadaan dan validitas seluruh `10` objek non-tabel secara eksplisit (`2` indeks, `1` prosedur, `2` *trigger*, dan `5` *view*) serta memastikan jumlah *constraint* aktif sesuai dengan spesifikasi skema.

<div style="page-break-after: always;"></div>

# BAB VIII - Kesimpulan dan Saran

## A. Kesimpulan

Perancangan dan implementasi sistem basis data relasional **AutoRent** menggunakan Oracle AI Database 26ai Free (`FREEPDB1`) telah berhasil mengintegrasikan enam entitas operasional utama ke dalam struktur ternormalisasi 3NF. Penerapan aturan integritas berbasis *named constraint* (`65` total *constraint* yang mencakup `27` *named constraint* eksplisit), mekanisme transaksi (`COMMIT`, `ROLLBACK`, `SAVEPOINT`), lima jenis *view* operasional, dua indeks komposit B-tree, otomatisasi PL/SQL bebas *mutating table*, serta audit keamanan hak akses berhasil menjaga konsistensi data penyewaan dan perawatan armada.

Seluruh skenario verifikasi mencapai tingkat kelulusan penuh **`16/16 PASS`**, dan skrip `sql/run_all.sql` terbukti dapat direproduksi secara idempoten melalui dua eksekusi berantai dari skema kosong maupun skema terisi tanpa konflik objek.

## B. Saran Pengembangan

1. **Optimasi Skala Produksi:** Melakukan pengujian beban (*load testing*) dengan volume puluhan ribu hingga ratusan ribu transaksi untuk memvalidasi peralihan rencana eksekusi CBO ke `INDEX RANGE SCAN` serta mengevaluasi kebutuhan indeks tambahan sesuai pola kueri operasional aktual.
2. **Implementasi *Role-Based Access Control* (RBAC) Penuh:** Membentuk *role* khusus di tingkat basis data (seperti `AUTORENT_ADMIN_ROLE`, `AUTORENT_SERVICE_ROLE`, dan `AUTORENT_REPORTER_ROLE`) untuk memisahkan hak akses antaraktor secara granular di lingkungan produksi.
3. **Integrasi Aplikasi dan Audit Trail:** Menghubungkan skema basis data dengan lapisan aplikasi *backend*, menambahkan tabel *audit log* perubahan status dan tarif, serta menerapkan jadwal pencadangan (*backup* RMAN) berkala.

## Daftar Referensi

1. Oracle Corporation. *Oracle Database SQL Language Reference - Oracle AI Database 26ai*. [https://docs.oracle.com/en/database/oracle/oracle-database/](https://docs.oracle.com/en/database/oracle/oracle-database/)
2. Oracle Corporation. *Oracle Database PL/SQL Language Reference - Oracle AI Database 26ai*. [https://docs.oracle.com/en/database/oracle/oracle-database/](https://docs.oracle.com/en/database/oracle/oracle-database/)
3. Oracle Corporation. *Oracle Database Administrator’s Guide - Oracle AI Database 26ai*. [https://docs.oracle.com/en/database/oracle/oracle-database/](https://docs.oracle.com/en/database/oracle/oracle-database/)
4. Modul Perkuliahan INF209 Basis Data. Program Studi Informatika, Universitas Pembangunan Jaya.

<div style="page-break-after: always;"></div>

# Lampiran

## Lampiran A - Urutan Eksekusi Skrip

| Urutan | Berkas Skrip | Tujuan Eksekusi |
| ---: | :--- | :--- |
| 0 | `sql/run_all.sql` | Skrip pengendali utama untuk instalasi, populasi, analisis, dan pengujian berantai |
| 1 | `sql/00_clean_sql_reset.sql` | Pembersihan idempoten objek AutoRent dalam urutan anak-ke-induk |
| 2 | `sql/01_d03_schema_ddl.sql` | Pembuatan enam tabel utama, kunci surrogat, dan *named constraint* |
| 3 | `sql/02_d04_seed_data_dml.sql` | Populasi data sintetis awal (*baseline*) serta demonstrasi `INSERT`, `UPDATE`, dan `DELETE` |
| 4 | `sql/03_d05_portfolio_queries.sql` | Eksekusi enam kueri analisis bisnis (`BQ-01` sampai `BQ-06`) |
| 5 | `sql/04_d06_transactions_and_views.sql` | Pengujian pengendalian transaksi (`TCL`) dan lima jenis *view* |
| 6 | `sql/05_d07_optimization_plsql_security.sql` | Pembuatan indeks komposit, `EXPLAIN PLAN`, instalasi *trigger* & prosedur PL/SQL, dan audit hak akses |
| 7 | `tests/06_d08_smoke_test.sql` | *Smoke test* jumlah baris awal, validitas objek, *constraint*, dan keterbacaan *view* |
| 8 | `tests/07_d08_negative_test_cases.sql` | Eksekusi otomatis kasus uji positif, negatif, dan pemulihan data (`TC-01` sampai `TC-12`) |

## Lampiran B - Galeri Bukti Eksekusi

### D03 - Struktur Tabel

![DESCRIBE tabel bagian 1](../assets/evidence/d03_describe_tables_1.png)

![DESCRIBE tabel bagian 2](../assets/evidence/d03_describe_tables_2.png)

### D04 - Populasi Data Awal

![Seed kategori mobil](../assets/evidence/d04_seeding_KATEGORI_MOBIL.PNG)

![Seed kendaraan](../assets/evidence/d04_seeding_KENDARAAN.PNG)

![Seed pelanggan](../assets/evidence/d04_seeding_PELANGGAN.PNG)

![Seed bengkel servis](../assets/evidence/d04_seeding_BENGKEL_SERVIS.PNG)

![Seed riwayat servis bagian 1](../assets/evidence/d04_seeding_RIWAYAT_SERVIS_1.PNG)

![Seed riwayat servis bagian 2](../assets/evidence/d04_seeding_RIWAYAT_SERVIS_2.PNG)

### D05 - Kueri Analisis Bisnis

![BQ-01 Pendapatan per kategori](../assets/evidence/d05_bq01.PNG)

![BQ-02 Frekuensi penyewaan unit](../assets/evidence/d05_bq02.PNG)

![BQ-03 Pendapatan vs biaya servis](../assets/evidence/d05_bq03.PNG)

![BQ-04 Pelanggan bernilai tertinggi](../assets/evidence/d05_bq04.PNG)

![BQ-05 Pengeluaran bengkel mitra](../assets/evidence/d05_bq05.PNG)

![BQ-06 Ketersediaan dan tindak lanjut servis](../assets/evidence/d05_bq06.PNG)

### D06 - TCL dan Pengujian *View*

![Pembaruan diterima dan ditolak](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG)

![Kilometer sebelum pembaruan](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_1.PNG)

![Kilometer sesudah pembaruan](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_2.PNG)

![Kilometer setelah rollback](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_3.PNG)

![Simple view kendaraan tersedia](../assets/evidence/d06_view_VW_KENDARAAN_TERSEDIA.PNG)

![Join view bagian 1](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_1.PNG)

![Join view bagian 2](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_2.PNG)

![Join view bagian 3](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_3.PNG)

![Aggregate view pendapatan kategori](../assets/evidence/d06_view_VW_RINGKASAN_PENDAPATAN_KATEGORI_1.PNG)

![Check option view](../assets/evidence/d06_view_VW_KENDARAAN_TERSEDIA_CHECK_1.PNG)

![Read-only view bagian 1](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_1.PNG)

![Read-only view bagian 2](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_2.PNG)

![Read-only view bagian 3](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_3.PNG)

![Temp view sebelum drop 1](../assets/evidence/d06_view_VW_TEMP_DEMO_DROP_1.PNG)

![Temp view sebelum drop 2](../assets/evidence/d06_view_VW_TEMP_DEMO_DROP_2.PNG)

![Temp view sesudah drop 1](../assets/evidence/d06_view_VW_TEMP_DEMO_DROP_3.PNG)

![Temp view sesudah drop 2](../assets/evidence/d06_view_VW_TEMP_DEMO_DROP_4.PNG)

### D08 - Verifikasi Sistem dan Kasus Uji

![USER_OBJECTS valid](../assets/evidence/d08_usr_objects.PNG)

![USER_CONSTRAINTS enabled dan validated](../assets/evidence/d08_usr_constraints.PNG)

![Join view D08](../assets/evidence/d08_join_VW_DETAIL_KONTRAK_RENTAL.PNG)

![Aggregate view D08](../assets/evidence/d08_aggregate_VW_RINGKASAN_PENDAPATAN_KATEGORI.PNG)

![TC-02 pelanggaran unique plat](../assets/evidence/d08_tc_02.PNG)

![TC-07 pelanggaran WITH CHECK OPTION](../assets/evidence/d08_tc_07.PNG)

![TC-08 pelanggaran WITH READ ONLY](../assets/evidence/d08_tc_08.PNG)