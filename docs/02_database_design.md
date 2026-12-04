# 02. Database Design (D02)

## Document Control and Design Approach

| Item             | Information                      |
| :--------------- | :------------------------------- |
| Document Title   | D02 - Database Design - AutoRent |
| Deliverable Code | D02                              |

Konvensi rancangan yang digunakan adalah:

- Nama tabel dan kolom menggunakan `snake_case`.
- Primary key menggunakan kolom `id_*`, misalnya `id_kendaraan`.
- Surrogate primary key diberi nama `pk_*`.
- Foreign key diberi nama `fk_*`.
- Unique constraint diberi nama `uq_*`.
- Check constraint diberi nama `chk_*`.
- Setiap tabel merepresentasikan satu entitas atau satu transaksi yang jelas.

## Conceptual Data Model

Database AutoRent memiliki enam entitas:

| Parent Entity    | Relationship      | Child Entity     | Cardinality |
| :--------------- | :---------------- | :--------------- | :---------- |
| `kategori_mobil` | mengelompokkan    | `kendaraan`      | 1:N         |
| `pelanggan`      | membuat           | `kontrak_rental` | 1:N         |
| `kendaraan`      | disewakan melalui | `kontrak_rental` | 1:N         |
| `kendaraan`      | menerima          | `riwayat_servis` | 1:N         |
| `bengkel_servis` | menangani         | `riwayat_servis` | 1:N         |

```mermaid
erDiagram
    kategori_mobil ||--o{ kendaraan : categorizes
    pelanggan ||--o{ kontrak_rental : creates
    kendaraan ||--o{ kontrak_rental : is_rented_in
    kendaraan ||--o{ riwayat_servis : receives
    bengkel_servis ||--o{ riwayat_servis : handles
```

Konseptual ERD: [erd_conceptual_autorent.png](../images/diagrams/erd_conceptual_autorent.png)

## Logical Data Model and Relational Schema

```mermaid
erDiagram
    kategori_mobil {
        NUMBER id_kategori PK
        VARCHAR2 nama_kategori UK
        NUMBER tarif_harian
        VARCHAR2 deskripsi
    }
    kendaraan {
        NUMBER id_kendaraan PK
        NUMBER id_kategori FK
        VARCHAR2 no_plat UK
        VARCHAR2 merk
        VARCHAR2 model
        NUMBER tahun_produksi
        NUMBER kilometer
        VARCHAR2 status_unit
    }
    pelanggan {
        NUMBER id_pelanggan PK
        VARCHAR2 no_ktp UK
        VARCHAR2 nama_pelanggan
        VARCHAR2 email UK
        VARCHAR2 no_telepon
        VARCHAR2 alamat
    }
    kontrak_rental {
        NUMBER id_kontrak PK
        NUMBER id_pelanggan FK
        NUMBER id_kendaraan FK
        DATE tanggal_sewa
        DATE tanggal_kembali_rencana
        DATE tanggal_kembali_aktual
        NUMBER total_biaya
        VARCHAR2 status_kontrak
    }
    bengkel_servis {
        NUMBER id_bengkel PK
        VARCHAR2 kode_bengkel UK
        VARCHAR2 nama_bengkel
        VARCHAR2 alamat_bengkel
        VARCHAR2 no_telepon UK
        VARCHAR2 spesialisasi
    }
    riwayat_servis {
        NUMBER id_servis PK
        NUMBER id_kendaraan FK
        NUMBER id_bengkel FK
        DATE tanggal_servis
        VARCHAR2 jenis_servis
        NUMBER biaya_servis
        NUMBER kilometer_saat_servis
        VARCHAR2 keterangan
    }

    kategori_mobil ||--o{ kendaraan : id_kategori
    pelanggan ||--o{ kontrak_rental : id_pelanggan
    kendaraan ||--o{ kontrak_rental : id_kendaraan
    kendaraan ||--o{ riwayat_servis : id_kendaraan
    bengkel_servis ||--o{ riwayat_servis : id_bengkel
```

Logical ERD: [erd_logical_autorent.png](../images/diagrams/erd_logical_autorent.png)  
DBML source: [schema_autorent.dbml](../images/diagrams/schema_autorent.dbml)

### Relational Schema Notation

