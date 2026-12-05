# Doodle Rising · Почтовые маршруты

План полной переработки портретной аркады. Откройте [интерактивный макет](prototype.html) в браузере. В нём можно выбрать район, провести письмо через развилку, получить награду, примерить облик и сменить тему. Макет показывает интерфейс и состояния, физика прыжков остаётся задачей реализации.

## Что меняется для игрока

Игрок выходит на маршрут, подбирает письмо и решает, доставить его ближайшему адресату или рискнуть ради доставки через портал. Доставка открывает новые районы и облики. После полёта экран результатов показывает сразу три вещи — результат, что заработано и к какой цели приблизился игрок.

Автопрыжок, перенос через боковой край, бросок обычного письма, «Взлёт», семь районов и шесть испытаний уже существуют. Переработка связывает их через выбор направления доставки, новую навигацию и единый язык подсказок. Старые рекорды, марки, облики и районы доступны после обновления.

### Три вида полёта

| Вид | Цель | Вход |
| --- | --- | --- |
| Свободный полёт | Рекорд высоты и доставки по пути. Действующий баланс марок сохраняется до замеров | «В полёт» с главной, старт из последнего выбранного открытого района |
| Контракт | Одна цель, район и известная заранее награда за первое выполнение | Карта → контракт. После завершения можно сразу повторить или открыть следующий |
| Маршрут дня | Одинаковая последовательность участков по локальному ключу дня и фиксированный старт. Личный лучший результат за день | Карта → маршрут дня. Отдельная итерация после стабилизации контрактов |

### Доставка с развилкой

1. Игрок подбирает письмо. Конверт появляется на курьере и раскрывает диагональную цепочку ступеней. Ближайшая цель отмечена стрелкой и пиктограммой ящика.
2. На подходящих участках после обучения появляется второй адрес через портал. Перед выбором игрок видит оба значка — ящик рядом, портал дальше и выше. Контракты с одним обязательным адресом показывают его сразу.
3. Местный ящик даёт обычную доставку. Вход в портал переносит письмо в другой район. Знак меняется на адресата в новом районе. Если игрок пролетел мимо портала, он может продолжить к местному ящику, пока тот доступен.
4. Награда за дальний адрес — прогресс контракта и бонус к счёту как первая гипотеза баланса. Разовый новый облик и район показываются до выбора контракта. Утерянное письмо закрывает только боковые ступени, основной маршрут остаётся проходимым.

Портал появляется на боковой крыше с проверенным просветом. Случайные порталы предпочитают районы, которые игрок ещё не посетил за этот забег, включая закрытые для старта. В контракте «Между мирами» путь с письмом ведёт с пляжа в Лунную оранжерею. Подход к указателю считывается с направления, формы и подписи, цвет усиливает сигнал.

## Дизайн экранов

| Экран | Компоновка, действие и состояния |
| --- | --- |
| Главная | Наверху название и крупный рекорд без подложки, отдельно справа стеклянная кнопка солнце/луна. Курьер в центре иллюстрации. «В полёт» в нижней трети, под ним компактные действия «Карта», «Облики» и «Настройки» без общей рамки. Новый профиль вместо рекорда видит «Первый полёт» |
| Карта | Карточки районов выглядят как почтовые открытки. Выбор показывает цель, условия открытия и награду. Заблокированный район можно осмотреть, а основное действие ведёт к доступному контракту, который его откроет |
| Полёт | Сверху — высота, компактные заряды «Взлёта» и пауза. При пустых зарядах «Взлёт» приглушён, при готовности появляется подпись «Удерживать». Центр свободен для считывания траектории. Указатель письма вторичен к конверту на персонаже и знаку назначения |
| Пауза | «Продолжить» в фокусе по умолчанию. «Начать заново» и «В меню» с действующим правилом сохранения результатов. Escape / назад возвращает в полёт. После ухода приложения в фон полёт продолжает игрок |
| Результат | Первым виден итог, затем причина завершения, высота, доставки, марки и следующее открытие. Новая награда показывается один раз. «Ещё полёт» и «К карте» видны без прокрутки на базовом портретном размере |
| Облики | Полный каталог со свайпом, крупными стрелками и счётчиком. Состояния «Надет», «Надеть», «Купить» и «К испытанию». Цена и источник открытия видны до покупки. Кнопка спускает к условию контракта, если облик выдают за прохождение |
| Настройки и помощь | Управление, музыка и эффекты, производительность, оформление, «Как играть» и конфиденциальность. Три коротких наглядных упражнения — движение, бросок и доставка. Смена качества сразу обновляет спокойный фон макета или игры |

