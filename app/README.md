# Terminok (library_app)

Flutter-застосунок «сусідська бібліотека» з бекендом на Supabase.

- iOS Bundle ID: `com.pashatishinin.libraryApp`
- Android applicationId: `com.pashatishinin.library_app`
- Назва на телефоні: **Terminok**

---

## Ключі Supabase (`supabase.json`)

Застосунок не зберігає URL і ключ Supabase у коді. Вони передаються під час збирання з файлу `supabase.json`:

```json
{
  "SUPABASE_URL": "https://xxxx.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "..."
}
```

- Файл лежить у цій папці й доданий до `.gitignore`, тому в git не потрапляє.
- У `lib/main.dart` значення зчитуються через `String.fromEnvironment(...)`.
- **Будь-який запуск і будь-яке збирання мають іти з прапорцем `--dart-define-from-file=supabase.json`.**
  Без нього в release-збірці URL буде порожнім, і застосунок упаде під час запуску.

Локальний запуск:

```bash
flutter run --dart-define-from-file=supabase.json
```

---

## Що вже налаштовано для тестових збірок

| Що | Де | Навіщо |
|---|---|---|
| Дозвіл `INTERNET` | `android/app/src/main/AndroidManifest.xml` | У debug Flutter додає його сам, у release — ні. Без нього Supabase не підключиться. |
| Назва `Terminok` | `AndroidManifest.xml` (`android:label`), `ios/Runner/Info.plist` (`CFBundleDisplayName`) | Ім'я під іконкою на телефоні. |
| `ITSAppUsesNonExemptEncryption = NO` | `ios/Runner/Info.plist` | Застосунок використовує лише стандартний HTTPS, тому TestFlight не питає про шифрування під час кожного завантаження. |
| Застосунок **Terminok** | App Store Connect | Створений з Bundle ID `com.pashatishinin.libraryApp`, зареєстрованим у developer.apple.com → Identifiers. |

---

## iOS → TestFlight

### 1. Перейти до папки проєкту

```bash
cd ~/Desktop/SaasProjects/side-projects/a-neighbourhood-library/library-app/app
```

Усі команди `flutter` виконуються з папки, де лежить `pubspec.yaml`.

### 2. Задати версію та номер збірки

Версію **задаєте ви самі** — в одному місці, рядок `version` у `pubspec.yaml`:

```yaml
version: 1.0.0+2
#        ^^^^^ ^
#        |     └─ номер збірки (build number)
#        └─────── версія (build name)
```

| Частина | Що це | Хто бачить | Куди потрапляє |
|---|---|---|---|
| `1.0.0` | версія | користувачі й тестувальники (TestFlight, App Store, Google Play) | iOS: `CFBundleShortVersionString`, Android: `versionName` |
| `+2` | номер збірки | Apple / Google, щоб розрізняти завантаження | iOS: `CFBundleVersion`, Android: `versionCode` |

**Номер збірки сам не збільшується.** Його треба вручну підняти в `pubspec.yaml` **перед кожним завантаженням** у TestFlight / Google Play.
Flutter лише переносить значення з `pubspec.yaml` в iOS- і Android-проєкти під час `flutter build` — у Xcode чи Gradle нічого міняти не треба.

#### Правила

- **Номер збірки** (`+N`) — завжди більший за попередній завантажений: `+1` → `+2` → `+3`…
  Той самий номер Apple вдруге не прийме (помилка *«The bundle version must be higher…»*).
  Під час зміни версії номер **не скидається**: `1.0.0+5` → `1.0.1+6`.
- **Версія** — змінюєте, коли вирішите:
  - дрібне виправлення: `1.0.0` → `1.0.1`;
  - нова функція: `1.0.0` → `1.1.0`;
  - велика переробка: `1.x.x` → `2.0.0`.

#### Приклад послідовності

| Що сталося | `version` у `pubspec.yaml` |
|---|---|
| Перша збірка в TestFlight | `1.0.0+1` |
| Додали welcome-екран, нова збірка | `1.0.0+2` |
| Виправили помилку | `1.0.1+3` |
| Нова функція | `1.1.0+4` |

#### Задати версію без редагування файлу (необов'язково)

```bash
flutter build ipa --release --dart-define-from-file=supabase.json --build-name=1.0.1 --build-number=3
```

- `--build-name` — версія, `--build-number` — номер збірки.
- Значення з `pubspec.yaml` для цієї збірки ігнорується, а сам файл не змінюється.
- Краще все ж тримати версію в `pubspec.yaml`, щоб у git було видно, яка версія якої збірки.

#### Як перевірити, що версія правильна

- Після кроку 3 — у Xcode Organizer, колонка **Version**: `1.0.0 (2)` = версія `1.0.0`, збірка `2`.
- У App Store Connect → Terminok → **TestFlight** — список збірок з тими самими номерами.

### 3. Зібрати архів для App Store

```bash
flutter build ipa --release --dart-define-from-file=supabase.json
```

Що робить команда:

- `flutter build ipa` — збирає iOS-застосунок і пакує його в `.ipa`, готовий для App Store Connect / TestFlight.
  Під капотом запускає `pod install`, компілює Dart у нативний код і створює Xcode-архів.
