# LAPORAN TEKNIS PERANCANGAN, IMPLEMENTASI, DAN PENGUJIAN SISTEM BASIS DATA MANAJEMEN RENTAL MOBIL AUTORENT MENGGUNAKAN ORACLE AI DATABASE 26ai

**D09 — Laporan Teknis PDF**

---

## Metadata Proyek

| Komponen | Keterangan |
| :--- | :--- |
| Mata Kuliah | INF209 — Basis Data |
| Semester | Genap 2025/2026 |
| Program Studi | Informatika |
| Institusi | Universitas Pembangunan Jaya |
| Dosen Pengampu | Riny Nurhajati, S.T., M.T.I. |
| DBMS | Oracle AI Database 26ai Free |
| Lingkungan PDB | FREEPDB1 |
| Skema | AUTORENT_DB |
| Repositori | [https://github.com/felfeit/autorent-basisdata-uas](https://github.com/felfeit/autorent-basisdata-uas) |

## Tim Penyusun

| Nama | NIM | Peran |
| :--- | :--- | :--- |
| Arya Dzikra Avicenna | 2025071003 | *Lead Database Architect & PL/SQL Developer* |
| Clive Richard | 2025071036 | *Data Modeler & QA / Security Engineer* |

<div style="page-break-after: always;"></div>

# Ringkasan Eksekutif (*Executive Summary*)

AutoRent merupakan studi kasus pengelolaan armada kendaraan, penyewaan unit, pelanggan, bengkel mitra, serta riwayat perawatan. Permasalahan operasional utama meliputi jadwal sewa ganda, pencatatan kontrak manual, tarif yang tidak konsisten, pembaruan jarak tempuh yang terlambat, serta pemantauan biaya servis yang terpisah dari pendapatan unit.

Solusi direalisasikan sebagai basis data relasional Oracle AI Database 26ai pada *Pluggable Database* `FREEPDB1` dan skema `AUTORENT_DB`. Rancangan mencakup enam tabel utama yang dinormalisasi sampai *Third Normal Form* (3NF), lima relasi *foreign key*, nilai identitas otomatis, aturan domain, indeks komposit, lima *view* operasional, dua *trigger*, serta satu prosedur penyimpanan yang memproses pengembalian kendaraan.

Implementasi telah diverifikasi melalui populasi data sintetis, kueri bisnis, pengendalian transaksi, optimasi kueri, pengujian integritas, dan pengujian keamanan. Hasil akhir mencatat kelulusan seluruh 16 skenario pengujian sebagai `16/16 PASS`. Seluruh pengujian negatif menghasilkan kode galat Oracle yang ditentukan, sedangkan kondisi data awal berhasil dipulihkan.

<div style="page-break-after: always;"></div>

# BAB I — Analisis Kebutuhan Sistem

## A. Latar Belakang dan *Problem Statement*

Operasional rental memerlukan pencatatan terintegrasi untuk satu unit armada, pelanggan, kontrak penyewaan, dan riwayat servis. Catatan terpisah dapat menyebabkan satu kendaraan dialokasikan pada dua kontrak aktif, tarif sewa dihitung tidak konsisten, serta jarak tempuh atau status unit tidak diperbarui secara sinkron. Informasi bengkel, biaya perawatan, dan pendapatan sewa juga sulit dibandingkan apabila disimpan pada sumber yang berbeda.

Permasalahan tersebut diatasi melalui satu skema relasional yang mengikat setiap kontrak pada pelanggan dan kendaraan yang valid. Status unit, tanggal pengembalian, tarif, kilometer, dan status kontrak divalidasi pada tingkat basis data serta PL/SQL. Sebagai hasilnya, jadwal penyewaan dapat diaudit, kondisi armada dapat dipantau, dan laporan operasional dapat dihitung secara konsisten.

## B. Identifikasi Pengguna dan Proses Bisnis

| Peran | Tanggung jawab utama |
| :--- | :--- |
| *Admin Operasional* | Mendaftarkan pelanggan, memilih kendaraan tersedia, membuat kontrak, serta mencatat pengembalian |
| *Petugas Servis/Bengkel* | Memeriksa kendaraan, mencatat jenis pekerjaan, kilometer, biaya, dan keterangan servis |
| *Manajer Bisnis* | Menilai pendapatan, frekuensi pemakaian, biaya servis, pelanggan bernilai tinggi, dan kinerja bengkel |

Alur penyewaan dimulai dari pencarian profil pelanggan, pemilihan unit berstatus `TERSEDIA`, serta pemasukan kontrak berstatus `AKTIF`. Trigger validasi menolak unit yang berstatus `DISEWA` atau `SERVIS`, sedangkan trigger sinkronisasi mengubah status unit menjadi `DISEWA` setelah kontrak aktif disimpan.

Alur pengembalian memerlukan kontrak aktif, tanggal aktual, dan pembaruan status kontrak menjadi `SELESAI`. Prosedur PL/SQL memperbarui tanggal pengembalian aktual dan mengembalikan status unit melalui mekanisme sinkronisasi yang telah ditentukan.

Alur perawatan dimulai dari pemilihan bengkel dan kendaraan valid. Tanggal servis, jenis pekerjaan, kilometer saat servis, serta biaya disimpan pada `RIWAYAT_SERVIS` dan digunakan untuk analisis biaya.

## C. Kebutuhan Informasi, Aturan Bisnis, dan Batasan

Kebutuhan informasi dirumuskan dalam enam pertanyaan bisnis, yaitu pendapatan per kategori, frekuensi penyewaan, pembandingan pendapatan dengan biaya servis, pelanggan bernilai tinggi, pengeluaran berdasarkan bengkel, serta indikator tindak lanjut ketersediaan dan servis.

| Kelompok aturan | Implementasi |
| :--- | :--- |
| Identitas dan keunikan | BR-01 sampai BR-06 menerapkan identitas surrogat, nomor plat, nomor identitas, email, kode bengkel, dan nomor telepon unik |
| Tanggal dan status | BR-07 sampai BR-08 membatasi rentang tanggal, sedangkan BR-12 sampai BR-13 membatasi nilai status |
| Nilai finansial dan kilometer | BR-09 sampai BR-11 membatasi tarif, kilometer, biaya kontrak, serta biaya servis agar tidak negatif |
| Ketersediaan armada | BR-14 dan BR-20 mencegah penyewaan unit yang tidak tersedia serta membatasi tahun produksi |
| Integritas relasi | BR-15 sampai BR-19 melindungi relasi induk-anak serta pembatasan penghapusan |
| Pengakuan pendapatan | BR-21 membatasi pendapatan pada kontrak berstatus `SELESAI` |

Batasan sistem mencakup penggunaan data sintetis, tanpa antarmuka aplikasi, pembayaran eksternal, pajak, telemetri, perangkat keras GPS, dokumen identitas nyata, inventaris suku cadang, atau penggajian.

| Kebutuhan/Aturan | Entitas utama | Implementasi/laporan |
| :--- | :--- | :--- |
| BR-01 sampai BR-06 | Keenam tabel | Identity, `UNIQUE`, dan `NOT NULL` |
| BR-07 sampai BR-13 | `KONTRAK_RENTAL`, `KENDARAAN`, `RIWAYAT_SERVIS` | `CHECK`, default, dan trigger |
| BR-14 sampai BR-16 | `KONTRAK_RENTAL`, `KENDARAAN`, `RIWAYAT_SERVIS` | Foreign key dan validasi PL/SQL |
| BR-17 sampai BR-19 | Tabel induk dan anak | Oracle foreign-key `NO ACTION` |
| BR-20 sampai BR-21 | `KENDARAAN`, `KONTRAK_RENTAL` | Check tahun dan filter status laporan |
| BQ-01 sampai BQ-06 | Lima relasi utama | Kueri join, agregasi, subquery, view, dan HAVING |

<div style="page-break-after: always;"></div>

# BAB II — Perancangan Basis Data

## A. Model Konseptual dan Logikal

Skema AutoRent terdiri atas enam entitas. `KATEGORI_MOBIL` mengelompokkan kendaraan dalam kardinalitas satu-ke-banyak. `PELANGGAN` memiliki satu atau beberapa `KONTRAK_RENTAL`, sedangkan `KENDARAAN` dapat disewakan melalui beberapa kontrak dan menerima beberapa `RIWAYAT_SERVIS`. `BENGKEL_SERVIS` menangani satu atau beberapa riwayat servis.

![Logical Schema AutoRent](../assets/diagrams/schema.png)

Setiap entitas memakai `NUMBER` sebagai kunci surrogat pada kolom `id_*`. Identitas alami seperti `no_plat`, `no_ktp`, `email`, `nama_kategori`, `kode_bengkel`, dan `no_telepon` dilindungi dengan constraint `UNIQUE`.

Notasi relasional final adalah:

- `KATEGORI_MOBIL(id_kategori, nama_kategori, tarif_harian, deskripsi)`
- `KENDARAAN(id_kendaraan, id_kategori, no_plat, merk, model, tahun_produksi, kilometer, status_unit)`
- `PELANGGAN(id_pelanggan, no_ktp, nama_pelanggan, email, no_telepon, alamat)`
- `KONTRAK_RENTAL(id_kontrak, id_pelanggan, id_kendaraan, tanggal_sewa, tanggal_kembali_rencana, tanggal_kembali_aktual, total_biaya, status_kontrak)`
- `BENGKEL_SERVIS(id_bengkel, kode_bengkel, nama_bengkel, alamat_bengkel, no_telepon, spesialisasi)`
- `RIWAYAT_SERVIS(id_servis, id_kendaraan, id_bengkel, tanggal_servis, jenis_servis, biaya_servis, kilometer_saat_servis, keterangan)`

## B. Normalisasi 1NF hingga 3NF

Tahap 1NF diterapkan dengan pemecahan repeating group. Setiap kontrak disimpan sebagai satu baris pada `KONTRAK_RENTAL`, sedangkan satu pekerjaan disimpan sebagai satu baris pada `RIWAYAT_SERVIS`. Setiap sel memuat nilai atomik dan setiap tabel memiliki satu *primary key*.

Tahap 2NF terpenuhi karena seluruh tabel memakai satu kunci surrogat. Tidak terdapat kunci gabungan buatan yang menimbulkan ketergantungan parsial. Atribut non-kunci, seperti tanggal kontrak atau biaya servis, sepenuhnya ditentukan oleh kunci masing-masing.

Tahap 3NF diterapkan dengan pemindahan nama kategori dan tarif ke `KATEGORI_MOBIL`, data pelanggan ke `PELANGGAN`, dan data bengkel ke `BENGKEL_SERVIS`. Tabel transaksi hanya menyimpan foreign key. Tidak terdapat atribut non-kunci yang menentukan atribut non-kunci lain, sehingga ketergantungan transitif tereliminasi.

## C. Kamus Data dan Integritas

| Tabel | Kolom utama | Tipe Oracle | Kunci/default |
| :--- | :--- | :--- | :--- |
| `KATEGORI_MOBIL` | `id_kategori`, `nama_kategori`, `tarif_harian`, `deskripsi` | `NUMBER`, `VARCHAR2(50)`, `NUMBER(12,2)`, `VARCHAR2(255)` | Identity PK; nama unik; tarif positif |
| `KENDARAAN` | `id_kendaraan`, `id_kategori`, `no_plat`, `merk`, `model`, `tahun_produksi`, `kilometer`, `status_unit` | `NUMBER`, `VARCHAR2(20/50)`, `NUMBER(4/10)`, `VARCHAR2(10)` | Identity PK; FK kategori; plat unik; kilometer 0; status TERSEDIA |
| `PELANGGAN` | `id_pelanggan`, `no_ktp`, `nama_pelanggan`, `email`, `no_telepon`, `alamat` | `NUMBER`, `VARCHAR2(20/100/150/20/255)` | Identity PK; NIK dan email unik |
| `KONTRAK_RENTAL` | `id_kontrak`, `id_pelanggan`, `id_kendaraan`, tanggal, biaya, status | `NUMBER`, `DATE`, `NUMBER(12,2)`, `VARCHAR2(10)` | Identity PK; dua FK; biaya 0; status AKTIF |
| `BENGKEL_SERVIS` | `id_bengkel`, `kode_bengkel`, `nama_bengkel`, `alamat_bengkel`, `no_telepon`, `spesialisasi` | `NUMBER`, `VARCHAR2(20/100/255/20/100)` | Identity PK; kode dan telepon unik |
| `RIWAYAT_SERVIS` | `id_servis`, `id_kendaraan`, `id_bengkel`, `tanggal_servis`, `jenis_servis`, `biaya_servis`, `kilometer_saat_servis`, `keterangan` | `NUMBER`, `DATE`, `VARCHAR2(100/255)`, `NUMBER(12,2/10)` | Identity PK; dua FK; biaya dan kilometer tidak negatif |

Kolom selain tanggal aktual dan keterangan pada riwayat servis didefinisikan `NOT NULL`. Penghapusan induk dibatasi oleh foreign key `NO ACTION` apabila masih terdapat kontrak atau riwayat servis anak.

<div style="page-break-after: always;"></div>

# BAB III — Implementasi Skema DDL dan Data Uji

## A. Implementasi DDL

Enam tabel dibuat pada urutan induk-anak untuk memastikan foreign key dapat merujuk objek yang tersedia. Nama *constraint* mengikuti konvensi `pk_*`, `fk_*`, `uq_*`, dan `chk_*`. Semua primary key memakai `NUMBER GENERATED ALWAYS AS IDENTITY`.

Jumlah constraint tercatat sebanyak 65 pada `USER_CONSTRAINTS`. Seluruh constraint pada tabel utama bernilai `ENABLED` dan `VALIDATED`. Distribusi meliputi *Primary Key*, *Foreign Key*, `UNIQUE`, `CHECK`, dan `NOT NULL` yang digunakan untuk membatasi nilai kolom, hubungan antarentitas, tanggal, tarif, biaya, kilometer, serta status.

Bukti DDL tersedia pada tangkapan layar [D03 tabel pertama](../assets/evidence/d03_describe_tables_1.png) dan [D03 tabel kedua](../assets/evidence/d03_describe_tables_2.png).

## B. Pengisian Data Uji dan DML

Data awal terdiri atas 5 kategori mobil, 10 kendaraan, 7 pelanggan, 12 kontrak rental, 4 bengkel servis, dan 8 riwayat servis. Komposisi unit awal mencakup enam `TERSEDIA`, dua `DISEWA`, dan dua `SERVIS`. Kontrak awal mencakup dua `AKTIF`, tujuh `SELESAI`, dan tiga `BATAL`.

Skrip DML mendemonstrasikan siklus sementara `INSERT`, `UPDATE`, dan `DELETE`. Pelanggan sementara dengan nomor identitas `3674010000000999` dimasukkan kemudian dihapus. Kilometer `B 1001 SYN` ditambah 100 dari nilai seed `24500` menjadi `24600`, dikurangi 100, dan dikembalikan menjadi `24500` sebelum `COMMIT`.

| Tabel | Jumlah awal | Bukti |
| :--- | ---: | :--- |
| `KATEGORI_MOBIL` | 5 | [Bukti kategori](../assets/evidence/d04_seeding_KATEGORI_MOBIL.PNG) |
| `KENDARAAN` | 10 | [Bukti kendaraan](../assets/evidence/d04_seeding_KENDARAAN.PNG) |
| `PELANGGAN` | 7 | [Bukti pelanggan](../assets/evidence/d04_seeding_PELANGGAN.PNG) |
| `KONTRAK_RENTAL` | 12 | [Bukti kontrak](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_2.PNG) |
| `BENGKEL_SERVIS` | 4 | [Bukti bengkel](../assets/evidence/d04_seeding_BENGKEL_SERVIS.PNG) |
| `RIWAYAT_SERVIS` | 8 | [Bukti servis 1](../assets/evidence/d04_seeding_RIWAYAT_SERVIS_1.PNG), [bukti servis 2](../assets/evidence/d04_seeding_RIWAYAT_SERVIS_2.PNG) |

<div style="page-break-after: always;"></div>

# BAB IV — Portofolio Kueri Analisis Bisnis

## BQ-01 — Pendapatan berdasarkan kategori

**Pertanyaan:** Berapa pendapatan kontrak setiap kategori dalam rentang tahun 2026?

```sql
SELECT km.nama_kategori,
       COUNT(kr.id_kontrak) AS jumlah_kontrak_selesai,
       SUM(kr.total_biaya) AS total_pendapatan
FROM kategori_mobil km
JOIN kendaraan k ON k.id_kategori=km.id_kategori
JOIN kontrak_rental kr ON kr.id_kendaraan=k.id_kendaraan
WHERE kr.status_kontrak='SELESAI'
  AND kr.tanggal_sewa>=DATE '2026-01-01'
  AND kr.tanggal_sewa<DATE '2027-01-01'
GROUP BY km.nama_kategori
ORDER BY total_pendapatan DESC;
```

| Nama kategori | Jumlah kontrak selesai | Total pendapatan |
| :--- | ---: | ---: |
| City Car | 9 | 5.850.000 |
| SUV | 6 | 3.900.000 |
| MPV | 3 | 1.950.000 |
| Luxury | 3 | 1.950.000 |

Hasil menunjukkan kontribusi tertinggi berasal dari kategori SUV. Data dapat digunakan untuk mengutamakan strategi harga, alokasi armada, dan promosi pada kategori dengan permintaan bernilai tinggi.

Bukti: [BQ-01](../assets/evidence/d05_bq01.PNG).

## BQ-02 — Frekuensi penyewaan unit

**Pertanyaan:** Kendaraan mana yang paling sering disewa dan kendaraan mana yang paling jarang digunakan?

```sql
SELECT k.no_plat,k.merk,k.model,COUNT(kr.id_kontrak) AS jumlah_sewa
FROM kendaraan k
LEFT JOIN kontrak_rental kr ON kr.id_kendaraan=k.id_kendaraan
GROUP BY k.no_plat,k.merk,k.model
ORDER BY jumlah_sewa DESC,k.no_plat;

WITH jumlah_sewa AS (
  SELECT k.id_kendaraan,k.no_plat,COUNT(kr.id_kontrak) AS jumlah
  FROM kendaraan k
  LEFT JOIN kontrak_rental kr ON kr.id_kendaraan=k.id_kendaraan
  GROUP BY k.id_kendaraan,k.no_plat
)
SELECT no_plat,jumlah FROM jumlah_sewa
WHERE jumlah=(SELECT MIN(jumlah) FROM jumlah_sewa)
ORDER BY no_plat;
```

| Kelompok | Plat | Jumlah sewa |
| :--- | :--- | ---: |
| Terbanyak | `B 1001 SYN`, `B 1002 SYN` | 6, 6 |
| Paling jarang | Semua unit lain | 3 |

`LEFT JOIN` memastikan unit tanpa kontrak tetap dihitung bila terdapat pada data. Hasil dapat digunakan untuk meninjau pemakaian armada dan perencanaan penjadwalan.

Bukti: [BQ-02](../assets/evidence/d05_bq02.PNG).

## BQ-03 — Pendapatan versus biaya servis

**Pertanyaan:** Bagaimana perbandingan pendapatan sewa dan biaya servis pada tiap unit?

```sql
WITH pendapatan AS (
  SELECT id_kendaraan,SUM(total_biaya) AS total_pendapatan
  FROM kontrak_rental WHERE status_kontrak='SELESAI'
  GROUP BY id_kendaraan
),
biaya AS (
  SELECT id_kendaraan,SUM(biaya_servis) AS total_biaya_servis
  FROM riwayat_servis GROUP BY id_kendaraan
)
SELECT k.no_plat,k.merk,k.model,
       NVL(p.total_pendapatan,0) AS total_pendapatan,
       NVL(b.total_biaya_servis,0) AS total_biaya_servis,
       NVL(p.total_pendapatan,0)-NVL(b.total_biaya_servis,0) AS selisih
FROM kendaraan k
LEFT JOIN pendapatan p ON p.id_kendaraan=k.id_kendaraan
LEFT JOIN biaya b ON b.id_kendaraan=k.id_kendaraan
ORDER BY selisih DESC,k.no_plat;
```

| Plat | Pendapatan | Biaya servis | Selisih |
| :--- | ---: | ---: | ---: |
| `B 3001 SYN` | 1.950.000 | 0 | 1.950.000 |
| `B 1001 SYN` | 3.900.000 | 2.550.000 | 1.350.000 |
| `B 4002 SYN` | 0 | 0 | 0 |
| `B 5001 SYN` | 1.950.000 | 1.950.000 | 0 |
| `B 1002 SYN` | 1.950.000 | 2.340.000 | -390.000 |
| `B 4003 SYN` | 1.950.000 | 3.750.000 | -1.800.000 |
| `B 4001 SYN` | 1.950.000 | 3.750.000 | -1.800.000 |
| `B 3002 SYN` | 0 | 2.700.000 | -2.700.000 |
| `B 2001 SYN` | 0 | 4.350.000 | -4.350.000 |
| `B 3003 SYN` | 0 | 6.300.000 | -6.300.000 |

Pembagian agregat terpisah mencegah penggandaan baris karena satu kendaraan memiliki banyak kontrak atau servis. Unit dengan selisih negatif memerlukan evaluasi biaya, harga sewa, atau frekuensi perawatan.

Bukti: [BQ-03](../assets/evidence/d05_bq03.PNG).

## BQ-04 — Pelanggan bernilai tertinggi

**Pertanyaan:** Siapa pelanggan dengan total sewa tertinggi dan berapa jumlah kontraknya?

```sql
SELECT p.nama_pelanggan,p.email,
       COUNT(kr.id_kontrak) AS jumlah_kontrak,
       SUM(kr.total_biaya) AS total_biaya_sewa
FROM pelanggan p
JOIN kontrak_rental kr ON kr.id_pelanggan=p.id_pelanggan
WHERE kr.status_kontrak='SELESAI'
GROUP BY p.id_pelanggan,p.nama_pelanggan,p.email
HAVING SUM(kr.total_biaya)>0
ORDER BY total_biaya_sewa DESC,p.nama_pelanggan;
```

| Nama pelanggan | Jumlah kontrak | Total biaya sewa |
| :--- | ---: | ---: |
| Salsa Maheswari | 6 | 3.900.000 |
| Aulia Pratama | 3 | 1.950.000 |
| Bagas Wijaya | 3 | 1.950.000 |
| Dimas Nugraha | 3 | 1.950.000 |
| Nadia Kusuma | 3 | 1.950.000 |
| Raka Setiawan | 3 | 1.950.000 |

Hasil dapat digunakan untuk segmentasi pelanggan dan program retensi. Hanya kontrak `SELESAI` yang diperhitungkan sebagai pendapatan.

Bukti: [BQ-04](../assets/evidence/d05_bq04.PNG).

## BQ-05 — Pengeluaran bengkel

**Pertanyaan:** Bengkel mana yang menerima pengeluaran servis terbesar dan berapa rata-rata biaya kunjungan?

```sql
SELECT bs.nama_bengkel,bs.spesialisasi,
       COUNT(rs.id_servis) AS jumlah_kunjungan,
       SUM(rs.biaya_servis) AS total_pengeluaran,
       ROUND(AVG(rs.biaya_servis),2) AS rata_rata_biaya
FROM bengkel_servis bs
JOIN riwayat_servis rs ON rs.id_bengkel=bs.id_bengkel
GROUP BY bs.id_bengkel,bs.nama_bengkel,bs.spesialisasi
HAVING SUM(rs.biaya_servis)>0
ORDER BY total_pengeluaran DESC,bs.nama_bengkel;
```

| Bengkel | Kunjungan | Total pengeluaran | Rata-rata |
| :--- | ---: | ---: | ---: |
| Prima Karet Motor | 6 | 10.050.000 | 1.675.000 |
| Bengkel Mitra Utama | 9 | 7.590.000 | 843.333,33 |
| Sentra Listrik Mobil | 6 | 4.875.000 | 812.500 |
| Sinar Karya Auto | 3 | 4.350.000 | 1.450.000 |

Hasil mendukung peninjauan kinerja mitra serta pembandingan biaya rata-rata antarjenis pekerjaan.

Bukti: [BQ-05](../assets/evidence/d05_bq05.PNG).

## BQ-06 — Ketersediaan dan tindak lanjut servis

**Pertanyaan:** Kendaraan mana yang tersedia atau perlu dijadwalkan untuk servis berdasarkan status dan kilometer?

```sql
SELECT k.no_plat,k.status_unit,k.kilometer,
       (SELECT MAX(rs.tanggal_servis)
        FROM riwayat_servis rs
        WHERE rs.id_kendaraan=k.id_kendaraan) AS servis_terakhir
FROM kendaraan k
WHERE k.status_unit IN ('TERSEDIA','SERVIS')
  AND (k.status_unit='SERVIS'
       OR k.kilometer>=50000
       OR NOT EXISTS (
         SELECT 1 FROM riwayat_servis rs
         WHERE rs.id_kendaraan=k.id_kendaraan
           AND rs.tanggal_servis>=TRUNC(SYSDATE)-180
       ))
ORDER BY k.kilometer DESC,k.no_plat;
```

| Plat | Status | Kilometer | Tindak lanjut |
| :--- | :--- | ---: | :--- |
| `B 4003 SYN` | `SERVIS` | 61.000 | Sedang dalam status servis |
| `B 3003 SYN` | `SERVIS` | 52.000 | Sedang dalam status servis |
| `B 3001 SYN` | `TERSEDIA` | 39.000 | Belum memiliki riwayat servis terbaru |
| `B 4002 SYN` | `TERSEDIA` | 19.800 | Belum memiliki riwayat servis terbaru |

Hasil merupakan indikator tindak lanjut operasional, bukan diagnosis teknis kendaraan.

Bukti: [BQ-06](../assets/evidence/d05_bq06.PNG).

<div style="page-break-after: always;"></div>

# BAB V — Manajemen Transaksi, View, Optimasi, PL/SQL, dan Keamanan

## A. Pengendalian Transaksi

Skrip TCL mendemonstrasikan pembentukan `SAVEPOINT tcl_start`, penyisipan pelanggan sementara, pembaruan alamat, `ROLLBACK TO SAVEPOINT tcl_after_insert`, pengembalian ke `tcl_start`, serta `ROLLBACK` penuh. Pembaruan alamat dibatalkan tanpa menghapus insert. Insert dibatalkan sepenuhnya pada rollback ke titik awal.

Skenario kedua memasukkan pelanggan sementara `3674010000000889`, menjalankan `COMMIT`, memeriksa keberadaan permanen, menghapus baris, lalu menjalankan `COMMIT` kembali. Kondisi basis data dikembalikan ke baseline setelah kedua operasi transaksi.

## B. Implementasi dan Pengujian *View*

`VW_KENDARAAN_TERSEDIA` merupakan *Simple Updatable View* yang memilih unit berstatus `TERSEDIA`. Pembaruan kilometer pada unit `B 1001 SYN` dari `24500` menjadi `24501` diteruskan ke tabel dasar, kemudian dibatalkan melalui `ROLLBACK` sehingga nilai kembali menjadi `24500`.

`VW_DETAIL_KONTRAK_RENTAL` merupakan *Join View* atas kontrak, pelanggan, kendaraan, dan kategori. View membaca 12 kontrak awal beserta nama pelanggan, plat, kategori, tanggal, biaya, dan status.

`VW_RINGKASAN_PENDAPATAN_KATEGORI` merupakan *Aggregate View* yang menghitung jumlah kontrak dan pendapatan kontrak `SELESAI` melalui `COUNT`, `SUM`, dan `GROUP BY`. View menghasilkan 4 baris kategori bernilai pendapatan.

`VW_KENDARAAN_TERSEDIA_CHECK` memakai `WITH CHECK OPTION`. Pembaruan kilometer tetap diterima selama status unit tetap `TERSEDIA`. Pembaruan status menjadi `SERVIS` ditolak dengan `ORA-01402`.

`VW_LAPORAN_SERVIS_READONLY` memakai `WITH READ ONLY`. Operasi DML untuk mengubah `biaya_servis` ditolak dengan `ORA-42399`.

Siklus view temporer `VW_TEMP_DEMO_DROP` berhasil dibuat, ditemukan pada `USER_VIEWS`, dihapus menggunakan `DROP VIEW`, dan diverifikasi tidak lagi tercatat pada katalog.

Bukti: [view kendaraan](../assets/evidence/d06_view_VW_KENDARAAN_TERSEDIA.PNG), [join 1](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_1.PNG), [join 2](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_2.PNG), [agregat](../assets/evidence/d06_view_VW_RINGKASAN_PENDAPATAN_KATEGORI_1.PNG), [check option](../assets/evidence/d06_view_VW_KENDARAAN_TERSEDIA_CHECK_1.PNG), serta [read-only 1](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_1.PNG), [read-only 2](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_2.PNG), dan [read-only 3](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_3.PNG).

## C. Optimasi dan *Execution Plan*

Dua indeks komposit dibuat untuk memperbaiki pola akses data:

```sql
CREATE INDEX idx_kontrak_status_tgl
  ON kontrak_rental(status_kontrak,tanggal_sewa);

CREATE INDEX idx_servis_kendaraan_tgl
  ON riwayat_servis(id_kendaraan,tanggal_servis);
```

Evaluasi kueri status `BATAL` dalam rentang 1–7 Januari 2026 dilakukan sebelum dan sesudah indeks. Pada dataset 512 baris, optimizer tetap memilih `TABLE ACCESS FULL` dengan `Cost = 3` pada kedua fase karena I/O pembacaan seluruh blok data lebih rendah daripada pembacaan indeks dan *table access by rowid*. Pilihan tersebut merupakan perilaku *Cost-Based Optimizer* pada dataset kecil dan tidak mengisyaratkan kegagalan indeks.

Benchmark menambahkan 500 kontrak dan 1 pelanggan penanda, kemudian seluruh baris benchmark dibersihkan. Statistik `KONTRAK_RENTAL` dan `RIWAYAT_SERVIS` dihitung ulang setelah penyisipan benchmark, sesudah pembuatan indeks, dan setelah pemulihan data.

## D. Otomasi PL/SQL

`TRG_KONTRAK_VALIDASI_SEWA` merupakan trigger `BEFORE INSERT` baris yang memeriksa status kendaraan hanya pada kontrak `AKTIF`. Tabel induk dikunci menggunakan `SELECT ... FOR UPDATE`, sedangkan tabel kontrak yang sedang dimodifikasi tidak dibaca. Unit tidak ditemukan menghasilkan `ORA-20002`; unit berstatus `DISEWA` atau `SERVIS` menghasilkan `ORA-20001`.

`TRG_KONTRAK_SYNC_KENDARAAN` merupakan trigger `AFTER INSERT OR UPDATE` yang mengubah status unit menjadi `DISEWA` ketika kontrak aktif dibuat atau diaktifkan. Kontrak yang berubah dari `AKTIF` menjadi `SELESAI` atau `BATAL` mengembalikan status menjadi `TERSEDIA` hanya apabila status unit saat ini adalah `DISEWA`; status `SERVIS` tidak ditimpa.

`SP_PROSES_PENGEMBALIAN_KENDARAAN` memakai cursor eksplisit untuk membaca identitas kontrak, identitas kendaraan, dan status kontrak. Data ditemukan tetapi tidak aktif menghasilkan custom exception. Data tidak ditemukan ditangani dengan `NO_DATA_FOUND`. Kontrak aktif diperbarui menjadi `SELESAI` dengan tanggal aktual `TRUNC(SYSDATE)`. Pengecualian tak terduga dicatat melalui `SQLCODE` dan `SQLERRM` sebelum diteruskan.

## E. Audit Keamanan

Verifikasi hak akses mencatat 18 hak akses skema standar pada `SESSION_PRIVS` tanpa hak administrator `SYS` atau `SYSTEM`. Pemeriksaan `USER_TAB_PRIVS` memastikan grant dilihat pada tingkat objek. Demonstrasi grant hanya berusaha memberi hak `SELECT` pada `VW_DETAIL_KONTRAK_RENTAL` kepada `AUTORENT_REPORTER`, lalu mencabutnya. Akun atau *role* tidak dibuat oleh skrip, sedangkan skema terbatas dilayani sebagai kondisi dilewatkan apabila akun tidak tersedia.

<div style="page-break-after: always;"></div>

# BAB VI — Pengujian dan Verifikasi Sistem

## A. Strategi dan Reproduksibilitas

Ruang lingkup pengujian dibagi menjadi deployment dan smoke test, pengujian fungsional positif, uji negatif dan batas, serta pengujian keamanan, integritas, dan pemulihan. Pembersihan awal menjamin `SISA_OBJEK = 0`, sedangkan `sql/run_all.sql` menjalankan delapan tahap secara berantai dan idempoten.

Eksekusi dilakukan dua kali berturut-turut. Eksekusi pertama dimulai dari skema kosong, sedangkan eksekusi kedua dijalankan setelah skema terisi. Reset membersihkan trigger, prosedur, view, indeks, serta tabel anak-ke-induk sebelum instalasi ulang. Kedua eksekusi selesai tanpa `ORA-00955`.

## B. Hasil *Smoke Test*

Smoke test memverifikasi baris awal, validitas objek non-tabel, dan status constraint.

| Kelompok | Hasil |
| :--- | :--- |
| Populasi awal | 5 kategori, 10 kendaraan, 7 pelanggan, 12 kontrak, 4 bengkel, 24 riwayat servis |
| Objek non-tabel | 2 indeks, 1 prosedur, 2 trigger, dan 5 view bernilai `VALID` |
| Constraint | 27 constraint bernilai `ENABLED` dan `VALIDATED` |
| View baca | `VW_DETAIL_KONTRAK_RENTAL` terbaca dengan 12 baris; view agregat terbaca dengan 4 baris |

Bukti objek tersedia pada [d08_usr_objects.PNG](../assets/evidence/d08_usr_objects.PNG), [d08_usr_constraints.PNG](../assets/evidence/d08_usr_constraints.PNG), [join view](../assets/evidence/d08_join_VW_DETAIL_KONTRAK_RENTAL.PNG), dan [aggregate view](../assets/evidence/d08_aggregate_VW_RINGKASAN_PENDAPATAN_KATEGORI.PNG).

## C. Matriks Kasus Uji

| ID | Expected result | Actual result | Status | Bukti |
| :--- | :--- | :--- | :--- | :--- |
| TC-01 | Kontrak aktif mengubah unit menjadi `DISEWA` lalu dipulihkan oleh rollback | Status berubah dan dipulihkan | `PASS` | [Bukti](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG) |
| TC-02 | ORA-00001 pada plat ganda | ORA-00001 tercapai | `PASS` | [Bukti](../assets/evidence/d08_tc_02.PNG) |
| TC-03 | ORA-02290 pada status invalid | ORA-02290 tercapai | `PASS` | [Bukti](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG) |
| TC-04 | ORA-01400 pada no_plat NULL | ORA-01400 tercapai | `PASS` | [Bukti](../assets/evidence/d04_seeding_KENDARAAN.PNG) |
| TC-05 | ORA-02291 pada kendaraan tidak ditemukan | ORA-02291 tercapai | `PASS` | `tests/07_d08_negative_test_cases.sql` |
| TC-06 | ORA-20001 pada unit DISEWA | ORA-20001 tercapai | `PASS` | [Bukti](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG) |
| TC-07 | ORA-01402 pada check option | ORA-01402 tercapai | `PASS` | [Bukti](../assets/evidence/d06_view_VW_KENDARAAN_TERSEDIA_CHECK_1.PNG) |
| TC-08 | ORA-42399 pada read-only view | ORA-42399 tercapai | `PASS` | [1](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_1.PNG), [2](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_2.PNG), [3](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_3.PNG) |
| TC-09 | NO_DATA_FOUND ditangani prosedur | Pesan kontrak tidak ditemukan tercetak | `PASS` | `tests/07_d08_negative_test_cases.sql` |
| TC-10 | Jumlah kontrak pulih dari 13 ke 12 | Jumlah terverifikasi 12 | `PASS` | [1](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_1.PNG), [2](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_2.PNG), [3](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_3.PNG) |
| TC-11 | ORA-02290 pada kontrak SELESAI tanpa tanggal aktual | ORA-02290 tercapai | `PASS` | `tests/07_d08_negative_test_cases.sql` |
| TC-12 | ORA-02292 saat menghapus pelanggan yang direferensikan | ORA-02292 tercapai | `PASS` | [Bukti](../assets/evidence/d04_seeding_PELANGGAN.PNG) |
| TC-13 | DML sementara dipulihkan dan BQ-01 sampai BQ-06 akurat | DML dipulihkan; keenam kueri menghasilkan laporan | `PASS` | [BQ-01](../assets/evidence/d05_bq01.PNG) hingga [BQ-06](../assets/evidence/d05_bq06.PNG) |
| TC-14 | Pembaruan bertingkat dibatalkan pada savepoint dan rollback penuh | Kondisi savepoint dan pemulihan terpenuhi | `PASS` | [Bukti](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG) |
| TC-15 | Kilometer 24500 menjadi 24501 melalui view lalu dipulihkan | Nilai berubah dan kembali menjadi 24500 | `PASS` | [1](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_1.PNG), [2](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_2.PNG), [3](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_3.PNG) |
| TC-16 | Least privilege dan seluruh integrity rule aktif | 18 hak standar; SYS/SYSTEM tidak ditemukan | `PASS` | `sql/05_d07_optimization_plsql_security.sql` |

<div style="page-break-after: always;"></div>

# BAB VII — Analisis Masalah, Kendala Teknis, dan Solusi

## Kendala 1 — Urutan Deklarasi Blok PL/SQL

Kompilator menolak penempatan variabel lokal setelah subprogram lokal `PROCEDURE report(...)` dalam `tests/07_d08_negative_test_cases.sql` dengan `PLS-00103` atau `ORA-06550`. Seluruh deklarasi variabel dipindahkan ke awal blok `DECLARE`. Solusi memastikan urutan sintaks PL/SQL Oracle terpenuhi.

## Kendala 2 — Prioritas Panjang Tipe Data pada TC-03

Nilai uji awal `'TIDAK_VALID'` sepanjang 11 karakter melampaui `VARCHAR2(10)` pada `KENDARAAN.STATUS_UNIT`. Oracle menghasilkan `ORA-12899` sebelum *check constraint* dievaluasi. Nilai uji diganti menjadi `'INVALID'` sepanjang 7 karakter, sehingga validasi tipe dipenuhi dan `ORA-02290` dapat diverifikasi dengan tepat.

## Kendala 3 — Pencegahan Mutating Table

Upaya sinkronisasi yang membaca tabel `KONTRAK_RENTAL` pada trigger `BEFORE INSERT` berisiko menimbulkan `ORA-04091`. Validasi dipisahkan pada `TRG_KONTRAK_VALIDASI_SEWA` yang membaca dan mengunci hanya tabel induk `KENDARAAN`. Sinkronisasi status ditempatkan pada `TRG_KONTRAK_SYNC_KENDARAAN` setelah perubahan kontrak. Pemisahan tersebut mencegah akses terhadap tabel yang sedang dimodifikasi.

## Kendala 4 — Perilaku CBO pada Dataset Kecil

Oracle AI Database tetap memilih `TABLE ACCESS FULL` dengan `Cost = 3` pada kueri `KONTRAK_RENTAL` walaupun indeks komposit tersedia. Sebanyak 512 baris tidak cukup melebihi ambang pembacaannya sehingga pembacaan blok sekuensial dinilai lebih efisien daripada `INDEX RANGE SCAN` diikuti *table access by rowid*. Hasil menjelaskan bahwa pembuatan indeks tidak selalu mengubah rencana pada data kecil.

## Kendala 5 — Penguatan Keberadaan Objek pada Smoke Test

Pemeriksaan semula yang hanya menghitung objek berstatus bukan `VALID` dapat menghasilkan nol baris apabila objek belum terbentuk. Verifikasi diperketat dengan memastikan tepat 10 objek non-tabel yang dipantau tercatat pada `USER_OBJECTS`, selain memeriksa status validitas. Mekanisme tersebut mencegah objek hilang lolos sebagai hasil kosong.

## Kesimpulan

Berdasarkan evaluasi hasil eksekusi tersebut, dapat dipastikan bahwa pembuatan indeks `IDX_KONTRAK_STATUS_TGL` dan `IDX_SERVIS_KENDARAAN_TGL` berhasil dan aktif di dalam katalog sistem, namun sengaja tidak dipilih oleh *Cost-Based Optimizer* (CBO) Oracle karena ukuran dataset pengujian masih sangat kecil (512 baris). Pada lingkungan produksi nyata ketika tabel `KONTRAK_RENTAL` telah menampung puluhan ribu hingga ratusan ribu baris transaksi, biaya pembacaan full table scan akan meningkat secara signifikan dan menyebabkan CBO beralih menggunakan indeks.

<div style="page-break-after: always;"></div>

# BAB VIII — Kesimpulan dan Saran

Pengembangan sistem AutoRent telah menghasilkan basis data relasional yang mengintegrasikan enam entitas operasional. Struktur 3NF, constraint integritas, transaksi, view, indeks, PL/SQL, dan audit hak akses membentuk kendali pada penyewaan dan perawatan kendaraan.

Seluruh tujuan verifikasi terpenuhi pada hasil akhir `16/16 PASS`. Kendala PL/SQL, panjang tipe data, mutating table, optimizer data kecil, dan validitas objek telah ditangani secara spesifik. Basis data dapat direproduksi melalui dua eksekusi berantai tanpa konflik nama objek.

Pengembangan pada skala produksi memerlukan penambahan indeks berdasarkan profil puluhan ribu transaksi, pemantauan penggunaan indeks melalui data aktual, pembentukan *role-based access control* bagi beberapa kelompok pengguna, dan pemisahan akun layanan serta laporan. Integrasi antarmuka aplikasi, pencatatan audit tambahan, pencadangan berkala, pemantauan performa, serta pengujian beban juga disarankan untuk menjaga ketersediaan dan akuntabilitas operasional.

## Daftar Referensi

1. Oracle Corporation. *Oracle Database SQL Language Reference — Oracle AI Database 26ai*. https://docs.oracle.com/en/database/oracle/oracle-database/
2. Oracle Corporation. *Oracle Database PL/SQL Language Reference — Oracle AI Database 26ai*. https://docs.oracle.com/en/database/oracle/oracle-database/
3. Oracle Corporation. *Oracle Database Administrator’s Guide — Oracle AI Database 26ai*. https://docs.oracle.com/en/database/oracle/oracle-database/
4. Modul Perkuliahan INF209 Basis Data. Universitas Pembangunan Jaya.

<div style="page-break-after: always;"></div>

# Lampiran

## Lampiran A — Urutan Eksekusi Skrip

| Urutan | Berkas | Tujuan |
| ---: | :--- | :--- |
| 0 | `sql/run_all.sql` | Mengendalikan seluruh proses instalasi dan pengujian |
| 1 | `sql/00_clean_sql_reset.sql` | Reset idempoten objek AutoRent |
| 2 | `sql/01_d03_schema_ddl.sql` | Membuat tabel, kunci, dan constraint |
| 3 | `sql/02_d04_seed_data_dml.sql` | Mengisi data sintetis dan mendemonstrasikan DML |
| 4 | `sql/03_d05_portfolio_queries.sql` | Menjalankan Business Question: BQ-01 sampai BQ-06 |
| 5 | `sql/04_d06_transactions_and_views.sql` | Menguji Transaction Control Language (TCL) dan view |
| 6 | `sql/05_d07_optimization_plsql_security.sql` | Membuat indeks, PL/SQL, dan audit keamanan |
| 7 | `tests/06_d08_smoke_test.sql` | Memeriksa populasi, objek, view, dan constraint |
| 8 | `tests/07_d08_negative_test_cases.sql` | Menjalankan Test Case: TC-01 sampai TC-16 |

## Lampiran B — Galeri Bukti Eksekusi

### D03 — Struktur Tabel

![DESCRIBE tabel bagian 1](../assets/evidence/d03_describe_tables_1.png)

![DESCRIBE tabel bagian 2](../assets/evidence/d03_describe_tables_2.png)

### D04 — Populasi Data Awal

![Seed kategori](../assets/evidence/d04_seeding_KATEGORI_MOBIL.PNG)

![Seed kendaraan](../assets/evidence/d04_seeding_KENDARAAN.PNG)

![Seed pelanggan](../assets/evidence/d04_seeding_PELANGGAN.PNG)

![Seed bengkel](../assets/evidence/d04_seeding_BENGKEL_SERVIS.PNG)

![Seed riwayat servis 1](../assets/evidence/d04_seeding_RIWAYAT_SERVIS_1.PNG)

![Seed riwayat servis 2](../assets/evidence/d04_seeding_RIWAYAT_SERVIS_2.PNG)

### D05 — Kueri Bisnis

![BQ-01](../assets/evidence/d05_bq01.PNG)

![BQ-02](../assets/evidence/d05_bq02.PNG)

![BQ-03](../assets/evidence/d05_bq03.PNG)

![BQ-04](../assets/evidence/d05_bq04.PNG)

![BQ-05](../assets/evidence/d05_bq05.PNG)

![BQ-06](../assets/evidence/d05_bq06.PNG)

### D06 — TCL dan View

![Pembaruan diterima dan ditolak](../assets/evidence/d06_check_ACCEPTED_AND_REJECTED_UPDATES.PNG)

![Kilometer sebelum pembaruan](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_1.PNG)

![Kilometer sesudah pembaruan](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_2.PNG)

![Kilometer setelah rollback](../assets/evidence/d06_transaksi_UPDATE_KILOMETER_3.PNG)

![Join view bagian 1](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_1.PNG)

![Join view bagian 2](../assets/evidence/d06_view_VW_DETAIL_KONTRAK_RENTAL_2.PNG)

![Simple view kendaraan tersedia](../assets/evidence/d06_view_VW_KENDARAAN_TERSEDIA.PNG)

![Check option](../assets/evidence/d06_view_VW_KENDARAAN_TERSEDIA_CHECK_1.PNG)

![Read-only view 1](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_1.PNG)

![Read-only view 2](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_2.PNG)

![Read-only view 3](../assets/evidence/d06_view_VW_LAPORAN_SERVIS_READ_ONLY_3.PNG)

![Aggregate view](../assets/evidence/d06_view_VW_RINGKASAN_PENDAPATAN_KATEGORI_1.PNG)

![Temp view sebelum drop 1](../assets/evidence/d06_view_VW_TEMP_DEMO_DROP_1.PNG)

![Temp view sebelum drop 2](../assets/evidence/d06_view_VW_TEMP_DEMO_DROP_2.PNG)

![Temp view sesudah drop 1](../assets/evidence/d06_view_VW_TEMP_DEMO_DROP_3.PNG)

![Temp view sesudah drop 2](../assets/evidence/d06_view_VW_TEMP_DEMO_DROP_4.PNG)

### D08 — Verifikasi dan Kasus Uji

![Aggregate view D08](../assets/evidence/d08_aggregate_VW_RINGKASAN_PENDAPATAN_KATEGORI.PNG)

![Join view D08](../assets/evidence/d08_join_VW_DETAIL_KONTRAK_RENTAL.PNG)

![TC-02 dan bukti unik](../assets/evidence/d08_tc_02.PNG)

![TC-07 dan bukti view](../assets/evidence/d08_tc_07.PNG)

![TC-08 dan bukti read-only](../assets/evidence/d08_tc_08.PNG)

![Constraint D08](../assets/evidence/d08_usr_constraints.PNG)

![Object D08](../assets/evidence/d08_usr_objects.PNG)