### Визуальный язык «Почтовый альбом»

- **Материалы.** Мягкие бумажные края, объём через два тона поверхности и короткую тень. Светлая бумага `#FAF3E6`, чернила `#243631`, хвоя `#214F43`, терракота `#AC4E36`, золото маршрута `#FFD27B`. Ночная бумага `#202D30`, светлый текст `#FBF0DD`. Стекло используется для небольших управляющих кнопок в меню с достаточно плотной подложкой. Полёт использует стабильные фоны UI без размытия в реальном времени.
- **Типографика.** Golos Text, прямые начертания, табличные цифры рекорда. Базовые роли при макете шириной около 390 логических единиц — название 42–48, рекорд 30–34, заголовок 24–28, обычный текст 15–16, вспомогательный 12–14. Для русских длинных названий карточки растут по высоте. У читаемого текста контраст от 4,5:1. У кнопки темы и иконок есть доступные имена и фокус.
- **Геометрия.** Сетка 8, внешний отступ 20, радиусы кнопок 18–24 и карточек 22, мишени касания не меньше 48×48 логических единиц. На широком экране поле полёта остаётся портретным, интерфейс учитывает безопасные зоны, физическое расстояние до переноса через край неизменно.
- **Различия поверхностей.** Постоянная — плоский край. Движущаяся — шевроны. Ломающаяся — нарисованная трещина и короткий звук смятия. Батут — округлая верхушка и сжатие при контакте. Почтовая ступень — пунктирная строчка и иконка конверта. Формы различимы независимо от темы и качества.
- **Персонаж и звук.** Пять хорошо читаемых силуэтов — набор высоты, вершина прыжка, падение, касание и бросок. «Взлёт», доставка и портал получают отдельные жесты. Анимация меняет рисунок и звук, физический хитбокс остаётся стабильным. Музыка и эффекты регулируются отдельно. В режиме уменьшенного движения убираются параллакс и пульсация декора, игровые предупреждения сохраняются.

### Районы

| Район | Фон и свет | Платформы, почта, враги | Особенность маршрута |
| --- | --- | --- | --- |
| Бумажный город | Кремовый рассвет, терракотовые крыши | Черепица, красный ящик, бумажный патруль | Спокойная первая доставка и одна учебная развилка |
| Приливный пляж | Молочный туман, бирюзовый прилив | Настилы и буи, ящик-ракушка, крабы и чайки | Поочерёдные низкие и высокие боковые прыжки |
| Лунная оранжерея | Шалфей, стёкла, рассеянный лунный свет | Листья, ящик-бутон, мотыльки | Боковой подброс семенем и короткие диагонали |
| Медный закат | Мягкое золото каньона, медные силуэты | Клёпаные уступы, тубус, медные змеи | Читаемые длинные диагонали и щит на боковой ветке |
| Северные льдины | Сине-серый полумрак, тонкое сияние | Матовый лёд, полярный ящик, льдистые планёры | Связки платформ с выходом за экран и возвратом с другого края |
| Звёздная станция | Сливовая ночь, подсветка приборов | Посадочные площадки, модуль приёма, бумажные дроны | Движущиеся боковые цели с видимой траекторией |
| Сад фонарей | Розовый сумрак, мягкий янтарь | Ветки, фонарь-почта, ночные светляки | Финальная эстафета с несколькими доставками |

Для каждого мира ограничить фон тремя крупными различимыми слоями. Игровые крыши, враги и интерактив следуют общей визуальной грамматике. Силуэты сверяются на одном снимке всеми семью палитрами.

## Реализация и чек-лист

### 1 · Вертикальный срез в Бумажном городе

