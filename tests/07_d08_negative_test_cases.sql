-- D08 - AutoRent positive, negative, and recovery test cases
-- Purpose: Verify BR constraints, trigger behavior, view restrictions, and rollback.
-- Execution order: 8 of 8; run after tests/06_d08_smoke_test.sql.

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;

DECLARE
  v_pelanggan pelanggan.id_pelanggan%TYPE;
  v_kendaraan kendaraan.id_kendaraan%TYPE;
  v_kategori kategori_mobil.id_kategori%TYPE;
  v_kontrak kontrak_rental.id_kontrak%TYPE;
  v_status kendaraan.status_unit%TYPE;
  v_before PLS_INTEGER;
  v_after PLS_INTEGER;

  PROCEDURE report(p_case IN VARCHAR2,p_pass IN BOOLEAN,p_detail IN VARCHAR2) IS
  BEGIN
    IF p_pass THEN
      DBMS_OUTPUT.PUT_LINE('[PASS] '||p_case||' - '||p_detail);
    ELSE
      DBMS_OUTPUT.PUT_LINE('[FAIL] '||p_case||' - '||p_detail);
    END IF;
  END report;
BEGIN
  -- TC-01: Positive rental creation updates the unit status; rollback restores baseline.
  SAVEPOINT tc01_start;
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
  BEGIN
    INSERT INTO kontrak_rental
      (id_pelanggan,id_kendaraan,tanggal_sewa,tanggal_kembali_rencana,
       total_biaya,status_kontrak)
    VALUES
      (v_pelanggan,v_kendaraan,TRUNC(SYSDATE),TRUNC(SYSDATE)+2,
       650000,'AKTIF')
    RETURNING id_kontrak INTO v_kontrak;
    SELECT status_unit INTO v_status FROM kendaraan
    WHERE id_kendaraan=v_kendaraan;
    report('TC-01',v_status='DISEWA',
      'valid active rental created; resulting status='||v_status);
  EXCEPTION
    WHEN OTHERS THEN
      report('TC-01',FALSE,'unexpected error '||SQLERRM);
  END;
  ROLLBACK TO SAVEPOINT tc01_start;

  -- TC-02: ORA-00001 duplicate plate.
  SAVEPOINT tc02_start;
  BEGIN
    SELECT id_kategori INTO v_kategori
    FROM kategori_mobil WHERE nama_kategori='City Car';
    INSERT INTO kendaraan
      (id_kategori,no_plat,merk,model,tahun_produksi,kilometer,status_unit)
    VALUES
      (v_kategori,'B 1001 SYN','Honda','Duplikat',2024,0,'TERSEDIA');
    report('TC-02',FALSE,'duplicate no_plat unexpectedly accepted');
  EXCEPTION
    WHEN OTHERS THEN
      report('TC-02',SQLCODE=-1,'expected ORA-00001; actual '||SQLERRM);
  END;
  ROLLBACK TO SAVEPOINT tc02_start;

  -- TC-03: ORA-02290 check constraint.
  SAVEPOINT tc03_start;
  BEGIN
    UPDATE kendaraan SET status_unit='INVALID'
    WHERE no_plat='B 1001 SYN';
    report('TC-03',FALSE,'invalid status unexpectedly accepted');
  EXCEPTION
    WHEN OTHERS THEN
      report('TC-03',SQLCODE=-2290,'expected ORA-02290; actual '||SQLERRM);
  END;
  ROLLBACK TO SAVEPOINT tc03_start;

  -- TC-04: ORA-01400 not-null constraint.
  SAVEPOINT tc04_start;
  BEGIN
    SELECT id_kategori INTO v_kategori
    FROM kategori_mobil WHERE nama_kategori='City Car';
    INSERT INTO kendaraan
      (id_kategori,no_plat,merk,model,tahun_produksi,kilometer,status_unit)
    VALUES (v_kategori,NULL,'Honda','Tanpa Plat',2024,0,'TERSEDIA');
    report('TC-04',FALSE,'NULL no_plat unexpectedly accepted');
  EXCEPTION
    WHEN OTHERS THEN
      report('TC-04',SQLCODE=-1400,'expected ORA-01400; actual '||SQLERRM);
  END;
  ROLLBACK TO SAVEPOINT tc04_start;

  -- TC-05: ORA-02291 foreign key parent missing.
  SAVEPOINT tc05_start;
  BEGIN
    SELECT id_pelanggan INTO v_pelanggan
    FROM pelanggan WHERE no_ktp='3674010000000001';
    INSERT INTO kontrak_rental
      (id_pelanggan,id_kendaraan,tanggal_sewa,tanggal_kembali_rencana,
       status_kontrak)
    VALUES
      (v_pelanggan,-999999,TRUNC(SYSDATE),TRUNC(SYSDATE)+1,'BATAL');
    report('TC-05',FALSE,'invalid foreign key unexpectedly accepted');
  EXCEPTION
    WHEN OTHERS THEN
      report('TC-05',SQLCODE=-2291,'expected ORA-02291; actual '||SQLERRM);
  END;
  ROLLBACK TO SAVEPOINT tc05_start;

  -- TC-06: ORA-20001 active rental rejected for a DISEWA vehicle.
  SAVEPOINT tc06_start;
  BEGIN
    SELECT id_pelanggan INTO v_pelanggan
    FROM pelanggan WHERE no_ktp='3674010000000001';
    SELECT id_kendaraan INTO v_kendaraan
    FROM kendaraan WHERE no_plat='B 2001 SYN';
    INSERT INTO kontrak_rental
      (id_pelanggan,id_kendaraan,tanggal_sewa,tanggal_kembali_rencana,
       status_kontrak)
    VALUES
      (v_pelanggan,v_kendaraan,TRUNC(SYSDATE),TRUNC(SYSDATE)+2,'AKTIF');
    report('TC-06',FALSE,'rental of DISEWA vehicle unexpectedly accepted');
  EXCEPTION
    WHEN OTHERS THEN
      report('TC-06',SQLCODE=-20001,'expected ORA-20001; actual '||SQLERRM);
  END;
  ROLLBACK TO SAVEPOINT tc06_start;

  -- TC-07: ORA-01402 WITH CHECK OPTION.
  SAVEPOINT tc07_start;
  BEGIN
    UPDATE vw_kendaraan_tersedia_check
    SET status_unit='SERVIS'
    WHERE no_plat='B 1001 SYN';
    report('TC-07',FALSE,'check-option violation unexpectedly accepted');
  EXCEPTION
    WHEN OTHERS THEN
      report('TC-07',SQLCODE=-1402,'expected ORA-01402; actual '||SQLERRM);
  END;
  ROLLBACK TO SAVEPOINT tc07_start;

  -- TC-08: ORA-42399 WITH READ ONLY.
  SAVEPOINT tc08_start;
  BEGIN
    UPDATE vw_laporan_servis_readonly SET biaya_servis=0 WHERE ROWNUM=1;
    report('TC-08',FALSE,'read-only view unexpectedly accepted DML');
  EXCEPTION
    WHEN OTHERS THEN
      report('TC-08',SQLCODE=-42399,'expected ORA-42399; actual '||SQLERRM);
  END;
  ROLLBACK TO SAVEPOINT tc08_start;

  -- TC-09: Procedure handles NO_DATA_FOUND for an unknown contract.
  SAVEPOINT tc09_start;
  BEGIN
    sp_proses_pengembalian_kendaraan(-999999);
    report('TC-09',TRUE,'procedure handled missing contract input');
  EXCEPTION
    WHEN OTHERS THEN
      report('TC-09',FALSE,'procedure leaked exception '||SQLERRM);
  END;
  ROLLBACK TO SAVEPOINT tc09_start;

  -- TC-10: Full ROLLBACK recovery leaves contract row count unchanged.
  BEGIN
    SELECT COUNT(*) INTO v_before FROM kontrak_rental;
    SAVEPOINT tc10_start;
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
       status_kontrak)
    VALUES
      (v_pelanggan,v_kendaraan,TRUNC(SYSDATE),TRUNC(SYSDATE)+1,'AKTIF');
    SELECT COUNT(*) INTO v_after FROM kontrak_rental;
    ROLLBACK;
    SELECT COUNT(*) INTO v_after FROM kontrak_rental;
    report('TC-10',v_after=v_before,
      'full ROLLBACK restored contract count from '||v_before||' to '||v_after);
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      report('TC-10',FALSE,'rollback recovery failed: '||SQLERRM);
  END;

  -- TC-11: BR-08 requires an actual return date on a completed contract.
  SAVEPOINT tc11_start;
  BEGIN
    SELECT id_pelanggan INTO v_pelanggan
    FROM pelanggan WHERE no_ktp='3674010000000001';
    SELECT id_kendaraan INTO v_kendaraan
    FROM kendaraan WHERE no_plat='B 1001 SYN';
    INSERT INTO kontrak_rental
      (id_pelanggan,id_kendaraan,tanggal_sewa,tanggal_kembali_rencana,
       status_kontrak)
    VALUES
      (v_pelanggan,v_kendaraan,DATE '2026-11-01',DATE '2026-11-02','SELESAI');
    report('TC-11',FALSE,'completed contract without actual return was accepted');
  EXCEPTION
    WHEN OTHERS THEN
      report('TC-11',SQLCODE=-2290,'expected ORA-02290; actual '||SQLERRM);
  END;
  ROLLBACK TO SAVEPOINT tc11_start;

  -- TC-12: ORA-02292 deleting a customer referenced by a contract.
  SAVEPOINT tc12_start;
  BEGIN
    SELECT id_pelanggan INTO v_pelanggan
    FROM pelanggan
    WHERE no_ktp='3674010000000001';
    DELETE FROM pelanggan WHERE id_pelanggan=v_pelanggan;
    report('TC-12',FALSE,'referenced customer unexpectedly deleted');
  EXCEPTION
    WHEN OTHERS THEN
      report('TC-12',SQLCODE=-2292,'expected ORA-02292; actual '||SQLERRM);
  END;
  ROLLBACK TO SAVEPOINT tc12_start;
END;
/

PROMPT D08 negative and recovery tests completed.