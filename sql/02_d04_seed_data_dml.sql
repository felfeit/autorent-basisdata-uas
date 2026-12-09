-- D04 - Synthetic AutoRent seed data and DML demonstration
-- Purpose: Populate all six tables and demonstrate INSERT, UPDATE, and DELETE.
-- Execution order: 3 of 8; run after 01_d03_schema_ddl.sql.
-- Contributor: Clive Richard - 2025071036

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;

INSERT INTO kategori_mobil (nama_kategori, tarif_harian, deskripsi)
VALUES ('City Car', 325000, 'Ekonomis untuk perjalanan dalam kota');
INSERT INTO kategori_mobil (nama_kategori, tarif_harian, deskripsi)
VALUES ('Sedan', 425000, 'Nyaman untuk perjalanan bisnis');
INSERT INTO kategori_mobil (nama_kategori, tarif_harian, deskripsi)
VALUES ('MPV', 550000, 'Keluarga atau perjalanan berkelompok');
INSERT INTO kategori_mobil (nama_kategori, tarif_harian, deskripsi)
VALUES ('SUV', 700000, 'Armada untuk rute bervariasi');
INSERT INTO kategori_mobil (nama_kategori, tarif_harian, deskripsi)
VALUES ('Luxury', 1200000, 'Kategori premium untuk kebutuhan khusus');

INSERT INTO kendaraan
  (id_kategori,no_plat,merk,model,tahun_produksi,kilometer,status_unit)
SELECT id_kategori,'B 1001 SYN','Toyota','Agya',2023,24500,'TERSEDIA'
FROM kategori_mobil WHERE nama_kategori='City Car';
INSERT INTO kendaraan
  (id_kategori,no_plat,merk,model,tahun_produksi,kilometer,status_unit)
SELECT id_kategori,'B 1002 SYN','Honda','Brio',2024,18200,'TERSEDIA'
FROM kategori_mobil WHERE nama_kategori='City Car';
INSERT INTO kendaraan
  (id_kategori,no_plat,merk,model,tahun_produksi,kilometer,status_unit)
SELECT id_kategori,'B 2001 SYN','Toyota','Camry',2022,46000,'DISEWA'
FROM kategori_mobil WHERE nama_kategori='Sedan';
INSERT INTO kendaraan
  (id_kategori,no_plat,merk,model,tahun_produksi,kilometer,status_unit)
SELECT id_kategori,'B 3001 SYN','Toyota','Innova',2023,39000,'TERSEDIA'
FROM kategori_mobil WHERE nama_kategori='MPV';
INSERT INTO kendaraan
  (id_kategori,no_plat,merk,model,tahun_produksi,kilometer,status_unit)
SELECT id_kategori,'B 3002 SYN','Honda','BR-V',2024,22500,'DISEWA'
FROM kategori_mobil WHERE nama_kategori='MPV';
INSERT INTO kendaraan
  (id_kategori,no_plat,merk,model,tahun_produksi,kilometer,status_unit)
SELECT id_kategori,'B 3003 SYN','Suzuki','XL7',2022,52000,'SERVIS'
FROM kategori_mobil WHERE nama_kategori='MPV';
INSERT INTO kendaraan
  (id_kategori,no_plat,merk,model,tahun_produksi,kilometer,status_unit)
SELECT id_kategori,'B 4001 SYN','Toyota','Fortuner',2023,33500,'TERSEDIA'
FROM kategori_mobil WHERE nama_kategori='SUV';
INSERT INTO kendaraan
  (id_kategori,no_plat,merk,model,tahun_produksi,kilometer,status_unit)
SELECT id_kategori,'B 4002 SYN','Honda','CR-V',2024,19800,'TERSEDIA'
FROM kategori_mobil WHERE nama_kategori='SUV';
INSERT INTO kendaraan
  (id_kategori,no_plat,merk,model,tahun_produksi,kilometer,status_unit)
