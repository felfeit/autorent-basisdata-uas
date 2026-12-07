-- D06 - AutoRent transaction control and views
-- Purpose: Demonstrate TCL and simple, join, aggregate, check-option, and read-only views.
-- Execution order: 5 of 8; run after 03_d05_portfolio_queries.sql.

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;

-- TCL: rollback to a savepoint, then roll back the remaining transaction.
SELECT COUNT(*) AS pelanggan_before_tcl FROM pelanggan;
SAVEPOINT tcl_start;
INSERT INTO pelanggan (no_ktp,nama_pelanggan,email,no_telepon,alamat)
VALUES ('3674010000000888','TCL Sintetis','tcl.synthetic@example.test','080000008888','Alamat sintetis TCL');
SELECT COUNT(*) AS pelanggan_during_tcl FROM pelanggan;
SAVEPOINT tcl_after_insert;
UPDATE pelanggan SET alamat='Alamat sementara setelah savepoint'
WHERE no_ktp='3674010000000888';
SELECT nama_pelanggan,alamat FROM pelanggan
WHERE no_ktp='3674010000000888';
ROLLBACK TO SAVEPOINT tcl_after_insert;
SELECT nama_pelanggan,alamat AS alamat_after_savepoint
FROM pelanggan WHERE no_ktp='3674010000000888';
ROLLBACK TO SAVEPOINT tcl_start;
SELECT COUNT(*) AS pelanggan_after_rollback_to FROM pelanggan;
ROLLBACK;
SELECT COUNT(*) AS pelanggan_after_full_rollback FROM pelanggan;

-- TCL: commit a temporary row, verify it, then remove it and commit clean state.
SELECT COUNT(*) AS committed_row_before FROM pelanggan
WHERE no_ktp='3674010000000889';
INSERT INTO pelanggan (no_ktp,nama_pelanggan,email,no_telepon,alamat)
VALUES ('3674010000000889','TCL Commit Sintetis','tcl.commit@example.test','080000008889','Alamat sintetis commit');
SELECT COUNT(*) AS committed_row_during FROM pelanggan
WHERE no_ktp='3674010000000889';
COMMIT;
SELECT COUNT(*) AS committed_row_after FROM pelanggan
WHERE no_ktp='3674010000000889';
DELETE FROM pelanggan WHERE no_ktp='3674010000000889';
COMMIT;
SELECT COUNT(*) AS committed_row_cleaned FROM pelanggan
WHERE no_ktp='3674010000000889';

-- Simple updatable view.
CREATE OR REPLACE VIEW vw_kendaraan_tersedia AS
SELECT id_kendaraan,id_kategori,no_plat,merk,model,status_unit,kilometer
FROM kendaraan
WHERE status_unit='TERSEDIA';

SELECT no_plat,kilometer FROM vw_kendaraan_tersedia
WHERE no_plat='B 1001 SYN';
UPDATE vw_kendaraan_tersedia SET kilometer=kilometer+1
WHERE no_plat='B 1001 SYN';
SELECT no_plat,kilometer AS kilometer_during_update
FROM kendaraan WHERE no_plat='B 1001 SYN';
ROLLBACK;
SELECT no_plat,kilometer AS kilometer_after_rollback
FROM kendaraan WHERE no_plat='B 1001 SYN';



-- Join view (read/report view).
CREATE OR REPLACE VIEW vw_detail_kontrak_rental AS
SELECT kr.id_kontrak,p.nama_pelanggan,k.no_plat,km.nama_kategori,
       kr.tanggal_sewa,kr.tanggal_kembali_rencana,
       kr.tanggal_kembali_aktual,kr.total_biaya,kr.status_kontrak
FROM kontrak_rental kr
JOIN pelanggan p ON p.id_pelanggan=kr.id_pelanggan
JOIN kendaraan k ON k.id_kendaraan=kr.id_kendaraan
JOIN kategori_mobil km ON km.id_kategori=k.id_kategori;

