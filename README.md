# MoneyTrack Student

Aplikasi manajemen keuangan mahasiswa multi-platform (**Web**, **Mobile Flutter**, dan **REST API Laravel**) dengan identitas visual **Retro 90's / Windows 95**. Dirancang untuk membantu pelajar dan mahasiswa mencatat pemasukan/pengeluaran, memantau anggaran bulanan, menabung lewat Celengan Impian dengan *Saving Streak*, serta membuat laporan transparansi untuk orang tua.

---

## Fitur Utama

- **Dashboard Keuangan**: Ringkasan pemasukan, pengeluaran, sisa anggaran bulanan, saldo keseluruhan, tren cashflow (`Harian`, `Mingguan`, `Bulanan`), dan distribusi pengeluaran per kategori.
- **Manajemen Transaksi**: CRUD transaksi pemasukan & pengeluaran dengan pencarian, filter kategori/tipe/rentang tanggal, pagination, serta *live preview* dampak anggaran di web.
- **Celengan Impian & Saving Streak**: Buat target tabungan, setor/tarik dana otomatis tercatat ke ledger transaksi, riwayat target tercapai, *saving streak* harian tersinkronisasi server, dan kartu share streak retro.
- **Manajemen Kategori**: Kategori bawaan & kategori kustom per pengguna dengan pilihan warna dan penghitung transaksi.
- **Statistik & Laporan Orang Tua**: Analisis *saving rate*, kesehatan finansial, ringkasan laporan orang tua (siap cetak di web, dan **ekspor PDF A4 retro + native share** di Flutter mobile).
- **Profil & Pengaturan**: Edit profil, unggah avatar, ganti password, pengaturan kontak orang tua, serta batas anggaran bulanan.

---

## Struktur Monorepo

```text
MoneyTrack Student/
├── backend/                # REST API Laravel 13 + Sanctum 4 (PHP 8.3+) + Dockerfile
├── frontend/               # Aplikasi Web React 19 + Vite 8 + AntD 6 + Nginx Dockerfile
├── mobile/                 # Aplikasi Mobile Flutter (Dart 3.12+)
├── docker-compose.yml      # Stack Production (Nginx + Laravel PHP-FPM + MySQL 8.4)
├── docker-compose.dev.yml  # Stack Development Hot-Reload (Vite + Artisan + MySQL 8.4)
└── .env.docker.example     # Template environment variable untuk Docker
```

---

## Tech Stack

| Modul | Teknologi |
|---|---|
| **Backend** | PHP 8.3+ (Docker PHP 8.4), Laravel 13, Laravel Sanctum 4, MySQL 8.4 / SQLite, PHPUnit 12 |
| **Frontend** | React 19, Vite 8, React Router 7, Ant Design 6, Recharts 3, Axios, Day.js, Nginx 1.27 |
| **Mobile** | Flutter 3.44+, Dart 3.12+, `http`, `shared_preferences`, `image_picker`, `pdf`, `printing`, `google_fonts` |
| **Container** | Docker & Docker Compose (Multi-stage Dev & Prod) |

---

## Menjalankan dengan Docker (Direkomendasikan)

Opsional: salin `.env.docker.example` menjadi `.env` di root proyek jika ingin menyesuaikan port, kredensial DB, atau `APP_KEY`:

```bash
cp .env.docker.example .env
```

### Mode Development (Hot-Reload)

```bash
docker compose -f docker-compose.dev.yml up --build
```

- **Frontend Web (Vite HMR)**: `http://localhost:5173`
- **Backend API (Laravel)**: `http://localhost:8000/api`
- **MySQL 8.4**: `localhost:3307` *(port `3307` agar tidak bentrok dengan MySQL lokal `3306`)*
- Migrasi database, storage link, dan seeder default berjalan otomatis saat container menyala.

### Mode Production (Nginx + PHP-FPM + OPcache)

```bash
docker compose up -d --build
```

- **Aplikasi Web + API Gateway**: `http://localhost:3000`
- **Endpoint API untuk Mobile / Eksternal**: `http://localhost:8000/api` (atau `http://10.0.2.2:8000/api` dari Android Emulator)
- **Health Check**: `http://localhost:3000/up`
- Untuk menghentikan stack: `docker compose down` (tambah `-v` untuk menghapus volume database).

---

## Cara Menjalankan Proyek (Tanpa Docker / Lokal)

### 1. Backend (`backend/`)

```bash
cd backend
composer install
cp .env.example .env
php artisan key:generate
php artisan migrate --seed
php artisan storage:link
php artisan serve
```

> API default berjalan di `http://localhost:8000/api`.
> Jalankan pengujian otomatis: `php artisan test`

### 2. Frontend Web (`frontend/`)

```bash
cd frontend
npm install
npm run dev
```

> Vite dev server mem-proxy `/api` otomatis ke `http://localhost:8000` (lihat `frontend/vite.config.js`).

### 3. Mobile Flutter (`mobile/`)

```bash
cd mobile
flutter pub get
flutter run
```

> - Default URL emulator Android: `http://10.0.2.2:8000/api`
> - Default URL Web: `http://localhost:8000/api`
> - Untuk perangkat fisik (LAN) saat development: ubah alamat server melalui ikon pengaturan (⚙) di halaman Login *(hanya aktif pada mode debug)*.
> - **Build Rilis (Android/iOS)**: salin `mobile/android/key.properties.example` ke `mobile/android/key.properties` untuk signing Play Store, lalu bangun dengan URL HTTPS produksi:
>   ```bash
>   flutter build appbundle --release --dart-define=API_BASE_URL=https://api.domain-anda.com/api
>   ```

---

## Ringkasan Endpoint API (`/api`)

| Grup | Endpoint |
|---|---|
| **Auth** | `POST /login`, `POST /register`, `POST /logout`, `GET /user` |
| **Dashboard** | `GET /dashboard?trend=daily\|weekly\|monthly` |
| **Transaksi** | `GET\|POST /transactions`, `GET\|PUT\|DELETE /transactions/{id}` |
| **Kategori** | `GET\|POST /categories`, `GET\|PUT\|DELETE /categories/{id}` |
| **Celengan** | `GET\|POST /saving-goals`, `GET\|PUT\|DELETE /saving-goals/{id}`, `POST /saving-goals/{id}/add-funds`, `POST /saving-goals/{id}/withdraw-funds` |
| **Profil & Pengaturan** | `GET\|PUT /settings`, `PUT /profile`, `PUT /profile/password` |

---

## Lisensi

Proyek ini dikembangkan untuk tujuan pembelajaran dan manajemen keuangan mahasiswa.