SELECT id_kategori,'B 4003 SYN','Hyundai','Santa Fe',2022,61000,'SERVIS'
FROM kategori_mobil WHERE nama_kategori='SUV';
INSERT INTO kendaraan
  (id_kategori,no_plat,merk,model,tahun_produksi,kilometer,status_unit)
SELECT id_kategori,'B 5001 SYN','Mercedes-Benz','E-Class',2024,15000,'TERSEDIA'
FROM kategori_mobil WHERE nama_kategori='Luxury';

INSERT INTO pelanggan (no_ktp,nama_pelanggan,email,no_telepon,alamat)
VALUES ('3674010000000001','Aulia Pratama','aulia.pratama@example.test','080000001001','Jl. Sintetis Utara 10, Tangerang Selatan');
INSERT INTO pelanggan (no_ktp,nama_pelanggan,email,no_telepon,alamat)
VALUES ('3674010000000002','Dimas Nugraha','dimas.nugraha@example.test','080000001002','Jl. Sintetis Barat 21, Jakarta');
INSERT INTO pelanggan (no_ktp,nama_pelanggan,email,no_telepon,alamat)
VALUES ('3674010000000003','Nadia Kusuma','nadia.kusuma@example.test','080000001003','Jl. Sintetis Timur 32, Bogor');
INSERT INTO pelanggan (no_ktp,nama_pelanggan,email,no_telepon,alamat)
VALUES ('3674010000000004','Raka Setiawan','raka.setiawan@example.test','080000001004','Jl. Sintetis Selatan 44, Depok');
INSERT INTO pelanggan (no_ktp,nama_pelanggan,email,no_telepon,alamat)
VALUES ('3674010000000005','Salsa Maheswari','salsa.maheswari@example.test','080000001005','Jl. Sintetis Hijau 55, Tangerang');
INSERT INTO pelanggan (no_ktp,nama_pelanggan,email,no_telepon,alamat)
VALUES ('3674010000000006','Bagas Wijaya','bagas.wijaya@example.test','080000001006','Jl. Sintetis Biru 66, Bekasi');
INSERT INTO pelanggan (no_ktp,nama_pelanggan,email,no_telepon,alamat)
VALUES ('3674010000000007','Intan Larasati','intan.larasati@example.test','080000001007','Jl. Sintetis Merdeka 77, Jakarta Selatan');

INSERT INTO bengkel_servis
  (kode_bengkel,nama_bengkel,alamat_bengkel,no_telepon,spesialisasi)
VALUES ('BGK-001','Bengkel Mitra Utama','Jl. Sintetis Bengkel 1, Jakarta','080000002001','General Repair');
INSERT INTO bengkel_servis
  (kode_bengkel,nama_bengkel,alamat_bengkel,no_telepon,spesialisasi)
VALUES ('BGK-002','Sinar Karya Auto','Jl. Sintetis Bengkel 2, Tangerang Selatan','080000002002','Engine and Transmission');
INSERT INTO bengkel_servis
  (kode_bengkel,nama_bengkel,alamat_bengkel,no_telepon,spesialisasi)
VALUES ('BGK-003','Prima Karet Motor','Jl. Sintetis Bengkel 3, Depok','080000002003','Tire and Suspension');
INSERT INTO bengkel_servis
  (kode_bengkel,nama_bengkel,alamat_bengkel,no_telepon,spesialisasi)
VALUES ('BGK-004','Sentra Listrik Mobil','Jl. Sintetis Bengkel 4, Bekasi','080000002004','Electrical');

DECLARE
  v_pelanggan NUMBER;
  v_kendaraan NUMBER;
  v_no_ktp VARCHAR2(20);
  v_no_plat VARCHAR2(20);
  v_status VARCHAR2(10);
