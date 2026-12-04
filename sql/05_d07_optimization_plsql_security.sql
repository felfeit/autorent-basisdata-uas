-- D07 - AutoRent optimization, PL/SQL, security, and integrity
-- Purpose: Benchmark indexed queries, install validation automation, and inspect privileges.
-- Execution order: 6 of 8; run after 04_d06_transactions_and_views.sql.

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;

-- Load 500 marked synthetic contracts for an execution-plan comparison.
DECLARE
  v_pelanggan pelanggan.id_pelanggan%TYPE;
  v_kendaraan kendaraan.id_kendaraan%TYPE;
BEGIN
  INSERT INTO pelanggan
    (no_ktp,nama_pelanggan,email,no_telepon,alamat)
  VALUES
    ('BENCHMARK-2026','[BENCHMARK] Pelanggan Sintetis',
     'benchmark.2026@example.test','080000009900',
     '[BENCHMARK] Alamat sintetis')
  RETURNING id_pelanggan INTO v_pelanggan;

  SELECT MIN(id_kendaraan) INTO v_kendaraan
  FROM kendaraan WHERE status_unit='TERSEDIA';

  FOR i IN 1..500 LOOP
    INSERT INTO kontrak_rental
      (id_pelanggan,id_kendaraan,tanggal_sewa,tanggal_kembali_rencana,
       total_biaya,status_kontrak)
    VALUES
      (v_pelanggan,v_kendaraan,
       DATE '2026-01-01'+MOD(i-1,365),
       DATE '2026-01-02'+MOD(i-1,365),
       0,'BATAL');
  END LOOP;
  DBMS_OUTPUT.PUT_LINE('[BENCHMARK] Inserted 500 marked synthetic contracts.');
END;
/
COMMIT;

BEGIN
  DBMS_STATS.GATHER_TABLE_STATS(
    ownname=>USER,tabname=>'KONTRAK_RENTAL',
    estimate_percent=>100,cascade=>TRUE);
  DBMS_STATS.GATHER_TABLE_STATS(
    ownname=>USER,tabname=>'RIWAYAT_SERVIS',
    estimate_percent=>100,cascade=>TRUE);
END;
/

EXPLAIN PLAN SET STATEMENT_ID='BEFORE_IDX' FOR
SELECT id_kontrak,total_biaya
FROM kontrak_rental
WHERE status_kontrak='BATAL'
  AND tanggal_sewa BETWEEN DATE '2026-01-01' AND DATE '2026-01-07';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL,'BEFORE_IDX','TYPICAL'));

CREATE INDEX idx_kontrak_status_tgl
  ON kontrak_rental(status_kontrak,tanggal_sewa);
CREATE INDEX idx_servis_kendaraan_tgl
  ON riwayat_servis(id_kendaraan,tanggal_servis);

BEGIN
  DBMS_STATS.GATHER_TABLE_STATS(
    ownname=>USER,tabname=>'KONTRAK_RENTAL',
    estimate_percent=>100,cascade=>TRUE);
  DBMS_STATS.GATHER_TABLE_STATS(
    ownname=>USER,tabname=>'RIWAYAT_SERVIS',
    estimate_percent=>100,cascade=>TRUE);
END;
/

EXPLAIN PLAN SET STATEMENT_ID='AFTER_IDX' FOR
SELECT id_kontrak,total_biaya
FROM kontrak_rental
WHERE status_kontrak='BATAL'
  AND tanggal_sewa BETWEEN DATE '2026-01-01' AND DATE '2026-01-07';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL,'AFTER_IDX','TYPICAL'));

DELETE FROM kontrak_rental
WHERE id_pelanggan = (
  SELECT id_pelanggan FROM pelanggan WHERE no_ktp='BENCHMARK-2026'
);
DELETE FROM pelanggan WHERE no_ktp='BENCHMARK-2026';
COMMIT;

BEGIN
  DBMS_STATS.GATHER_TABLE_STATS(
    ownname=>USER,tabname=>'KONTRAK_RENTAL',
    estimate_percent=>100,cascade=>TRUE);
  DBMS_STATS.GATHER_TABLE_STATS(
    ownname=>USER,tabname=>'RIWAYAT_SERVIS',
    estimate_percent=>100,cascade=>TRUE);
END;
/
PROMPT [BENCHMARK] Rows removed and contract statistics refreshed.

-- BR-14 validation locks only the parent vehicle row; this avoids querying the
-- mutating KONTRAK_RENTAL table and serializes active bookings for a unit.
CREATE OR REPLACE TRIGGER trg_kontrak_validasi_sewa
BEFORE INSERT ON kontrak_rental
FOR EACH ROW
DECLARE
  v_status kendaraan.status_unit%TYPE;
