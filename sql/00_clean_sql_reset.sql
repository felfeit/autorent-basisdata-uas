 -- D03 - Idempotent AutoRent schema cleanup
-- Purpose: Remove AutoRent objects before a clean installation.
-- Execution order: 1 of 8; run from sql/run_all.sql or the sql directory.

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;

DECLARE
  PROCEDURE drop_if_present(p_sql IN VARCHAR2, p_missing_code IN PLS_INTEGER) IS
  BEGIN
    EXECUTE IMMEDIATE p_sql;
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = p_missing_code THEN
        DBMS_OUTPUT.PUT_LINE('[SKIP] ' || p_sql);
      ELSE
        RAISE;
      END IF;
  END;
BEGIN
  drop_if_present('DROP TRIGGER trg_kontrak_sync_kendaraan', -4080);
  drop_if_present('DROP TRIGGER trg_kontrak_validasi_sewa', -4080);
  drop_if_present('DROP PROCEDURE sp_proses_pengembalian_kendaraan', -4043);

  drop_if_present('DROP VIEW vw_temp_demo_drop', -942);
  drop_if_present('DROP VIEW vw_laporan_servis_readonly', -942);
  drop_if_present('DROP VIEW vw_kendaraan_tersedia_check', -942);
  drop_if_present('DROP VIEW vw_ringkasan_pendapatan_kategori', -942);
  drop_if_present('DROP VIEW vw_detail_kontrak_rental', -942);
  drop_if_present('DROP VIEW vw_kendaraan_tersedia', -942);

  drop_if_present('DROP INDEX idx_servis_kendaraan_tgl', -1418);
  drop_if_present('DROP INDEX idx_kontrak_status_tgl', -1418);

  drop_if_present('DROP TABLE riwayat_servis CASCADE CONSTRAINTS PURGE', -942);
  drop_if_present('DROP TABLE kontrak_rental CASCADE CONSTRAINTS PURGE', -942);
  drop_if_present('DROP TABLE kendaraan CASCADE CONSTRAINTS PURGE', -942);
  drop_if_present('DROP TABLE bengkel_servis CASCADE CONSTRAINTS PURGE', -942);
  drop_if_present('DROP TABLE pelanggan CASCADE CONSTRAINTS PURGE', -942);
  drop_if_present('DROP TABLE kategori_mobil CASCADE CONSTRAINTS PURGE', -942);

  DBMS_OUTPUT.PUT_LINE('AutoRent reset completed.');
END;
/