BEGIN
  FOR i IN 1..12 LOOP
    v_no_ktp := CASE MOD(i - 1, 7)
      WHEN 0 THEN '3674010000000001'
      WHEN 1 THEN '3674010000000002'
      WHEN 2 THEN '3674010000000003'
      WHEN 3 THEN '3674010000000004'
      WHEN 4 THEN '3674010000000005'
      WHEN 5 THEN '3674010000000006'
      ELSE '3674010000000007'
    END;
    SELECT id_pelanggan INTO v_pelanggan
    FROM pelanggan WHERE no_ktp = v_no_ktp;

    IF i = 1 THEN
      v_no_plat := 'B 2001 SYN';
      v_status := 'AKTIF';
    ELSIF i = 2 THEN
      v_no_plat := 'B 3002 SYN';
      v_status := 'AKTIF';
    ELSE
      v_no_plat := CASE MOD(i - 3, 8)
        WHEN 0 THEN 'B 1001 SYN'
        WHEN 1 THEN 'B 1002 SYN'
        WHEN 2 THEN 'B 3001 SYN'
        WHEN 3 THEN 'B 4001 SYN'
        WHEN 4 THEN 'B 4002 SYN'
        WHEN 5 THEN 'B 4003 SYN'
        WHEN 6 THEN 'B 5001 SYN'
        ELSE 'B 3003 SYN'
      END;
      v_status := CASE MOD(i, 3)
        WHEN 0 THEN 'SELESAI'
        WHEN 1 THEN 'BATAL'
        ELSE 'SELESAI'
      END;
    END IF;

    SELECT id_kendaraan INTO v_kendaraan
    FROM kendaraan WHERE no_plat = v_no_plat;
    INSERT INTO kontrak_rental
      (id_pelanggan,id_kendaraan,tanggal_sewa,tanggal_kembali_rencana,
       tanggal_kembali_aktual,total_biaya,status_kontrak)
    VALUES
      (v_pelanggan,v_kendaraan,DATE '2026-10-01' + (i - 1) * 5,
       DATE '2026-10-03' + (i - 1) * 5,
       CASE WHEN v_status = 'SELESAI'
         THEN DATE '2026-10-04' + (i - 1) * 5 END,
       CASE WHEN v_status = 'SELESAI' THEN 650000 ELSE 0 END,
       v_status);
  END LOOP;
END;
/

INSERT INTO riwayat_servis
  (id_kendaraan,id_bengkel,tanggal_servis,jenis_servis,biaya_servis,kilometer_saat_servis,keterangan)
SELECT k.id_kendaraan,b.id_bengkel,DATE '2026-09-02','Ganti oli dan tune-up',850000,24000,'Perawatan sintetis berkala'
FROM kendaraan k CROSS JOIN bengkel_servis b
WHERE k.no_plat='B 1001 SYN' AND b.kode_bengkel='BGK-001';
INSERT INTO riwayat_servis
  (id_kendaraan,id_bengkel,tanggal_servis,jenis_servis,biaya_servis,kilometer_saat_servis,keterangan)
SELECT k.id_kendaraan,b.id_bengkel,DATE '2026-09-15','Pemeriksaan mesin',1450000,45500,'Pemeriksaan sintetis mesin'
FROM kendaraan k CROSS JOIN bengkel_servis b
WHERE k.no_plat='B 2001 SYN' AND b.kode_bengkel='BGK-002';
INSERT INTO riwayat_servis
  (id_kendaraan,id_bengkel,tanggal_servis,jenis_servis,biaya_servis,kilometer_saat_servis,keterangan)
SELECT k.id_kendaraan,b.id_bengkel,DATE '2026-09-18','Ganti ban dan spooring',2100000,51500,'Servis sintetis ban'
FROM kendaraan k CROSS JOIN bengkel_servis b
WHERE k.no_plat='B 3003 SYN' AND b.kode_bengkel='BGK-003';
INSERT INTO riwayat_servis
  (id_kendaraan,id_bengkel,tanggal_servis,jenis_servis,biaya_servis,kilometer_saat_servis,keterangan)
