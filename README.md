# LDAC A2DP for Windows

An open-source replacement for the Windows Bluetooth audio source (`BthA2dp`) that streams **LDAC** (Sony's hi-res Bluetooth codec, up to 990 kbit/s, 96 kHz / 24-bit) to headphones, with SBC as the fallback.

**English** · [Русский](#русский)

## What it does

- **Kernel driver** (`driver/LdacA2dp`, KMDF):
  - takes over the headphones' A2DP device and runs AVDTP over L2CAP itself (stream setup, START/SUSPEND, reconnects);
  - is also the Windows audio endpoint "Headphones (*your headphones*)" (an ACX render circuit);
  - implements AVRCP: **absolute volume** (the Windows slider sets the headphones' volume, no loss of PCM resolution) and the headphones' **buttons** as media keys.
- **Encoder service** `LdacSvc` (user mode): reads what Windows renders to that endpoint and encodes it with libldac (LDAC, with adaptive bit rate) or SBC. It runs as a Windows service with reconnects and applies settings on the fly.
- **Settings utility** `LdacConfig` (WPF): codec, sample rates, quality, channel mode, plus the live state (codec, bit rate, ABR step, volume, AVRCP, service).
- **Installer**: one package with `install.cmd` / `uninstall.cmd`. Uninstalling returns the headphones to the Windows driver (or to whatever A2DP driver they used before).

## Status

WH-1000XM5 hardware IDs are also included; see the limited
[Sony validation note](docs/sony-wh1000xm5.md). This is separate from the JBL tests below.

Working and in daily use with **JBL Live 780NC** on Windows 11. Tested on a VirtualBox test stand and on a laptop with an Intel adapter:
- an hour of stress under Driver Verifier;
- sleep (Modern Standby) and headphones switched off mid-stream;
- a side-by-side comparison with Alternative A2DP (`docs/real-machine.md`).

Other LDAC headphones need their hardware ID in the INF (`driver/LdacA2dp/LdacA2dp.inx`). Their AVDTP/AVRCP behaviour may differ, so check them on the test stand first.

## ⚠ Test-signed driver

The driver is signed with a self-made test certificate. Since Windows 10 1607 a kernel driver only loads with Secure Boot on if Microsoft has signed it (attestation signing needs an EV code-signing certificate). To use this build you have to:

1. turn Secure Boot off in UEFI;
2. run `bcdedit /set testsigning on` as administrator and reboot;
3. run `install.cmd` from the package.

The installer never changes boot settings itself. Test mode lowers boot-time protection, and some anti-cheat software refuses to run with it. Undo: uninstall, `bcdedit /set testsigning off`, Secure Boot on. LDAC is Sony's; using it in products requires Sony's certification (see NOTICE).

## Building

Requirements:
- Windows 11;
- Visual Studio 2022 or later with "Desktop development with C++";
- for the driver, the WDK 10.0.26100 or later with ACX 1.1;
- for the utility, the .NET 10 SDK.

```bat
build.cmd                     :: protocol core, codecs, service, tests (CMake + Ninja)
build_driver.cmd Release      :: the KMDF driver
powershell -ExecutionPolicy Bypass -File tools\package\make-package.ps1   :: everything + test signature -> build\package\*.zip
```

Documentation (in Russian):
- `docs/stage5-audio-options.md` — architecture;
- `docs/jbl-live-780nc.md` — the reference capture and the AVRCP exchange;
- `docs/test-stand.md` — the test VM and the stress test;
- `docs/real-machine.md` — the laptop and the comparison;
- `docs/settings-format.md` — the settings and status files.

## License

Apache License 2.0 (see `LICENSE`). Third-party code: libldac (AOSP, Apache 2.0) and the AOSP SBC encoder (Apache 2.0), see `NOTICE`. Not affiliated with Sony, HARMAN/JBL or Microsoft.

---

## Русский

Своя замена штатного A2DP-источника Windows (`BthA2dp`): AVDTP-сигналинг, кодирование LDAC (libldac из AOSP) и SBC как запасной вариант, своё звуковое устройство и AVRCP (абсолютная громкость, кнопки наушников). Драйвер подписан тестовым сертификатом, поэтому нужен тестовый режим Windows; подробности выше и в `installer/README.txt`.

## Структура

| Путь | Что это |
|---|---|
| `avdtp/` | Ядро протоколов на C без кучи и CRT: кадры AVDTP, фрагментация, возможности, LDAC/SBC, автомат источника, медиапакеты; AVRCP/AVCTP (`avrcp.c`). Те же исходники собираются в KMDF-драйвер. |
| `avdtp/tests/` | Юнит-тесты, симулятор наушников (`sim_sink`, повторяет JBL Live 780NC) и повтор реальной сессии (`test_replay`). |
| `driver/LdacA2dp/` | KMDF-драйвер наушников: A2DP (L2CAP через BRB, ядро AVDTP, звуковое устройство ACX, IOCTL для службы кодирования) и AVRCP (громкость, кнопки через VHF). INF для JBL Live 780NC. |
| `service/` | `ldacsvc` / служба `LdacSvc`: звук с конечной точки драйвера (или WASAPI loopback, WAV) → ресемплинг → LDAC + ABR или SBC → медиапакеты в драйвер (IOCTL) или в имитацию канала; читает `settings.json`, пишет статус для утилиты. |
| `tools/hci/` | Разбор журналов Bluetooth: `btvs` → pcap, ETL → btsnoop, декодер L2CAP/AVDTP/медиа. |
| `tools/ldacenc/` | WAV → LDAC-пакеты A2DP, симуляция радиоканала и ABR. |
| `ui/LdacConfig/` | Утилита настроек (WPF, .NET 10, тема Fluent): кодек, частоты, качество, выдержка после звука; текущее состояние — кодек, качество, громкость, AVRCP, служба. |
| `third_party/libldac` | AOSP `external/libldac` (Apache-2.0), коммит `eeee1a3f`. |
| `third_party/sbc_encoder` | SBC-кодер AOSP (`system/embdrv/sbc/encoder`, Apache-2.0), см. `SOURCE.md`. |
| `tools/stand/` | Подпись драйвера тестовым сертификатом, тестовая ВМ, нагрузка, замеры (`docs/test-stand.md`). |
| `tools/package/`, `installer/` | Сборка пакета установки и сам установщик (`install.cmd`, `uninstall.cmd`). |
| `third_party/compat` | Шимы, чтобы libldac собирался MSVC. |

## Сборка

```bat
build.cmd
```

Собирает C-часть (CMake + Ninja из Visual Studio, находится через `vswhere`) и запускает тесты. Утилита настроек:

```bat
dotnet build ui\LdacConfig -c Release
```

Драйвер (нужны WDK 10.0.26100+ с ACX 1.1 и компонент VS «Windows Driver Kit»), результат — `build\LdacA2dp\<Configuration>\LdacA2dp\` (`.sys`, `.inf`, `.cat`, без подписи):

```bat
build_driver.cmd Debug
```

## Пакет установки

```bat
powershell -ExecutionPolicy Bypass -File tools\package\make-package.ps1
```

Скрипт собирает службу (с тестами), Release-драйвер и подписывает его тестовым сертификатом. Утилиту настроек он публикует одним самодостаточным exe. Результат — `build\package\LdacA2dp-<версия>\` и `.zip`: `install.cmd`, `uninstall.cmd`, `README.txt` для пользователя (`installer/`), драйвер, `ldacsvc.exe`, `LdacConfig.exe`.

- **`install.cmd`** просит права администратора и проверяет Windows 11 22H2+. Для драйвера с тестовой подписью он требует включённый тестовый режим, но сам его не включает. Дальше доверяет тестовому сертификату пакета и ставит файлы в `%ProgramFiles%\LdacA2dp`. Драйвер ставится на поддерживаемые наушники, служба `LdacSvc` регистрируется с адресом наушников, которые взял драйвер. Ещё создаются ярлык в «Пуске» и запись в «Приложениях». Повторный запуск обновляет установку на месте.
- **`uninstall.cmd`** (или «Параметры → Приложения») убирает службу, все пакеты драйвера (наушники возвращаются на драйверы Windows), сертификат, файлы, ярлык и запись. Настройки в `%ProgramData%\LdacA2dp` остаются, `-RemoveSettings` удаляет и их.

Проверено на стенде: удаление ручной установки, установка, удаление через запись «Приложений», повторная установка и обновление поверх.

## ldacenc

```bat
build\ldacenc.exe in.wav --quality hq|sq|mq|abr [--mtu 679] [--raw out.ldac] [--packets out.bin] [--link 0:1500,5:550,20:1500]
```

`--link` задаёт пропускную способность канала по времени (секунда:кбит/с); в режиме `abr` глубина очереди передачи управляет адаптивным битрейтом libldac так же, как на Android.

Проверенные результаты (96 кГц / 24 бит, MTU 679): HQ 990, SQ 660, MQ 330 кбит/с; 44.1 кГц SQ 606 кбит/с. ABR: HQ → SQ → Q0 (492) → Q1 (396) → MQ при сужении канала, обратный подъём примерно через 6 с стабильной связи на каждую ступень.

## ldacsvc

```bat
build\ldacsvc.exe --address 12:34:56:78:9A:BC --source loopback --sink null --link 0:1500,8:450,16:1500
```

Службой Windows (`LdacSvc`, автозапуск, от SYSTEM; нужны права администратора):

```bat
build\ldacsvc.exe install --address 12:34:56:78:9A:BC [--source endpoint|loopback[:имя]]
build\ldacsvc.exe uninstall
```

Служба ждёт устройство `LdacA2dp` и держит сессию: после разрыва связи, сна или перезапуска драйвера начинает заново. Поток, который подняли сами наушники, она подхватывает за секунду. Свой CONNECT служба привязывает к подключению Bluetooth. Если через 2 с после подключения наушники не открыли поток сами, его открывает служба; пока наушников нет, она их не вызывает. Проверено на стенде с JBL Live 780NC: выключение, 66 с без связи, включение — поток снова идёт в ту же секунду, когда наушники подключились. Неудачные попытки при подключённых наушниках повторяются с паузой до минуты. Изменения из утилиты настроек применяются на лету: частота, каналы и кодек пересогласуют поток, качество и ABR меняют только кодер. Поток, поднятый драйвером при старте с чужими настройками, служба один раз пересогласует под свои. При удалении или обновлении драйвера служба закрывает дескриптор (уведомление query-remove), поэтому перезагрузка не нужна. Журнал — `%ProgramData%\LdacA2dp\ldacsvc.log`.

`--sink driver` (по умолчанию) работает с установленным драйвером LdacA2dp, `--sink null` имитирует радиоканал и позволяет проверить всё без драйвера. `--source endpoint` (по умолчанию с драйвером) берёт звук, который приложения выводят на конечную точку драйвера «Наушники (LDAC A2DP Source)»: START уходит, как только пошли данные, SUSPEND — через 3 с после того, как они перестали идти. `--source loopback[:имя устройства]` захватывает то, что играет на другом устройстве вывода, `--source wav:файл` воспроизводит файл в реальном времени; для них START отправляется при появлении звука, SUSPEND — после 3 с тишины; ABR не поднимает качество выше выбранного в настройках.

## Статус этапов

- [x] Этап 2: libldac собран под Windows, утилита кодирования, размеры пакетов под MTU.
- [x] Этап 3: логика AVDTP проверена на симуляторе (LDAC, откат на SBC, пиры AVDTP 1.2, конфигурация со стороны наушников, delay report, таймауты).
- [x] Этап 6 (часть): утилита настроек с состоянием службы, AVRCP и громкости; формат настроек — `docs/settings-format.md`; пакет установки (`tools/package/make-package.ps1`, `installer/`).
- [x] SBC на JBL Live 780NC: служба по настройке пересогласует поток (SBC 48 кГц, Joint Stereo, bitpool 53, 5 кадров на пакет, 357 кбит/с), передача без отказов, на слух чисто; AVRCP работает и с SBC.
- [x] Этап 1: эталонная сессия LDAC с JBL Live 780NC через `btvs` — `docs/jbl-live-780nc.md`.
- [x] Проверка декодированием: LDAC — открытым libldacdec (собирается MSVC скриптом `tools/ldacverify`), SBC — ffmpeg; результаты в `docs/verification.md`.
- [x] Этап 4: KMDF-драйвер `driver/LdacA2dp` работает на железе (тестовая ВМ, адаптер Realtek 5.4, JBL Live 780NC, 22.10.2026): сам согласует LDAC 96 кГц / MTU 679 / задержка 150 мс, звук от `ldacsvc` слышен в наушниках, 3000 пакетов без потерь. ABR на канале VirtualBox держит SQ–Q0.
- [x] Служба кодирования `ldacsvc`: LDAC и SBC, проверена с имитацией канала на WAV и живом звуке (loopback), статус отображается в утилите; SBC сверен декодером ffmpeg (SNR 60.9 дБ). Тесты `service_tests`. На железе работает с драйвером, в том числе как служба Windows.
- [x] Тестовый стенд: ВМ VirtualBox с USB-адаптером Realtek, `docs/test-stand.md`.
- [x] Этап 7 (часть): ноутбук (адаптер Intel) вместо ВМ и сравнение с Alternative A2DP — `docs/real-machine.md`: тот же LDAC 96 кГц, наш ABR держит SQ/Q0 без отказов там, где Alternative A2DP сообщает о перегрузке; абсолютная громкость; сон (Modern Standby) и выключение наушников во время музыки отработаны; на слух «так же или лучше». Charge 6 и LIVE660NC не проверяются: у них нет LDAC.
- [ ] Этап 7 (часть): нагрузка под Driver Verifier (40 мин: воспроизведение, пауза, громкость, перезапуски устройств и службы) без нарушений и утечек. После перезагрузки ВМ наушники, поток, AVRCP и служба поднимаются сами. Ещё не проверены другие наушники, SBC на настоящих наушниках, сравнение с Alternative A2DP.
- [x] Этап 6 (часть): служба `LdacSvc` — автозапуск, переподключение, настройки на лету, освобождение драйвера при удалении; проверено на стенде. Выключение и включение наушников проверено; не проверены выход из зоны связи и сон. Ещё не сделано: INF-пакет вместе со службой и утилитой, AVRCP.
- [x] Этап 5 (часть): конечная точка Windows «Наушники (JBL Live 780NC)» — ACX-схема в самом драйвере, PCM уходит в службу по `IOCTL_LDACA2DP_READ_PCM`, кодирование остаётся в службе (вариант C, `docs/stage5-audio-options.md`). Поток держится в START, пока у Windows открыт поток конечной точки (пауза в плеере не обрывает звук). Работает на стенде. Конечная точка называется по имени наушников («Наушники (JBL Live 780NC)»). AVRCP свой: абсолютная громкость (ползунок Windows ↔ громкость наушников), кнопки наушников как медиаклавиши Windows (VHF).