- [ ] Собрать токены оформления поверх `FlightUI`, состояния фокуса, светлую и тёмную темы и безопасные зоны. Обновить главную, игровой HUD, паузу и результат.
- [ ] Расширить текущие `paper_mail.gd`, `mail_pointer.gd` и `portal.gd` двумя адресами и явными состояниями письма. Одна доставка закрывает обе ветки и начисляет награду один раз. После перехода через портал назначение обновляется.
- [ ] Раскладывать крыши участками с разными высотами, смещениями и выходами на края. Валидатор строит граф достижимости по физике, проверяет безопасный запас после платформы и перенос через границу. Проходимость обязательного маршрута проверяется с исключёнными ломающимися крышами и батутами.
- [ ] Проверить событие «падение на обучении» до ящика и после первой встречи с врагом. Возвращать на безопасную крышу с письмом, без потери заряда. Переупорядочить подсказки — движение, доставка, прицеливание, «Взлёт». После первых действий больше не открывать текст поверх игрового поля.
- [ ] Враг владеет одной зоной, одним путём движения и одним экземпляром. Предупреждение появляется до рывка. Покрыть повторные входы и выходы из зоны камеры, перенос, паузу, очистку сцены и удаление опорной платформы.
- [ ] Критерий готовности — с чистого профиля можно выполнить первую доставку, повторить полёт, выбрать альтернативный адрес, пережить падение при обучении и пройти участок через край. Для обоих адресов проверены выход из полёта, повтор и отсутствие дублей наград.

### 2 · Карта, контракты и коллекция

- [ ] Объединить доступ к районам и испытаниям. Сделать единый экран карты и страницу награды, преобразовать имеющуюся цепочку из шести испытаний с сохранением идентификаторов. В магазине оставить марки, примерку и переход к наградному контракту.
- [ ] Добавить версию формата сохранения в `game_state.gd`. Протестировать загрузку чистого, старого, частично заполненного и повреждённого сохранения. Сохранить рекорды, разблокировки, накопленную валюту, надетый облик и управление.
- [ ] Собрать под новую систему все семь районов. Для каждой цветовой темы проверить силуэты платформ, зоны предупреждений, ящики, порталы, подсказки и блики на тёмном фоне.
- [ ] В плейтесте 10–20 новичков замерить первые три полёта, долю первой доставки, время до неё и прогресс к первому облику. Пилотная цель — не менее 8 из 10 делают первую доставку без устной подсказки за три полёта. Если марки почти не начисляются, проверить вариант открытия первого облика за пять доставок. Повторные прохождения одноразовых наград не дают.

### 3 · Техническая полировка и выпуск

- [ ] Сделать матрицу `платформа × ввод × тема × качество` для Windows x64, Web, Android ARM64 и iOS. На Windows — клавиатура, мышь и геймпад, на мобильных — тапы, свайп, наклон, прерывания и безопасные зоны, в Web — ещё клавиатурный фокус и возобновление после переключения вкладки.
- [ ] Замерить время кадров и память в 15-минутном забеге. Стартовый ориентир — 60 FPS на среднем профиле и стабильный режим 30 FPS на слабых мобильных устройствах, без изменения скорости симуляции. Киносвет добровольный, с бюджетом на свет, частицы и размер текстур. Замеры нагрева делать на физических устройствах на этапе подготовки релиза.
- [ ] Пересобрать четыре экспорта только после утверждения дизайна и прохождения проверок. Использовать текущий [чек-лист проекта](../../README.md), обновить тексты и кадры магазинов. Для мобильного выпуска остаются подписи владельца и публичная политика конфиденциальности.

### 4 · После базового релиза

- [ ] Добавить маршрут дня с личным рекордом, потом проверить, хотят ли игроки делиться кодом маршрута или рекордом. Соревнования и внешние сервисы отдельным этапом.
- [ ] Рассматривать необязательную рекламу за награду после замеров экономики и удержания. Новые режимы продолжаются отдельно от основной ветки.

## С чего начать в Godot

