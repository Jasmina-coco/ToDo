# ToDo uchun Supabase'ni sozlash

Bu bir marta qilinadi. Taxminan 10 daqiqa oladi.

## 1. Loyiha ochish
1. https://supabase.com saytiga kiring va bepul hisob oching (parolni o'zingiz kiritasiz).
2. **New project** ni bosing. Nomi: `todo`. Ma'lumotlar bazasi parolini yozib oling. Mintaqa: sizga eng yaqini (masalan, Frankfurt).
3. Loyiha tayyor bo'lishini 1–2 daqiqa kuting.

## 2. Jadvallarni yaratish
1. Chap menyuda **SQL Editor** → **New query**.
2. Loyihadagi `supabase/schema.sql` faylining hammasini nusxalab, shu yerga qo'ying.
3. **Run** ni bosing. "Success" chiqishi kerak.

## 3. Emailga kod yuborishni yoqish
1. **Authentication → Sign In / Providers → Email**: **Enable Email provider** yoqilgan bo'lsin.
   - **Email OTP Length**: `6`
   - **Email OTP Expiration**: `600` (10 daqiqa)
2. **Authentication → Email Templates → Magic Link** shablonini quyidagiga almashtiring:
   - **Subject:** `ToDo kirish kodi: {{ .Token }}`
   - **Body:**
     ```html
     <h2>ToDo'ga kirish</h2>
     <p>Kirish kodingiz:</p>
     <p style="font-size:28px;font-weight:bold;letter-spacing:6px">{{ .Token }}</p>
     <p>Kod 10 daqiqa amal qiladi. Siz so'ramagan bo'lsangiz, bu xatni e'tiborsiz qoldiring.</p>
     ```
3. **Save** ni bosing.

Eslatma: Supabase'ning o'z pochta xizmati soatiga bir nechta xat bilan cheklangan. Shaxsiy foydalanish uchun bu yetadi.

## 4. Kalitlarni ToDo'ga berish
1. **Project Settings → API Keys** (yoki **Data API**) bo'limidan oling:
   - **Project URL** (`https://....supabase.co`)
   - **Publishable key** (`sb_publishable_...`). Bu ochiq kalit, uni ilovaga qo'yish xavfsiz.
   - `service_role` / `secret` kalitni **hech kimga bermang** va ilovaga qo'ymang.
2. `Config/Supabase.example.plist` dan nusxa olib, `ToDo/Supabase.plist` nomi bilan saqlang va ikkala qiymatni yozing (bu fayl git'ga tushmaydi). Keyin ilovani qayta quring.
