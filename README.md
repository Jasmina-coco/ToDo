<p align="center">
  <a href="https://jasmina-coco.github.io/ToDo/"><img src="docs/screenshots/icon.png" width="128" height="128" alt="ToDo ikonkasi — saytni ochish"></a>
</p>

<h1 align="center">ToDo</h1>

<p align="center">
  <b>Mac uchun kundalik ishlar ro'yxati — kalendar, eslatma va kun daftari bir oynada.</b><br>
  Sodda, chiroyli va o'zbek tilida.
</p>

<p align="center">
  <a href="https://github.com/Jasmina-coco/ToDo/releases/latest"><img src="https://img.shields.io/github/v/release/Jasmina-coco/ToDo?label=versiya&color=8b5cf6" alt="So'nggi versiya"></a>
  <a href="https://github.com/Jasmina-coco/ToDo/releases"><img src="https://img.shields.io/github/downloads/Jasmina-coco/ToDo/total?label=yuklab%20olingan&color=ec4899" alt="Yuklab olinganlar"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-111111?logo=apple" alt="macOS 15+">
  <img src="https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white" alt="Swift va SwiftUI">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/Jasmina-coco/ToDo?color=6b7280" alt="MIT litsenziya"></a>
</p>

<p align="center">
  <a href="https://github.com/Jasmina-coco/ToDo/releases/latest/download/ToDo.dmg">
    <img src="https://img.shields.io/badge/Mac%20uchun%20yuklab%20olish-ToDo.dmg-8b5cf6?style=for-the-badge&logo=apple&logoColor=white" alt="Mac uchun yuklab olish">
  </a>
</p>

<p align="center">
  <a href="https://jasmina-coco.github.io/ToDo/">Sayt</a> ·
  <a href="#ornatish">O'rnatish</a> ·
  <a href="#imkoniyatlar">Imkoniyatlar</a> ·
  <a href="#hisob-va-sinxronlash">Sinxronlash</a> ·
  <a href="#savollar">Savollar</a> ·
  <a href="#english">English</a>
</p>

<p align="center">
  <img src="docs/screenshots/main.png" width="860" alt="ToDo asosiy oynasi: chapda kalendar, o'ngda bugungi vazifalar va kun daftari">
</p>

---

**ToDo** — bepul va ochiq kodli Mac ilovasi. Kunlik ishlaringizni kalendar bo'yicha rejalaysiz, vaqti kelganda eslatma olasiz,
xayolingizdagini esa daftardek erkin yozib qo'yasiz. Ilova SwiftUI'da yozilgan, internetsiz ham to'liq ishlaydi,
xohlasangiz email bilan kirib, vazifalaringizni boshqa Mac'larda ham ko'rasiz.

## O'rnatish

**Talablar:** macOS 15 Sequoia yoki yangiroq · Apple Silicon yoki Intel Mac

### 1-usul: bitta buyruq bilan (tavsiya etiladi) ⚡

**Terminal** ilovasini oching (⌘ + Probel → "Terminal"), quyidagi qatorni nusxalab qo'ying va **Enter** bosing:

```bash
curl -fsSL https://raw.githubusercontent.com/Jasmina-coco/ToDo/main/install.sh | sh
```

Buyruq ToDo'ning so'nggi versiyasini yuklab oladi, fayl butunligini tekshiradi, **Applications** papkasiga o'rnatadi
va ilovani ochadi. **Hech qanday ogohlantirish chiqmaydi.** Yangilash uchun ham xuddi shu buyruqni qayta ishga tushiring —
vazifalaringiz saqlanib qoladi. Skript nima qilishini [install.sh](install.sh) faylida ko'rishingiz mumkin.

### 2-usul: `.dmg` fayl orqali

