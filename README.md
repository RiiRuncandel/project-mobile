# MotoWash POS
**MotoWash POS** adalah aplikasi Point of Sale (POS) dan manajemen operasional pencucian motor berbasis Mobile Apps yang dibangun menggunakan framework **Flutter**, terintegrasi dengan **REST API (APILearn)** serta pembayaran digital dinamis **QRIS Midtrans Gateway**.

<div align="center">
  <img src="assets/image/banner_motowash.png" alt="MotoWash POS Banner">
</div>

## 📌 Fitur Utama

### 👨‍💼 Peran Owner (Pemilik Usaha)
- [x] **Dashboard Ringkasan Bisnis** (Omzet, total transaksi, dan status antrean secara *real-time*)
- [x] **Manajemen Paket Layanan (CRUD)** (Tambah, ubah harga, nonaktifkan paket cuci motor kecil, motor besar, & layanan tambahan dengan pengurutan otomatis dari harga termurah)
- [x] **Laporan Keuangan Periode** (Filter Harian, Mingguan, Bulanan, pemilihan tanggal lampau, pencatatan pengeluaran operasional, serta perhitungan Laba Bersih otomatis)
- [x] **Ekspor Laporan PDF (A4)** (Cetak dan unduh rincian transaksi serta pengeluaran operasional langsung dari aplikasi)
- [x] **Kelola Akun Kasir (CRUD)** (Tambah akun kasir baru, atur jadwal shift, aktivasi/nonaktifkan akun kasir)
- [x] **Kontrol Penuh Transaksi** (Dapat memperbarui atau membatalkan seluruh transaksi lintas kasir)

### 🧾 Peran Kasir
- [x] **Input Transaksi & Repeat Order Auto-Fill** (Pencarian otomatis data pelanggan lama berdasarkan No. Polisi atau No. HP)
- [x] **Nomor Antrean Harian Otomatis** (Format `A-001` yang otomatis di-reset setiap pergantian hari)
- [x] **Pembayaran Tunai & QRIS Dinamis** (Kalkulator kembalian tunai serta pembuatan kode QRIS otomatis melalui **Midtrans Sandbox API** dengan *polling* status pembayaran *real-time*)
- [x] **Manajemen Antrean & Riwayat Transaksi** (Update status pengerjaan `Menunggu` → `Proses` → `Selesai` / `Dibatalkan` dengan penguncian status permanen dan *audit trail* nama kasir)
- [x] **Manajemen Sesi & Profil Independen** (Penyimpanan sesi login lokal dengan `SharedPreferences` dan foto profil terpisah untuk setiap akun)

## 📁 Download APK
Jika ingin menginstal langsung menggunakan file APK di perangkat Android, silakan unduh melalui laman <a href="https://github.com/RiiRuncandel/project-mobile/releases">Releases / APK berikut ini</a>.

## 💻 Tech Stack & Environment

- **Framework:** Flutter & Dart
- **HTTP Client & API:** Dio (`X-API-KEY` Authentication & Relational `_expand`)
- **Payment Gateway:** Midtrans Core API Sandbox (Dynamic QRIS)
- **State Management:** Reactive `ValueNotifier` (`AppDataStore`)
- **Local Storage:** `shared_preferences`
- **Document Generator:** `pdf` & `printing`
- **IDE & Tools:** Android Studio, Visual Studio Code, Git & GitHub

### Cara Menjalankan Project di Lokal
Buka terminal / CMD pada folder tujuan, lalu jalankan perintah berikut:

```bash
git clone [https://github.com/username-kamu/motowash_app.git](https://github.com/username-kamu/motowash_app.git)
