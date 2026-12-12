<p align="center">
  <img src="assets/icon/maintdeck_logo.png" alt="MaintDeck Logo" width="120" style="border-radius: 24px;" />
</p>

<h1 align="center">MaintDeck</h1>

<p align="center">
  <strong>Personal Maintenance, Network Vault, Project Tracker &amp; Maganghub Logbook Companion</strong><br />
  Aplikasi logbook teknis pribadi berbasis <strong>Flutter (Material 3)</strong> dengan penyimpanan lokal offline-first dan sinkronisasi <em>append-safe</em> ke GitHub.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-%5E3.10.7-0175C2?logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Windows%20%7C%20Web-1D4ED8" alt="Platforms" />
  <img src="https://img.shields.io/badge/Architecture-MVVM-059669" alt="MVVM" />
</p>

---

## Daftar Isi

- [Ringkasan Produk](#ringkasan-produk)
- [Fitur Utama](#fitur-utama)
- [Format Output Logbook Maganghub](#format-output-logbook-maganghub)
- [Arsitektur & Penyimpanan Data](#arsitektur--penyimpanan-data)
- [Struktur Proyek](#struktur-proyek)
- [Tech Stack & Dependensi](#tech-stack--dependensi)
- [Cara Instalasi & Menjalankan](#cara-instalasi--menjalankan)
- [Konfigurasi Sinkronisasi GitHub](#konfigurasi-sinkronisasi-github)
- [Pengujian & Analisis Statis](#pengujian--analisis-statis)
- [Keamanan & Privasi](#keamanan--privasi)
- [Dokumentasi Terkait](#dokumentasi-terkait)

---

## Ringkasan Produk

**MaintDeck** dirancang sebagai ruang kerja (*deck*) catatan pribadi bagi teknisi IT, network engineer, developer, maupun peserta magang (**Maganghub**) untuk merapikan seluruh aktivitas harian, riwayat perawatan perangkat/jaringan, progres project, dan daftar kredensial Wi-Fi/Access Point dalam satu aplikasi lintas platform.

Prinsip desain utama MaintDeck:
- **Offline-First & Cepat:** Semua data tersimpan lokal secara instan tanpa menunggu koneksi internet.
- **Privasi Ketat:** Data sensitif Wi-Fi/AP hanya hidup di perangkat lokal dan **tidak pernah** dikirim ke repository GitHub.
- **Append-Safe GitHub Sync:** Saat mendorong catatan logbook harian ke GitHub, aplikasi membaca isi file remote terlebih dahulu lalu menambahkan (*append*) tanggal baru secara kronologis tanpa menimpa riwayat lama.
- **Material 3 Light & Dark Mode:** Tampilan bersih bergaya *Bento Dashboard* yang nyaman dipakai di mobile maupun desktop.

---

## Fitur Utama

### 1. Dashboard Overview (Bento-Style)
- Ringkasan statistik cepat: total entri logbook harian, riwayat perawatan, perangkat Wi-Fi/AP tersimpan, serta progres project.
- Indikator badge jumlah entri logbook yang belum tersinkronisasi (*pending sync*) langsung di AppBar.
- Pintasan navigasi cepat ke setiap modul dan tombol switch **Mode Terang / Mode Gelap**.

### 2. Logbook Harian (Format Maganghub) & GitHub Sync
- Pencatatan terstruktur berdasarkan tanggal dengan 3 bagian baku Maganghub:
  - **Uraian Aktivitas** (daftar poin kegiatan)
  - **Pembelajaran yang Diperoleh**
  - **Kendala yang Dialami**
- **Preview & Copy Instan:** Tinjau hasil format `.txt` dan `.md` secara langsung sebelum disalin atau di-push.
- **Append-Safe Batch Push:** Menggunakan GitHub Git Data API (batch commit) untuk memperbarui `Maganghub-logbook.txt` sekaligus menghasilkan `Maganghub-logbook.md` dalam satu commit rapi.
- **Sinkronisasi Ulang Markdown dari Remote `.txt`:** Mengambil seluruh isi `Maganghub-logbook.txt` dari GitHub lalu mengonversinya 1:1 menjadi `Maganghub-logbook.md` agar seluruh riwayat historis tetap konsisten.

### 3. Riwayat Perawatan (Maintenance Logbook)
- Dokumentasi lengkap setiap aktivitas perawatan infrastruktur/perangkat:
  - **Kategori:** `Preventive (Berkala)`, `Corrective (Perbaikan)`, `Incident / Darurat`, `Upgrade / Config`.
  - **Hasil / Outcome:** `Selesai / Normal`, `Dalam Pemantauan`, `Perlu Tindak Lanjut`.
  - **Detail Teknis:** Lokasi/site, temuan masalah, tindakan yang dilakukan, komponen yang diganti, catatan tambahan, dan jadwal perawatan berikutnya (*next due date*).
- **Relasi Data:** Dapat dikaitkan langsung dengan entri **Wi-Fi/AP** atau **Project** tertentu.
- **Kirim ke Logbook Harian:** Ubah catatan perawatan menjadi draf entri Logbook Harian dengan satu klik.

### 4. Vault Wi-Fi / Access Point (Lokal & Privat)
- Pengelolaan inventaris router & Access Point (mode AP/router, nama site, detail lokasi, SSID, dan password).
- Dukungan protokol keamanan (`WPA3`, `WPA2`, `WPA`, `WEP`, `Open`) dan pita frekuensi (`2.4 GHz`, `5 GHz`, `6 GHz`, `Dual-Band`, `Tri-Band`).
- Metadata jaringan lanjutan (opsional): Gateway IP, Subnet CIDR, DNS, VLAN ID, ISP & nomor akun, model perangkat, IP management, MAC address, serta kredensial admin perangkat.
- **Aksi Cepat:** Toggle *Show/Hide* password, *Copy* SSID/password sekali ketuk, dan **Generator QR Code Wi-Fi** (`WIFI:T:...;S:...;P:...;;`) untuk langsung dipindai perangkat lain.

### 5. Project & Capaian
- Manajemen project dengan status siklus hidup: `Direncanakan`, `Berjalan`, `Selesai`, `Ditunda`.
- **Kronologi / Timeline Pengerjaan:** Catat progres per tanggal lengkap dengan kendala (*blocker*) dan solusi (*resolution*).
- **Checklist Deliverable:** Pantau daftar capaian konkret yang sudah dituntaskan.
- **Kirim ke Logbook Harian:** Salin ringkasan progres project ke draf Logbook Harian untuk dilaporkan.

---

## Format Output Logbook Maganghub

### Format Plain Text (`Maganghub-logbook.txt`)
```text
03/12/26
Uraian Aktivitas
- Reset dan konfigurasi ulang Access Point Ruang Server
- Pengujian konektivitas VLAN dan kestabilan throughput

Pembelajaran yang Diperoleh
Memahami pemetaan subnet dan isolasi broadcast domain pada AP dual-band.

Kendala yang Dialami
Adaptor PoE lama sempat mengalami drop tegangan sehingga perlu penggantian unit.
```

### Format Markdown (`Maganghub-logbook.md`)
Aplikasi secara otomatis mengonversi seluruh isi `.txt` menjadi dokumen Markdown terstruktur dengan heading per tanggal (`## DD/MM/YY`) dan sub-bagian (`### Uraian Aktivitas`, `### Pembelajaran yang Diperoleh`, `### Kendala yang Dialami`) yang dipisahkan garis horizontal (`---`) agar nyaman dibaca langsung di GitHub.

---

## Arsitektur & Penyimpanan Data

MaintDeck menerapkan arsitektur **MVVM (Model–View–ViewModel)** yang bersih dengan pemisahan layer `ui`, `domain`, dan `data`:

```mermaid
flowchart LR
    UI["UI Layer (Views & Sheets)"] <--> VM["LogbookViewModel (ChangeNotifier)"]
    VM <--> Repo["LogbookRepository (Single Source of Truth)"]
    Repo <--> Local["LogbookLocalStore\n(JSON File IO / Web localStorage)"]
    Repo <--> Secret["SecretStore\n(flutter_secure_storage)"]
    Repo <--> GitHub["GithubApiService\n(GitHub REST & Git Data API)"]
    Repo --> Fmt["MaganghubLogbookFormatter\n(.txt & .md Converter)"]
```

### Mekanisme Persistensi per Platform
| Platform | Penyimpanan Data Utama (`LogbookBundle`) | Penyimpanan Token PAT GitHub |
| :--- | :--- | :--- |
| **Android / iOS / Windows** | File JSON atomik (`report_king_logbook.json`) di direktori dokumen aplikasi via `path_provider` | OS Keystore / Keychain / Credential Manager via `flutter_secure_storage` |
| **Web** | Browser `window.localStorage` (key: `report_king_logbook_v1`) | WebCrypto via `flutter_secure_storage` |

> **Catatan Kompatibilitas:** Meskipun aplikasi telah di-rebrand menjadi **MaintDeck**, nama file penyimpanan lokal, storage key, dan `applicationId` Android (`com.reportking.report_king`) sengaja dipertahankan agar pengguna lama tidak kehilangan data yang sudah tersimpan saat memperbarui aplikasi.

---

## Struktur Proyek

```text
.
├── assets/
│   └── icon/
│       └── maintdeck_logo.png            # Master logo aplikasi (1024x1024)
├── docs/
│   └── PRD.md                            # Product Requirements Document (v1.1)
├── lib/
│   ├── main.dart                         # Entry point & MaintDeckApp (Light/Dark theme)
│   ├── domain/
│   │   └── models/                       # Entitas immutable & serialisasi JSON
│   │       ├── daily_logbook_entry.dart
│   │       ├── github_settings.dart
│   │       ├── logbook_bundle.dart
│   │       ├── maintenance_log.dart
│   │       ├── network_entry.dart
│   │       ├── project_entry.dart
│   │       └── sync_status.dart
│   ├── data/
│   │   ├── repositories/
│   │   │   └── logbook_repository.dart   # Orkestrasi local store, secret store, & GitHub sync
│   │   └── services/
│   │       ├── github_api_service.dart   # Klien GitHub REST & Git Trees/Commits API
│   │       ├── local_storage_service.dart
│   │       ├── local_storage_io.dart     # Persistensi file JSON (Mobile & Desktop)
│   │       ├── local_storage_web.dart    # Persistensi localStorage (Web)
│   │       ├── maganghub_formatter.dart  # Formatter & konverter .txt <-> .md
│   │       └── secure_storage_service.dart
│   └── ui/
│       ├── core/
│       │   ├── theme/app_theme.dart      # Design tokens & Material 3 Light/Dark themes
│       │   └── widgets/                  # Reusable UI widgets (overlay, sync badge)
│       └── features/
│           ├── home/views/               # HomeShellView & DashboardTab
│           ├── logbook/                  # LogbookViewModel, DailyLogbookTab & Form
│           ├── maintenance/views/        # MaintenanceTab, Detail & Form
│           ├── networks/views/           # NetworksTab, Detail (QR Wi-Fi) & Form
│           ├── projects/views/           # ProjectsTab, Detail (Timeline/Checklist) & Form
│           └── github_sync/views/        # GithubSettingsView & remote preview
└── test/
    ├── widget_test.dart
    └── data/
        ├── repositories/logbook_repository_test.dart
        └── services/maganghub_formatter_test.dart
```

---

## Tech Stack & Dependensi

| Paket | Versi | Kegunaan |
| :--- | :--- | :--- |
| `flutter` | SDK | Framework UI lintas platform (Material 3) |
| `http` | `^1.6.0` | Komunikasi dengan GitHub REST & Git Data API |
| `flutter_secure_storage` | `^11.2.0` | Penyimpanan aman Personal Access Token (PAT) |
| `path_provider` & `path` | `^2.1.6` / `^1.9.1` | Manajemen path direktori dokumen lokal lintas OS |
| `qr_flutter` | `^4.1.0` | Pembuatan QR Code konfigurasi Wi-Fi secara offline |
| `intl` | `^0.20.3` | Formatting tanggal standar Maganghub (`dd/MM/yy`) & lokal |
| `uuid` | `^4.6.0` | Pembuatan ID unik untuk setiap entri lokal |
| `cryptography` | `^2.9.0` | Utilitas kriptografi untuk kebutuhan keamanan lokal |
| `web` | `^1.1.1` | Interop `window.localStorage` untuk Flutter Web |

---

## Cara Instalasi & Menjalankan

### Prasyarat
- **Flutter SDK** (disarankan versi terbaru yang mendukung Dart `^3.10.7`)
- **Android Studio / Xcode / Visual Studio (C++ Desktop workload)** sesuai target platform yang ingin dijalankan

### Langkah Instalasi
```bash
# 1. Clone repository
git clone https://github.com/isfafad/ReportKing.git
cd ReportKing

# 2. Unduh dependensi
flutter pub get
```

### Menjalankan Aplikasi
```bash
# Android / Emulator
flutter run

# Windows Desktop
flutter run -d windows

# Web Preview (Chrome)
flutter run -d chrome
```

### Build Release
```bash
# Android APK
flutter build apk --release

# Windows Executable
flutter build windows --release

# Web Bundle
flutter build web --release
```

---

## Konfigurasi Sinkronisasi GitHub

1. Buka aplikasi **MaintDeck**, lalu tekan tombol **Sync** di pojok kanan atas AppBar.
2. Siapkan **GitHub Personal Access Token (PAT)**:
   - **Fine-grained PAT (disarankan):** Beri izin **Contents: Read and write** khusus pada repository logbook tujuan.
   - **Classic PAT:** Aktifkan scope `repo`.
3. Isi konfigurasi pada halaman **Pengaturan GitHub**:
   - **Owner:** Username/organisasi GitHub (contoh: `isfafad`).
   - **Repository:** Nama repo tujuan (bisa langsung buat repo baru dari aplikasi jika belum ada).
   - **Branch:** Default `main`.
   - **Path File `.txt`:** Default `Maganghub-logbook.txt`.
   - **Generate `.md` otomatis:** Aktifkan untuk ikut menyinkronkan `Maganghub-logbook.md`.
   - **Personal Access Token:** Tempel PAT Anda (disimpan terenkripsi di perangkat).
4. Tekan **Uji Koneksi** untuk memverifikasi akses repository, lalu simpan konfigurasi.
5. Setiap kali ada entri Logbook Harian berstatus *Pending*, tekan **Push ke GitHub** untuk menambahkan catatan baru ke file logbook Anda.

---

## Pengujian & Analisis Statis

Proyek dilengkapi unit test (repository append-push, sinkronisasi Markdown dari remote `.txt`, dan formatter Maganghub) serta widget test navigasi utama.

```bash
# Analisis statis (lint & type check)
dart analyze

# Jalankan seluruh unit test dan widget test
flutter test
```

---

## Keamanan & Privasi

- **Isolasi Kredensial Wi-Fi/AP:** Seluruh entri di tab *Wi-Fi / Access Point* disimpan lokal saja dan secara eksplisit dikecualikan dari payload sinkronisasi GitHub (terverifikasi melalui unit test di `test/data/repositories/logbook_repository_test.dart`).
- **Penyimpanan Token Aman:** GitHub PAT tidak pernah ditulis ke file JSON logbook maupun ke repository; token hanya disimpan melalui `flutter_secure_storage`.
- **Atomic File Write:** Penulisan file JSON lokal menggunakan mekanisme tulis-ke-file-sementara (`.tmp`) lalu *rename* untuk mencegah korupsi data jika aplikasi tertutup mendadak.

---

## Dokumentasi Terkait

- [Product Requirements Document (PRD v1.1)](docs/PRD.md)