Главная и темы — [`main_menu.gd`](../../scripts/main_menu.gd), [`interface.gd`](../../scripts/interface.gd), [`theme.tres`](../../ui/theme.tres). Маршрут — [`game.gd`](../../scripts/game.gd), [`world_style.gd`](../../scripts/world_style.gd), [`paper_mail.gd`](../../scripts/paper_mail.gd), [`mail_pointer.gd`](../../scripts/mail_pointer.gd) и [`portal.gd`](../../scripts/portal.gd). Контракты и сохранение — [`contracts.gd`](../../scripts/contracts.gd), [`flight_contract.gd`](../../scripts/flight_contract.gd), [`game_state.gd`](../../scripts/game_state.gd). Первый рабочий этап ограничен одним районом и одним полностью проходимым сценарием из этого плана.

### Почтовая арка

[`postal-portal.webp`](../../ui/worlds/postal-portal.webp) создана встроенным ImageGen по иллюстрации Бумажного города. В игре портал подписан названием района, а цвет внутри арки берётся из его палитры.

> Generate ONE isolated game sprite, a magical POSTAL DOORWAY / folded-paper transit arch for Doodle Rising. Use the supplied Paper City screenshot exclusively as Art Direction reference for tactile soft rounded paper-and-clay aesthetic. Straight front view, symmetrical compact doorway, slightly taller than wide, distinctly door-shaped with two sturdy short dimensional pillars and a curved rounded top. Use cream parchment panels over a deep forest-teal inner rim and terracotta folded external corners. At top a small round burnt orange postal wax seal with a simple ivory envelope impression, understated. The opening is a filled solid deep desaturated night-blue/teal magical interior, with one simple glowing off-white curved streak and one small folded paper plane silhouette going forward. Interior stays fully contained inside arch. Base a shallow folded paper sill, never a large plinth. Chunky readable silhouette, matte paper fibers, gentle warm edge light, finish like the adjacent buildings in the reference. The art must read when reduced to 50px on screen, minimal decorative detail. Clean full edge and transparent alpha surrounding the object with padding on all sides. No text, numbers, copy, typography, no extra objects or fugitive sparkles, no characters, no architecture or ground outside the arch, no shadow outside the silhouette, no simulated checkerboard, no background. Output one front-facing full object.

### Происхождение иллюстрации

[`paper-city.jpg`](paper-city.jpg) создана встроенным ImageGen специально для направления «Почтовый альбом».

> Create original polished game art for Doodle Rising, a cozy vertical arcade about a tiny postal courier who climbs rooftops. Portrait editorial illustration 2:3 aspect ratio, full bleed. Single world Paper City: small rounded terracotta and peach rooftops along the lower and middle side borders, folded paper roof edges and creamy plaster, slate teal shadows, dusty coral sunrise, sky softly fading from warm cream near horizon to sage-gray near top. Distant layered silhouette of rooflines, sparsely placed floating paper clouds. In lower-middle frame, one clearly visible whimsical tiny plump cream-yellow courier animal with a short navy postal cap, forest teal tunic, russet scarf, cream cross-body envelope satchel, round cheeks, soft rounded silhouettes, mid-jump, inviting expression. Save upper 28 percent and lower 19 percent as mostly calm low-detail sky or hazy pale hill shapes for live app typography and play button overlays. Small soft paper plane silhouettes only away from empty areas. Tactile finely grained matte paper and painted clay finish, restrained soft edges, rich curated editorial detail, production-ready premium cozy indiegaming menu illustration. Upper sky relatively bright to support dark overlay text. No letters, no text, no writing, no numbers, no UI, no logo, no borders, no mockup device, no photorealism.

### Фон главного меню

Отдельная [версия для игры](../../ui/menu/paper-city-menu.jpg) создана встроенным ImageGen по иллюстрации выше. Поверх неё Godot рисует анимированного курьера в выбранном облике.

> Edit the supplied Paper City visual concept into the actual main menu BACKGROUND PLATE for a cozy Godot game. Remove the entire courier animal including the cap, face, ears, clothing, bag, red scarf and feet. Fill the space seamlessly with desaturated, low-contrast distant paper rooftops and peach sunlight haze. No creature or figure anywhere, the animated courier will be placed by the engine. Preserve the reference composition, framing, portrait 2:3 aspect ratio, painted matte paper material, cream and sage sky, terracotta rooftops across the edges, and subtle folded paper planes in the sky. Make the center between 38% and 74% of image height calm in value with only hazy distant silhouettes, so an inserted small character has clear separation. Keep upper third and bottom 18% low contrast and mostly empty for typography and buttons. Keep the edges pleasantly detailed. No text, numbers, UI, logos, devices, frames, or marks. Original game background, high visual fidelity.