BEGIN
  IF :NEW.status_kontrak='AKTIF' THEN
    BEGIN
      SELECT status_unit INTO v_status
      FROM kendaraan
      WHERE id_kendaraan=:NEW.id_kendaraan
      FOR UPDATE;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20002,'Kendaraan tidak ditemukan.');
    END;

    IF v_status<>'TERSEDIA' THEN
      RAISE_APPLICATION_ERROR(
        -20001,
        'Kendaraan berstatus DISEWA atau SERVIS dan tidak dapat dirental.'
      );
    END IF;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_kontrak_sync_kendaraan
AFTER INSERT OR UPDATE ON kontrak_rental
FOR EACH ROW
BEGIN
  IF INSERTING AND :NEW.status_kontrak='AKTIF' THEN
    UPDATE kendaraan
    SET status_unit='DISEWA'
    WHERE id_kendaraan=:NEW.id_kendaraan;
  ELSIF UPDATING('STATUS_KONTRAK')
        AND :NEW.status_kontrak='AKTIF' THEN
    UPDATE kendaraan
    SET status_unit='DISEWA'
    WHERE id_kendaraan=:NEW.id_kendaraan;
  ELSIF UPDATING('STATUS_KONTRAK')
        AND :OLD.status_kontrak='AKTIF'
        AND :NEW.status_kontrak IN ('SELESAI','BATAL') THEN
    UPDATE kendaraan
    SET status_unit='TERSEDIA'
    WHERE id_kendaraan=:NEW.id_kendaraan
      AND status_unit='DISEWA';
  END IF;
END;
/

-- Valid active contract test; ROLLBACK restores both rows and vehicle status.
DECLARE
  v_pelanggan pelanggan.id_pelanggan%TYPE;
  v_kendaraan kendaraan.id_kendaraan%TYPE;
  v_status kendaraan.status_unit%TYPE;
BEGIN
  SELECT id_pelanggan INTO v_pelanggan
  FROM pelanggan WHERE no_ktp='3674010000000001';
  SELECT MIN(k.id_kendaraan) INTO v_kendaraan
  FROM kendaraan k
  WHERE k.status_unit='TERSEDIA'
    AND NOT EXISTS (
      SELECT 1 FROM kontrak_rental kr
      WHERE kr.id_kendaraan=k.id_kendaraan
        AND kr.status_kontrak='AKTIF'
    );

  INSERT INTO kontrak_rental
    (id_pelanggan,id_kendaraan,tanggal_sewa,tanggal_kembali_rencana,
     total_biaya,status_kontrak)
  VALUES
    (v_pelanggan,v_kendaraan,TRUNC(SYSDATE),TRUNC(SYSDATE)+3,
     975000,'AKTIF');

  SELECT status_unit INTO v_status
  FROM kendaraan WHERE id_kendaraan=v_kendaraan;
  IF v_status<>'DISEWA' THEN
    RAISE_APPLICATION_ERROR(-20003,'Status kendaraan tidak tersinkron.');
  END IF;
  DBMS_OUTPUT.PUT_LINE('[TRIGGER] Valid active contract and status sync passed.');
  ROLLBACK;
END;
/

-- Invalid active contract test must raise ORA-20001 for the seeded DISEWA unit.
DECLARE
  v_pelanggan pelanggan.id_pelanggan%TYPE;
  v_kendaraan kendaraan.id_kendaraan%TYPE;