- `kategori_mobil(id_kategori, nama_kategori, tarif_harian, deskripsi)`
- `kendaraan(id_kendaraan, id_kategori, no_plat, merk, model, tahun_produksi, kilometer, status_unit)`
- `pelanggan(id_pelanggan, no_ktp, nama_pelanggan, email, no_telepon, alamat)`
- `kontrak_rental(id_kontrak, id_pelanggan, id_kendaraan, tanggal_sewa, tanggal_kembali_rencana, tanggal_kembali_aktual, total_biaya, status_kontrak)`
- `bengkel_servis(id_bengkel, kode_bengkel, nama_bengkel, alamat_bengkel, no_telepon, spesialisasi)`
- `riwayat_servis(id_servis, id_kendaraan, id_bengkel, tanggal_servis, jenis_servis, biaya_servis, kilometer_saat_servis, keterangan)`

## Normalization Process

### UNF

Contoh data belum ternormalisasi dapat memuat banyak kontrak atau banyak layanan dalam satu record kendaraan:

`kendaraan(no_plat, merk, kontrak: [tanggal_sewa, pelanggan, biaya], servis: [tanggal, bengkel, biaya])`

Atribut berulang ini tidak dapat digunakan sebagai satu kolom yang konsisten dalam relasi.

### UNF to 1NF

Setiap atribut dibuat atomik dan setiap daftar dipindahkan menjadi satu baris pada tabel turunan:

- `kontrak_rental` menyimpan satu kontrak per baris.
- `riwayat_servis` menyimpan satu pekerjaan per baris.
- Tanggal, status, biaya, dan kilometer disimpan sebagai nilai tunggal.

Dengan satu nilai pada setiap sel dan satu primary key pada setiap tabel, rancangan memenuhi 1NF.

### 1NF to 2NF

Masing-masing tabel memiliki satu surrogate primary key sehingga setiap atribut non-key sepenuhnya bergantung pada kunci utamanya:

- `id_kontrak` menentukan tanggal sewa, tanggal kembali, biaya, dan status kontrak.
- `id_servis` menentukan tanggal servis, jenis pekerjaan, biaya, dan kilometer saat servis.

Tidak ada partial dependency karena tidak digunakan kunci gabungan buatan.

### 2NF to 3NF

- Nama kategori dan tarif dipindahkan ke `kategori_mobil`; `kendaraan` hanya menyimpan `id_kategori`.
- Data pelanggan dipisahkan dari kontrak; `kontrak_rental` hanya menyimpan `id_pelanggan`.
- Data bengkel dipisahkan dari riwayat; `riwayat_servis` hanya menyimpan `id_bengkel`.
- Tidak ada atribut non-key yang menentukan atribut non-key lain, sehingga tidak ada transitive dependency yang tersisa.

Rancangan akhir mencapai 3NF dengan lima relasi foreign-key dan dua relasi child yang masing-masing merupakan satu transaksi historis.

## Complete Data Dictionary

### kategori_mobil

| Column Name     | Oracle Data Type | Nullable | Key / Constraint                 | Default Value | Description and Validation Rule |
| :-------------- | :--------------- | :------- | :------------------------------- | :------------ | :------------------------------ |
| `id_kategori`   | `NUMBER`         | NO       | PK `pk_kategori_mobil`, identity | Identity      | Surrogate key kategori          |
| `nama_kategori` | `VARCHAR2(50)`   | NO       | Unique `uq_kategori_nama`        | None          | Nama kategori unik              |
| `tarif_harian`  | `NUMBER(12,2)`   | NO       | `chk_kategori_tarif_positif`     | None          | BR-09: tarif harian harus `> 0` |
| `deskripsi`     | `VARCHAR2(255)`  | NO       | None                             | None          | Penjelasan singkat kategori     |

### kendaraan