1. **[ToDo.dmg](https://github.com/Jasmina-coco/ToDo/releases/latest/download/ToDo.dmg)** faylini yuklab oling.
2. Uni oching va **ToDo** ikonkasini **Applications** papkasiga sudrab tashlang.
3. ToDo'ni oching. macOS *"Apple tekshira olmadi…"* deb ogohlantiradi — **Done (Tayyor)** ni bosing.
4. **Tizim sozlamalari → Maxfiylik va xavfsizlik** bo'limini oching, pastga tushing va ToDo yonidagi
   **"Baribir ochish"** (Open Anyway) tugmasini bosing, so'ng parolingiz yoki Touch ID bilan tasdiqlang.

Bu faqat birinchi marta kerak bo'ladi.

> [!NOTE]
> **Nega ogohlantirish chiqadi?** Brauzer orqali yuklangan har bir ilovani macOS Apple'ning pullik dasturchi
> sertifikati (yiliga 99 $) bilan tekshirmoqchi bo'ladi. ToDo bepul va ochiq kodli loyiha, hozircha bu sertifikat yo'q.
> Bu ilova xavfli degani emas: butun kodi shu sahifada ochiq turibdi. 1-usulda fayl brauzer orqali yuklanmagani
> uchun bu tekshiruv bo'lmaydi.

## Imkoniyatlar

| | Imkoniyat | Tavsif |
|---|---|---|
| 📅 | **Kalendar** | Oylik kalendar. Vazifasi bor kunlar nuqta bilan, dam olish kunlari pushti rangda ajralib turadi. |
| ✅ | **Kunlik vazifalar** | Har kunga vazifa qo'shing: vaqt, ikonka, rang, davomiylik va "Muhim" belgisi bilan. |
| 🔁 | **Takrorlash** | Har kuni yoki har hafta takrorlanadigan vazifalar. |
| ⏰ | **Eslatmalar** | Belgilangan vaqtda quvnoq ovozli bildirishnoma — ilova yopiq bo'lsa ham. "Bajarildi" va "10 daqiqadan keyin" tugmalari bilan. |
| 📓 | **Kun daftari** | Har kunning o'z chiziqli varag'i. Xohlaganingizcha yozing — avtomatik saqlanadi. |
| 🟣 | **Uchqun** | Kun qanchalik bajarilganini ko'rsatadigan yarim aylana va kayfiyati o'zgaradigan kichik personaj. |
| 🗒️ | **Ish stoli stikeri** | Bugungi vazifalar ish stolida stiker bo'lib turadi. U yerdan belgilash va yangi vazifa yozish mumkin. |
| 🔔 | **Dock raqami** | Bugun qolgan vazifalar soni Dock ikonkasida ko'rinadi. |
| ☁️ | **Sinxronlash** | Email bilan kirsangiz, vazifalar, belgilar va daftar barcha Mac'laringizda bir xil bo'ladi. |
| 🌙 | **Kun va tun rejimi** | Sozlamalar → Ko'rinish: yorug', qorong'i yoki Mac'ga qarab avtomatik. |
| 🌐 | **3 til** | O'zbekcha, Русский, English. |

### Ish stoli stikeri

<img src="docs/screenshots/sticker.png" width="300" align="right" alt="ToDo ish stoli stikeri: bugungi vazifalar ro'yxati">

Bugungi vazifalar ish stolida stiker bo'lib turadi — ToDo oynasini ochmasdan ham ko'rinadi.

- Katakchani bossangiz, vazifa bajarilgan deb belgilanadi.
- **+ Yangi vazifa** qatoriga yozib Enter bosing — vazifa bugunga qo'shiladi.
- Stikerni xohlagan joyga surasiz, joyi eslab qolinadi.
- Rangi va joylashuvi: **Sozlamalar → Ish stoli stikeri**.

<br clear="right">

## Hisob va sinxronlash

Hisob **ixtiyoriy**. Kirmasangiz, ToDo hamma narsani faqat shu Mac'da saqlaydi va internetsiz ishlaydi.

Kirish uchun parol kerak emas:

1. ToDo birinchi ochilganda (yoki **Sozlamalar → Hisob** bo'limida) emailingizni yozing.
2. Emailingizga **kirish havolasi** keladi — uni shu Mac'da oching.
3. ToDo o'zi ochilib kiradi va vazifalaringizni sinxronlaydi.

Har bir foydalanuvchi faqat o'z vazifalarini ko'radi: buni server tomonidagi xavfsizlik qoidalari (Row Level Security) ta'minlaydi.
Ma'lumotlar avval Mac'ingizda saqlanadi, internet bo'lganda esa o'zi sinxronlanadi.

## Maxfiylik

- Vazifalar, daftar va sozlamalar Mac'ingizda saqlanadi.
- Hisobga kirsangiz, ular nusxasi [Supabase](https://supabase.com) serverida turadi va faqat sizga ochiq bo'ladi.
- Kirish ma'lumotlari macOS **Keychain** (kalitlar ombori) ichida saqlanadi.
- Reklama, kuzatuv yoki analitika yo'q.

## Savollar

**ToDo bepulmi?**
Ha. ToDo bepul va [MIT litsenziyasi](LICENSE) ostida ochiq kodli.

**Intel Mac'da ishlaydimi?**
Ha. Ilova Apple Silicon va Intel uchun bitta faylda yig'ilgan. macOS 15 yoki yangiroq kerak.

**Internetsiz ishlaydimi?**
Ha. Hamma narsa internetsiz ishlaydi, faqat sinxronlash internet qaytganda bo'ladi.

**Eslatma ekranda qolib ketishi uchun nima qilish kerak?**
**Tizim sozlamalari → Bildirishnomalar → ToDo** bo'limida uslubni **"Doimiy"** (Persistent) qilib qo'ying.

**"Ilova zararli bo'lishi mumkin" yoki "Apple tekshira olmadi" deyapti.**
ToDo hali Apple sertifikati bilan imzolanmagan. [1-usul](#1-usul-bitta-buyruq-bilan-tavsiya-etiladi-)dagi buyruq bilan
o'rnating — ogohlantirish chiqmaydi. Yoki **Tizim sozlamalari → Maxfiylik va xavfsizlik → "Baribir ochish"** ni bosing.

**Kirish xati kelmadi.**
Spam papkasini tekshiring. Bir necha daqiqadan keyin **"Qayta yuborish"** ni bosing.

## Manba koddan yig'ish

**Kerak bo'ladi:** macOS 15+, Xcode 16 yoki yangiroq

```bash
git clone https://github.com/Jasmina-coco/ToDo.git
cd ToDo
open ToDo.xcodeproj
```

Xcode'da **Run** (`⌘R`) ni bosing.

- O'z sinxronlash serveringiz kerak bo'lsa: [docs/supabase-setup.md](docs/supabase-setup.md) bo'yicha Supabase loyihasini sozlang.
  `ToDo/Supabase.plist` bo'lmasa, ilova faqat offline ishlaydi.
- Testlar: `cd ToDoCore && swift test`
- Tayyor `.dmg` yig'ish: `tools/make-release.sh` (natija `dist/ToDo.dmg` da).

### Tuzilishi

```
ToDo/          SwiftUI ilova: oynalar, kalendar, daftar, stiker, eslatmalar
ToDoCore/      Mantiq va testlar: vazifalar, takrorlash, eslatma vaqtlari, sinxronlash
  ToDoCloud/   Supabase bilan kirish va ma'lumot almashish
supabase/      Server jadvallari, xavfsizlik qoidalari va ularning testlari
tools/         Ikonka, ovozlar va reliz yig'ish skriptlari
```

## Hissa qo'shish

Xato topsangiz yoki g'oyangiz bo'lsa, [Issues](https://github.com/Jasmina-coco/ToDo/issues) bo'limiga yozing.
Fork qilib, o'zingizga moslashingiz ham mumkin.

## Litsenziya

[MIT](LICENSE) © 2026 Jasmina

---

<a id="english"></a>

## English

**ToDo** is a free, open-source daily planner for macOS 15+: a month calendar, timed tasks with reminders that ring
even when the app is closed, a lined notebook page for every day, a desktop sticker, and a small character that
cheers as you finish your day. The interface speaks Uzbek, Russian and English. Optional email sign-in
(a passwordless link) keeps tasks in sync across your Macs; without it everything stays on your Mac and works offline.

**Install:** paste this into Terminal — it downloads, verifies and installs the latest release with no Gatekeeper prompt:
`curl -fsSL https://raw.githubusercontent.com/Jasmina-coco/ToDo/main/install.sh | sh`
Or download [ToDo.dmg](https://github.com/Jasmina-coco/ToDo/releases/latest/download/ToDo.dmg), drag ToDo to Applications and,
the first time, allow it in **System Settings → Privacy & Security → Open Anyway** (the app is not notarized yet).
**Build:** open `ToDo.xcodeproj` in Xcode 16+ and press ⌘R. MIT licensed.
