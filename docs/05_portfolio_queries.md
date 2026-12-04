# 05. Portfolio Queries (D05)

## Document Control

| Item             | Information                                                             |
| :--------------- | :---------------------------------------------------------------------- |
| Document Title   | D05 - Portfolio Queries - AutoRent                                      |
| Deliverable Code | D05                                                                     |
| Source Script    | [sql/03_d05_portfolio_queries.sql](../sql/03_d05_portfolio_queries.sql) |

## Business Questions Coverage Matrix

| Business Question | Tables                                          | SQL Features                                                               |
| :---------------- | :---------------------------------------------- | :------------------------------------------------------------------------- |
| BQ-01             | `kategori_mobil`, `kendaraan`, `kontrak_rental` | Inner `JOIN`, `COUNT`, `SUM`, `GROUP BY`, date filters                     |
| BQ-02             | `kendaraan`, `kontrak_rental`                   | `LEFT JOIN`, `COUNT`, `GROUP BY`, CTE and scalar subquery                  |
| BQ-03             | `kendaraan`, `kontrak_rental`, `riwayat_servis` | Two aggregate CTEs, `LEFT JOIN`, `SUM`, `NVL`                              |
| BQ-04             | `pelanggan`, `kontrak_rental`                   | Inner `JOIN`, `COUNT`, `SUM`, `GROUP BY`, `HAVING`                         |
| BQ-05             | `bengkel_servis`, `riwayat_servis`              | Inner `JOIN`, `COUNT`, `SUM`, `AVG`, `ROUND`, `GROUP BY`, `HAVING`         |
| BQ-06             | `kendaraan`, `riwayat_servis`                   | Scalar subquery, `MAX`, `NOT EXISTS`, `TRUNC`, status and odometer filters |

Setiap pertanyaan beserta SQL di bawah ini disalin dari skrip D05. Belum ada hasil eksekusi atau screenshot di `images/evidence/`; karena itu bagian keluaran ditandai `Pending Execution`.

## BQ-01 Revenue by Vehicle Category

**Pertanyaan bisnis:** Berapa pendapatan kontrak pada setiap kategori mobil dalam rentang periode tertentu?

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

Query menghubungkan kategori, unit, dan kontrak. Filter `SELESAI` menerapkan BR-21; batas tanggal mengambil tahun 2026 tanpa memasukkan tanggal 1 Januari 2027. `SUM` menjumlah biaya dan `GROUP BY` mengelompokkan hasil per kategori. Hasilnya membantu manajer membandingkan kontribusi pendapatan kategori.

**Execution output:** Pending Execution.

**Evidence:** Belum ada file untuk query ini di `../images/evidence/`.

> **[TODO — Paste Actual BQ-01 Oracle Result / Link Screenshot in `../images/evidence/` Here]**

## BQ-02 Rental Frequency by Vehicle

**Pertanyaan bisnis:** Kendaraan mana yang paling sering disewa dan kendaraan mana yang paling jarang dipakai?

```sql
SELECT k.no_plat,k.merk,k.model,COUNT(kr.id_kontrak) AS jumlah_sewa
FROM kendaraan k
LEFT JOIN kontrak_rental kr ON kr.id_kendaraan = k.id_kendaraan
GROUP BY k.no_plat,k.merk,k.model
ORDER BY jumlah_sewa DESC,k.no_plat;

WITH jumlah_sewa AS (
  SELECT k.id_kendaraan,k.no_plat,COUNT(kr.id_kontrak) AS jumlah
  FROM kendaraan k
  LEFT JOIN kontrak_rental kr ON kr.id_kendaraan = k.id_kendaraan
  GROUP BY k.id_kendaraan,k.no_plat
)
SELECT no_plat,jumlah
FROM jumlah_sewa
WHERE jumlah = (SELECT MIN(jumlah) FROM jumlah_sewa)
ORDER BY no_plat;
```

`LEFT JOIN` memastikan unit tanpa kontrak pun ikut dihitung sebagai nol. Query pertama mengurutkan semua unit berdasarkan jumlah kontrak; CTE dan subquery kedua mengambil semua unit yang berada pada jumlah minimum, termasuk hasil seri. Skrip menghitung semua status kontrak, bukan hanya kontrak selesai.

Hasil dapat membantu melihat perbedaan frekuensi pemesanan dan menentukan unit yang jarang digunakan.

**Execution output:** Pending Execution.

**Evidence:** Belum ada file untuk query ini di `../images/evidence/`.

> **[TODO — Paste Actual BQ-02 Oracle Result / Link Screenshot in `../images/evidence/` Here]**

## BQ-03 Revenue versus Service Cost

**Pertanyaan bisnis:** Bagaimana perbandingan biaya servis dengan pendapatan sewa untuk setiap unit kendaraan?

```sql
WITH pendapatan AS (
  SELECT id_kendaraan,SUM(total_biaya) AS total_pendapatan
  FROM kontrak_rental
  WHERE status_kontrak = 'SELESAI'
  GROUP BY id_kendaraan
),
biaya AS (
  SELECT id_kendaraan,SUM(biaya_servis) AS total_biaya_servis
  FROM riwayat_servis
  GROUP BY id_kendaraan
)
SELECT k.no_plat,k.merk,k.model,
       NVL(p.total_pendapatan,0) AS total_pendapatan,
       NVL(b.total_biaya_servis,0) AS total_biaya_servis,
       NVL(p.total_pendapatan,0)-NVL(b.total_biaya_servis,0) AS selisih
FROM kendaraan k
LEFT JOIN pendapatan p ON p.id_kendaraan = k.id_kendaraan
LEFT JOIN biaya b ON b.id_kendaraan = k.id_kendaraan
ORDER BY selisih DESC,k.no_plat;
```