### Фоны в полёте

Бумажный город использует иллюстрацию главного меню. Для шести остальных миров встроенный ImageGen использовал её как визуальный референс. Иллюстрации лежат в [`ui/worlds`](../../ui/worlds). Godot подгружает фон при входе в район, меняет его кадрирование по мере подъёма и рисует два слоя лёгкой дымки.

Общая часть промпта для шести иллюстраций.

> Create one finished portrait 2:3 edge-to-edge background environment for the vertical platformer Doodle Rising. Use the supplied Paper City menu as a STYLE REFERENCE ONLY, reproducing the exact handcrafted material language: painted cut-paper diorama with imperfect matte fibrous edges, softly modelled clay-like volume, restrained tiny fiber grain, gentle warm scattered illumination, atmospheric perspective with four overlapping depths visible below, detailed physical foreground inserts and warmly hazed distant features. A tall viewpoint looking out over a truly vast world, with huge near objects rising out of the lower left and right edges, distant repeating silhouettes shrinking below soft fog, and a high view into space above. Full-bleed illustration. The center 45% of width must be a calm soft tonal passage with minimal small features across the entire height, for readable gameplay. Strongest textures on the outer edges and bottom, edges must be moderately low contrast overall. Leave upper 20% low-detail soft sky, fading naturally into distant haze. No people, creatures, playable platforms, discrete floating stepping stones, UI, text, letters, labels, signs, borders, black underlays, hard vector outlines, sharp neon, realism, or frames. Art direction for this specific world:

#### Приливный пляж

> The Tidal Beach is a subtropical archipelago seen from a high cliff path. Tall pale sandstone headlands and sea-weathered driftwood walls on the margins; on the far right a small hand-built cream and muted vermilion lighthouse tilts into soft sea breeze. Fragments of sea glass and coastal leaves on the edges, faded sandbars and foamy curved tide lines far below, huge coral turquoise sea disappearing into apricot sea mist, dawn with milky warm air. The main hues are pale aqua, seafoam, cream and dusty coral. Ocean vista and textured cliffs must unmistakably read as beach, no roof-city architecture.

#### Лунная оранжерея

> The Lunar Greenhouse is a colossal botanical conservatory suspended above the clouds. Massive antique sage-painted greenhouse ribs and translucent milk-glass housings stretch up from the left and right margins, with curled kraft paper fern fronds and ivy vines at their feet. Multiple distant glass domes shrink into soft mint mist under a small warm moon. Pastel sage, muted mineral teal, faded blue-green, ivory moonlight. Handcrafted aged glass and matte botanical texture create quiet depth. Bright enough for a cozy game, no darkness or luminous LED light, no buildings from the example.

#### Медный закат

> Copper Sunset is a very tall echoing canyon made of stacked softly rounded terracotta paper strata. Massive, weathered, tactile ochre mesas on the outside margins, sparse tiny grasses, worn corner folds and embossed copper seams, a small delicate suspended rope crossing at the far side only, a winding faded river far beneath and ranks of distant stone pillars fading into peach sunset. Upper sky dusty amber, muted blush, depth through amber haze. Give vertical sandstone faces large uninterrupted scale and no village buildings, keep it softly illuminated.

#### Северные льдины

> The Northern Floes is a colossal polar fjord viewed from atop a huge glacier. Overscale curved ice walls and muted layered blue-white paper fractures at the edges, small beautiful powdered snow drifts, translucent pale blue wedges with softly frosted matte surface. Multiple tiny distant peaks and fractured ice shelves sink far into silver fog underneath, and a faint soft jade aurora bends through the upper milky twilight. Frosted teal, slate pastel blue, white paper, faint peach horizon, beautifully soft and inviting. No cartoon snowy forest, no houses, no prominent flares in the center.

#### Звёздная станция