- `--release` — оптимізована збірка без налагодження (те саме, що отримають тестувальники й користувачі).
  Для `build ipa` це режим за замовчуванням, прапорець вказано для наочності.
- `--dart-define-from-file=supabase.json` — підставляє ключі Supabase у застосунок (див. вище).

Результат:

- `build/ios/archive/Runner.xcarchive` — архів Xcode (можна відкрити в Xcode Organizer);
- `build/ios/ipa/*.ipa` — файл для завантаження.

Підпис береться з Xcode-проєкту (команда `96P85R83QT`, automatic signing).
Якщо збирання падає з помилкою signing / provisioning profile:

1. `open ios/Runner.xcworkspace` (саме `.xcworkspace`, не `.xcodeproj` і не вся папка `app`);
2. ліворуч проєкт **Runner** → target **Runner** → вкладка **Signing & Capabilities**;
3. увімкнути **Automatically manage signing**, обрати свою команду в **Team**;
4. закрити Xcode і повторити команду з кроку 3.

### 4. Перехід у Xcode і завантаження в App Store Connect

Після кроку 3 застосунок уже зібраний. Xcode потрібен лише для того, щоб **відправити** цей архів в Apple.
Відкривати проєкт `ios/Runner.xcworkspace` для цього **не потрібно** — тільки архів.

#### Спосіб 1: через Xcode Organizer (основний)

```bash
open build/ios/archive/Runner.xcarchive
```

Що робить команда:

- `open` — відкриває файл у програмі за замовчуванням; для `.xcarchive` це Xcode.
- `build/ios/archive/Runner.xcarchive` — архів, який щойно створив `flutter build ipa` (крок 3).
- Xcode імпортує архів і сам відкриває вікно **Organizer → Archives**, де він з'являється зверху списку з новою версією, напр. **Runner 1.0.0 (2)**.

Далі в Organizer:

1. Виділити потрібний архів (перевірити версію та номер збірки в колонці **Version**).
2. Праворуч натиснути **Distribute App**.
3. Обрати **App Store Connect** (або **TestFlight & App Store**) → **Distribute**.
4. Якщо Xcode питає про підпис — залишити **Automatically manage signing**.
5. Дочекатися **Upload Successful**. У колонці **Status** архів отримає позначку *Uploaded*.

> ⚠️ Не використовувати в Xcode **Product → Archive**.
> Такий архів збирається без `--dart-define-from-file=supabase.json`, тож у застосунку може не бути ключів Supabase і він упаде в тестувальників.
> Завантажувати лише архів, створений командою з кроку 3.

#### Спосіб 2: через Transporter

Окремий застосунок з Mac App Store (не встановлений за замовчуванням):

```bash
open "macappstore://apps.apple.com/app/id1450874784"   # сторінка Transporter у Mac App Store
open -a Transporter build/ios/ipa/                      # відкрити Transporter із папкою .ipa
```

Увійти з Apple ID розробника, перетягнути `.ipa` з `build/ios/ipa/`, натиснути **Deliver**.

### 5. Роздати тестувальникам

1. App Store Connect → **Terminok** → вкладка **TestFlight**. Збірка з'явиться через 10–30 хвилин (статус *Processing*).
2. **Internal Testing** → створити групу → додати людей (до 100, вони мають бути користувачами команди в App Store Connect). Перевірка Apple не потрібна.
3. **External Testing** — для будь-яких людей за email або публічним посиланням; перша збірка проходить Beta App Review (~доба).
4. Тестувальники встановлюють застосунок **TestFlight** на iPhone і приймають запрошення.

---

## Android → тестування

### Варіант A: APK напряму (найшвидший)

```bash
flutter build apk --release --dart-define-from-file=supabase.json
```

- `flutter build apk` — збирає інсталяційний файл Android.
- `--release` — оптимізована збірка.
- Зараз release підписується **debug-ключем** (`android/app/build.gradle.kts`, `signingConfig = debug`) — для роздачі тестувальникам це нормально, для Google Play — ні.

Результат: `build/app/outputs/flutter-apk/app-release.apk`.
Файл можна надіслати в Telegram / поштою; на телефоні треба дозволити встановлення з невідомих джерел.

### Варіант B: Firebase App Distribution

Безкоштовний аналог TestFlight для Android: тестувальники отримують запрошення на пошту та оновлення.
Завантажується той самий `app-release.apk`.

### Варіант C: Google Play Console → Internal testing

Потрібен акаунт розробника ($25 одноразово), власний ключ підпису (keystore + `signingConfig` у `build.gradle.kts`) і збірка у форматі AAB:

```bash
flutter build appbundle --release --dart-define-from-file=supabase.json
```

Результат: `build/app/outputs/bundle/release/app-release.aab`.

---

## Шпаргалка

```bash
cd ~/Desktop/SaasProjects/side-projects/a-neighbourhood-library/library-app/app

# локально
flutter run --dart-define-from-file=supabase.json

# iOS → TestFlight (не забути підняти +N у pubspec.yaml)
flutter build ipa --release --dart-define-from-file=supabase.json
open build/ios/archive/Runner.xcarchive   # → Distribute App → App Store Connect

# Android APK для тестувальників
flutter build apk --release --dart-define-from-file=supabase.json

# Android для Google Play
flutter build appbundle --release --dart-define-from-file=supabase.json
```
