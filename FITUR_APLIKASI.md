# Danil VoIP - Aplikasi Softphone untuk Asterisk Server

Aplikasi VoIP mobile/desktop yang dirancang seperti WhatsApp dengan fitur messaging, calling history, dan contacts management. Aplikasi ini khusus dioptimalkan untuk bekerja dengan server **Asterisk** menggunakan protokol **SIP**.

## 📋 Fitur Utama

### 1. **Chats** 📱
- Daftar percakapan dengan riwayat terakhir
- Tampilan chat seperti WhatsApp dengan bubble messages
- Pembedaan antara pesan masuk (hijau) dan keluar (abu-abu)
- Timestamp untuk setiap pesan
- Status baca pesan

### 2. **Panggilan** ☎️
- Numpad virtual untuk input nomor tujuan
- Display besar untuk nomor yang diinput
- Tombol Call (hijau) dan Hangup (merah)
- Indikator status panggilan real-time
- Riwayat panggilan (incoming/outgoing)

### 3. **Kontak** 👥
- Daftar kontak dengan nama dan ekstensi
- Pencarian kontak
- Tombol quick-call dan quick-message
- Tambah kontak baru
- Default kontak demo (Admin, Support, Sales)

### 4. **Riwayat Panggilan** 📞
- Daftar semua panggilan yang pernah dilakukan
- Tampilan tipe panggilan (incoming/outgoing)
- Durasi panggilan
- Quick-dial dari history

## 🏗️ Struktur Proyek

```
lib/
├── main.dart                 # Aplikasi utama & main screen
├── models/
│   ├── contact.dart          # Model kontak
│   ├── message.dart          # Model pesan chat
│   └── call_record.dart      # Model riwayat panggilan
└── pages/
    ├── call_page.dart        # Halaman dial & call
    ├── contacts_page.dart    # Halaman kontak
    ├── chat_page.dart        # Halaman single chat
    ├── chats_list_page.dart  # Daftar semua chat
    └── call_history_page.dart# Riwayat panggilan
```

## 🔧 Persyaratan

### Dependencies
```yaml
dependencies:
  flutter:
    sdk: flutter
  sip_ua: ^1.1.0
  permission_handler: ^12.0.1
  shared_preferences: ^2.5.4
  cupertino_icons: ^1.0.8
```

### Server
- **Asterisk 16+** dengan WebSocket enabled
- WebSocket port: `8088` (default)
- Path: `/ws`

## 🚀 Cara Menggunakan

### 1. Instalasi Dependencies
```bash
flutter pub get
```

### 2. Konfigurasi Asterisk Server

#### Di `pjsip.conf` (Asterisk):
```ini
[transport-wss]
type=transport
protocol=wss
bind=0.0.0.0:8088
```

#### Di `pjsip_wizard.conf`:
```ini
[1001]
type=wizard
accepts_registrations=yes
accepts_transfers=yes
has_voicemail=yes
```

### 3. Login ke Aplikasi

Saat membuka aplikasi, Anda akan diminta untuk:
- **IP Server**: IP atau hostname Asterisk (misal: `192.168.1.10`)
- **Nomor Ekstensi**: Ekstensi SIP Anda (misal: `1001`)
- **Password**: Password SIP ekstensi Anda

Klik **Login** untuk terhubung.

### 4. Membuat Panggilan

1. Pergi ke tab **Panggilan**
2. Ketik nomor tujuan menggunakan numpad
3. Tekan tombol ☎️ (hijau) untuk memanggil
4. Tekan tombol ⊗ (merah) untuk mengakhiri panggilan

### 5. Mengirim Pesan

1. Pergi ke tab **Chats**
2. Pilih kontak yang ingin dihubungi, atau ketik pesan baru
3. Ketik pesan dan tekan tombol kirim

### 6. Kelola Kontak

1. Pergi ke tab **Kontak**
2. Klik tombol **+** untuk menambah kontak baru
3. Isi nama dan ekstensi
4. Tekan **Simpan**

## 💻 Fitur WebSocket SIP

Aplikasi menggunakan protokol SIP over WebSocket untuk komunikasi real-time dengan server Asterisk:
- **URL**: `ws://[SERVER_IP]:8088/ws`
- **Transport Type**: WebSocket (WS)
- **User-Agent**: Danil VoIP App

## 📝 Implementasi SIP MESSAGE

Fitur chat menggunakan SIP MESSAGE untuk mengirim pesan text. Integrasi penuh dengan Asterisk:

```dart
// TODO: Implementasi pengiriman SIP MESSAGE
// Untuk sekarang, simulasi terima pesan balik setelah 2 detik
```

Untuk implementasi produksi, Anda perlu:
1. Menangkap event `onNewMessage()` dari SIP UA Helper
2. Mengurai SIP MESSAGE requests
3. Menyimpan pesan ke database lokal
4. Menampilkan notification saat ada pesan masuk

## 🎨 UI/UX Design

- **Bottom Navigation Bar**: Seperti WhatsApp dengan 4 tabs
- **Material Design 3**: Menggunakan Material Components terbaru
- **Color Scheme**: 
  - Primary: Blue
  - Success: Green
  - Error: Red
  - Status: Orange (connecting)
- **Responsive**: Optimal untuk mobile dan tablet

## 🔐 Keamanan

- Password disimpan di SharedPreferences (untuk development)
- **⚠️ CATATAN PRODUKSI**: Gunakan Secure Storage (Keychain/Keystore)
- Koneksi WebSocket mendukung WSS (Secure WebSocket)

## 🐛 Known Issues & TODO

- [ ] Integrasi real SIP MESSAGE (saat ini simulasi)
- [ ] Implementasi video call (perlu flutter_webrtc)
- [ ] Persistent storage untuk messages (SQLite)
- [ ] Notification saat ada panggilan masuk
- [ ] Call waiting & call transfer
- [ ] Conference calling
- [ ] DTMF (tone) support
- [ ] Call recording (jika supported server)

## 📖 Referensi

- [SIP UA Package](https://pub.dev/packages/sip_ua)
- [Flutter WebRTC](https://pub.dev/packages/flutter_webrtc)
- [Asterisk Documentation](https://www.asterisk.org/documentation/)
- [WebSocket SIP (RFC 7118)](https://tools.ietf.org/html/rfc7118)

## 📞 Support

Untuk masalah atau pertanyaan:
1. Periksa koneksi WebSocket ke Asterisk
2. Verifikasi konfigurasi SIP di server
3. Lihat logs di Asterisk CLI dengan `asterisk -rvvv`

## 📄 License

Development version - Tidak untuk production tanpa testing menyeluruh.

---

**Last Updated**: Januari 2026
