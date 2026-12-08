-- D08 - AutoRent smoke test suite
-- Purpose: Verify seeded rows, valid objects, enabled constraints, and views.
-- Execution order: 7 of 8; run after sql/05_d07_optimization_plsql_security.sql.

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;

DECLARE
  v_count PLS_INTEGER;

  PROCEDURE check_rows(p_table IN VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM '||p_table INTO v_count;
    IF v_count>0 THEN
      DBMS_OUTPUT.PUT_LINE('[PASS] '||p_table||' contains '||v_count||' rows.');
    ELSE
      DBMS_OUTPUT.PUT_LINE('[FAIL] '||p_table||' is empty.');
    END IF;
  END;
BEGIN
  check_rows('KATEGORI_MOBIL');
  check_rows('KENDARAAN');
  check_rows('PELANGGAN');
  check_rows('KONTRAK_RENTAL');
  check_rows('BENGKEL_SERVIS');
  check_rows('RIWAYAT_SERVIS');
END;
/

DECLARE
  v_invalid_objects PLS_INTEGER;
BEGIN
  SELECT COUNT(*) INTO v_invalid_objects
  FROM user_objects
  WHERE status IS NOT NULL AND status<>'VALID';

  IF v_invalid_objects=0 THEN
    DBMS_OUTPUT.PUT_LINE('[PASS] All status-bearing USER_OBJECTS are VALID.');
  ELSE
    DBMS_OUTPUT.PUT_LINE(
      '[FAIL] Invalid USER_OBJECTS count='||v_invalid_objects
    );
  END IF;
END;
/

-- Verify that all constraints are enabled and validated, and list them with their columns.
SELECT uc.table_name,
  uc.constraint_name,
  uc.constraint_type AS type,
  LISTAGG(ucc.column_name, ', ') WITHIN GROUP (ORDER BY ucc.position) AS columns,
  uc.status,
  uc.validated
FROM user_constraints uc
JOIN user_cons_columns ucc
  ON uc.constraint_name = ucc.constraint_name
WHERE uc.table_name IN (
  'KATEGORI_MOBIL','KENDARAAN','PELANGGAN','KONTRAK_RENTAL',
  'BENGKEL_SERVIS','RIWAYAT_SERVIS'
)
  AND uc.constraint_name NOT LIKE 'SYS_%'
GROUP BY uc.table_name, uc.constraint_name, uc.constraint_type, uc.status, uc.validated
ORDER BY uc.table_name, uc.constraint_type, uc.constraint_name;

SELECT table_name,constraint_name,status,validated
FROM user_constraints
WHERE table_name IN (
  'KATEGORI_MOBIL','KENDARAAN','PELANGGAN','KONTRAK_RENTAL',
  'BENGKEL_SERVIS','RIWAYAT_SERVIS'
)
ORDER BY table_name,constraint_name;

SELECT object_name,object_type,status
FROM user_objects
WHERE object_name IN (
  'VW_DETAIL_KONTRAK_RENTAL','VW_KENDARAAN_TERSEDIA',
  'VW_KENDARAAN_TERSEDIA_CHECK','VW_RINGKASAN_PENDAPATAN_KATEGORI',
  'VW_LAPORAN_SERVIS_READONLY','IDX_KONTRAK_STATUS_TGL',
  'IDX_SERVIS_KENDARAAN_TGL','TRG_KONTRAK_VALIDASI_SEWA',
  'TRG_KONTRAK_SYNC_KENDARAAN','SP_PROSES_PENGEMBALIAN_KENDARAAN'
)
ORDER BY object_type,object_name;

DECLARE
  v_invalid_constraints PLS_INTEGER;
BEGIN
  SELECT COUNT(*) INTO v_invalid_constraints
  FROM user_constraints
  WHERE table_name IN (
    'KATEGORI_MOBIL','KENDARAAN','PELANGGAN','KONTRAK_RENTAL',
    'BENGKEL_SERVIS','RIWAYAT_SERVIS'
  )
    AND (status<>'ENABLED' OR validated<>'VALIDATED');

  IF v_invalid_constraints=0 THEN
    DBMS_OUTPUT.PUT_LINE(
      '[PASS] AutoRent constraints are ENABLED and VALIDATED.'
    );
  ELSE
    DBMS_OUTPUT.PUT_LINE(
      '[FAIL] Constraint status issue count='||v_invalid_constraints
    );
  END IF;
END;
/

DECLARE
  v_count PLS_INTEGER;
BEGIN
  SELECT COUNT(*) INTO v_count FROM vw_detail_kontrak_rental;
  DBMS_OUTPUT.PUT_LINE('[PASS] Join view readable; rows='||v_count||'.');
  SELECT COUNT(*) INTO v_count FROM vw_ringkasan_pendapatan_kategori;
  DBMS_OUTPUT.PUT_LINE('[PASS] Aggregate view readable; rows='||v_count||'.');
END;
/

UPDATE vw_kendaraan_tersedia_check SET status_unit='SERVIS' WHERE no_plat='B 1001 SYN';
SELECT * FROM vw_laporan_servis_readonly;

UPDATE vw_laporan_servis_readonly SET biaya_servis=0 WHERE no_plat='B 1001 SYN';

PROMPT D08 smoke tests completed.
