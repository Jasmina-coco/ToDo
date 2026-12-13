import Foundation

/// The app's three languages. Uzbek text is the lookup key, so the code stays readable.
public enum Lang: String, CaseIterable, Sendable, Identifiable {
    case uz, ru, en
    public var id: String { rawValue }

    public var nativeName: String {
        switch self {
        case .uz: return "O'zbekcha"
        case .ru: return "Русский"
        case .en: return "English"
        }
    }

    /// The language the app shows right now (set from Settings at launch and on change).
    nonisolated(unsafe) public static var current: Lang = .uz
}

/// Translates an Uzbek UI string into `lang`. Unknown keys come back unchanged.
public func L(_ uz: String, _ lang: Lang = .current) -> String {
    guard lang != .uz, let row = Strings.table[uz] else { return uz }
    return row[lang] ?? uz
}

enum Strings {
    // [Uzbek: [ru, en]]
    static let table: [String: [Lang: String]] = {
        var t: [String: [Lang: String]] = [:]
        for (uz, ru, en) in rows { t[uz] = [.ru: ru, .en: en] }
        return t
    }()

    static let rows: [(String, String, String)] = [
        // Day header and Uchqun
        ("Bugun", "Сегодня", "Today"),
        ("Ertaga", "Завтра", "Tomorrow"),
        ("Kecha", "Вчера", "Yesterday"),
        ("Bo'sh kun", "Свободный день", "Free day"),
        ("Nimadan boshlaymiz?", "С чего начнём?", "Where do we start?"),
        ("Kun yopildi. Zo'r!", "День закрыт. Отлично!", "Day done. Great!"),
        ("Yaxshi boshlanish", "Хорошее начало", "Good start"),
        ("Ozgina qoldi", "Осталось немного", "Almost there"),
        // Add field and list
        ("Bu kunga vazifa yozing…", "Напишите задачу на этот день…", "Write a task for this day…"),
        ("Bu kunga hali vazifa yo'q", "На этот день задач пока нет", "No tasks for this day yet"),
        ("Muhim", "Важно", "Important"),
        ("Sozlamalar…", "Настройки…", "Settings…"),
        ("Nomini o'zgartirish", "Переименовать", "Rename"),
        ("Muhim emas", "Не важно", "Not important"),
        ("Bajarildi deb belgilash", "Отметить выполненной", "Mark as done"),
        ("Bajarilmagan deb belgilash", "Снять отметку", "Mark as not done"),
        ("Oldingi oy", "Предыдущий месяц", "Previous month"),
        ("Keyingi oy", "Следующий месяц", "Next month"),
        ("O'chirish", "Удалить", "Delete"),
        ("Har kuni", "Каждый день", "Every day"),
        ("Har hafta", "Каждую неделю", "Every week"),
        // Notebook
        ("Kun daftari", "Дневник дня", "Day notes"),
        ("Xohlaganingizcha yozing · avtomatik saqlanadi", "Пишите что угодно · сохраняется автоматически",
         "Write anything · saved automatically"),
        // Sidebar
        ("Bugunga qaytish", "Вернуться к сегодня", "Back to today"),
        ("Vazifa bor", "Есть задачи", "Has tasks"),
        ("Hammasi bajarilgan", "Всё выполнено", "All done"),
        ("Shu oy", "Этот месяц", "This month"),
        ("kun belgilangan", "дн. с задачами", "days planned"),
        ("ta vazifa", "задач", "tasks"),
        ("tasi bajarildi", "выполнено", "done"),
        ("Eslatmalar o'chiq", "Напоминания выключены", "Reminders are off"),
        ("Vazifa vaqti kelganda xabar chiqishi uchun Mac sozlamalarida ruxsat bering.",
         "Разрешите уведомления в настройках Mac, чтобы получать напоминания.",
         "Allow notifications in Mac settings to get reminders on time."),
        ("Sozlamalarni ochish", "Открыть настройки", "Open settings"),
        ("Eslatma yo'qolib qolmasin", "Чтобы напоминание не исчезало", "Keep reminders on screen"),
        ("Mac sozlamalarida \"Doimiy\" (Persistent) uslubini tanlang — eslatma siz yopmaguningizcha turadi.",
         "Выберите в настройках Mac стиль «Постоянно» (Persistent) — напоминание останется, пока вы его не закроете.",
         "Choose the \"Persistent\" style in Mac settings — the reminder stays until you close it."),
        ("Ma'lumotlar faqat shu Mac'da saqlanadi", "Данные хранятся только на этом Mac", "Your data stays on this Mac"),
        // Task settings popover
        ("Vazifa sozlamalari", "Параметры задачи", "Task settings"),
        ("Yangi vazifa", "Новая задача", "New task"),
        ("Vaqti keldi!", "Время пришло!", "It's time!"),
        ("Vazifani tahrirlash", "Изменить задачу", "Edit task"),
        ("Vazifa nomi", "Название задачи", "Task name"),
        ("Sana", "Дата", "Date"),
        ("Boshqa kun", "Другой день", "Other day"),
        ("Vaqt", "Время", "Time"),
        ("Vaqtsiz", "Без времени", "No time"),
        ("Ertalab", "Утром", "Morning"),
        ("Tushlik", "Днём", "Midday"),
        ("Kechqurun", "Вечером", "Evening"),
        ("Boshqa vaqt", "Другое время", "Other time"),
        ("Soat", "Часы", "Hour"),
        ("Daqiqa", "Минуты", "Minute"),
        ("Takrorlash", "Повтор", "Repeat"),
        ("Takrorlanmasin", "Не повторять", "Don't repeat"),
        ("Eslatma", "Напоминание", "Reminder"),
        ("Vaqtida", "Вовремя", "On time"),
        ("10 daqiqa oldin", "За 10 минут", "10 min before"),
        ("O'chiq", "Выкл.", "Off"),
        ("Eslatma uchun vaqt tanlang", "Выберите время для напоминания", "Pick a time to get a reminder"),
        ("Bu vaqt o'tib ketgan — eslatma chiqmaydi", "Это время уже прошло — напоминания не будет",
         "This time has passed — no reminder"),
        ("Bekor qilish", "Отмена", "Cancel"),
        ("Qo'shish", "Добавить", "Add"),
        ("Saqlash", "Сохранить", "Save"),
        // Notifications
        ("Vaqti keldi", "Пора", "It's time"),
        ("10 daqiqadan keyin", "Через 10 минут", "In 10 minutes"),
        ("Bajarildi", "Готово", "Done"),
        ("10 daqiqadan keyin eslat", "Напомнить через 10 минут", "Remind me in 10 min"),
        // Timeline, task sheet, suggestions, alarm
        ("Ertalabki mashq", "Утренняя зарядка", "Morning workout"),
        ("Dori ichish", "Принять лекарство", "Take medicine"),
        ("Nonushta", "Завтрак", "Breakfast"),
        ("Xatlarga javob berish", "Ответить на письма", "Answer emails"),
        ("Do'konga borish", "Сходить в магазин", "Go shopping"),
        ("Kitob o'qish", "Почитать книгу", "Read a book"),
        ("Uxlash", "Спать", "Sleep"),
        ("bo'sh vaqt", "свободно", "free"),
        ("soat", "ч", "h"),
        ("daq", "мин", "min"),
        ("Ikonka", "Иконка", "Icon"),
        ("Rang", "Цвет", "Color"),
        ("Davomiyligi", "Длительность", "Duration"),
        ("Takliflar — bir bosishda tayyor", "Подсказки — в один клик", "Suggestions — one click"),
        ("Yopish", "Закрыть", "Close"),
        ("Vaqtsiz vazifalar", "Задачи без времени", "No-time tasks"),
        // Desktop sticker
        ("Bajarilgan ulush", "Доля выполненного", "Share done"),
        ("Ikki marta bosing — ToDo ochiladi. Surib joyini o'zgartiring.", "Двойной клик — открыть ToDo. Перетащите, чтобы переместить.", "Double-click to open ToDo. Drag to move."),
        ("Yoqilgan", "Включён", "On"),
        // Account and sync
        ("Hisob", "Аккаунт", "Account"),
        ("Kirilmagan", "Вход не выполнен", "Not signed in"),
        ("Bulut sozlanmagan", "Облако не настроено", "Cloud is not set up"),
        ("Supabase loyihasi hali ulanmagan. ToDo faqat shu Mac'da ishlayveradi.", "Проект Supabase ещё не подключён. ToDo продолжает работать только на этом Mac.", "No Supabase project is connected yet. ToDo keeps working on this Mac only."),
        ("Boshqa Mac'larda ham ishlatish uchun emailingiz bilan kiring. Parol kerak emas — emailga 6 xonali kod keladi.", "Войдите по email, чтобы пользоваться ToDo и на других Mac. Пароль не нужен — на почту придёт 6-значный код.", "Sign in with your email to use ToDo on your other Macs too. No password — a 6-digit code comes by email."),
        ("Email manzilingiz", "Ваш email", "Your email"),
        ("Kod yuborish", "Отправить код", "Send code"),
        ("Boshqa Mac'larda ham ishlatish uchun emailingiz bilan kiring. Parol kerak emas — emailga kirish havolasi keladi.", "Войдите по email, чтобы пользоваться ToDo и на других Mac. Пароль не нужен — на почту придёт ссылка для входа.", "Sign in with your email to use ToDo on your other Macs too. No password — a sign-in link comes by email."),
        ("Havola yuborish", "Отправить ссылку", "Send link"),
        ("ToDo'ga xush kelibsiz", "Добро пожаловать в ToDo", "Welcome to ToDo"),
        ("Vazifalaringiz boshqa Mac'larda ham bo'lishi uchun emailingiz bilan kiring.", "Войдите по email, чтобы ваши задачи были и на других Mac.", "Sign in with your email so your tasks are on your other Macs too."),
        ("Hisobsiz davom etish", "Продолжить без аккаунта", "Continue without an account"),
        ("Keyinroq Sozlamalar → Hisob bo'limidan kirishingiz mumkin.", "Войти можно позже: Настройки → Аккаунт.", "You can sign in later in Settings → Account."),
        ("Kirish havolasi {email} manziliga yuborildi", "Ссылка для входа отправлена на {email}", "We sent a sign-in link to {email}"),
        ("Xatni shu Mac'da oching va \"Sign in\" havolasini bosing — ToDo o'zi ochilib kiradi.", "Откройте письмо на этом Mac и нажмите «Sign in» — ToDo откроется и войдёт сам.", "Open the email on this Mac and click \"Sign in\" — ToDo opens and signs you in."),
        ("Qayta yuborish", "Отправить ещё раз", "Send again"),
        ("Kod {email} manziliga yuborildi", "Код отправлен на {email}", "We sent a code to {email}"),
        ("6 xonali kod", "6-значный код", "6-digit code"),
        ("Kirish", "Войти", "Sign in"),
        ("Boshqa email", "Другой email", "Use another email"),
        ("Kodni qayta yuborish", "Отправить код ещё раз", "Send the code again"),
        ("Sinxronlandi", "Синхронизировано", "Synced"),
        ("Sinxronlanmoqda…", "Синхронизация…", "Syncing…"),
        ("Hali sinxronlanmagan", "Ещё не синхронизировано", "Not synced yet"),
        ("Sinxronlanmadi — internetni tekshiring", "Не синхронизировано — проверьте интернет", "Not synced — check your internet"),
        ("Hozir sinxronlash", "Синхронизировать сейчас", "Sync now"),
        ("Chiqish", "Выйти", "Sign out"),
        ("Hisobdan chiqilsinmi?", "Выйти из аккаунта?", "Sign out?"),
        ("Vazifalar shu Mac'da qoladi, faqat sinxronlash to'xtaydi.", "Задачи останутся на этом Mac, остановится только синхронизация.", "Your tasks stay on this Mac; only syncing stops."),
        ("Vazifalar, belgilar va kun daftari hisobingizdagi barcha Mac'larda bir xil bo'ladi.", "Задачи, отметки и дневник одинаковы на всех Mac с этим аккаунтом.", "Tasks, ticks and day notes are the same on every Mac with this account."),
        ("Ma'lumotlar shu Mac'da va hisobingizda saqlanadi", "Данные хранятся на этом Mac и в вашем аккаунте", "Your data stays on this Mac and in your account"),
        ("Email noto'g'ri", "Неверный email", "That email doesn't look right"),
        ("Kod noto'g'ri yoki eskirgan", "Код неверный или устарел", "The code is wrong or has expired"),
        ("Internet yo'q", "Нет интернета", "No internet connection"),
        ("Juda ko'p urinish. Birozdan keyin qayta urining", "Слишком много попыток. Попробуйте чуть позже", "Too many tries. Please wait a little"),
        ("Xatolik yuz berdi. Qayta urinib ko'ring", "Произошла ошибка. Попробуйте ещё раз", "Something went wrong. Please try again"),
        ("Bugun bo'sh kun", "Сегодня свободный день", "A free day today"),
        ("yana", "ещё", "more"),
        ("ToDo'ni ochish", "Открыть ToDo", "Open ToDo"),
        ("Binafsha-pushti", "Фиолетово-розовый", "Violet-pink"),
        ("Sariq", "Жёлтый", "Yellow"),
        ("Yalpiz", "Мятный", "Mint"),
        ("Osmon", "Небесный", "Sky"),
        ("Ish stoli stikeri", "Стикер на рабочем столе", "Desktop sticker"),
        ("Bugungi vazifalar ish stolida, stiker ko'rinishida", "Задачи на сегодня — стикером на рабочем столе", "Today's tasks as a sticky note on the desktop"),
        ("Stikerni ko'rsatish", "Показывать стикер", "Show the sticker"),
        ("Joylashuvi", "Расположение", "Position"),
        ("Ish stolida, oynalar ostida", "На рабочем столе, под окнами", "On the desktop, under windows"),
        ("Hamma oynalar ustida", "Поверх всех окон", "Above all windows"),
        ("Qog'oz rangi", "Цвет бумаги", "Paper colour"),
        ("Mac yoqilganda ToDo ochilsin", "Открывать ToDo при входе в Mac", "Open ToDo when the Mac starts"),
        ("Stiker doim ko'rinib turishi uchun", "Чтобы стикер был всегда виден", "So the sticker is always there"),
        ("Stikerni sichqoncha bilan surib, xohlagan joyga qo'ying. Katakchani bossangiz — vazifa bajarildi.", "Перетащите стикер куда удобно. Нажмите на квадратик — задача выполнена.", "Drag the sticker anywhere. Click a box to mark the task done."),
        // Settings card
        ("Orqaga", "Назад", "Back"),
        ("Umumiy", "Общие", "General"),
        ("Eslatmalar va ovoz", "Напоминания и звук", "Reminders & sound"),
        ("Yordam", "Помощь", "Help"),
        ("Klaviatura tugmalari", "Клавиши", "Keyboard keys"),
        ("Ilova haqida", "О приложении", "About"),
        ("Maxfiylik va ruxsatlar", "Конфиденциальность и разрешения", "Privacy & permissions"),
        ("Versiya", "Версия", "Version"),
        ("Ilova tili", "Язык приложения", "App language"),
        ("5 soniyada keladi…", "Придёт через 5 секунд…", "Arriving in 5 seconds…"),
        ("Sinov eslatmasini yuborish", "Отправить тестовое напоминание", "Send a test reminder"),
        ("ToDo oldinda bo'lsa — budilnik oynasi, orqada bo'lsa — Mac eslatmasi chiqadi.", "Если ToDo на переднем плане — окно будильника, иначе — уведомление Mac.", "With ToDo in front you get the alarm card, otherwise a Mac notification."),
        ("Tez ishlash uchun", "Для быстрой работы", "Work faster"),
        ("Yozilgan vazifani qo'shish oynasini ochish", "Открыть окно добавления задачи", "Open the add-task card"),
        ("Oynani yopish", "Закрыть окно", "Close the card"),
        ("2× bosish", "2× клик", "Double-click"),
        ("Vazifa nomini o'zgartirish", "Переименовать задачу", "Rename a task"),
        ("O'ng tugma", "Правый клик", "Right-click"),
        ("Vazifa menyusi: tahrirlash, muhim, o'chirish", "Меню задачи: изменить, важно, удалить", "Task menu: edit, important, delete"),
        ("Ilovadan chiqish", "Выйти из приложения", "Quit the app"),
        ("Ma'lumotlaringiz", "Ваши данные", "Your data"),
        ("Hammasi faqat shu Mac'da", "Всё только на этом Mac", "Everything stays on this Mac"),
        ("Vazifalar, daftar va sozlamalar internetga yuborilmaydi. Hisob, login va kuzatuv yo'q.", "Задачи, заметки и настройки не отправляются в интернет. Нет аккаунта, входа и слежки.", "Tasks, notes and settings never leave this Mac. No account, no sign-in, no tracking."),
        ("Ma'lumotlar faylini ko'rsatish", "Показать файл данных", "Show the data file"),
        ("Ruxsatlar", "Разрешения", "Permissions"),
        ("Bildirishnomalar", "Уведомления", "Notifications"),
        ("Ruxsat berilgan ✓", "Разрешено ✓", "Allowed ✓"),
        ("Eslatma sinovi", "Тестовое напоминание", "Test reminder"),
        // Settings window
        ("Sozlamalar", "Настройки", "Settings"),
        ("Til", "Язык", "Language"),
        // Appearance (day / night)
        ("Ko'rinish", "Оформление", "Appearance"),
        ("Kun", "День", "Day"),
        ("Tun", "Ночь", "Night"),
        ("Avtomatik", "Автоматически", "Automatic"),
        ("Ilova ko'rinishi", "Вид приложения", "App appearance"),
        ("Avtomatik: Mac sozlamasiga qarab kun yoki tun bo'ladi.", "Автоматически: день или ночь — как настроен Mac.", "Automatic: day or night, following your Mac's setting."),
        ("Eslatma ovozi", "Звук напоминания", "Reminder sound"),
        ("Qo'ng'iroqcha", "Колокольчик", "Little bell"),
        ("Marimba", "Маримба", "Marimba"),
        ("Sakrash", "Прыжок", "Hop"),
        ("Mac ovozi", "Звук Mac", "Mac sound"),
        ("Ovozsiz", "Без звука", "Silent"),
        ("Eshitib ko'rish", "Прослушать", "Play"),
        ("Yangi vazifa uchun eslatma", "Напоминание для новой задачи", "Reminder for new tasks"),
        ("Eslatma ko'rinishi", "Вид напоминания", "Reminder style"),
        ("Doimiy — yopmaguningizcha ekranda turadi", "Постоянно — остаётся, пока не закроете",
         "Persistent — stays until you close it"),
        ("Hozir: vaqtinchalik banner", "Сейчас: временный баннер", "Now: temporary banner"),
        ("Hozir: doimiy ✓", "Сейчас: постоянно ✓", "Now: persistent ✓"),
        ("Hozir: o'chiq", "Сейчас: выключено", "Now: off"),
        ("Mac sozlamalarida o'zgartirish", "Изменить в настройках Mac", "Change in Mac settings"),
    ]
}