| Column Name      | Oracle Data Type | Nullable | Key / Constraint               | Default Value | Description and Validation Rule                             |
| :--------------- | :--------------- | :------- | :----------------------------- | :------------ | :---------------------------------------------------------- |
| `id_kendaraan`   | `NUMBER`         | NO       | PK `pk_kendaraan`, identity    | Identity      | Surrogate key satu unit kendaraan                           |
| `id_kategori`    | `NUMBER`         | NO       | FK `fk_kendaraan_kategori`     | None          | Merujuk `kategori_mobil`; BR-17 membatasi penghapusan induk |
| `no_plat`        | `VARCHAR2(20)`   | NO       | Unique `uq_kendaraan_no_plat`  | None          | BR-02: nomor plat sintetis dan unik                         |
| `merk`           | `VARCHAR2(50)`   | NO       | None                           | None          | Merek kendaraan                                             |
| `model`          | `VARCHAR2(50)`   | NO       | None                           | None          | Model kendaraan                                             |
| `tahun_produksi` | `NUMBER(4)`      | NO       | `chk_kendaraan_tahun_produksi` | None          | BR-20: `1950 <= tahun_produksi <= 2026`                     |
| `kilometer`      | `NUMBER(10)`     | NO       | `chk_kendaraan_kilometer`      | `0`           | BR-10: kilometer harus `>= 0`                               |
| `status_unit`    | `VARCHAR2(10)`   | NO       | `chk_kendaraan_status_unit`    | `'TERSEDIA'`  | BR-12: `TERSEDIA`, `DISEWA`, atau `SERVIS`                  |

### pelanggan

| Column Name      | Oracle Data Type | Nullable | Key / Constraint             | Default Value | Description and Validation Rule |
| :--------------- | :--------------- | :------- | :--------------------------- | :------------ | :------------------------------ |
| `id_pelanggan`   | `NUMBER`         | NO       | PK `pk_pelanggan`, identity  | Identity      | Surrogate key pelanggan         |
| `no_ktp`         | `VARCHAR2(20)`   | NO       | Unique `uq_pelanggan_no_ktp` | None          | BR-03: identitas sintetis unik  |
| `nama_pelanggan` | `VARCHAR2(100)`  | NO       | None                         | None          | Nama sintetis pelanggan         |
| `email`          | `VARCHAR2(150)`  | NO       | Unique `uq_pelanggan_email`  | None          | BR-04: email sintetis unik      |
| `no_telepon`     | `VARCHAR2(20)`   | NO       | None                         | None          | Nomor telepon sintetis          |
| `alamat`         | `VARCHAR2(255)`  | NO       | None                         | None          | Alamat sintetis pelanggan       |

### kontrak_rental

| Column Name               | Oracle Data Type | Nullable | Key / Constraint                 | Default Value | Description and Validation Rule                  |
| :------------------------ | :--------------- | :------- | :------------------------------- | :------------ | :----------------------------------------------- |
| `id_kontrak`              | `NUMBER`         | NO       | PK `pk_kontrak_rental`, identity | Identity      | Surrogate key kontrak                            |
| `id_pelanggan`            | `NUMBER`         | NO       | FK `fk_kontrak_pelanggan`        | None          | BR-15 dan BR-18: merujuk pelanggan yang valid    |
| `id_kendaraan`            | `NUMBER`         | NO       | FK `fk_kontrak_kendaraan`        | None          | BR-14, BR-15, dan BR-17: merujuk kendaraan valid |
| `tanggal_sewa`            | `DATE`           | NO       | None                             | None          | Tanggal awal penyewaan                           |
| `tanggal_kembali_rencana` | `DATE`           | NO       | `chk_kontrak_tanggal_kembali`    | None          | BR-07: harus `>= tanggal_sewa`                   |
| `tanggal_kembali_aktual`  | `DATE`           | YES      | `chk_kontrak_tanggal_aktual`     | `NULL`        | BR-08: jika diisi harus `>= tanggal_sewa`        |
| `total_biaya`             | `NUMBER(12,2)`   | NO       | `chk_kontrak_total_biaya`        | `0`           | BR-11 dan BR-21: biaya harus `>= 0`              |
| `status_kontrak`          | `VARCHAR2(10)`   | NO       | `chk_kontrak_status`             | `'AKTIF'`     | BR-13: `AKTIF`, `SELESAI`, atau `BATAL`          |

### bengkel_servis