> Stellar Station is a cozy orbital observatory high above a flowing mass of moon-clouds, as tangible as a papier-mâché diorama. Curving ivory and lavender metal-paper ribs rise tall from both margins, with tiny aged brass fasteners, softly glowing portholes, folded rails and a distant small copper antenna at the far edge. Lower layers of round terraced observatory domes in cream-lavender haze, a large but gentle ringed paper planet thinly visible to the upper right, sparse dim pinprick stars. Pastel dusty plum, apricot haze, indigo mauve, warm brass. Otherworldly but inviting and luminous; no neon or harsh technical grids.

#### Сад фонарей

> Lantern Garden is the upper canopy of a colossal pink tree grove. Very tall branching slate-brown trunks, embossed paper bark and rounded clusters of dusty rose leaves frame the left and right. Far below, many smaller pink-and-sage canopies fade into a lavender valley; soft peach haze and only a handful of handmade amber hanging lanterns on the outer branches. Tactile velvet-matte foliage and curling paper leaves, muted apricot twilight, sage undertones. Quiet airy midline for gameplay. Distinct from a town, with layered garden terrain and gentle warmth even in the shade.

### Спрайты курьера

#### Новогодняя почта

Фон `ui/worlds/holiday.jpg` и облики `ui/courier/santa.webp` и `ui/courier/elf.webp` созданы встроенным ImageGen. Фон подготовлен в JPEG 960 × 1440, облики в WebP 384 × 384 с прозрачностью. Для обоих обликов референсом был `ui/courier/frost.webp`.

> Use case: illustration-story. Portrait 2:3 background for a cozy mobile vertical jumping game called Doodle Rising. A new district of Santa's winter post office viewed high from between two roofs in a picturesque Alpine Christmas village at winter blue hour. An immense updraft-filled valley beyond, with tiny homes and their chimney smoke far below, snow-dusted conifers, distant fir mountain silhouettes, and a quiet sky at the very top so ascent feels very tall. Close pastel terra-cotta and muted fir-green steep roofs, wooden eaves, larger fir branches, a modest string of warm gold fairy lights with only a sparse few glowing bulbs at the far left and right edges, softly lit amber windows around lower edges. Main playable middle 55 percent, across the entire vertical composition, has airy muted low-contrast bluish mist and a receding snowy valley, with no focal objects or bright lights in the middle; silhouetted detail lives on the edges and bottom. Gentle illustrated thin paper-grain and matte layered cut-paper and painted clay 2.5D look; rounded handcrafted architecture; watercolor-like pastel atmospheric perspective; warm cream and muted cranberry accents, frosted spruce greens, twilight periwinkle, golden window light. Cozy, elegant and softly lit, consistent palette, painterly shapes, clean readability. Edge to edge scene. This is a background, no characters, Santa, sleigh, text, frame, logos, UI, platforms, icons, readable signs, or foreground snowflakes; snow will be animated separately. No photorealism.

> Use case: identity-preserve. Edit the attached transparent game sprite for a festive outfit. Preserve the exact courier bunny's anatomy, open smile, face position and features, floppy ear, three-quarter angle facing right, hand and paw poses, running stride, size, silhouette proportions, camera, crop, clean edges, and beige envelope-shaped postal satchel. Keep the same tactile felt and matte painted-clay 2.5D look, warm soft studio light. Render a single isolated full-body sprite centered in a square with every toe, scarf tip, and hat within frame, true alpha transparency across the rest of the canvas. No backdrop, shadow, platform, text, logo, or extra character.

> Change the courier's clothes to a distinct Santa postal uniform: warm cranberry-red coat, cream shearling cuffs and hem, deep pine-green knitted scarf, small satin brass buckle visible by the satchel, red plush Santa cap with short drooping cone and small off-white pompom. Match the shape and height of the original hat closely so face and silhouette remain naturally aligned. No beard.

> Change the courier's clothes to a distinct Santa workshop elf uniform: deep emerald green felt coat with bright cuff edging, muted candy-cane striped cherry and ivory knit scarf, rounded short emerald elf cap with red upturned edge and a small functional gold bell. Keep the cap inside the current head area. Add subtle embroidered gold leaf trim on one cuff, preserve existing postal satchel. No beard.

Кадры анимации созданы встроенным ImageGen и сохранены в `ui/courier/santa_motion/` и `ui/courier/elf_motion/`. Первый референс — лист из шести поз обычного курьера. Второй — портрет соответствующего праздничного облика. Каждый кадр подготовлен в WebP 384 × 384 с общей линией подошв.

