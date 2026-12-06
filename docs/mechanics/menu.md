# Menu: the sky, the logo, the difficulty, the zoom, the sound

The main menu rebuilt for 3.0: the sky drawn by code, the logo with a
glow of its own (`Menu.Logo`), the difficulty items, the zoom into the
level. The campaign's items and its two screens (3.0.143): `campaign.md`.

## Journal

### Sound: the volume of the music and of the sounds (3.0.142, 2026-11-17)

Asked for: the volume of the music and of the sounds, down to silence.
Two new items were too many for the main screen, so they live on a screen
of their own.

- The main screen: Sound after Difficulty (`iaSound`), opening `msSound`
  - Music, Sounds, Back. Its title is the item's own word (`sound`).
- Each row: ten cells (`VolumeSteps`, `TVolume` = 0..10) of the
  difficulty's size and gap, both rows' cells in one column after the
  longer caption (`VolumeCellsLeft`). Chosen over a click cycling the row
  (the difficulty's way: one step down is a whole round) and over a
  separate "off" mark (one more thing to click in the row).
- A click on a cell lights the row up to it; on the last lit cell - puts
  it out (`ClickedVolume`), so the first cell goes to silence. A gap
  belongs to the cell on its left: no dead spots. A click on the caption
  does nothing. The wheel over a row: a cell a notch (`Wheel`, the host's
  `HandleMouseWheel`; a flipped wheel is turned back in `WheelNotches`).
- settings.json: `audio` - `music`, `sounds` (`SaveMusicVolume`,
  `SaveSoundVolume`), saved on every change as the difficulty is; out of
  range takes the nearest end (`ClampVolume`): a hand-written -1 meant
  silence, not full.
- `Audio`: the player's volumes over everything else - `FMusicVolume`
  times the scenes' `SetMusicLevel` and the pause's hush, and over the
  tracks played as sounds (the victory track: it is music to the ear);
  `FSoundVolume` as each sound chunk's own volume (`Mix_VolumeChunk`),
  set on load and on a change - a channel plays any chunk, so a channel's
  volume cannot tell a sound from a track. Applied at once, on what
  already plays too. The cells are heard squared (`LoudnessGain`): with
  linear shares the change sat in the last two cells. The debug key M
  (mute the music for a trailer) stays on top.
- A change of the sounds plays `medic.wav` (0.23 s) - the menu has no
  sound of its own to hear the new level by; the music is heard anyway.
- Tests: `Tests.Game.Config` - full with no files, settings over the
  shipped file, the nearest end, a save read back, a save keeping the
  other keys. The menu and the mixer - by ear and eye.
- For the live run: the squared curve (is the lowest cell audible, is the
  middle the middle); the sample's choice; the rows' width in English and
  Russian against the frame's right edge (about 490 of 512).

### Сессия: меню - небо, логотип, сложность, наезд, v3.0.3 (2026-09-28/29)

Задача: меню 2008 в остальном порту выглядело как плакат из 2008 -
прибитые звёзды-спрайты, плоская луна, логотип с нарисованным свечением,
криво свёрстанные пункты. Цель - меню, за которое не стыдно на первом
кадре трейлера, и всё это кодом, чтобы новый арт (логотип, туманность)
приносил свой вид сам. Механика игры не тронута; версия поднята за
изменение поведения меню (сложность без подменю, наезд).

#### Небо (сделано до чата, фиксация)
- Туманность `sky` 16:9 в ui.mset, `CoverSource` режет по пропорции кадра
  (никогда не сжимает), `SkyShade` = 170 - арт хранится ярче, чем
  показан, ручка живая, дизер не теряется.
- Menu.Starfield: три слоя, счёт от площади кадра (широкий кадр получит
  больше звёзд, не растянутые), мерцание у 35%, флейры у 25% ближнего
  слоя, seed "Moon" - трейлеру нужно одно и то же небо.
- Menu.Globe: луна-глобус на CPU, таблица на старте, раз в тик один обход
  и один SDL_LockTexture; свет Ломмеля-Зеелигера (реголит светит до самого
  лимба), пепельный свет на ночной стороне, оборот 80 с. Дрейф по
  диагонали - дословный MoonTimer 2008 в пространстве "сдвига" +-500.

#### Вёрстка (решения, аргументы в скобках)
- Колонка пунктов назад на 17 (буквы логотипа кончались на X=248.6,
  пункты начинались на 249.6 - один юнит воздуха; на 17 три поля
  равны: 33 слева от логотипа, 34 между, 46 справа от пунктов).
  Отступление 15 держалось только ради DIFFICULTY:NORMAL - см. ниже.
- Заголовок экрана - по левому краю колонки пунктов, по вертикали на
  середину флагов (центрировать над колонкой с рваным правым краем
  нельзя - центр "плывёт"; на одной линии с флагами верх читается как
  одна полка). Отступление от 2008 (колонка 24, ряд 1).
- Сложность: клик по пункту листает Normal -> Hard -> Wild -> Normal,
  подменю снято (три варианта - любой за два клика; подменю было
  оправдано только словами). Грейд - три ячейки FullCell/EmptyCell из
  Hud.Draw (тот же прибор, что показывает здоровье монстров в игре, а
  сложность именно его и меняет; ни строчки нового рисования). Название
  и оговорка "с рестарта или нового уровня" - мелкой строкой под меню,
  пока курсор на пункте (взгляд игрока на курсоре, всплывашка по центру
  заставила бы глаз прыгать за новостью, которую он сам и сделал).
  `ItemWidth` = подпись + ячейки, одна ширина для отрисовки и хитбокса.
  SetDifficulty-сеттер снят: ячейки читают значение при отрисовке,
  пересобирать экран нечего. Ключ diffHintIdle ушёл (49 букв не влезали
  в новое место, смысл несут строки грейдов).
- Подпись "Computer Dragon 2008-2026": 2008 - год первой публикации, так
  ставят копирайт; 2006 (начало разработки) туда не ставят никогда;
  просто "2026" - паспорт без биографии. Дефис впритык.
- Credits: "Computer Dragon presents" крупно, MOON2D, три мелких строки
  (авторы как в 2008 + "Released in 2008, remade in 2026" на месте
  ушедшего портала). Старая первая строка была 42 крупных глифа = 562
  юнита при кадре 512 - не влезала никогда, туда просто никто не ходил.
- Флаги 240x160 нарисованы геометрией (Union Jack по официальной
  конструкции с "мельницей" красных диагоналей, триколор по официальным
  цветам), линейный фильтр на текстурах - иначе диагонали пилой при
  сжатии в 4 раза. ui.mset перепакован скриптом: блобы заменены,
  манифест пересчитан, остальные спрайты байт в байт.

#### Свет логотипа (решения)
- Render.Glow вынесен из Menu.Starfield ДО ореола и углей (фундамент
  проектирует тот, кто на нём строит): белая текстура с формой в альфе,
  аддитив, линейный фильтр; точка и флейр аналитические,
  CreateGlowTexture принимает любую поверхность. Звёзды после выноса
  пиксель в пиксель.
- Логотип перерисован: одни буквы, прозрачный фон. Ореол считается из
  альфы: сжатие 4x, три box-blur радиусом 5 (три прохода ~ гаусс, запас
  по краям = 3r), нормировка по пику, оттенок = средний цвет чернил,
  растянутый до полной яркости (перекрасишь буквы - ореол перекрасится
  сам). Дыхание 0.55 +- 0.2 за 16 с - первые 4 с и радиус 10 показались
  беспокойными и яркими, вдвое и вчетверо спокойнее прижилось.
- Угли: контур из альфы (тексель чернил с воздухом рядом, нормаль по
  склону альфы - искры выходят из краёв букв, не из середины), одна
  искра на 200 текселей контура (26 на нынешнем логотипе; 400 было
  "слишком умеренно"), полёт по нормали с боковым разбросом, подъём и
  трение, оранжевый -> красный, гаснет на последних 40% жизни, возрасты
  на старте разбросаны (без залпа). Всё в текселях букв - крупный логотип
  трейлера масштабирует искры вместе с собой. Свой xorshift, seed "Fire":
  Random кормит спавн боссов.
- Порядок в Draw: ореол, буквы, угли. Showcase-кадр трейлера получает
  всё то же.

#### Наезд в подменю (решения)
- Глубина 0..1 в TMoonMenu: ShowScreen ставит цель, Tick идёт шагом
  1/26 (0.8 с), при отрисовке smoothstep. Назад - тот же путь с любой
  точки, разворот на полпути без рывка.
- Планы растут от центра кадра по глубине: туманность +4%, дальние
  звёзды +8%, средние +14%, ближние и луна +20% (луна - самое близкое,
  ближе неё ничего не пролетает). Скорости отдельно не считались:
  смещение масштабируется с координатами, ближние объекты сами ползут на
  20% быстрее - параллакс задаром. Зум только внутрь, пустых полос по
  краям не бывает.
- Луна и звёзды не перерождаются и не останавливаются - меняется только
  проекция.

#### Открытое
- Закрыто в 3.0.9 (settings.json). bin\config.json писался игрой при
  каждом клике по сложности и языку и уезжал в коммиты (один раз уже уехал, откачен коммитом "Restore the
  shipped config"). Варианты: `git update-index --skip-worktree`, либо
  настройки в отдельный settings.json вне репозитория, config.json -
  только дефолты на чтение. Второе чище, отдельный шаг.
- Подсветка новой ячейки на клик (короткая вспышка ~0.3 с) - отложено,
  строка под меню даёт отклик и так.
- Трейлер: showcase-кадр с логотипом теперь с ореолом и углями -
  переснять.

#### Теги
Коммиты серии (по одному на шаг): Show difficulty as cells in the main
menu; Move the menu column off the logo; Sign the menu as Computer Dragon;
Cycle difficulty in place, drop the submenu; Lift the glow textures into
Render.Glow; Shed a computed halo around the logo; Let embers drift off the
logo outline; Redraw the language flags at 240x160; Dolly the sky in on a
submenu (3.0.3); Rewrite the credits for Computer Dragon. **3.0.3** - тег
на доках.
