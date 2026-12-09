-- D05 - AutoRent business-question portfolio queries
-- Purpose: Answer BQ-01 through BQ-06 with joins and analytic SQL.
-- Execution order: 4 of 8; run after 02_d04_seed_data_dml.sql.

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;

-- BQ-01: Rental revenue by vehicle category for a selected period.
PROMPT BEGINNING BQ-01: Rental revenue by vehicle category for a selected period.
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
PROMPT ENDING BQ-01: Rental revenue by vehicle category for a selected period.

-- BQ-02: Rental counts for every unit and units tied for least use.

PROMPT BEGINNING BQ-02: Rental counts for every unit and units tied for least use.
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
PROMPT ENDING BQ-02: Rental counts for every unit and units tied for least use.

-- BQ-03: Compare completed rental revenue and service cost per vehicle.

PROMPT BEGINNING BQ-03: Compare completed rental revenue and service cost per vehicle.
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
PROMPT ENDING BQ-03: Compare completed rental revenue and service cost per vehicle.

-- BQ-04: Customers with the largest completed rental totals.
PROMPT BEGINNING BQ-04: Customers with the largest completed rental totals.
SELECT p.nama_pelanggan,p.email,
       COUNT(kr.id_kontrak) AS jumlah_kontrak,
       SUM(kr.total_biaya) AS total_biaya_sewa
FROM pelanggan p
JOIN kontrak_rental kr ON kr.id_pelanggan = p.id_pelanggan
WHERE kr.status_kontrak = 'SELESAI'
GROUP BY p.id_pelanggan,p.nama_pelanggan,p.email
HAVING SUM(kr.total_biaya) > 0
ORDER BY total_biaya_sewa DESC,p.nama_pelanggan;
PROMPT ENDING BQ-04: Customers with the largest completed rental totals.

-- BQ-05: Workshop service expense and average visit cost.
PROMPT BEGINNING BQ-05: Workshop service expense and average visit cost.
SELECT bs.nama_bengkel,bs.spesialisasi,
       COUNT(rs.id_servis) AS jumlah_kunjungan,
       SUM(rs.biaya_servis) AS total_pengeluaran,
       ROUND(AVG(rs.biaya_servis),2) AS rata_rata_biaya
FROM bengkel_servis bs
JOIN riwayat_servis rs ON rs.id_bengkel = bs.id_bengkel
GROUP BY bs.id_bengkel,bs.nama_bengkel,bs.spesialisasi
HAVING SUM(rs.biaya_servis) > 0
ORDER BY total_pengeluaran DESC,bs.nama_bengkel;
PROMPT ENDING BQ-05: Workshop service expense and average visit cost.

-- BQ-06: Available units and units that need service follow-up.
PROMPT BEGINNING BQ-06: Available units and units that need service follow-up.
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
PROMPT ENDING BQ-06: Available units and units that need service follow-up.

PROMPT D05 BQ-01 through BQ-06 queries completed.