> Use case: identity-preserve. Produce one production-ready transparent sprite sheet as an edit/wardrobe transfer. Image 1 is the exact six-pose animation and framing guide. Image 2 is the costume, rabbit identity, color, fur, knit, and satchel reference. Repaint Image 1 with Image 2's wardrobe across all six poses, preserving every pose's joint positions and action, three-quarter right-facing camera, soft ivory-gold rabbit fur, floppy ear, short whiskers, rosy cheeks, envelope postal satchel, clothing materials, scale and rounded cozy matte 2.5D look. The output must be a landscape 3:2 image divided into exactly three equal columns and two equal rows, square cells with generous clear gutters, one whole isolated character per cell and nothing crossing cell boundaries. Top row left to right: standing with both feet flat and arms relaxed, rising with one knee raised and a small lifted fist, gliding downward with feet lower and both arms apart. Bottom row left to right: low crouching landing with both feet planted, winding up holding a single small ivory paper envelope in right/front paw by cheek, releasing with right/front paw stretched to the right and fingers open, no envelope in the release cell because the engine draws it. Preserve all fingers, toes, and scarf tips inside their own cells. Same outfit colors, recognizable face, line and size in every pose. Use brown fur-lined winter boots consistent with the guide's pose silhouettes. Characters should extend close to their cell's prescribed foot line, keeping transparent gaps of at least 14 pixels on every side. True alpha with completely transparent background, no guide background, no baselines, dividers, shadows, labels, letters, text, props outside the specified winding-up hand, UI, logos, or borders. Costume to apply:

> The exact Santa courier from Image 2, deep cranberry coat with soft cream fleece hems and cuffs, ruby plush Santa cap with ivory fleece hem and one ivory pompom, forest green knitted scarf and warm brass buttons.

> The exact helper elf courier from Image 2, deep emerald coat with gold cuffs and embroidery, deep emerald cap with scarlet curved brim and small gold bell, knitted red-and-ivory striped scarf, and brass buttons.

[Десять спрайтов](../../ui/courier) созданы встроенным ImageGen. Базовый курьер повторяет позу и силуэт концепта. Остальные рисунки используют его как референс для костюмов. Godot масштабирует текстуру вокруг точки у ног. Все спрайты подготовлены с альфа-каналом в одном размере 384 × 384.

Промпт базового облика.

> Extract the single courier character from the supplied Doodle Rising cover art as a ready-to-use transparent sprite. Use the supplied illustration as the character design and pose reference. Preserve exactly the warm cream drooping-eared courier, its rounded cheek in burnt apricot, deep navy postman's cap with brass round badge, compact pine-green jacket with antique buttons, bright terracotta scarf trailing left, creamy diagonal satchel sealed with red wax, and warm honey-colored legs. Keep the same friendly expressive face, smile, looking up and to the right, with one small paw raised and one forward foot. Same tactile subtly grainy 2.5D handcrafted paper and painted clay lighting quality as the reference. Fully drawn continuous silhouette, every part of scarf and feet within the frame, slight padding on all four sides. Keep the core face and torso dominant and scarf elegantly short enough to work at icon size. Remove the entire city, atmosphere, paper planes, roofs, frame, background and ground shadow. Output a single isolated character on true transparent alpha, no ground, no halo, no writing or UI, no other graphics. Square composition.

Общая часть промпта для костюмов.

> Make an alternate OUTFIT for this exact Doodle Rising courier on genuine transparent alpha. The reference is the sprite geometry, pose, anatomy, coat texture quality, composition and scale guide. Keep the same friendly floppy-eared courier, gaze to upper right, raised right paw, forward foot, paper-fiber-and-painted-clay style, fabric depth, cream satchel with terracotta wax seal and clean silhouette. Match its square full-body framing and margin; no camera/pose change. Apply ONLY the outfit and palette change described below, and return a single high-quality character sprite. No scenery, backing color, floor shadow, glow outside the silhouette, overlaid letters, text, frame or additional objects. Keep all limbs, accessories, and fabric inside the canvas. Outfit:

- `moon` — Lavender scarf, slate periwinkle postal coat, slightly cooler ivory fur, same navy cap with a small gold crescent moon pin instead of the round badge.
- `garden` — Dusty rose scarf with flat petal-colored ends and sage green coat, warm ivory fur. A small cluster of hand-crafted soft pink blossoms on the cap band, miniature decoration, same overall uniform silhouette.
- `pilot` — Burnt copper leather-like scarf, smoky blue postal jacket, warm cream fur, vintage small copper and blue-gray aviator goggles strapped across the navy cap above the face.
- `breeze` — Change the navy cap to a soft woven sandy straw summer hat with a muted teal hatband. Seafoam-blue light postal jacket and coral-and-cream striped flowing scarf, ivory cream fur. Coastal, handmade and tactile.
- `dew` — Sage and mint coat, light moss-green scarf, cream fur with soft warm highlights. A fresh curled small leaf pinned to the side of a dark forest cap where the badge used to be.
- `brass` — Warm burnished copper-brown coat and burnt orange scarf, honey cream fur. A single tactile brass gear-shaped badge on the dark umber cap, keep materials matte with restrained highlights.
- `frost` — Replace the navy post cap with a rounded slate-blue winter ushanka with ivory soft paper-fur trim, insulated periwinkle-blue wool coat, icy turquoise scarf, warm cream fur with blue-white highlights.
- `stargazer` — Twilight indigo coat, pale lilac scarf, warm ivory fur, deep indigo postal cap with one small soft gold star-shaped badge. Celestial palette, no sparkles outside the character.
- `lantern` — Muted rosewood coat, peach-red scarf, warm cream fur. A small handcrafted gold tassel on the side of a burgundy cap, where the badge used to be.

### Округлый курьер после согласования

[Стойка](../../ui/courier/courier.webp) и [пять поз](../../ui/courier/rounded) подготовлены из одного листа встроенного ImageGen по утверждённому правому варианту. Лист разрезан на шесть кадров с одной линией опоры. Остальные облики используют свои иллюстрации и общую анимацию спрайта.

Промпт листа поз.

> Produce a production 2D game SPRITE SHEET of ONLY the approved ROUND courier from the RIGHT COLUMN of the supplied approved concept sheet. The upright TOP RIGHT and the jumping BOTTOM RIGHT are canon. Ignore the left column. Retain the same thick rounded coat, large warm cream rabbit head and floppy ears, short separate legs, rounded cocoa boots, navy postal cap, terracotta scarf, pine green jacket and wax-sealed satchel at the side. Exact same character scale, color, tactile cream paper-and-clay artistry and facing right 3/4 angle in all frames. Transparent RGBA background, no ground, no base, no shadows outside sprite, no marks, no caption, no border. Landscape canvas with a precise THREE COLUMNS by TWO ROWS layout, 6 sprites total, each clearly enclosed in its equal-sized cell with generous transparent gutter on all sides. In each cell, keep the center of the hips at the horizontal center, facing right, match head size to the other frames, each full body shown. Reading order: TOP LEFT = relaxed standing idle from the APPROVED TOP RIGHT, calm closed smile, both arms down and boots grounded. TOP CENTER = upward jump from the APPROVED BOTTOM RIGHT, near knee naturally lifted, far knee trailing downward, small leading fist near shoulder. TOP RIGHT = descending glide, both short legs hanging under hips with boots lower, arms held slightly to either side for balance, scarf lifts upward behind head. BOTTOM LEFT = deliberate low landing, torso compressed into a knee bend and leaning slightly forward, both distinct boots on same level, arms out low for balance, bag still at hip. BOTTOM CENTER = throw wind-up in midair, right/near forepaw retracted near chest securely holding one small blank cream envelope at shoulder, elbow bent, back forearm braces, boots hang under hips. BOTTOM RIGHT = throw release, same midair legs and torso, right/near arm clearly extended forward and a little upward at shoulder height, OPEN EMPTY PAW clearly extended past nose, back arm counterbalances, scarf and satchel follow through; NO envelope outside or inside this last sprite, as the game spawns one. No running split or extra limbs. Pixel art or vector flat colors are unsuitable. Keep body anatomy coherent and poses clearly distinct but use one character design. Give each cell room for extendable paw and scarf; all boots, ears and caps fully included; do not overlap neighboring cells.
