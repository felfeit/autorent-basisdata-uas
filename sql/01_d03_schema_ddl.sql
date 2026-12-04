-- D03 - AutoRent Oracle AI Database 26ai schema
-- Purpose: Create the six normalized tables and named integrity constraints.
-- Execution order: 2 of 8; run after 00_clean_sql_reset.sql.

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;

CREATE TABLE kategori_mobil (
  id_kategori NUMBER
    GENERATED ALWAYS AS IDENTITY
    CONSTRAINT pk_kategori_mobil PRIMARY KEY,
  nama_kategori VARCHAR2(50) NOT NULL,
  tarif_harian NUMBER(12,2) NOT NULL,
  deskripsi VARCHAR2(255) NOT NULL,
  CONSTRAINT uq_kategori_nama UNIQUE (nama_kategori),
  CONSTRAINT chk_kategori_tarif_positif CHECK (tarif_harian > 0)
);

CREATE TABLE kendaraan (
  id_kendaraan NUMBER
    GENERATED ALWAYS AS IDENTITY
    CONSTRAINT pk_kendaraan PRIMARY KEY,
  id_kategori NUMBER NOT NULL,
  no_plat VARCHAR2(20) NOT NULL,
  merk VARCHAR2(50) NOT NULL,
  model VARCHAR2(50) NOT NULL,
  tahun_produksi NUMBER(4) NOT NULL,
  kilometer NUMBER(10) DEFAULT 0 NOT NULL,
  status_unit VARCHAR2(10) DEFAULT 'TERSEDIA' NOT NULL,
  CONSTRAINT fk_kendaraan_kategori FOREIGN KEY (id_kategori)
    REFERENCES kategori_mobil(id_kategori),
  CONSTRAINT uq_kendaraan_no_plat UNIQUE (no_plat),
  CONSTRAINT chk_kendaraan_tahun_produksi
    CHECK (tahun_produksi BETWEEN 1950 AND 2026),
  CONSTRAINT chk_kendaraan_kilometer CHECK (kilometer >= 0),
  CONSTRAINT chk_kendaraan_status_unit
    CHECK (status_unit IN ('TERSEDIA', 'DISEWA', 'SERVIS'))
);

CREATE TABLE pelanggan (
  id_pelanggan NUMBER
    GENERATED ALWAYS AS IDENTITY
    CONSTRAINT pk_pelanggan PRIMARY KEY,
  no_ktp VARCHAR2(20) NOT NULL,
  nama_pelanggan VARCHAR2(100) NOT NULL,
  email VARCHAR2(150) NOT NULL,
  no_telepon VARCHAR2(20) NOT NULL,
  alamat VARCHAR2(255) NOT NULL,
  CONSTRAINT uq_pelanggan_no_ktp UNIQUE (no_ktp),
  CONSTRAINT uq_pelanggan_email UNIQUE (email)
);

CREATE TABLE bengkel_servis (
  id_bengkel NUMBER
    GENERATED ALWAYS AS IDENTITY
    CONSTRAINT pk_bengkel_servis PRIMARY KEY,
  kode_bengkel VARCHAR2(20) NOT NULL,
  nama_bengkel VARCHAR2(100) NOT NULL,
  alamat_bengkel VARCHAR2(255) NOT NULL,
  no_telepon VARCHAR2(20) NOT NULL,
  spesialisasi VARCHAR2(100) NOT NULL,
  CONSTRAINT uq_bengkel_kode UNIQUE (kode_bengkel),
  CONSTRAINT uq_bengkel_no_telepon UNIQUE (no_telepon)
);

CREATE TABLE kontrak_rental (
  id_kontrak NUMBER
    GENERATED ALWAYS AS IDENTITY
    CONSTRAINT pk_kontrak_rental PRIMARY KEY,
  id_pelanggan NUMBER NOT NULL,
  id_kendaraan NUMBER NOT NULL,
  tanggal_sewa DATE NOT NULL,
  tanggal_kembali_rencana DATE NOT NULL,
  tanggal_kembali_aktual DATE,
  total_biaya NUMBER(12,2) DEFAULT 0 NOT NULL,
  status_kontrak VARCHAR2(10) DEFAULT 'AKTIF' NOT NULL,
  CONSTRAINT fk_kontrak_pelanggan FOREIGN KEY (id_pelanggan)
    REFERENCES pelanggan(id_pelanggan),
  CONSTRAINT fk_kontrak_kendaraan FOREIGN KEY (id_kendaraan)
    REFERENCES kendaraan(id_kendaraan),
  CONSTRAINT chk_kontrak_tanggal_kembali
    CHECK (tanggal_kembali_rencana >= tanggal_sewa),
  CONSTRAINT chk_kontrak_tanggal_aktual
    CHECK (
      (tanggal_kembali_aktual IS NULL OR tanggal_kembali_aktual >= tanggal_sewa)
      AND (status_kontrak <> 'SELESAI' OR tanggal_kembali_aktual IS NOT NULL)
    ),
  CONSTRAINT chk_kontrak_total_biaya CHECK (total_biaya >= 0),
  CONSTRAINT chk_kontrak_status
    CHECK (status_kontrak IN ('AKTIF', 'SELESAI', 'BATAL'))
);

CREATE TABLE riwayat_servis (
  id_servis NUMBER
    GENERATED ALWAYS AS IDENTITY
    CONSTRAINT pk_riwayat_servis PRIMARY KEY,
  id_kendaraan NUMBER NOT NULL,
  id_bengkel NUMBER NOT NULL,
  tanggal_servis DATE NOT NULL,
  jenis_servis VARCHAR2(100) NOT NULL,
  biaya_servis NUMBER(12,2) DEFAULT 0 NOT NULL,
  kilometer_saat_servis NUMBER(10) NOT NULL,
  keterangan VARCHAR2(255),
  CONSTRAINT fk_servis_kendaraan FOREIGN KEY (id_kendaraan)
    REFERENCES kendaraan(id_kendaraan),
  CONSTRAINT fk_servis_bengkel FOREIGN KEY (id_bengkel)
    REFERENCES bengkel_servis(id_bengkel),
  CONSTRAINT chk_servis_biaya CHECK (biaya_servis >= 0),
  CONSTRAINT chk_servis_kilometer CHECK (kilometer_saat_servis >= 0)
);

COMMENT ON TABLE kategori_mobil IS 'Vehicle categories and daily rental rates';
COMMENT ON TABLE kendaraan IS 'Rental vehicle units';
COMMENT ON TABLE pelanggan IS 'Synthetic rental customer profiles';
COMMENT ON TABLE bengkel_servis IS 'Synthetic partner automotive workshops';
COMMENT ON TABLE kontrak_rental IS 'Vehicle rental contracts';
COMMENT ON TABLE riwayat_servis IS 'Vehicle maintenance and repair history';

PROMPT D03 schema created successfully.