| Column Name      | Oracle Data Type | Nullable | Key / Constraint                 | Default Value | Description and Validation Rule    |
| :--------------- | :--------------- | :------- | :------------------------------- | :------------ | :--------------------------------- |
| `id_bengkel`     | `NUMBER`         | NO       | PK `pk_bengkel_servis`, identity | Identity      | Surrogate key bengkel              |
| `kode_bengkel`   | `VARCHAR2(20)`   | NO       | Unique `uq_bengkel_kode`         | None          | BR-05: kode bengkel unik           |
| `nama_bengkel`   | `VARCHAR2(100)`  | NO       | None                             | None          | Nama sintetis bengkel              |
| `alamat_bengkel` | `VARCHAR2(255)`  | NO       | None                             | None          | Alamat sintetis bengkel            |
| `no_telepon`     | `VARCHAR2(20)`   | NO       | Unique `uq_bengkel_no_telepon`   | None          | BR-06: nomor telepon sintetis unik |
| `spesialisasi`   | `VARCHAR2(100)`  | NO       | None                             | None          | Bidang spesialisasi bengkel        |

### riwayat_servis

| Column Name             | Oracle Data Type | Nullable | Key / Constraint                 | Default Value | Description and Validation Rule           |
| :---------------------- | :--------------- | :------- | :------------------------------- | :------------ | :---------------------------------------- |
| `id_servis`             | `NUMBER`         | NO       | PK `pk_riwayat_servis`, identity | Identity      | Surrogate key pekerjaan servis            |
| `id_kendaraan`          | `NUMBER`         | NO       | FK `fk_servis_kendaraan`         | None          | BR-16 dan BR-17: merujuk kendaraan valid  |
| `id_bengkel`            | `NUMBER`         | NO       | FK `fk_servis_bengkel`           | None          | BR-16 dan BR-19: merujuk bengkel valid    |
| `tanggal_servis`        | `DATE`           | NO       | None                             | None          | Tanggal pekerjaan servis                  |
| `jenis_servis`          | `VARCHAR2(100)`  | NO       | None                             | None          | Jenis perawatan atau perbaikan            |
| `biaya_servis`          | `NUMBER(12,2)`   | NO       | `chk_servis_biaya`               | `0`           | BR-11: biaya harus `>= 0`                 |
| `kilometer_saat_servis` | `NUMBER(10)`     | NO       | `chk_servis_kilometer`           | None          | BR-10: kilometer saat servis harus `>= 0` |
| `keterangan`            | `VARCHAR2(255)`  | YES      | None                             | `NULL`        | Catatan tambahan opsional                 |

## Design Decisions and Integrity Strategy

### Surrogate and Natural Keys

Setiap tabel memakai integer surrogate pada kolom `id_*` melalui `GENERATED ALWAYS AS IDENTITY`. Identitas alami dilindungi secara terpisah: `no_plat`, `no_ktp`, `email`, `nama_kategori`, `kode_bengkel`, dan `no_telepon` pada bengkel memakai constraint `UNIQUE`.

### Foreign Key and Delete Strategy

Foreign key menggunakan perilaku Oracle default `NO ACTION`, yang setara dengan pembatasan penghapusan induk yang masih dirujuk. Dengan demikian:

- kategori tidak dapat dihapus saat masih dipakai kendaraan;
- pelanggan tidak dapat dihapus saat masih memiliki kontrak;
- kendaraan tidak dapat dihapus saat masih memiliki kontrak atau riwayat servis;
- bengkel tidak dapat dihapus saat masih memiliki riwayat servis.

Penghapusan induk historis ditolak agar kontrak dan riwayat servis tidak kehilangan induk.

### Status and Business Validation

Check constraint menetapkan status `TERSEDIA`, `DISEWA`, atau `SERVIS` pada kendaraan dan status `AKTIF`, `SELESAI`, atau `BATAL` pada kontrak. Pengecekan kendaraan yang sedang disewa atau diservis pada kontrak aktif baru diperlakukan sebagai BR-14 melalui trigger PL/SQL pada tahap implementasi berikutnya.

### Derived Value

`total_biaya` merupakan nilai turunan dari periode sewa dan tarif kategori. Pada implementasi, PL/SQL dihitung atau divalidasi saat kontrak dibuat atau diperbarui. Kontrak `BATAL` tidak dihitung sebagai pendapatan, sedangkan kontrak `SELESAI` dihitung bila data biaya sudah valid.