SELECT k.id_kendaraan,b.id_bengkel,DATE '2026-09-20','Perbaikan sistem kelistrikan',975000,60500,'Perbaikan sintetis kelistrikan'
FROM kendaraan k CROSS JOIN bengkel_servis b
WHERE k.no_plat='B 4003 SYN' AND b.kode_bengkel='BGK-004';
INSERT INTO riwayat_servis
  (id_kendaraan,id_bengkel,tanggal_servis,jenis_servis,biaya_servis,kilometer_saat_servis,keterangan)
SELECT k.id_kendaraan,b.id_bengkel,DATE '2026-10-01','Servis rem dan suspensi',1250000,33000,'Servis sintetis rem'
FROM kendaraan k CROSS JOIN bengkel_servis b
WHERE k.no_plat='B 4001 SYN' AND b.kode_bengkel='BGK-003';
INSERT INTO riwayat_servis
  (id_kendaraan,id_bengkel,tanggal_servis,jenis_servis,biaya_servis,kilometer_saat_servis,keterangan)
SELECT k.id_kendaraan,b.id_bengkel,DATE '2026-10-10','Ganti aki dan pengecekan',650000,14700,'Servis sintetis aki'
FROM kendaraan k CROSS JOIN bengkel_servis b
WHERE k.no_plat='B 5001 SYN' AND b.kode_bengkel='BGK-004';
INSERT INTO riwayat_servis
  (id_kendaraan,id_bengkel,tanggal_servis,jenis_servis,biaya_servis,kilometer_saat_servis,keterangan)
SELECT k.id_kendaraan,b.id_bengkel,DATE '2026-10-12','Servis berkala MPV',900000,22000,'Perawatan sintetis MPV'
FROM kendaraan k CROSS JOIN bengkel_servis b
WHERE k.no_plat='B 3002 SYN' AND b.kode_bengkel='BGK-001';
INSERT INTO riwayat_servis
  (id_kendaraan,id_bengkel,tanggal_servis,jenis_servis,biaya_servis,kilometer_saat_servis,keterangan)
SELECT k.id_kendaraan,b.id_bengkel,DATE '2026-10-15','Pemeriksaan pendingin dan filter',780000,18000,'Penggantian filter sintetis'
FROM kendaraan k CROSS JOIN bengkel_servis b
WHERE k.no_plat='B 1002 SYN' AND b.kode_bengkel='BGK-001';

SELECT * FROM riwayat_servis;

PROMPT Before temporary INSERT
SELECT COUNT(*) AS pelanggan_before FROM pelanggan;
INSERT INTO pelanggan (no_ktp,nama_pelanggan,email,no_telepon,alamat)
VALUES ('3674010000000999','Pelanggan Uji Sementara','sementara.999@example.test','080000009999','Alamat sintetis sementara');
SELECT COUNT(*) AS pelanggan_after_insert FROM pelanggan;

PROMPT Before temporary UPDATE
SELECT no_plat,kilometer FROM kendaraan WHERE no_plat='B 1001 SYN';
UPDATE kendaraan SET kilometer=kilometer+100 WHERE no_plat='B 1001 SYN';
SELECT no_plat,kilometer FROM kendaraan WHERE no_plat='B 1001 SYN';
UPDATE kendaraan SET kilometer=kilometer-100 WHERE no_plat='B 1001 SYN';
SELECT no_plat,kilometer AS kilometer_restored FROM kendaraan WHERE no_plat='B 1001 SYN';

PROMPT Before temporary DELETE
SELECT COUNT(*) AS temporary_customer_before_delete
FROM pelanggan WHERE no_ktp='3674010000000999';
DELETE FROM pelanggan WHERE no_ktp='3674010000000999';
SELECT COUNT(*) AS temporary_customer_after_delete
FROM pelanggan WHERE no_ktp='3674010000000999';

COMMIT;
PROMPT D04 synthetic seed data loaded; temporary DML changes were reverted.