CTE `pendapatan` dan `biaya` menghitung tiap jenis transaksi secara terpisah sebelum digabungkan. Cara ini mencegah baris kontrak berlipat akibat join langsung dengan banyak riwayat servis. Pendapatan hanya menjumlah kontrak `SELESAI`; biaya servis menjumlah seluruh riwayat. `NVL` menampilkan nol untuk unit tanpa baris agregat, dan `selisih` memperlihatkan pendapatan dikurangi biaya servis.

**Execution output:** Pending Execution.

**Evidence:** Belum ada file untuk query ini di `../images/evidence/`.

> **[TODO — Paste Actual BQ-03 Oracle Result / Link Screenshot in `../images/evidence/` Here]**

## BQ-04 Highest-Value Customers

**Pertanyaan bisnis:** Siapa pelanggan dengan total biaya sewa tertinggi dan berapa jumlah kontraknya?

```sql
SELECT p.nama_pelanggan,p.email,
       COUNT(kr.id_kontrak) AS jumlah_kontrak,
       SUM(kr.total_biaya) AS total_biaya_sewa
FROM pelanggan p
JOIN kontrak_rental kr ON kr.id_pelanggan = p.id_pelanggan
WHERE kr.status_kontrak = 'SELESAI'
GROUP BY p.id_pelanggan,p.nama_pelanggan,p.email
HAVING SUM(kr.total_biaya) > 0
ORDER BY total_biaya_sewa DESC,p.nama_pelanggan;
```

Query menghubungkan pelanggan dengan kontrak, membatasi perhitungan pada status `SELESAI`, lalu menghitung jumlah dan total biaya per pelanggan. `HAVING` menyaring total yang tidak positif setelah agregasi. Urutan hasil menempatkan total biaya terbesar terlebih dahulu, untuk membantu analisis pelanggan bernilai tinggi.

**Execution output:** Pending Execution.

**Evidence:** Belum ada file untuk query ini di `../images/evidence/`.

> **[TODO — Paste Actual BQ-04 Oracle Result / Link Screenshot in `../images/evidence/` Here]**

## BQ-05 Workshop Service Spending

**Pertanyaan bisnis:** Bengkel mana yang menerima pengeluaran servis terbesar dan berapa rata-rata biaya kunjungan?

```sql
SELECT bs.nama_bengkel,bs.spesialisasi,
       COUNT(rs.id_servis) AS jumlah_kunjungan,
       SUM(rs.biaya_servis) AS total_pengeluaran,
       ROUND(AVG(rs.biaya_servis),2) AS rata_rata_biaya
FROM bengkel_servis bs
JOIN riwayat_servis rs ON rs.id_bengkel = bs.id_bengkel
GROUP BY bs.id_bengkel,bs.nama_bengkel,bs.spesialisasi
HAVING SUM(rs.biaya_servis) > 0
ORDER BY total_pengeluaran DESC,bs.nama_bengkel;
```

Query merangkum kunjungan yang tercatat untuk tiap bengkel, termasuk jumlah pekerjaan, total pengeluaran, dan rata-rata biaya. `HAVING` menyisakan bengkel dengan total biaya positif. Laporan ini membantu membandingkan pemakaian mitra dan biaya per kunjungan.

**Execution output:** Pending Execution.

**Evidence:** Belum ada file untuk query ini di `../images/evidence/`.

> **[TODO — Paste Actual BQ-05 Oracle Result / Link Screenshot in `../images/evidence/` Here]**

## BQ-06 Availability and Maintenance Follow-up

**Pertanyaan bisnis:** Kendaraan mana yang tersedia atau perlu dijadwalkan servis berdasarkan status dan kilometer terakhir?

```sql
SELECT k.no_plat,k.status_unit,k.kilometer,
       (SELECT MAX(rs.tanggal_servis)
        FROM riwayat_servis rs
        WHERE rs.id_kendaraan = k.id_kendaraan) AS servis_terakhir
FROM kendaraan k
WHERE k.status_unit IN ('TERSEDIA','SERVIS')
  AND (k.status_unit = 'SERVIS'
       OR k.kilometer >= 50000
       OR NOT EXISTS (
         SELECT 1
         FROM riwayat_servis rs
         WHERE rs.id_kendaraan = k.id_kendaraan
           AND rs.tanggal_servis >= TRUNC(SYSDATE)-180
       ))
ORDER BY k.kilometer DESC,k.no_plat;
```

Query membatasi status pada `TERSEDIA` dan `SERVIS`. Unit ditampilkan jika sedang `SERVIS`, odometernya minimal 50.000, atau tidak mempunyai riwayat servis dalam 180 hari terakhir. Subquery skalar mencari tanggal servis terbaru dan `NOT EXISTS` memeriksa riwayat yang masih berada dalam jendela tersebut. Ini adalah indikator tindak lanjut, bukan diagnosis teknis kendaraan.

**Execution output:** Pending Execution.

**Evidence:** Belum ada file untuk query ini di `../images/evidence/`.

> **[TODO — Paste Actual BQ-06 Oracle Result / Link Screenshot in `../images/evidence/` Here]**

## Execution Evidence

Belum ada file hasil atau screenshot di `images/evidence/`, sehingga seluruh query di dokumen ini masih berstatus `Pending Execution`.
