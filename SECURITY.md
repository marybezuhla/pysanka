# Безпека · Security

**Українською**

**Як повідомити про вразливість.** Приватно, через GitHub: вкладка Security → «Report a vulnerability» у цьому репозиторії. Будь ласка, не пишіть про вразливість у звичайних Issues, поки її не виправлено.

**Строки.**
- Підтвердження, що звіт отримано, — протягом 3 днів.
- Критичну вразливість (доступ до чужих даних, обхід захисту, підроблене оновлення) виправляю протягом 7 днів.
- Решту — у найближчому випуску.

**Що підтримується.** Лише остання версія з [Releases](https://github.com/marybezuhla/pysanka/releases/latest). Виправлення виходять новою версією; старі не оновлюються.

**Мінімальна версія Android — 8.0** (API 26), як у FlorisBoard, на якій побудовано Писанку: клавіатура потрібна і на старих телефонах. Диктування потребує процесора ARMv8.2, локальний ШІ — від 6 ГБ оперативної пам'яті; без них решта клавіатури працює.

**Як перевірити, що APK справжній.** Сертифікат підпису має SHA-256 `EA:08:2C:A6:D8:62:0C:20:19:48:D0:8A:95:72:C0:B7:4A:75:10:1E:B7:1B:27:52:CE:DD:CB:48:07:D0:38:CE`. Перевірка: `apksigner verify --print-certs pysanka-<версія>.apk` (apksigner є в Android SDK Build Tools).

---

**In English**

**How to report a vulnerability.** Privately, through GitHub: the Security tab → Report a vulnerability in this repository. Please do not describe it in public Issues until it is fixed.

**Timelines.**
- Receipt is confirmed within 3 days.
- A critical vulnerability (access to someone's data, bypassing protection, a forged update) is fixed within 7 days.
- Others in the next release.

**Supported versions.** Only the latest one in [Releases](https://github.com/marybezuhla/pysanka/releases/latest). Fixes come as a new version; older ones are not updated.

**Minimum Android version: 8.0** (API 26), as in FlorisBoard, on which Pysanka is built: a keyboard is needed on older phones too. Dictation needs an ARMv8.2 processor and the on-device AI 6 GB of RAM or more; without them the rest of the keyboard works.

**How to check that an APK is genuine.** The signing certificate's SHA-256 is `EA:08:2C:A6:D8:62:0C:20:19:48:D0:8A:95:72:C0:B7:4A:75:10:1E:B7:1B:27:52:CE:DD:CB:48:07:D0:38:CE`. Check: `apksigner verify --print-certs pysanka-<version>.apk` (apksigner comes with the Android SDK Build Tools).