BEGIN
  SELECT id_pelanggan INTO v_pelanggan
  FROM pelanggan WHERE no_ktp='3674010000000001';
  SELECT id_kendaraan INTO v_kendaraan
  FROM kendaraan WHERE no_plat='B 2001 SYN';

  BEGIN
    INSERT INTO kontrak_rental
      (id_pelanggan,id_kendaraan,tanggal_sewa,tanggal_kembali_rencana,
       total_biaya,status_kontrak)
    VALUES
      (v_pelanggan,v_kendaraan,TRUNC(SYSDATE),TRUNC(SYSDATE)+2,
       425000,'AKTIF');
    RAISE_APPLICATION_ERROR(-20003,'Invalid rental unexpectedly succeeded.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE=-20001 THEN
        DBMS_OUTPUT.PUT_LINE('[TRIGGER] ORA-20001 rejected unavailable unit.');
      ELSE
        RAISE;
      END IF;
  END;
  ROLLBACK;
END;
/

-- Explicit-cursor procedure with no-data, custom, and unexpected error handling.
CREATE OR REPLACE PROCEDURE sp_proses_pengembalian_kendaraan(
  p_id_kontrak IN NUMBER
) AS
  e_kontrak_tidak_aktif EXCEPTION;
  CURSOR c_kontrak(cp_id NUMBER) IS
    SELECT id_kontrak,id_kendaraan,status_kontrak
    FROM kontrak_rental
    WHERE id_kontrak=cp_id;
  r_kontrak c_kontrak%ROWTYPE;
BEGIN
  OPEN c_kontrak(p_id_kontrak);
  FETCH c_kontrak INTO r_kontrak;
  IF c_kontrak%NOTFOUND THEN
    CLOSE c_kontrak;
    RAISE NO_DATA_FOUND;
  END IF;
  CLOSE c_kontrak;

  IF r_kontrak.status_kontrak<>'AKTIF' THEN
    RAISE e_kontrak_tidak_aktif;
  END IF;

  UPDATE kontrak_rental
  SET tanggal_kembali_aktual=TRUNC(SYSDATE),
      status_kontrak='SELESAI'
  WHERE id_kontrak=p_id_kontrak;
  DBMS_OUTPUT.PUT_LINE(
    'Pengembalian kontrak '||p_id_kontrak||' diproses.'
  );
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    DBMS_OUTPUT.PUT_LINE('[PROCEDURE] Kontrak tidak ditemukan (NO_DATA_FOUND).');
  WHEN e_kontrak_tidak_aktif THEN
    DBMS_OUTPUT.PUT_LINE('[PROCEDURE] Kontrak ditemukan tetapi tidak AKTIF.');
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE(
      '[PROCEDURE] Unhandled error '||SQLCODE||': '||SQLERRM
    );
    RAISE;
END;
/

DECLARE
  v_id_kontrak kontrak_rental.id_kontrak%TYPE;
BEGIN
  SELECT MIN(id_kontrak) INTO v_id_kontrak
  FROM kontrak_rental WHERE status_kontrak='AKTIF';
  SAVEPOINT procedure_valid_test;
  sp_proses_pengembalian_kendaraan(v_id_kontrak);
  ROLLBACK TO SAVEPOINT procedure_valid_test;

  SELECT MIN(id_kontrak) INTO v_id_kontrak
  FROM kontrak_rental WHERE status_kontrak='SELESAI';
  sp_proses_pengembalian_kendaraan(v_id_kontrak);
  sp_proses_pengembalian_kendaraan(-999999);
END;
/

-- Integrity and session privilege evidence.
SELECT table_name,constraint_name,constraint_type,status,validated
FROM user_constraints
WHERE table_name IN (
  'KATEGORI_MOBIL','KENDARAAN','PELANGGAN','KONTRAK_RENTAL',
  'BENGKEL_SERVIS','RIWAYAT_SERVIS'
)
ORDER BY table_name,constraint_name;

SELECT index_name,table_name,status,uniqueness
FROM user_indexes
WHERE table_name IN ('KONTRAK_RENTAL','RIWAYAT_SERVIS')
ORDER BY table_name,index_name;

SELECT trigger_name,status
FROM user_triggers
WHERE trigger_name IN (
  'TRG_KONTRAK_VALIDASI_SEWA','TRG_KONTRAK_SYNC_KENDARAAN'
)
ORDER BY trigger_name;

SELECT privilege FROM session_privs ORDER BY privilege;
SELECT table_name,privilege,grantee
FROM user_tab_privs
ORDER BY table_name,grantee,privilege;

-- Safe least-privilege demonstration. No account is created, and restricted
-- schemas report unavailable grants rather than aborting deployment.
DECLARE
  v_user_count PLS_INTEGER;
  v_granted BOOLEAN := FALSE;
BEGIN
  SELECT COUNT(*) INTO v_user_count
  FROM all_users WHERE username='AUTORENT_REPORTER';

  IF v_user_count=0 THEN
    DBMS_OUTPUT.PUT_LINE(
      '[PRIVILEGE] Grant/revoke demo skipped; AUTORENT_REPORTER does not exist.'
    );
  ELSE
    BEGIN
      EXECUTE IMMEDIATE
        'GRANT SELECT ON vw_detail_kontrak_rental TO AUTORENT_REPORTER';
      v_granted := TRUE;
      DBMS_OUTPUT.PUT_LINE('[PRIVILEGE] SELECT granted on report view.');
    EXCEPTION
      WHEN OTHERS THEN
        IF SQLCODE IN (-1031,-1917,-942) THEN
          DBMS_OUTPUT.PUT_LINE(
            '[PRIVILEGE] GRANT unavailable in this schema: '||SQLERRM
          );
        ELSE
          RAISE;
        END IF;
    END;

    IF v_granted THEN
      BEGIN
        EXECUTE IMMEDIATE
          'REVOKE SELECT ON vw_detail_kontrak_rental FROM AUTORENT_REPORTER';
        DBMS_OUTPUT.PUT_LINE('[PRIVILEGE] Temporary SELECT grant revoked.');
      EXCEPTION
        WHEN OTHERS THEN
          IF SQLCODE IN (-1031,-1917,-1927,-942) THEN
            DBMS_OUTPUT.PUT_LINE(
              '[PRIVILEGE] REVOKE unavailable in this schema: '||SQLERRM
            );
          ELSE
            RAISE;
          END IF;
      END;
    END IF;
  END IF;
END;
/

PROMPT D07 optimization, PL/SQL, security, and integrity completed.
