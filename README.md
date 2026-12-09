# ElvUI 16.04 — WoW 3.3.5a (WotLK / WoW-Prime) Port

> **Pre-release / Beta build.** Активно дорабатывается и тестируется на WoW 3.3.5a (12340) / WoW-Prime.

Порт современного **ElvUI 16.04** на клиент **World of Warcraft 3.3.5a (Interface 30300)** с нативной адаптацией под Lua 5.1, Blizzard 3.3.5a API и серверные модули WoW-Prime.

## Основные возможности

- **Compat335-слой (`ElvUI_Libraries`):** эмуляция современных `C_*` API, `FileDataIDs`, виджетов, аур (`UnitAura` с детерминированными `auraInstanceID` и боевыми фильтрами), без утечек памяти и taint.
- **Нативные скины 3.3.5a (`Skins335`) + WoW-Prime:** полная поддержка окон 3.3.5a, включая `CharacterFrame` / вкладку «Валюта» (`TokenFrame`), `SpellBookFrame` (`PrimeRetinueFrame`), `PrimeAuctionHouse`, `PrimeBarber`, `WorldMapFrame` (`Skin335` + корректный масштаб/страта выпадающих списков карт и локаций) и меню ESC с кнопкой «Магазин».
- **Серверный прислужник WoW-Prime («Череп-страж»):** интегрированы юнит-фрейм `PrimeSkullUnitFrame` (`ElvUF_PrimeSkullMover`) и панель способностей `PrimeSkullBarFrame` (`ElvBar_PrimeSkull`) с настройками в `/ec`.
- **Миникарта и QoL:** нативное меню по СКМ с пунктами «Режим фарма» и «Магазин», `FogClear335` (раскрытие карты), круглый режим миникарты, нативный экран `/afk`, корректные чекбоксы Ace3 и правый клик по рамкам юнитов.

## Установка

1. Скачайте архив `ElvUI-v16.04-335a-beta.1.zip` из раздела **Releases**.
2. Распакуйте папки `ElvUI`, `ElvUI_Libraries` и `ElvUI_Options` в `Interface\AddOns\`.
3. **Полностью перезапустите клиент WoW** (для новых файлов одного `/reload` в 3.3.5a недостаточно).
4. В игре откройте настройки командой `/ec`, а режим перемещения фреймов — `/moveui`.