SELECT * FROM vw_detail_kontrak_rental
WHERE status_kontrak='AKTIF'
ORDER BY tanggal_sewa;

-- Aggregate view.
CREATE OR REPLACE VIEW vw_ringkasan_pendapatan_kategori AS
SELECT km.nama_kategori,
       COUNT(kr.id_kontrak) AS jumlah_kontrak,
       SUM(kr.total_biaya) AS total_pendapatan
FROM kategori_mobil km
JOIN kendaraan k ON k.id_kategori=km.id_kategori
JOIN kontrak_rental kr ON kr.id_kendaraan=k.id_kendaraan
WHERE kr.status_kontrak='SELESAI'
GROUP BY km.nama_kategori;

SELECT * FROM vw_ringkasan_pendapatan_kategori
ORDER BY total_pendapatan DESC;

-- WITH CHECK OPTION: accepted update remains in the view; rejected update raises ORA-01402.
CREATE OR REPLACE VIEW vw_kendaraan_tersedia_check AS
SELECT id_kendaraan,no_plat,merk,status_unit,kilometer
FROM kendaraan
WHERE status_unit='TERSEDIA'
WITH CHECK OPTION;

SELECT no_plat,kilometer AS kilometer_before_update
FROM kendaraan WHERE no_plat='B 1001 SYN';

BEGIN
  UPDATE vw_kendaraan_tersedia_check
  SET kilometer=kilometer+10
  WHERE no_plat='B 1001 SYN';
  DBMS_OUTPUT.PUT_LINE('[CHECK OPTION] valid update accepted.');
  ROLLBACK;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    RAISE;
END;
/

SELECT no_plat,kilometer AS kilometer_after_rollback
FROM kendaraan WHERE no_plat='B 1001 SYN';


BEGIN
  UPDATE vw_kendaraan_tersedia_check
  SET status_unit='SERVIS'
  WHERE no_plat='B 1001 SYN';
  DBMS_OUTPUT.PUT_LINE('[FAIL] invalid check-option update unexpectedly succeeded.');
  ROLLBACK;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    IF SQLCODE=-1402 THEN
      DBMS_OUTPUT.PUT_LINE('[PASS] WITH CHECK OPTION rejected update (ORA-01402).');
    ELSE
      RAISE;
    END IF;
END;
/

-- WITH READ ONLY view.
CREATE OR REPLACE VIEW vw_laporan_servis_readonly AS
SELECT rs.id_servis,k.no_plat,bs.nama_bengkel,
       rs.tanggal_servis,rs.jenis_servis,rs.biaya_servis
FROM riwayat_servis rs
JOIN kendaraan k ON k.id_kendaraan=rs.id_kendaraan
JOIN bengkel_servis bs ON bs.id_bengkel=rs.id_bengkel
WITH READ ONLY;

SELECT COUNT(*) AS readonly_view_rows FROM vw_laporan_servis_readonly;

BEGIN
  UPDATE vw_laporan_servis_readonly SET biaya_servis=0
  WHERE ROWNUM=1;
  DBMS_OUTPUT.PUT_LINE('[FAIL] read-only view unexpectedly accepted DML.');
  ROLLBACK;
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE=-42399 THEN
      DBMS_OUTPUT.PUT_LINE('[PASS] WITH READ ONLY rejected DML (ORA-42399).');
    ELSE
      RAISE;
    END IF;
END;
/

-- Temporary view drop check.
CREATE OR REPLACE VIEW vw_temp_demo_drop AS
SELECT no_plat,status_unit FROM kendaraan;

SELECT COUNT(*) AS temp_view_before_drop
FROM user_views WHERE view_name='VW_TEMP_DEMO_DROP';
DROP VIEW vw_temp_demo_drop;
SELECT COUNT(*) AS temp_view_after_drop
FROM user_views WHERE view_name='VW_TEMP_DEMO_DROP';

PROMPT D06 transactions and views completed.
