# Lenovo Legion — Tiger Lake-H I2C / Synaptics

Это небольшой проект интеграции и воспроизводимой сборки VoodooI2C для Lenovo Legion на Intel Tiger Lake-H. Первая целевая машина — i5-11400H, Intel Serial IO `I2C1 = 8086:43E9`, subsystem `17AA:3814`, Synaptics `SYNA2BA6` (`PNP0C50`).

**Важно: это не новый самописный I2C-движок и не готовый бинарный kext.** Правильный контроллерный драйвер уже появился в официальном upstream VoodooI2C. Этот проект фиксирует подходящую версию исходников, проверяет семейный PCI match, готовит зависимости и собирает единый набор `VoodooI2C + VoodooI2CHID` для дальнейшей проверки на реальном Legion.

## Что мы нашли

25 октября 2026 года в upstream был принят [PR #586](https://github.com/VoodooI2C/VoodooI2C/pull/586). Он добавил поддержку Tiger Lake-H, Alder Lake и Raptor Lake, а также обновил VoodooGPIO для соответствующих платформ. В закреплённом upstream commit от 1 декабря 2026 профиль Tiger Lake-H присутствует уже в `VoodooI2C.kext/Contents/Info.plist`.

Профиль использует:

```text
IOPCIMatch          = 0x43e88086&0xFFFCFFFF
I2CClkRate          = 133000000
I2CSdaHoldTimeNs    = 42
I2CSdaFallingTimeNs = 171
I2CSclFallingTimeNs = 208
```

Маска `0xFFFCFFFF` покрывает `8086:43E8`, `43E9`, `43EA`, `43EB`, но не `43EC`. Subsystem ID намеренно не ограничивается — это профиль семейства контроллеров, а не только одной платы Lenovo. Параметры тактирования совпадают с Intel LPSS BXT I2C profile в Linux v6.17.

**Не путать две частоты:** `133 MHz` — опорная частота контроллера, а `400 kHz` (`SPED = 0x00061A80`) в твоём DSDT — скорость I2C-шины самого тачпада.

## Данные конкретного Legion из DSDT и IORegistry

- PCI: `8086:43E9`, адрес `00:15.1`, subsystem `17AA:3814`.
- ACPI-путь PCI: `\_SB.PC00.I2C1`.
- Тачпад: `\_SB.PC00.I2C1.TPD0`.
- При `TPTY == 2` прошивка выставляет `_HID = SYNA2BA6`.
- `_CID = PNP0C50` — стандартный I2C-HID compatible ID.
- `I2CX = One`, `BADR = 0x2C`, `SPED = 0x00061A80` (400 kHz), `HID2 = 0x20`.
- Firmware `_DSM` вызывает `HIDD(...)` для получения HID descriptor. Его нельзя бездумно заменять чужим SSDT.
- `_CRS` строит I2C resource через `I2CM(...)` и добавляет interrupt resource в зависимости от `TPDM`.

Для первого запуска выбран `VoodooI2CHID`, потому что ACPI сообщает `PNP0C50`. Это подтверждает класс Microsoft I2C-HID, но **не доказывает**, что все особенности конкретной прошивки Synaptics уже проверены. VoodooI2CSynaptics может быть отдельным дальнейшим экспериментом, если generic HID привяжется, но не будет корректно читать touch reports.

## Почему старого VoodooI2C 2.9.1 недостаточно

В исходниках тега `v2.9.1` отсутствует Tiger Lake-H PCI personality. Кроме того, старый `getBusConfig()` определяет тактовую частоту через прежнюю таблицу ACPI-имён и не использует новый набор controller personality timing properties. Редактирование только `Info.plist` внутри старого бинарника не обновляет C++-код драйвера.

Закреплённый исходник содержит актуальную property-driven настройку `I2CClkRate`, SDA hold и falling times, а также Tiger Lake-H personality и обновлённый VoodooGPIO submodule.

## Состав проекта

- `profiles/VoodooI2CPCITigerLakeHController.plist` — отдельный документированный фрагмент семейной personality.
- `scripts/prepare_upstream.sh` — получает закреплённый upstream commit, его submodules и MacKernelSDK.
- `scripts/apply_tglh_profile.py` — проверяет профиль или добавляет его в checkout, если в будущем будет использована близкая ветка без этой personality. На закреплённом commit он должен завершиться сообщением `already present`.
- `scripts/verify_source.py` — проверяет свойства драйвера, значения personality, закреплённые submodules и границы PCI mask.
- `scripts/verify_lenovo_dsdt.py` — read-only проверка фактов из MaciASL DSL без изменения таблицы.
- `docs/first-boot-test-plan.md` — контрольные точки и интерпретация логов первого запуска.
- `scripts/build_release.sh` — собирает core и встроенные зависимости, а также отдельный `VoodooI2CHID.kext` на macOS с Xcode.
- `tests/test_family_match.py` — проверяет маску `43E8–43EB` и исключение соседних ID.

## Подготовка исходников на macOS

Нужны macOS, Xcode, Command Line Tools, `git`, `curl` и Python 3.

Из распакованной папки проекта выполни:

```sh
./scripts/prepare_upstream.sh
```

Скрипт закрепляет VoodooI2C на commit:

```text
3e30404d201626a322660dd13e6902805035ea2c
```

Он также инициализирует submodules, в том числе VoodooGPIO на commit `d415406ecf25b5e322d3db9a4abab5719106fac1`, и закрепляет MacKernelSDK на `3f750085caa17ec3a7880f11c11bf4f48cd6a164`.

Затем скрипт сообщит, если отсутствует VoodooInput build SDK. Это отдельная upstream-зависимость. В таком случае выполни официальный bootstrap, который использует автор VoodooI2C:

```sh
cd "$(pwd)/upstream/VoodooI2C"
src=$(/usr/bin/curl -Lfs https://raw.githubusercontent.com/acidanthera/VoodooInput/d897813718c2ef9ad143b6a86240fe52dcb1693e/VoodooInput/Scripts/bootstrap.sh)
eval "$src" && mv VoodooInput Dependencies
```

После этого повтори `./scripts/prepare_upstream.sh`. Bootstrap получает официальный prebuilt VoodooInput SDK для конфигурации Release; он не является Lenovo-specific изменением.

Оригинальную DSDT, которую ты передал для анализа, можно проверить без редактирования:

```sh
python3 scripts/verify_lenovo_dsdt.py "/путь/к/System DSDT.dsl" --require-exact-hash
```

Проверка сравнивает SHA-256 с исходным файлом и подтверждает значения `SYNA2BA6`, `PNP0C50`, `I2C1`, `BADR`, `SPED`, `_DSM` и `_CRS`. Для DSDT другого ноутбука убери `--require-exact-hash`; скрипт лишь проверяет признаки и ничего не меняет.

## Сборка

На том же Mac выполни:

```sh
./scripts/build_release.sh
```

Основной Xcode target имеет зависимости на VoodooGPIO, VoodooI2CServices и satellite-проекты, включая VoodooI2CHID. Скрипт проверит и соберёт `x86_64` Release и положит результаты в:

```text
build/Products/VoodooI2C.kext
build/Products/VoodooI2CHID.kext
```

Внутри `VoodooI2C.kext` должны находиться плагины `VoodooGPIO.kext`, `VoodooI2CServices.kext` и `VoodooInput.kext`. Это **unsigned test build**, а не готовый подписанный релиз. Сборка должна быть проверена `xcodebuild` на macOS; этот пакет не содержит собранных бинарников и не утверждает, что прошёл hardware test на Legion.

## Первый тест в EFI

Подробные контрольные точки и команды логирования есть в `docs/first-boot-test-plan.md`.

Не заменяй рабочую EFI целиком. Сделай резервную копию `EFI` и меняй только I2C input stack.

1. Использовать собранный `VoodooI2C.kext` и `VoodooI2CHID.kext` из одного checkout.
2. В Kernel → Add добавить `VoodooI2C.kext`, `VoodooI2CHID.kext`, а также вложенные плагины core: `VoodooGPIO`, `VoodooI2CServices`, `VoodooInput`.
3. Оставить `VoodooPS2Controller` и `VoodooPS2Keyboard` для клавиатуры. Не допускать одновременной обработки тачпада через PS/2: PS/2 mouse/trackpad plugins отключены.
4. Для первого smoke test оставить `-vi2c-force-polling`.
5. Не добавлять `VoodooRMI`/`VoodooSMBus` для этой I2C-HID ветки.
6. Пока не применять экспериментальный `SSDT-TPD0-I2C1` и не переименовывать `_CRS`/`_DSM`. Сначала проверить, что новая версия ядра контроллера обнаруживает PCI I2C1 и публикует ACPI child. В оригинальном DSDT уже есть `TPD0`, `PNP0C50`, I2C resource и firmware `_DSM`.

## Диагностика после первой загрузки

Сначала проверить загрузку:

```sh
kmutil showloaded | grep -iE 'VoodooI2C|VoodooGPIO|VoodooInput|VoodooI2CHID'
```

Затем посмотреть недавние сообщения ядра:

```sh
log show --last 5m --style compact --predicate 'eventMessage CONTAINS[c] "VoodooI2C" OR eventMessage CONTAINS[c] "VoodooGPIO" OR eventMessage CONTAINS[c] "SYNA2BA6"'
```

Разделять неисправность по уровням:

- **Core kext не загружен:** проблема сборки, dependency order, kernel compatibility или OpenCore injection.
- **Core загружен, но нет PCI I2C controller/nub:** personality или PCI match.
- **Controller есть, но не появляется TPD0 device nub:** ACPI `_CRS`, GPIO interrupt resources или device publication.
- **TPD0 nub есть, но VoodooI2CHID не привязывается:** HID descriptor / compatible matching.
- **HID service есть, но нет движения:** polling, report parsing или несовместимый Synaptics report protocol.

Проверить курсор, click, двухпальцевую прокрутку, затем отдельно сон/пробуждение. Не менять одновременно boot-args, ACPI и версии драйверов — иначе будет невозможно понять, какой слой исправил или сломал работу.

## Насколько решение обобщается

Контроллерный PCI match применим к Intel `8086:43E8–43EB` с Tiger Lake-H LPSS IP. Он не привязан к Lenovo subsystem ID `17AA:3814`, так что подходит участникам семейства контроллеров в других OEM-машинах. Но это **не универсальный драйвер для всех тачпадов**: ACPI path, GPIO wiring, device descriptor и protocol различаются между ноутбуками. У каждого устройства должны быть проверены свои DSDT/SSDT и HID reports.

## Границы результата

Это reproducible source/build enablement package, не новый авторский C++ driver и не подтверждённый фикс тачпада. Upstream уже содержит сам контроллерный код для семейства; наша задача — собрать его правильно и отдельно довести Lenovo `SYNA2BA6` ACPI/HID matching, если после запуска controller core он всё ещё не заработает. Графика, WhateverXe, NullMoth, Wi-Fi, звук, Windows-раздел и остальная EFI не модифицируются этими скриптами.

## Публикация на GitHub

В репозитории есть скрипт публикации и CI-проверки. Установи Git и GitHub CLI, выполни авторизацию `gh auth login`, затем из каталога проекта запусти:

```sh
./scripts/publish_github.sh
```

По умолчанию скрипт создаст публичный репозиторий `legion-tglh-i2c` в авторизованном аккаунте, отправит ветку `main` и опубликует `v0.1.0` с архивом исходников. Перед запуском прочитай `PUBLISH.md`. Для приватного репозитория используй `GITHUB_REPO_VISIBILITY=private`. Первый релиз содержит только исходники и документацию — это не собранный и не проверенный на железе kext.
