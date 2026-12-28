# 3ds Max 2024 — техническая документация для клона

## Как читать документ

Документ — карта подсистем 3ds Max 2024: что входит в каждую, как она меняет геометрию и данные сцены и в каком порядке её делать в клоне.

Каждая подсистема потом разбирается отдельным проходом по одному шаблону:

1. Назначение — что делает и когда нужна.
2. Доступ — меню, панель, горячая клавиша, Quad-меню.
3. Параметры — имя, тип, диапазон, значение по умолчанию.
4. Влияние на данные — как параметр меняет сетку, сплайн или граф сцены, с формулами и порядком операций.
5. Поведение — выделение, привязки, Undo, анимируемость, инстансы.
6. Граничные случаи — нулевые и отрицательные значения, вырожденные грани, самопересечения.
7. Реализация в клоне — приоритет и подсказка по структуре данных.

Приоритеты в таблицах ниже:

- P0 — без этого клон не работает как редактор.
- P1 — основной процесс моделирования.
- P2 — материалы, анимация, обмен файлами.
- P3 — риггинг, симуляции, скриптинг.

Названия функций даны как в английском интерфейсе Max, пояснения — по-русски. Умолчания и диапазоны параметров сверяются в самом Max 2024 при разборе конкретного раздела.

## Главное окно и рабочее пространство

Главное окно Max собрано из полутора десятков панелей; для работающего клона обязательны меню, главная панель, вьюпорты, командная панель и строка состояния.

| Элемент | Что делает | Приоритет |
| --- | --- | --- |
| Menu bar | Доступ ко всем командам (Edit, Tools, Group, Views, Create, Modifiers, Animation, Graph Editors, Rendering, Customize, Scripting, Help); меню Create и Modifiers дублируют командную панель | P0 |
| Main toolbar | Undo/Redo, Link/Unlink, фильтр и способы выделения, Move/Rotate/Scale, система координат, центр Pivot, Snaps, Named Selection Sets, Mirror, Align, вызовы Layer Manager, Curve Editor, Schematic View, редактора материалов и Render Setup | P0 |
| Viewports и Viewport Layouts | Рабочая область с одним–четырьмя видами и вкладками раскладок | P0 |
| Command panel | Шесть вкладок: Create, Modify, Hierarchy, Motion, Display, Utilities; прикреплена справа, её можно сделать плавающей | P0 |
| Status line, Prompt line, Coordinate display | Подсказка активной команды, поля ввода X/Y/Z (абсолютные и относительные), Isolate Selection, Selection Lock | P0 |
| Viewport Navigation controls | Кнопки Zoom, Pan, Orbit, Zoom Extents, Maximize Viewport Toggle в правом нижнем углу | P0 |
| Scene Explorer | Иерархия сцены: сортировка, фильтры, переименование, Hide/Freeze, перепривязка Link, слои | P1 |
| Quad menu | Контекстное меню по правой кнопке мыши в четырёх секторах; состав зависит от выделения и режима подобъектов | P1 |
| Time slider, Track bar, Animation controls | Таймлайн, Auto Key, Set Key, воспроизведение | P2 |
| Ribbon | Graphite Modeling Tools: вкладки Modeling, Freeform, Selection, Object Paint, Populate | P2 |
| Workspace selector, User Account menu, MAXScript Mini Listener | Переключение раскладок интерфейса, учётная запись, строка скрипта | P3 |

Состав элементов взят из обзора интерфейса в справке Autodesk (версия 2025); точные названия меню и кнопок сверяются в Max 2024. Источник: [3ds Max Interface Overview](https://help.autodesk.com/cloudhelp/2025/ENU/3DSMax-Basics/files/GUID-F8326C68-F2F9-47F7-AC1D-BA41D7825C7C.htm).

## Вьюпорты и навигация

У каждого вьюпорта своя точка обзора, свой стиль отображения и свои флаги показа, поэтому состояние вида хранится на вьюпорт, а не на сцену.

| Подсистема | Содержание и поведение | Приоритет |
| --- | --- | --- |
| Виды | Раскладка по умолчанию 2×2: Top, Front, Left, Perspective; доступны также Bottom, Back, Right, Camera, Light. Переключение клавишами P, T, F, L, B, C; активный вид выделен рамкой, команды применяются к нему | P0 |
| Навигация мышью | Orbit — Alt + средняя кнопка, Pan — средняя кнопка, Zoom — колесо. Кнопки внизу справа: Zoom, Zoom All, Zoom Extents (Z — по выделению), Zoom Region, Field of View, Orbit, Pan, Maximize Viewport Toggle (Alt+W) | P0 |
| Меню-метки вьюпорта | Три меню в левом верхнем углу: общие настройки вида, точка обзора (POV), стиль отображения | P0 |
| Стили отображения | Realistic, Shaded, Consistent Colors, Hidden Line, Wireframe, Ink, Acrylic, Pencil, Clay, Model Assist, Bounding Box; отдельные флаги: Edged Faces (F4), See-Through, Backface Cull, Display as Box | P0: Shaded, Wireframe, Edged Faces; остальное P2 |
| ViewCube и SteeringWheels | Куб ориентации для перехода на грань, ребро или угол; навигационные колёса | P1 |
| Сетка и привязки к ней | Home Grid с шагом по умолчанию, Grid-объекты как рабочие плоскости, Grid and Snap Settings | P1 |
| Viewport Configuration | Диалог: Visual Style & Appearance, Layout, Safe Frames, Display Performance, Regions, Statistics, Selection Brackets, Background | P1 |
| Раскладки Viewport Layouts | Вкладки с готовыми и пользовательскими разбиениями окна на 1–4 вида | P2 |
| Движок вьюпорта | Nitrous: аппаратное отображение, освещение, тени, SSAO, Depth of Field в виде | P2 |

Снимки поведения (например, как Orbit вращает вокруг выбранного объекта или центра сцены, как Zoom Extents считает рамку) описываются в проходе по разделу.

## Командная панель

Командная панель — главный редактор параметров: в Create задаются параметры до создания объекта, а после завершения создания они правятся только во вкладке Modify.

| Вкладка | Содержание | Приоритет |
| --- | --- | --- |
| Create | Семь категорий: Geometry, Shapes, Lights, Cameras, Helpers, Space Warps, Systems. Свитки: Object Type (с флагом AutoGrid), Name and Color, Creation Method, Keyboard Entry, Parameters. Новый объект получает имя вида Box001 и остаётся выделенным | P0 |
| Modify | Имя и цвет, список модификаторов, стек и его кнопки (Pin Stack, Show End Result, Make Unique, Remove Modifier, Configure Modifier Sets), свитки выбранного элемента стека | P0 |
| Hierarchy | Pivot (Affect Pivot Only, Affect Object Only, Affect Hierarchy Only, Center to Object, Align to Object, Reset Pivot), IK, Link Info (блокировки наследования Move/Rotate/Scale) | P1 |
| Display | Hide и Freeze (по выделению, по имени, по категории), Display Properties (Display as Box, Backface Cull, Edges Only, See-Through, Show Frozen in Gray, Vertex Colors), Link Display | P1 |
| Motion | Parameters (назначение контроллеров, параметры PRS, Key Info), Trajectories | P2 |
| Utilities | Набор утилит: Collapse, Measure, Reset XForm, Asset Browser, Scene Converter, MAXScript и др. | P3 |

Общие механизмы панели, которые нужно воспроизвести отдельно:

- Свитки (rollouts): сворачиваются, прокручиваются, их состояние запоминается между объектами.
- Спиннеры: значение меняется перетаскиванием, Ctrl ускоряет, Alt замедляет, правая кнопка сбрасывает к нулю или минимуму.
- Поля с анимируемыми параметрами: у спиннера есть состояние «ключ» (красная рамка при Auto Key).
- Панель плавающая и закрепляемая; вкладка Modify привязана к выделенному объекту, Pin Stack отвязывает её от выделения.

## Создаваемые объекты

Каждый создаваемый объект — это параметрический генератор: параметры лежат в базовом объекте стека и пересчитывают геометрию, пока объект не конвертирован в Editable Poly или Mesh.

| Категория | Состав | Что параметры делают с данными | Приоритет |
| --- | --- | --- | --- |
| Standard Primitives | По справке 11 объектов, среди них Box, Cone, Sphere, GeoSphere, Cylinder, Tube, Torus, Pyramid, Teapot, Plane | Радиусы, высоты, число сегментов по осям, Smooth, Slice On/From/To и генерация UV заново строят сетку на каждое изменение | P0: Box, Sphere, Cylinder, Plane, Cone, Torus, Tube, GeoSphere; остальные P1 |
| Extended Primitives | Hedra, Torus Knot, ChamferBox, ChamferCyl, OilTank, Capsule, Spindle, L-Ext, Gengon, C-Ext, RingWave, Hose, Prism | То же, плюс параметры фасок и скруглений | P2 |
| Shapes | Splines: Line, Rectangle, Circle, Ellipse, Arc, Donut, NGon, Star, Text, Helix, Egg, Section, Freehand; Extended Splines; NURBS-кривые | Сплайн — набор Bezier-вершин (Corner, Smooth, Bezier, Bezier Corner); Interpolation (Steps, Optimize, Adaptive) задаёт плотность ломаной; Renderable превращает его в трубку | P1 |
| Compound Objects | Boolean, ProBoolean, Loft, Scatter, Conform, ShapeMerge и др. (раздел «Compound-объекты») | Объект собирается из операндов, которые остаются в нём как подобъекты | P2 |
| Helpers | Dummy, Point, Grid, Tape, Protractor, Compass, Container, Atmospheric Apparatus | Геометрии для рендера нет; Dummy и Point нужны для иерархий и опорных систем | P1: Dummy, Point, Grid |
| Cameras | Physical Camera, Target, Free | Focal length и Field of View, Near/Far Clipping, Target как отдельный объект с Look At | P2 |
| Lights | Standard (Target и Free Spot, Target и Free Direct, Omni, Skylight), Photometric, Arnold Light | Параметры интенсивности, цвета, затухания и теней; без света вьюпорт использует Default Lighting | P2 |
| Space Warps | Forces, Deflectors, Geometric/Deformable, Modifier-Based | Действуют на объекты после их трансформации, привязываются через Bind | P3 |
| Systems | Bones, Ring Array, Sunlight, Daylight, Biped | Составные объекты из нескольких узлов | P3 |

Механика создания в Create:

- Число действий мыши зависит от объекта: Sphere задаётся перетаскиванием радиуса, Box и Cylinder — основание и затем высота, Line — открытое число кликов.
- Кнопка типа остаётся активной, пока не выбран другой объект, не выполнена трансформация или не нажата правая кнопка мыши.
- Keyboard Entry создаёт объект по введённым значениям; AutoGrid ставит объект на поверхность другого.
- Имя по умолчанию состоит из типа и сквозного номера (Box001, Sphere030); цвет каркаса назначается автоматически.
- Готовый объект можно конвертировать в Editable Mesh, Editable Poly, NURBS или Patch; конвертация стирает параметры создания.

Источники: [Standard Primitives](https://help.autodesk.com/cloudhelp/2026/ENU/3DSMax-Modeling/files/GUID-66152BDE-BA64-423F-8472-C1F0EB409E16.htm), [Extended Primitives](https://help.autodesk.com/cloudhelp/2017/ENU/3DSMax/files/GUID-BF868DCF-12E3-431C-A73B-C16C0FD67C98.htm), [Creating an Object](https://download.autodesk.com/us/3DSmax/2012help/files/GUID-46FD7C8B-7710-4B61-9A14-C8F385D255B-157.htm). Составы Shapes, Lights, Helpers, Space Warps и Systems даны по знанию программы и сверяются при проходе по разделу.

## Выделение и трансформации

Трансформация в Max складывается из выбранного инструмента, системы координат, центра преобразования, ограничений осей и привязок; именно сочетание этих пяти настроек определяет, куда сместится объект.

| Подсистема | Содержание и поведение | Приоритет |
| --- | --- | --- |
| Выделение | Select Object (Q), Select by Name (H), области: Rectangular, Circular, Fence, Lasso, Paint; режимы Window и Crossing; Selection Filter (All, Geometry, Shapes, Lights, Cameras, Helpers и др.); Ctrl добавляет, Alt вычитает; Ctrl+A, Ctrl+D, Ctrl+I; Selection Lock (пробел); Named Selection Sets | P0 |
| Move, Rotate, Scale | Select and Move (W), Rotate (E), Scale (R) с гизмо по осям и плоскостям; три вида масштаба: Uniform, Non-Uniform, Squash; Transform Type-In (F12) с режимами Absolute и Offset | P0 |
| Ограничения осей | Клавиши F5–F8: X, Y, Z и циклическое переключение плоскостей; гизмо подсвечивает активную ось | P0 |
| Reference Coordinate System | View (по умолчанию), Screen, World, Parent, Local, Gimbal, Grid, Working, Pick | P0: View, World, Local, Parent |
| Центр преобразования | Use Pivot Point Center, Use Selection Center, Use Transform Coordinate Center | P0 |
| Pivot | У каждого объекта своя опорная точка; режимы Affect Pivot Only, Affect Object Only, Affect Hierarchy Only; Max хранит трансформацию узла отдельно от смещения геометрии относительно Pivot | P1 |
| Snaps | 2D, 2.5D и 3D (S), Angle Snap (A), Percent Snap, Spinner Snap; цели: Grid Points, Pivot, Vertex, Edge/Segment, Midpoint, Face, Endpoint, Perpendicular и др. | P1 |
| Клонирование | Shift + трансформация создаёт клон (Copy, Instance, Reference) с числом копий; Mirror, Array (1D, 2D, 3D), Snapshot, Spacing Tool | P1 |
| Align | Align (Alt+A) по осям с выбором Minimum, Center, Pivot, Maximum у объекта и цели; Align Orientation, Match Scale; Quick Align, Normal Align, Place Highlight | P1 |
| Иерархия и группы | Link и Unlink (потомок наследует трансформацию родителя), Group, Ungroup, Open, Close, Attach, Detach, Explode | P1 |
| Undo и Hold | Undo и Redo (Ctrl+Z, Ctrl+Y) с настраиваемой глубиной, Hold и Fetch для ручного снимка сцены | P0 |

Что описывается в проходе: точная формула композиции матриц (узел, Pivot, родитель), поведение Scale в Local и Gimbal, порядок эйлеровых углов при вводе в Type-In.

## Стек модификаторов

Стек — это конвейер: Max вычисляет объект снизу вверх, и каждый модификатор получает результат предыдущего, поэтому порядок в стеке меняет итоговую геометрию.

![Diagram: Трансформация узла стоит между двумя группами модификаторов (конвейер геометрии · 5 стадий)](images/chart-084067fc3a6588f7.png)

+ Базовый объект · Параметры создания: размеры, сегменты · внизу стека
+ Object-Space модификаторы · Применяются снизу вверх, каждый получает результат предыдущего · выше объекта
+ Трансформация узла (highlighted) · Move, Rotate, Scale и Pivot узла сцены · не в стеке
+ World-Space модификаторы и Space Warps · Действуют после трансформации узла · верх стека
+ Вьюпорт и рендер · Итоговая геометрия для отображения
+ Базовый объект → Object-Space модификаторы
+ Object-Space модификаторы → Трансформация узла
+ Трансформация узла → World-Space модификаторы и Space Warps
+ World-Space модификаторы и Space Warps → Вьюпорт и рендер

Object-Space модификаторы стоят в стеке над объектом, World-Space — на самом верху, а трансформация узла считается между ними.

Правила конвейера, подтверждённые справкой Autodesk:

- Внизу стека стоит исходный объект с параметрами создания, над ним модификаторы в порядке применения.
- Object-Space модификатор вставляется над выбранной строкой стека; World-Space модификатор всегда встаёт на самый верх.
- Трансформации узла применяются после Object-Space модификаторов, но до Space Warps и World-Space модификаторов.
- Show End Result показывает объект после всего стека, даже если выбрана строка в середине; без него виден результат до выбранного модификатора.
- Лампочка слева от модификатора отключает его отдельно во вьюпорте и отдельно в рендере.
- Инстанс модификатора общий для нескольких объектов; Make Unique делает его копией для текущего объекта. Инстансы и референсы выделены в стеке жирным и курсивом.
- Pin Stack фиксирует панель Modify на объекте при смене выделения; Max кэширует результаты недавно использованных модификаторов.
- Конвертация базового объекта в Editable Poly или Mesh убирает все параметры создания.

Ключевые группы модификаторов (состав по знанию программы, уточняется в проходе по разделу):

| Группа | Модификаторы | Приоритет |
| --- | --- | --- |
| Selection | Poly Select, Mesh Select, Volume Select, FFD Select: задают выделение подобъектов для модификаторов выше | P1 |
| Параметрические деформеры | Bend, Taper, Twist, Stretch, Squeeze, Noise, Ripple, Wave, Skew, Push, Relax, Spherify, Slice, Lattice, Mirror, Displace | P1: Bend, Taper, Twist, Noise, Mirror; остальные P2 |
| Топология и подразделение | Edit Poly, TurboSmooth, OpenSubdiv, MeshSmooth, Tessellate, Symmetry, Shell, Chamfer, Weld, Cap Holes, Smooth, Normal, Optimize | P0: Edit Poly; P1: TurboSmooth, Symmetry, Shell, Smooth |
| FFD | FFD 2×2×2, 3×3×3, 4×4×4, FFD Box и Cylinder: деформация контрольной решёткой | P2 |
| UV и материалы | UVW Map, Unwrap UVW, Material | P2 |
| Анимация и скининг | Skin, Morpher, Linked XForm, Point Cache | P3 |

Источники: [Modifier Stack Controls](https://help.autodesk.com/cloudhelp/2026/ENU/3DSMax-Basics/files/GUID-80209C3A-C2E4-4541-8738-D1E5ECE16E9C.htm), [Using the Modifier Stack](https://help.autodesk.com/cloudhelp/2015/ENU/3DSMax/files/GUID-911C535D-9003-4925-A064-52835C581DAA.htm).

## Editable Poly и Edit Poly

Editable Poly — главный рабочий формат моделирования: сетка из полигонов с любым числом вершин и пять уровней подобъектов; именно его качество определяет, насколько клон пригоден для работы.

Модель данных, которую должен повторить клон:

- Уровни подобъектов: Vertex, Edge, Border, Polygon, Element; переключаются клавишами 1–5.
- Полигон — замкнутая последовательность из трёх и более рёбер; на ребро приходится не более двух полигонов.
- Border — линия на краю дыры (рёбра с полигоном только с одной стороны); Element — связная часть сетки.
- Вершины могут существовать изолированно и при рендере невидимы.
- Материал (Material ID), группы сглаживания и вершинные цвета хранятся на полигонах и вершинах, а каналы UV имеют собственную топологию.
- Edit Poly — модификатор с теми же операциями, но не разрушающий стек; Editable Poly — базовый объект без параметров создания.

Свитки Editable Poly: Selection, Soft Selection, Edit Vertices/Edges/Borders/Polygons/Elements (по уровню), Edit Geometry, Subdivision Surface, Subdivision Displacement, Paint Deformation, Polygon: Material IDs, Polygon: Smoothing Groups, Polygon: Vertex Colors.

| Операция | Ключевые параметры | Эффект на сетку | Приоритет |
| --- | --- | --- | --- |
| Выделение: Ring, Loop, Grow, Shrink, By Vertex, Ignore Backfacing, By Angle | Режимы Preview Selection | Строит набор подобъектов по топологии; Ring берёт параллельные рёбра, Loop — рёбра вдоль цепочки | P0 |
| Soft Selection | Falloff, Pinch, Bubble, Edge Distance, Affect Backfacing | Назначает вершинам вес от 1 до 0 по расстоянию до выделения; преобразования умножаются на вес | P0 |
| Extrude | Тип (Group, Local Normal, By Polygon), Height | Смещает копию полигонов или рёбер и достраивает боковые грани, соединяющие старый контур с новым | P0 |
| Bevel и Inset | Height, Outline Amount, Amount | Bevel — выдавливание с масштабом контура; Inset — уменьшенный полигон внутри исходного с кольцом боковых граней | P0 |
| Chamfer | Amount, Segments, Open, Tension | Заменяет ребро или вершину полосой или полигоном; Segments делит полосу | P0 |
| Connect, Insert Vertex, Cut, QuickSlice, Slice Plane | Segments, Pinch, Slide | Добавляют рёбра и вершины внутри полигонов, разрезая их | P0 |
| Weld, Target Weld, Collapse | Weld Threshold | Склеивают вершины в пределах порога или в центре выбора; вырожденные грани удаляются | P0 |
| Remove, Delete, Break, Split | — | Удаляют подобъекты с сохранением или без сохранения соседних полигонов; Break и Split разрывают сетку | P0 |
| Bridge, Cap | Segments, Taper, Bias, Smooth, Twist | Bridge строит перемычку между двумя наборами рёбер или полигонов; Cap закрывает Border полигоном | P1 |
| Attach, Detach | Clone, Detach As | Объединяет объекты в один либо выделяет подобъекты в новый объект или Element | P1 |
| Make Planar, Relax, Flip, Hinge From Edge, Extrude Along Spline | Amount, Iterations, Hold Border Points | Выравнивают в плоскость, сглаживают положение вершин, переворачивают нормали, вращают полигоны вокруг ребра, ведут по сплайну | P1 |
| Edit Triangulation, Retriangulate, Turn | — | Меняют разбиение полигона на треугольники, не меняя поверхность | P2 |
| MSmooth, Tessellate, Subdivision Surface | Smoothness, Iterations, Tension | Локальное и общее сглаживание и подразделение сетки | P1 |
| Material IDs и Smoothing Groups | Set ID, Select ID, Auto Smooth (по углу), группы 1–32 | Определяют назначение материалов и нормали при рендере | P1 |
| Constraints, Preserve UVs, Create | None, Edge, Face, Normal | Ограничивают перемещение подобъектов по рёбрам, граням или нормалям; Preserve UVs сохраняет карты при правке | P1 |
| Paint Deformation | Push/Pull, Relax, Revert, Brush Size и Strength | Кисть смещает вершины по нормали или сглаживает их | P3 |

Для каждой операции проход по разделу фиксирует: порядок построения новых вершин и граней, что происходит с UV и группами сглаживания на новых гранях, и поведение на границах, на одиночных полигонах и на смежных выделениях.

Источники: [Editable Poly Surface](https://help.autodesk.com/cloudhelp/2015/ENU/3DSMax/files/GUID-D05DF785-F905-453E-BF64-DB4D59A9F200.htm), [Edit Geometry Rollout](https://download.autodesk.com/us/3DSmax/2012help/files/GUID-8DA624B4-32AB-473A-B5B4-77B8934DAE1-415.htm). Параметры операций даны по знанию программы и проверяются в Max 2024.

## Mesh, Patch, Spline и NURBS

Кроме Editable Poly Max работает с четырьмя другими представлениями геометрии; в клоне сплайны нужны в первую очередь, потому что из них строятся Extrude, Lathe и Sweep.

| Тип | Подобъекты и данные | Операции и параметры | Приоритет |
| --- | --- | --- | --- |
| Editable Spline | Vertex, Segment, Spline; вершины типов Corner, Smooth, Bezier, Bezier Corner с касательными | Refine, Insert, Connect, Break, Weld, Fuse, Chamfer, Fillet, Outline, Trim, Extend, Boolean (Union, Subtract, Intersect), Mirror, Attach, Detach, Explode, Cycle, Reverse. Interpolation (Steps, Optimize, Adaptive) задаёт плотность ломаной; Renderable с Thickness, Sides и Angle делает из сплайна трубку | P1 |
| Editable Mesh | Vertex, Edge, Face, Polygon, Element; треугольная сетка, где копланарные треугольники объединяются видимостью рёбер | Операции похожи на Edit Poly, но проще; нужен для импорта и старых сцен | P2 |
| Editable Patch | Vertex, Handle, Edge, Patch, Element; треугольные и четырёхугольные Bezier-патчи | Add Tri, Add Quad, Subdivide, Weld; Steps задаёт плотность поверхности | P3 |
| NURBS | Surfaces (Point, CV) и Curves; Point, Curve и Surface подобъекты | Surface Approximation задаёт тесселяцию; много операций построения (Blend, Fillet, Cap и др.) | P3 |

Модификаторы, превращающие форму в геометрию:

| Модификатор | Параметры | Эффект | Приоритет |
| --- | --- | --- | --- |
| Extrude | Amount, Segments, Cap Start, Cap End, Output (Patch, Mesh, NURBS) | Тянет контур сплайна вдоль локальной оси Z, закрывая торцы | P1 |
| Lathe | Degrees, Segments, Weld Core, Flip Normals, Direction X/Y/Z, Align Min/Center/Max | Вращает контур вокруг оси и строит поверхность вращения | P1 |
| Sweep | Встроенные сечения или пользовательская форма | Ведёт сечение вдоль сплайна-траектории | P1 |
| Bevel и Bevel Profile | Start Outline и три уровня Height и Outline; профиль-сплайн | Выдавливание со скосами или по профилю | P2 |

Связь типов: параметрические объекты конвертируются в Editable Mesh, Poly, Patch и NURBS через Convert To; сплайн становится поверхностью через модификатор формы, а геометрия возвращается в сплайн только через Create Shape from Selection в Editable Poly.

## Compound-объекты

Compound-объект хранит исходные объекты как операнды и пересчитывает результат при их изменении, поэтому операнды остаются редактируемыми, пока объект не свёрнут.

| Объект | Как работает | Ключевые параметры | Приоритет |
| --- | --- | --- | --- |
| Boolean | Объединяет, вычитает или пересекает два операнда A и B | Union, Intersection, Subtraction (A–B и B–A), Cut (Refine, Split, Remove Inside, Remove Outside); режим обновления Always, When Rendering, Manually | P1 |
| ProBoolean | Булевы операции над несколькими операндами с сохранением четырёхугольников | Union, Intersection, Subtraction, Merge, Attach, Insert; опции Quadrilateralize и Minimize Faces | P2 |
| ProCutter | Режет заготовку набором резцов | Cut Stock Outside и Inside, Keep Original | P3 |
| Connect | Соединяет две сетки перемычкой между удалёнными полигонами | Segments, Tension, Smoothing | P2 |
| ShapeMerge | Вписывает сплайн в поверхность сетки | Cookie Cutter, Merge, Invert, Bind | P3 |
| Conform | Проецирует вершины одного объекта на другой | Standoff Distance, направление проекции | P3 |
| Scatter | Рассеивает исходный объект по поверхности или вершинам другого | Duplicates, Base Scale, Vertex Chaos, виды Distribution, Transforms | P3 |
| Loft | Строит поверхность по сечениям вдоль пути | Get Path, Get Shape, Shape Steps, Path Steps, Cap, Contour, Banking, Deformations (Scale, Twist, Teeter, Bevel, Fit) | P3 |
| Terrain, BlobMesh, Mesher, Morph | Рельеф по изолиниям, метаболы, сетка из частиц, морфинг по ключам | Form, Size, Tension, Morph Targets | P3 |

Граничные случаи, которые разбираются отдельно для Boolean: совпадающие грани операндов, касание по ребру, операнды с самопересечениями или дырами, нулевая толщина результата, порядок A и B, судьба Material ID и UV на новых гранях. Булева операция в клоне — самая рискованная по устойчивости, и для неё нужен план по точной или робастной арифметике.

## Материалы, текстуры и UVW

Геометрию с материалами связывают два механизма: Material ID на полигонах и каналы текстурных координат; обе связи нужно заложить в модель сетки с самого начала.

| Подсистема | Содержание | Связь с геометрией и данными | Приоритет |
| --- | --- | --- | --- |
| Material ID и Multi/Sub-Object | Multi/Sub-Object хранит список подматериалов; полигон берёт подматериал по своему Material ID | Новые полигоны наследуют ID от исходных; Set ID и Select ID на уровне Polygon | P1 |
| Каналы текстурных координат | Канал 1 — основной UV, каналы до 99, отдельный канал вершинных цветов | У каждого канала своя топология (UV-грани), поэтому швы UV не совпадают с рёбрами сетки | P1 |
| UVW Map | Planar, Cylindrical, Spherical, Shrink Wrap, Box, Face, XYZ to UVW; Length, Width, Height, Tile, Flip, Real-World Map Size, Channel; выравнивание по осям, Fit, Center, Bitmap Fit | Генерирует координаты из формы gizmo; gizmo можно двигать, вращать и масштабировать как подобъект | P1 |
| Unwrap UVW | Окно Edit UVWs, уровни Vertex, Edge, Face; Move, Rotate, Scale, Freeform, Peel, Pelt, Flatten, Normal Mapping, Relax, Stitch, Weld, Break, Pack | Раскладывает UV-острова и сохраняет их в выбранном канале | P2 |
| Редактор материалов | Slate (узловой) и Compact (сетка образцов); Material/Map Browser; перетаскивание материала на объект | Назначение материала хранится на узле сцены | P2 |
| Материалы | Standard (шейдеры Blinn, Phong и др.), Physical Material (PBR), Multi/Sub-Object, Blend, Composite, Double Sided, Matte/Shadow | Параметры цвета, шероховатости, металличности, прозрачности и свечения | P2 |
| Карты | Bitmap, Checker, Gradient, Noise, Tiles, Falloff, Mix, Normal Bump, Output и др.; координаты Offset, Tiling, Mirror, Angle, Blur | Слот материала принимает карту с множителем Amount | P2 |
| Отображение во вьюпорте | Show Shaded Material in Viewport, Realistic style | Текстуры видны в Shaded и Realistic, но не в Wireframe | P2 |
| Render To Texture | Запекание карт нормалей, освещения и других карт | Требует UV без перекрытий | P3 |

Отдельный вопрос для прохода: как Material ID и UV ведут себя при каждой операции Editable Poly (Extrude, Bevel, Inset, Bridge, Weld, Attach) и какие из этих правил зависят от переключателя Preserve UVs.

## Свет, камеры и рендер

Свет и камеры — узлы сцены с параметрами, которые читает и вьюпорт, и рендерер; офлайн-рендер в клоне можно отложить, оставив вьюпорт-рендер и сами объекты.

| Подсистема | Содержание | Ключевые параметры | Приоритет |
| --- | --- | --- | --- |
| Standard Lights | Omni, Target Spot, Free Spot, Target Direct, Free Direct, Skylight | Multiplier, Color, Decay (None, Inverse, Inverse Square), Near и Far Attenuation, конусы Hotspot и Falloff, настройки теней | P2 |
| Photometric и Arnold Lights | Target и Free Light с профилями IES; источники Arnold (Area, Skydome, Point, Spot, Distant и др.) | Интенсивность в физических единицах, температура цвета, форма источника | P3 |
| Cameras | Physical Camera, Target Camera, Free Camera; цель как отдельный узел с Look At | Focal Length, Field of View, Near и Far Clipping, Orthographic Projection; у Physical Camera ещё f-number, Shutter, ISO, Depth of Field, Lens Shift | P2 |
| Safe Frames и Render Output | Рамка кадра во вьюпорте по размеру и пропорциям вывода | Width, Height, Pixel Aspect, Image Aspect | P2 |
| Render Setup | Диалог на F10: выбор рендерера (Arnold, Scanline, Quicksilver, ART), Output Size, Time Output, Render Elements | Набор параметров зависит от рендерера | P3 |
| Rendered Frame Window | Окно результата с Render Region и повторным рендером | — | P3 |
| Environment and Effects | Фон, Exposure Control, Atmosphere | Цвет или карта фона, экспозиция | P3 |

Освещение вьюпорта (Default Lighting или Illuminate with Scene Lights) относится к разделу вьюпортов и нужно клону раньше, чем любой офлайн-рендер.

## Анимация

В Max почти любой параметр можно анимировать, поэтому значение параметра — это функция времени: даже если анимации в клоне пока нет, чтение параметров лучше сразу строить как «значение на кадре t».

| Подсистема | Содержание | Данные и поведение | Приоритет |
| --- | --- | --- | --- |
| Время | Time Configuration: частота кадров (NTSC, Film, PAL, Custom), формат отображения (Frames, SMPTE, FRAME:TICKS, MM:SS:TICKS), начало, конец, длина | Внутренняя единица времени — тик, 4800 тиков в секунду | P2 |
| Ползунок и Track Bar | Time slider, перемотка, воспроизведение, ключи выбранного объекта на Track Bar | Перетаскивание ключей, копирование с Shift | P2 |
| Режимы ключей | Auto Key, Set Key, Key Filters, тип касательных по умолчанию | Auto Key создаёт ключ на текущем кадре при изменении анимируемого параметра; Set Key ставит ключи вручную | P2 |
| Контроллеры | Position XYZ, Euler XYZ, Bezier Float, Bezier Position, TCB, Linear, Noise, Expression, Script, List | Контроллер хранит ключи (время, значение, касательные) и вычисляет значение на кадре | P2 |
| Констрейнты | Path, Look At, Orientation, Link, Position, Attachment, Surface | Подменяют контроллер трансформации и зависят от цели | P3 |
| Track View | Curve Editor и Dope Sheet: кривые функций, касательные (Smooth, Linear, Step, Fast, Slow, Custom), Out-of-Range Types (Constant, Cycle, Loop, Ping Pong, Linear, Relative Repeat) | Правка ключей и кривых в графе | P2 |
| Wire Parameters и Reaction Manager | Связь параметров друг с другом выражением; реакции на значения | Граф зависимостей параметров | P3 |
| Motion panel и Trajectories | Параметры PRS, показ траектории объекта | Траектория строится по ключам позиции | P3 |

Отдельные вопросы для прохода: как Auto Key ведёт себя на нулевом кадре, как строятся Bezier-касательные при вставке ключа и что происходит с анимацией при Link, Mirror и Clone с Instance.

## Риггинг и симуляции

Всё в этом разделе строится поверх иерархии, анимации и стека модификаторов, поэтому его реализация идёт после них; для клона эти подсистемы имеют самый низкий приоритет.

| Подсистема | Содержание | Зависит от | Приоритет |
| --- | --- | --- | --- |
| Кости и IK | Bones, Bone Tools, IK-решатели (HI Solver, HD Solver, IK Limb, Spline IK) | Иерархия, контроллеры | P3 |
| Скининг | Модификатор Skin: Envelopes, веса вершин, Weight Table, Paint Weights; Morpher для морфинга | Кости, стек, UV и вершинные данные | P3 |
| Персонажи | Biped и CAT: готовые скелеты и анимация шага | Кости, контроллеры | P3 |
| MassFX | Динамика твёрдых тел: Rigid Body (Dynamic, Kinematic, Static), Ragdoll, Constraints, mCloth; запуск Simulate и Reset | Физический движок, ключи | P3 |
| Ткань и волосы | Cloth и Garment Maker, Hair and Fur | Стек, симуляция | P3 |
| Частицы | Particle Flow (PF Source, события, операторы), классические Particle Systems (Spray, Snow, PArray, PCloud, Blizzard, SuperSpray) | Время, Space Warps | P3 |
| Bifrost | Графовые симуляции и процедурные эффекты | Отдельный граф-редактор | P3 |

Для клона достаточно заложить в формат сцены возможность хранить такие данные позже: иерархию узлов, веса вершин и ключи.

## Сцена и файлы

Сцена Max — это дерево узлов: узел хранит трансформацию, родителя, ссылку на объект со стеком и материал, а общие объекты (инстансы) делят один стек между несколькими узлами.

| Подсистема | Содержание | Что нужно клону | Приоритет |
| --- | --- | --- | --- |
| Узлы и иерархия | Имя, цвет каркаса, родитель и потомки, трансформация, Pivot, ссылка на объект и материал | Граф сцены с общими объектами и стеком на узел | P0 |
| Единицы | Display Unit Scale (Metric, US Standard, Generic) и отдельная System Unit Setup | Хранить размеры в системных единицах, отображать в выбранных | P0 |
| Свойства объекта | Диалог Object Properties: Hide, Freeze, Display as Box, Backface Cull, видимость в рендере, Object ID | Флаги отображения на узел | P1 |
| Слои | Layer Manager, слой по умолчанию, свойства слоя (Hide, Freeze, Render, Color) | Слой задаёт значения флагов для своих узлов | P1 |
| Сохранение | Save, Save As, Save Selected, Save As Copy, Merge, Replace, Auto Backup по таймеру | Собственный формат сцены с версией; автосохранение | P0 |
| Обмен | Import и Export: OBJ, FBX, 3DS, STL, Alembic, glTF, DWG, DXF, USD (часть форматов — через плагины) | Минимум OBJ и FBX | P2 |
| Формат .max | Закрытый бинарный формат Autodesk | Читать .max в клоне нереалистично, обмен идёт через открытые форматы | P3 |
| XRef и Scene States | Внешние ссылки на объекты и сцены; сохранение и восстановление состояний сцены | Ссылки на внешние файлы с обновлением | P3 |
| Asset Tracking | Список внешних файлов (текстуры, XRef) с проверкой путей | Относительные пути к ресурсам | P2 |
| Containers и Groups | Контейнеры с блокировкой содержимого; группы с открытием и закрытием | Узлы-контейнеры в графе сцены | P2 |

Уточнения для прохода: порядок имени при клонировании (Box001 → Box002), правила переименования при Merge с конфликтами, что именно хранит Save Selected.

## Настройки и расширяемость

У Max почти всё настраивается пользователем — горячие клавиши, панели, меню, Quad-меню и кнопки со скриптами; для клона важны хранение этих настроек и схема команд, к которым привязываются клавиши.

| Подсистема | Содержание | Приоритет |
| --- | --- | --- |
| Реестр команд | Все действия имеют имя и группу (Main UI, Edit Poly и др.); меню, панели, Quad-меню и горячие клавиши ссылаются на эти команды | P0 |
| Горячие клавиши | Hotkey Editor с группами и раскладкой по умолчанию; отдельные наборы для режимов подобъектов; Subobject Pick | P1 |
| Customize User Interface | Вкладки Keyboard, Toolbars, Quads, Menus, Colors; сохранение и загрузка схем интерфейса, Lock UI Layout | P2 |
| Preferences | Общие настройки (число уровней Undo, цвета, градиент), файлы и автосохранение, вьюпорты, анимация, гизмо | P1 |
| Units Setup, Grid and Snap Settings, Viewport Configuration | Диалоги параметров сцены и вида | P1 |
| Поиск команд | Диалог поиска по имени команды, вызывается клавишей X в пустом месте вьюпорта | P2 |
| MAXScript и Python | Listener, Mini Listener, запись действий в скрипт, скрипты на кнопках панелей; Python через pymxs | P3 |
| Плагины и SDK | C++ SDK, Plugin Manager, Max Creation Graph для визуальных инструментов | P3 |

Связь клавиш с командами должна быть заложена сразу: тогда добавление нового инструмента не требует правок в обработчике ввода. Источник для общих сведений о настройке интерфейса: [3ds Max Interface Overview](https://help.autodesk.com/cloudhelp/2025/ENU/3DSMax-Basics/files/GUID-F8326C68-F2F9-47F7-AC1D-BA41D7825C7C.htm).

## Порядок реализации в клоне

Сначала строится каркас, на который опираются все остальные подсистемы, затем моделирование, потом материалы и анимация; приоритеты P0–P3 в таблицах выше расставлены по этой же цепочке зависимостей.

1. Каркас: окно, реестр команд, Undo, граф сцены, вьюпорт. Готово, когда можно создать Box, выделить его, сдвинуть, отменить действие и вращать вид.
2. Объекты с параметрами: базовый объект, стек, командная панель Create и Modify со спиннерами, примитивы Box, Sphere, Cylinder, Plane.
3. Стек и Editable Poly: модель данных полигональной сетки, конвертация, подобъекты, выделение и Soft Selection.
4. Операции Edit Poly: Extrude, Bevel, Inset, Chamfer, Connect, Weld, Bridge, Cap, Attach и Detach.
5. Сплайны и модификаторы формы: Editable Spline, Extrude, Lathe, Sweep, а также Bend, Taper, Twist, Symmetry, TurboSmooth.
6. Инструменты сцены: Snaps, Align, Mirror, Array, Clone, Pivot, группы, Scene Explorer, слои, Quad-меню.
7. Материалы и обмен: Material ID, каналы UV, UVW Map, Unwrap UVW, импорт и экспорт OBJ и FBX.
8. Анимация: время, ключи, контроллеры, Track View.
9. Остальное: Compound-объекты, офлайн-рендер, риггинг, симуляции, скриптинг.

При копировании поведения повторяются функции и логика работы, а иконки, шрифты, тексты справки и торговые знаки Autodesk в клон не переносятся.

# Editable Poly: глубокий разбор

Разбор опирается на справку Autodesk (издания 2012–2026) и на знание программы; всё, что справка не подтверждает, помечено «проверить», а замеры вынесены в последний раздел.

## Модель данных

Сетка Editable Poly состоит из вершин, рёбер и полигонов переменной степени; главное правило справки — на ребро приходится не более двух полигонов, и от него выводятся границы и разрывы.

| Сущность | Что хранит | Правила по справке Autodesk |
| --- | --- | --- |
| Вершина | Позиция; может быть изолированной, тогда она не входит ни в один полигон и при рендере не видна | Remove Isolated Vertices удаляет вершины вне полигонов; Editable Poly хранит ещё Weight вершины для подразделения |
| Ребро | Две вершины и до двух полигонов | Не более двух полигонов на ребро; нормали смежных полигонов должны быть согласованы, иначе получатся два ребра с общими вершинами; Editable Poly хранит Weight и Crease ребра |
| Border | Цепочка рёбер, у которых полигон только с одной стороны | Всегда полный замкнутый цикл; у Box границ нет, у Teapot их несколько |
| Полигон | Замкнутая последовательность из трёх и более рёбер | Внутренние диагонали задают разбиение на треугольники при рендере и меняются через Turn и Edit Triangulation |
| Element | Связная часть сетки | Уровни Polygon и Element совместимы: при переходе между ними выделение сохраняется |
| Material ID | Номер на полигон | 65 535 доступных ID по справке Polygon: Material IDs |
| Группы сглаживания | Набор групп на полигон | Auto Smooth сравнивает угол между нормалями соседних полигонов с порогом |
| Каналы карт | UV и вершинные цвета | У каждого канала свои вершины карты; неиспользуемые вершины карты удаляет Remove Unused Map Verts |
| Выделение и скрытие | Выделение хранится по уровням; Hide доступен для вершин, полигонов и элементов | Панель Visibility недоступна на уровнях Edge и Border |

Подсказка по реализации (вывод по устройству SDK Max, проверить): внутри Max сетка полигонов хранится как вершины, рёбра с двумя ссылками на полигоны, полигоны с массивом вершин и диагоналей, и отдельные каналы карт со своей топологией. Для клона подходит структура «цикл вершин полигона + таблица рёбер с двумя слотами полигонов»: она делает правило «не более двух полигонов на ребро» структурным. Диагонали стоит хранить отдельно от рёбер сетки: они не попадают в выделение рёбер и нужны только для отрисовки.

Источники: [Editable Poly Surface](https://download.autodesk.com/us/3dsmax/2012help/files/GUID-D05DF785-F905-453E-BF64-DB4D59A9F20-594.htm), [Editable Poly (Edge)](https://help.autodesk.com/cloudhelp/2021/ENU/3DSMax-Modeling/files/GUID-2C16FF31-BF20-450F-8163-3362A7037603.htm), [Editable Poly (Vertex)](https://help.autodesk.com/cloudhelp/2015/ENU/3DSMax/files/GUID-3CF175A9-FECA-4618-82FB-59185FF92E48.htm), [Edit Poly Modifier](https://help.autodesk.com/cloudhelp/2016/ENU/3DSMax/files/GUID-1230619A-8CB3-4411-B07D-C133716F61F9.htm), [Editable Mesh (Face/Polygon/Element)](https://download.autodesk.com/us/3dsmax/2012help/files/GUID-19A71621-BA8A-4F99-BBB8-8F299A7BFE0-597.htm).

## Выделение

Выделение в Editable Poly строится по топологии, а не по экрану, поэтому для каждой функции важно знать, какие соседние подобъекты она захватывает.

| Функция | Поведение | Статус |
| --- | --- | --- |
| Уровни | Vertex, Edge, Border, Polygon, Element; Border — цепочка рёбер с полигоном только с одной стороны, всегда полный цикл; при переходе между Polygon и Element выделение сохраняется | Справка; клавиши 1–5 по знанию |
| Преобразование уровней | Ctrl+клик по кнопке уровня выбирает все подобъекты нового уровня, которые касаются прежнего выделения (вершина даёт все полигоны, где она есть). Ctrl+Shift+клик оставляет только подобъекты, у которых выбраны все вершины. Справка называет три способа, третий в найденных фрагментах не показан | Справка; третий способ проверить |
| By Vertex | Клик по вершине выбирает все подобъекты текущего уровня, использующие её; недоступно на уровне Vertex | Справка |
| Ignore Backfacing | Включено: выбираются только подобъекты, повёрнутые к камере. Выключено: рамка берёт всё независимо от нормалей. Backface Cull во вкладке Display на выбор не влияет | Справка |
| By Angle (только Polygon) | Клик по полигону добавляет соседей, если угол между соседними полигонами не больше Angle; у Box при Angle меньше 90 выбирается одна сторона, при 90 и больше все; копланарные полигоны выбираются кликом при любом Angle | Справка; строгость неравенства проверить |
| Grow и Shrink | Grow расширяет выделение во все стороны; Shrink снимает внешний слой, а если сжать нельзя, снимает остаток | Справка |
| Ring (Edge, Border) | Добавляет все рёбра, параллельные выбранным; после Ring удобно применять Connect | Справка |
| Loop | Добавляет рёбра, выровненные с выбранными; цикл идёт только через узлы с четырьмя рёбрами. Shift+клик по второму подобъекту того же цикла выбирает цикл на любом уровне, кроме Element | Справка; поведение на полюсах проверить |
| Ring Shift и Loop Shift | Спиннер сдвигает выделение к соседнему кольцу или циклу; Ctrl+клик по стрелке расширяет в этом направлении, Alt+клик сужает | Справка |
| Preview Selection | Off, SubObj, Multi; Multi сам переключает Vertex, Edge и Polygon по положению курсора | Справка |
| Use Stack Selection (Edit Poly) | Берёт выделение, пришедшее по стеку, и блокирует ручное изменение; без выделения в стеке всё снимается | Справка |
| Строка информации | Число выделенных подобъектов; на уровне Element счёт идёт в полигонах, на Border — в рёбрах | Справка |
| Named Selection Sets | Копируются и вставляются между объектами по номерам подобъектов; при другой геометрии результат будет другим | Справка |

Граничные случаи для замеров: Loop на вершинах с тремя и пятью рёбрами, Ring на треугольниках, Shrink на выделении из одного подобъекта, поведение Grow на границе сетки.

## Soft Selection

Soft Selection назначает неявно выбранным вершинам вес от 0 до 1 по расстоянию до явного выделения, и Move, Rotate и Scale применяются к ним с этим весом; точная формула в справке не приведена, поэтому для Pinch 0 и Bubble 0 она восстановлена замером (см. «Результат замера» ниже), а для остальных пар она совпала со встроенной функцией affectRegionVal.

Что подтверждает справка:

- Параметр Use Soft Selection должен быть включён до трансформации или операции, иначе вес не применяется.
- По умолчанию область сферическая и не учитывает топологию; поэтому при сложенном крыле выделение его кончика захватит и вершины корпуса.
- Edge Distance ограничивает область заданным числом рёбер вдоль поверхности, и тогда расстояние измеряется «рёберным» пространством, а не реальным.
- Falloff — расстояние в текущих единицах от центра до границы сферы влияния, по умолчанию 20.
- Pinch по умолчанию 0: поднимает и опускает вершину кривой; отрицательное значение даёт кратер вместо пика.
- Bubble по умолчанию 0: растягивает кривую по вертикали («полнота» области); Pinch задаёт для него фиксированную точку старта; пара Pinch 0 и Bubble 1.0 даёт самый плавный бугор; отрицательный Bubble опускает основание кривой ниже поверхности и создаёт «долину» вокруг области.
- Affect Backfacing выключают, чтобы не тянуть вершины с обратной стороны тонкого объекта.
- Lock Soft Selection фиксирует вес; Paint Soft Selection включает блокировку автоматически, и снятие блокировки теряет нарисованное без возможности вернуть через Undo.
- Вес виден во вьюпорте градиентом красный → оранжевый → жёлтый → зелёный → синий; красные подобъекты выбраны явно.
- Параметры общие для всех уровней подобъектов.
- Если выделение подобъектов передано вверх по стеку и Use Soft Selection включён, деформирующие модификаторы (Bend, XForm и др.) тоже учитывают вес.

### Результат замера (Max 2024, Falloff 20, Pinch 0, Bubble 0)

Условия: Plane 100×100 с шагом сетки 1, выбрана одна центральная вершина, сдвиг на 10 по Z в World. Вес вершины равен её смещению, делённому на 10. Смещены 1245 вершин из 10201, и это ровно число узлов сетки с расстоянием строго меньше 20 до центра; 12 вершин на расстоянии ровно 20 остались на месте.

На этой сцене расстояние евклидово (прямая между вершинами), а не вдоль рёбер; смещение шло в плоскости объекта. У всех вершин с одинаковым расстоянием вес одинаков, то есть кривая круговая.

Замеренная функция при t = d / Falloff:

```
w(d) = 1 − 3t² + 2t³   при d < Falloff
w(d) = 0               при d ≥ Falloff
```

Совпадение со всеми 10201 вершинами: максимальная разница 5·10⁻⁶ (это точность выгрузки). Замер повторён на горизонтальной плоскости, где сдвиг по Z даёт бугор по нормали: боковых смещений нет, расхождение с формулой не больше 6·10⁻⁷. Косинусная кривая 0.5·(1 + cos πt) и (1 − t²)² с данными не совпадают.

| d | 0 | 2 | 4 | 6 | 8 | 10 | 12 | 14 | 16 | 18 | ≥ 20 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| w | 1 | 0.972 | 0.896 | 0.784 | 0.648 | 0.5 | 0.352 | 0.216 | 0.104 | 0.028 | 0 |

Формула для произвольных Pinch и Bubble (при 0 и 0 даёт замеренную кривую; для пар 0 и 1, 1 и 0, –1 и 0, 0 и –1 совпала со значениями affectRegionVal в 70 точках с расхождением не больше 5·10⁻⁶, то есть в пределах точности вывода). Это кубическая кривая Безье по u = (Falloff − d) / Falloff с опорными значениями 0, Bubble, 1 − Pinch, 1:

```rust
fn soft_weight(d: f32, falloff: f32, pinch: f32, bubble: f32) -> f32 {
    if d >= falloff { return 0.0; }
    let u = (falloff - d) / falloff;
    let s = 1.0 - u;
    (3.0 * u * bubble * s + 3.0 * u * u * (1.0 - pinch)) * s + u * u * u
}
```

Качественно гипотеза согласуется со справкой: Pinch 1 делает пик острее, отрицательный Pinch даёт значения выше 1 около центра (кратер при сдвиге), Bubble 1 даёт «половину купола», отрицательный Bubble даёт отрицательный вес у границы (долина). Подтверждение: сдвигом вершин Editable Poly формула проверена для пар 0 и 0, –1 и 0, 0 и –1 (расхождение не больше 5·10⁻⁶, боковых смещений нет), в том числе вес до 1.28 при Pinch –1 и до –0.28 при Bubble –1; пары 0 и 1 и 1 и 0 проверены только функцией affectRegionVal.

| Pinch / Bubble | d=0 | 2 | 4 | 6 | 8 | 10 | 12 | 14 | 16 | 18 | 19 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0 / 0 | 1 | 0.972 | 0.896 | 0.784 | 0.648 | 0.5 | 0.352 | 0.216 | 0.104 | 0.028 | 0.007 |
| 0 / 1 | 1 | 0.999 | 0.992 | 0.973 | 0.936 | 0.875 | 0.784 | 0.657 | 0.488 | 0.271 | 0.143 |
| 1 / 0 | 1 | 0.729 | 0.512 | 0.343 | 0.216 | 0.125 | 0.064 | 0.027 | 0.008 | 0.001 | 0.0001 |
| –1 / 0 | 1 | 1.215 | 1.28 | 1.225 | 1.08 | 0.875 | 0.64 | 0.405 | 0.2 | 0.055 | 0.014 |
| 0 / –1 | 1 | 0.945 | 0.8 | 0.595 | 0.36 | 0.125 | –0.08 | –0.225 | –0.28 | –0.215 | –0.128 |

Значения из affectRegionVal при Falloff 20 (Max 2024). При d = 20 вес 0 для всех пар. Вес может выходить за диапазон 0..1: больше 1 при отрицательном Pinch, ниже 0 при отрицательном Bubble.

### Результат замеров: пространство Falloff, Edge Distance, несколько вершин (Max 2024)

**Falloff измеряется в локальных единицах объекта.** При масштабе объекта 200% по всем осям затронуты вершины до расстояния 38 в мировых единицах (19 в локальных, 1245 вершин, как при масштабе 100%), а вес равен w(d\_local), где d\_local — расстояние в локальных координатах. При масштабе X 200%, Y 100% область в мире — эллипс (до 38 по X и до 19 по Y), в локальных координатах — круг. Расхождение с формулой по локальному расстоянию не больше 6·10⁻⁷; по мировому расстоянию расхождение больше 0.5. Вес считается как смещение в мире, делённое на 10, то есть масштаб по Z на вес не влияет.

**Edge Distance переключает метрику.** Когда Edge Distance включён, расстояние берётся не по прямой, а по рёбрам сетки. На плоскости с шагом сетки 1 и Edge Distance 30 расстояние равно |x| + |y|, формула w(d) совпадает с данными с точностью 2·10⁻¹⁶, затронуто 761 вершина (все, у кого |x| + |y| < 20). Диагональ квада не является путём: вершина (3, 3) удалена на 6 единиц, а не на 4.24.

**Значение Edge Distance ограничивает число рёбер.** Edge Distance 3 затронул 25 вершин (путь не длиннее 3 рёбер), Edge Distance 5 затронул 61 вершину. Вес внутри области при этом не нормируется на N: вершина (2, 0) при Edge Distance 3 получила w(2) = 0.972 при Falloff 20, а не другое значение. Значение 30 больше Falloff, поэтому область ограничена Falloff: вес за пределами d = 20 равен 0, и дальше 20 область не расширяется.

**Путь считается суммой длин рёбер, а не числом рёбер.** На сетке с шагом 2 и Edge Distance 30 вершина, соседняя по ребру, получила w(2) = 0.972 (а не w(1)), вершина (4, 4) — w(8) = 0.648; для всех вершин совпало с w(|x| + |y|) с точностью 10⁻¹⁶, затронуто 181 вершина (все с |x| + |y| < 20). При Edge Distance 3 затронуто 25 вершин, в том числе (6, 0) с весом w(6) = 0.784 и без (4, 4): лимит считается в рёбрах (до 3), вес — по длине пути.

**Несколько выбранных вершин: вес равен максимуму весов от отдельных вершин, то есть вес от ближайшей.** При вершинах (–15, 0) и (15, 0) середина (0, 0) получила 0.15625 = w(15), а не сумму (0.3125) и не вес от центра выделения (1.0). При вершинах (–5, 0) и (5, 0) середина получила 0.84375 = w(5): области перекрываются, а веса не складываются. Совпадение с «w от минимального расстояния до выделенной вершины» точное (расхождение 0).

При выключенном Edge Distance расстояние евклидово до ближайшей выбранной вершины: по дампам multi\_30\_off и multi\_10\_off расхождение с w(min евклидово) не больше 10⁻⁶, середина между вершинами получила 0.15625 и 0.84375, а рёберная метрика, сумма и центр выделения не подходят.

Псевдокод для клона:

```rust
// d[v] — расстояние от v до ближайшей выбранной вершины в ЛОКАЛЬНЫХ координатах
fn soft_weights(mesh: &Mesh, sel: &[VertId], p: SoftParams) -> Vec<f32> {
    let d = if let Some(n) = p.edge_distance {
        // многоисточниковый Dijkstra по рёбрам; вершины дальше n рёбер отбрасываются;
        // длина пути = сумма длин рёбер (проверено на шаге 2)
        edge_path_len(mesh, sel, n)
    } else {
        // евклидово расстояние до ближайшей выбранной вершины (проверено)
        nearest_euclid(mesh, sel)
    };
    d.iter().map(|&x| soft_weight(x, p.falloff, p.pinch, p.bubble)).collect()
    // выбранным вершинам вес 1 принудительно
}
```

Soft Selection в протоколе закрыт; не измерено только поведение Affect Backfacing (оно зависит от направления взгляда во вьюпорте).

Что нужно измерить (протокол в последнем разделе вкладки):

- Функцию веса w(d) для сочетаний Pinch и Bubble 0 и 1, 1 и 0, –1 и 0, 0 и –1 (выполнено: формула в подразделе «Результат замера»).
- Что считается расстоянием при нескольких выбранных вершинах: измерено, вес равен максимуму весов от отдельных вершин, то есть вес от ближайшей (проверено и при включённом, и при выключенном Edge Distance).
- В каких единицах и в каком пространстве измеряется Falloff у масштабированного объекта: измерено, в локальных единицах объекта (при неравном масштабе область в мире — эллипс).
- Как Edge Distance сочетается с Falloff: измерено, Edge Distance N ограничивает путь числом рёбер, а вес считается от длины пути по рёбрам и Falloff; за Falloff вес 0.
- Как вес влияет на Rotate и Scale: вращение и масштаб вокруг какого центра применяются к частично выбранным вершинам.

Источники: [Soft Selection Rollout](https://download.autodesk.com/us/3DSmax/2012help/files/GUID-BEF2CC1E-40BE-45DD-A8E9-228EE4A1EE9-542.htm), [Soft Selection Rollout (2015)](https://help.autodesk.com/cloudhelp/2015/ENU/3DSMax/files/GUID-BEF2CC1E-40BE-45DD-A8E9-228EE4A1EE98.htm), [Soft panel](https://download.autodesk.com/us/3dsmax/2012help/files/GUID-D5E0C834-C055-476F-890E-EB1D6E829C0-557.htm).

## Трансформация подобъектов

Constraints и Preserve UVs меняют то, как перемещение вершин переходит в итоговую геометрию и в текстурные координаты.

| Настройка | Поведение | Статус |
| --- | --- | --- |
| Constraints | None (по умолчанию), Edge, Face, Normal. Edge: вершина скользит вдоль существующих рёбер, выбор ребра зависит от направления перемещения. Face: вершина перемещается только по поверхности полигона. Normal: подобъект двигается вдоль своей нормали или средней нормали, обычно перпендикулярно поверхности | Справка |
| Нюансы Normal | Работает как модификатор Push, использует неизменённые базовые нормали, изменённые нормали не поддерживаются | Справка |
| Область действия | Constraints можно задать на уровне объекта; настройка сохраняется на всех уровнях подобъектов | Справка |
| Preserve UVs | По умолчанию выключено. Без неё геометрия и UV связаны напрямую: перемещённые вершины тянут за собой текстуру. Со включённой мелкая правка не меняет маппинг | Справка |
| Рекомендации по Preserve UVs | На уровне вершин подходит для ограниченной правки, например перемещения в рамках Edge или Face; одно большое перемещение лучше нескольких мелких, потому что серия мелких искажает маппинг; для большой правки справка советует утилиту Channel Info | Справка |
| Preserve UVs Settings | Диалог выбора каналов: по умолчанию все каналы вершинных цветов выключены, все текстурные включены | Справка |
| Shift+Move | С инструментом Move перетаскивание полигона с зажатым Shift выдавливает его интерактивно | Справка (2024) |
| Repeat Last | Повторяет последнюю команду, но не трансформации; подсказка на кнопке называет повторяемую операцию | Справка |
| Caddy и Select And Manipulate | При активном Select And Manipulate на подобъектах в вьюпорте появляются элементы управления Falloff, Pinch, Bubble, Ring Shift, веса и Crease рёбер | Справка |

Что осталось неизвестным и уходит в замеры: алгоритм пересчёта UV при Preserve UVs (справка его не раскрывает), правило выбора ребра для Constraints Edge при диагональном перемещении и поведение Face на вершине, принадлежащей нескольким полигонам.

Источник: [Edit Geometry Rollout (Polymesh and Edit Poly)](https://download.autodesk.com/us/3DSmax/2012help/files/GUID-8DA624B4-32AB-473A-B5B4-77B8934DAE1-415.htm).

## Операции над полигонами

Большинство операций над полигонами сводятся к двум действиям: сдвинуть копию выделения и достроить боковые полигоны к исходной сетке; различаются они тем, куда и как сдвигается контур.

| Операция | Параметры | Что делает с сеткой | Статус |
| --- | --- | --- | --- |
| Extrude | Extrusion Type (Group, Local Normal, By Polygon), Extrusion Height | Двигает выбранные полигоны вдоль нормали и создаёт боковые полигоны, соединяющие выделение с объектом; все выбранные полигоны выдавливаются на одну величину. Интерактивно: по вертикали высота, по горизонтали размер основания | Справка; правила измерены (см. «Результаты замеров: Extrude») |
| Outline | Outline Amount | Меняет размер внешнего контура каждой связной группы выбранных полигонов; сами полигоны не масштабируются, внутренние остаются прежнего размера; обычно применяется после Extrude или Bevel | Справка |
| Bevel | Height, Outline Amount | Выдавливание, а затем смещение контура. Интерактивно: перетащить для высоты, отпустить, двигать мышь по вертикали для контура, кликнуть; возможен скос наружу и внутрь | Справка |
| Inset | Inset Amount, тип (Group или By Polygon) | Bevel без высоты, в плоскости выделения; затрагивает только внешние рёбра выделения. Тип By Polygon вдавливает каждый полигон отдельно | Справка; правила измерены (см. «Результаты замеров: Inset») |
| Hinge From Edge | Angle, выбор ребра, Segments | Поворачивает полигоны вокруг ребра и создаёт боковые полигоны; это выдавливание с вращением, но если ребро шарнира принадлежит выбранному полигону, эта сторона не выдавливается. Ребро может быть любым ребром сетки, выделение не обязано быть связным | Справка; Angle и Segments по знанию |
| Extrude Along Spline | Taper Amount, Taper Curve, Twist, Segments, Align to Face Normal, Rotation | Ведёт выделение по сплайну в его текущей ориентации, как если бы начало сплайна перенесли в центр каждого полигона или группы; подходит для одного полигона, связной и несвязной группы | Справка; список параметров частично по знанию |
| Bridge | Segments, Taper, Bias, Smooth, Twist | Соединяет два отдельных выделения полигонов мостом; мост всегда прямой, изгиб делают модификаторами после создания | Справка; список параметров по знанию |
| Flip | — | Меняет направление нормалей выбранных полигонов, то есть порядок обхода их вершин | Справка |
| Insert Vertex | — | Добавляет вершину кликом в полигон, пока команда активна; работает с полигонами и на уровне Element | Справка |
| Edit Triangulation | — | Меняет диагональ кликом по двум несоседним вершинам одного полигона | Справка |
| Retriangulate | — | Автоматически подбирает разбиение выбранных полигонов на треугольники; алгоритм улучшен в 3ds Max 2023.2, для старых сцен включается командой `$.enableEnhancedRetriangulation = true` | Справка |
| Turn | — | Показывает диагонали пунктиром и переворачивает диагональ кликом; у диагонали две позиции, повторный клик возвращает прежнюю, а соседняя диагональ может открыть новую позицию | Справка |
| Delete | Delete Isolated Vertices (включено по умолчанию) | Удаляет полигоны; при выключенной опции остаются вершины без полигонов | Справка |

Общие механики окон настроек (caddy): кнопка Settings или Shift+клик по основной кнопке открывает окно; оно подставляет значение последней ручной операции и сразу показывает предпросмотр на текущем выделении.

Что осталось неизвестным и уходит в замеры:

- Как считается нормаль группы при типе Group: измерено, взвешенное по площади.
- Что именно задаёт Inset Amount: измерено — расстояние по перпендикуляру к ребру (миттерное смещение), вогнутые углы тоже.
- Отрицательная высота Extrude: измерено; самопересечение боковых полигонов не проверялось.
- Остаётся ли исходный полигон у основания после выдавливания: измерено, не остаётся.
- Знак Outline Amount у Bevel и Outline для расширения и сужения: измерено, плюс расширяет, минус сужает.

### Результаты замеров: Extrude (Max 2024)

Условия: сцена A — Box 20×20×40, выбраны верхний (площадь 400) и передний (площадь 800) полигоны, нормали перпендикулярны; сцена B — Box 20×20×20 с сегментами 2×2×1, выбраны два соседних копланарных верхних полигона; Height 10.

**Общие правила для всех трёх типов:**

- Выбранные полигоны сохраняют свои номера, Material ID и группу сглаживания; их вершины заменяются на новые с тем же порядком обхода. Новые вершины и новые боковые полигоны дописываются в конец списков.
- Старые вершины остаются на месте и используются невыбранными соседями и стенками. Отдельного полигона-основания нет: в сцене A было 6 полигонов, стало 12 (добавились только шесть стенок).
- Стенка создаётся на каждое граничное ребро выделения, вершины стенки: (старая\_i, старая\_i+1, новая\_i+1, новая\_i), рёбра берутся в направлении обхода выбранного полигона; при положительной высоте нормали стенок смотрят наружу. Для группы новые вершины нумеруются по контуру в направлении обхода полигонов; начальная вершина не сводится к простому правилу (сцена A — вершина 1, B — 10, сцена F в тесте Inset — 4); для клона порядок номеров новых вершин не важен.
- Стенка получает Material ID выбранного полигона, к которому прилегает, а группу сглаживания 0 (у выбранных полигонов группа сохраняется).
- UV: у стенки обе стороны имеют одинаковые UV-координаты ребра, то есть стенка вырождена в UV в линию; у выбранного полигона UV-координаты прежние (заведены новые UV-вершины).
- Ребро между двумя выбранными полигонами при Group и Local Normal стенки не получает (сцена B: 6 стенок на 6 граничных рёбер, 6 новых вершин).

**Group.** Все вершины смещаются на один вектор h·n, где n — нормализованная сумма нормалей полигонов, взвешенных по площади. В сцене A сумма (0, –800, 400), n = (0, –0.8944, 0.4472), смещение (0, –8.9443, 4.4721); простое среднее нормалей дало бы (0, –7.07, 7.07). Каждый полигон при этом сдвигается по своей нормали меньше h (верх только на 4.47).

**Local Normal.** Каждый полигон смещается на h по своей нормали; вершина, общая для двух выбранных перпендикулярных полигонов, смещается на h·(n1 + n2) (сцена A: (0, –10, 10)), так что оба полигона сдвинуты ровно на h. Копланарные полигоны (сцена B) дают тот же результат, что и Group, вплоть до номеров вершин. Общее правило (тест 5б на пирамиде, нормали неперпендикулярны, n1·n2 = 0.2): смещение вершины d выбирается так, чтобы каждая из плоскостей смежных выбранных полигонов сдвинулась ровно на h, то есть n\_i·d = h для всех смежных выбранных полигонов. Для вершины с одним полигоном d = h·n; с двумя d = h·(n1 + n2) / (1 + n1·n2) (на пирамиде (7.4536, 7.4536, 7.4536), а не h·(n1 + n2) = (8.944, 8.944, 8.944)); для вершины-верхушки из четырёх симметричных полигонов d = (0, 0, 22.3607), то есть h / n\_z; все четыре условия n\_i·d = h выполнены. Для несовместной системы (три и более полигонов не в одной точке) поведение не измерено; кандидат для клона — решение по наименьшим квадратам. Вершины, все полигоны вокруг которых выбраны (вершина-верхушка при выборе всех четырёх боковых граней), не копируются, а смещаются на месте; копии создаются только для вершин на границе выделения.

**By Polygon.** Каждый полигон выдавливается отдельно на h по своей нормали; вершины не общие (сцена B: 26 вершин вместо 24, две пары совпадающих вершин не сварены), на общем рёбре соответствующих полигонов получается две совпадающие стенки (24 полигона вместо 22). В вьюпорте на копланарных полигонах результат визуально не отличается от Group; отличие только в топологии.

**Отрицательная высота.** Group с h = –10 сдвигает все вершины на –h·n (сцена A: (0, +8.9443, –4.4721)); число вершин и полигонов, ID, группы и порядок вершин те же, поэтому нормали стенок смотрят в обратную сторону.

```rust
fn extrude_group(mesh: &mut Mesh, sel: &[FaceId], h: f32) {
    // n = normalize(sum(face_normal * face_area))
    let n = normalize(sel.iter().map(|&f| mesh.face_normal(f) * mesh.face_area(f)).sum());
    // граничный контур группы; для каждой вершины контура и внутренней — новая вершина = old + h * n
    // выбранные полигоны переписываются на новые вершины; стенки по граничным рёбрам: mat = материал прилегающего выбранного, sg = 0
}
```

Extrude закрыт. Не измерено только поведение при самопересечении боковых полигонов и смещение вершины Local Normal с несовместной системой условий n\_i·d = h.

### Результаты замеров: Inset (Max 2024)

Условия: сцена D — прямоугольник 20×10; сцена E — четырёхугольник, у которого вершина (10, 10) поднята по Z до 20 (вышел непланарный полигон вместо плоского); сцена F — L-образная группа из трёх полигонов 10×10 с Material ID 4, 2, 3. Amount 1, в сцене D ещё Amount 6.

**Amount — расстояние по перпендикуляру к ребру, а не по биссектрисе.** Каждое ребро сдвигается внутрь на Amount, новая вершина — точка пересечения двух смещённых рёбер (миттер). Сцена D: углы (±10, ±5) перешли в (±9, ±4), то есть смещение (1, 1), а не (0.707, 0.707). Сцена F, вогнутый угол: вершина (0, 0) перешла в (–1, 1), то есть тоже пересечение двух рёбер, сдвинутых на 1 внутрь полигона. Вершина на прямой границе группы (0, 10) ушла в (0, 9), то есть просто на 1 внутрь.

**Непланарный полигон и непрямые углы (сцена E).** Смещение каждой вершины лежит в плоскости с нормалью Ньюелла полигона (d·n = 0 с точностью 10⁻⁵), и расстояния от новой вершины до обоих смежных рёбер, спроецированных на эту плоскость, равны Amount у всех четырёх вершин (1.0000). Величина смещения при этом разная (1.29, 1.33, 1.33, 1.91), то есть зависит от угла. Значит, миттер верен и для непрямых углов, а непланарный полигон сначала проецируется на свою среднюю плоскость по Ньюеллу.

**Большой Amount не ограничивается.** Сцена D, Amount 6 (больше половины короткой стороны 5): вершины ушли в (±4, ±1), то есть смещение продолжилось линейно и перешло через нуль. Полигон перевёрнут (обход по часовой стрелке, нормаль –Z вместо +Z), стенки накладываются; ограничения на Amount нет, работа идёт не с отсечением, а с математическим продолжением формулы.

**Group и By Polygon (сцена F, Amount 1).**

- Group: смещается только внешний контур группы, внутреннее ребро между выбранными полигонами не трогается и стенки не получает; копии получают все граничные вершины, включая вершины на прямых участках. В F: 8 граничных рёбер, 8 новых вершин, 8 стенок, всего 12 полигонов и 17 вершин.
- By Polygon: каждый полигон смещается отдельно, новые вершины не общие, с каждой стороны общего ребра по стенке. В F: 12 стенок, 12 новых вершин, всего 16 полигонов и 21 вершина.

**Общая топология — как у Extrude.** Выбранные полигоны сохраняют номера, Material ID и группу сглаживания и переходят на новые вершины (порядок обхода тот же); старые вершины остаются на месте; на каждое граничное ребро строится стенка (старая\_i, старая\_i+1, новая\_i+1, новая\_i) с Material ID соседнего выбранного полигона (в F: стенки по рёбрам полигона с ID 4 получили 4, с ID 2 — 2, с ID 3 — 3) и группой сглаживания 0. UV: у внутреннего полигона UV-координаты углов прежние (новые UV-вершины с координатами над всей площадью), у стенок UV вырождены.

```rust
fn inset_vertex(prev: Vec3, cur: Vec3, next: Vec3, plane_n: Vec3, amount: f32) -> Vec3 {
    // всё в плоскости полигона (нормаль по Ньюеллу); два ребра, смещённые внутрь на amount,
    // новая вершина — их пересечение (миттер); для вогнутого угла та же формула
    // без ограничения на amount и без проверок на пересечение
    unimplemented!()
}
```

Не измерено: отрицательный Amount (принимает ли поле), полигоны с отверстиями, длинные тонкие полигоны с очень острыми углами (предел миттера).

### Результаты замеров: Outline и Bevel (Max 2024)

Условия: сцена G — Plane 20×20 с сегментами 4×4 (16 полигонов по 5×5), выбран блок 2×2 вокруг (0, 0); сцена H — Box 20×20×20, выбрана верхняя грань.

**Outline не создаёт геометрии, а двигает вершины внешнего контура.** Число вершин и полигонов, их номера, ID и группы сглаживания не изменились. Плюс расширяет контур, минус сужает. Сцена G, Amount 1: углы блока (±5, ±5) → (±6, ±6), середины сторон (0, –5) → (0, –6); внутренняя вершина (0, 0) осталась на месте, так что внутренние полигоны группы меняют размер (растягиваются от вершины к новому контуру). Amount –1 даёт такое же смещение внутрь. Смещение — миттер в плоскости полигона, как у Inset (на перпендикуляре к ребру на Amount).

Вершины, общие с невыбранными полигонами, двигаются вместе с контуром, и соседи деформируются. Сцена H, Amount 2: верхние вершины (±10, ±10, 20) → (±12, ±12, 20), Z не меняется (смещение только в плоскости грани), нижние вершины боковых граней на месте, так что боковые грани наклоняются; Amount –2 даёт (±8, ±8, 20).

**Bevel = Extrude + Outline, в этом порядке.** Сначала выдавливание на Height по правилам Extrude (тот же тип: Group, Local Normal, By Polygon), потом смещение нового контура на Outline Amount в плоскости полигона. Старые вершины остаются на месте (в отличие от отдельного Outline), топология и атрибуты как у Extrude: выбранные полигоны сохраняют номера, ID и группу сглаживания, стенки получают ID соседнего выбранного и группу 0, внутренние вершины группы смещаются на месте (G: вершина (0, 0) → (0, 0, 3)).

- Сцена G, Group и Local Normal, Height 3, Outline 1: одинаковый результат (на плоскости нормали одинаковы): 8 новых вершин контура (−6, −6, 3), (0, –6, 3) и т. д., 8 стенок, всего 24 полигона и 33 вершины.
- Сцена G, By Polygon: каждый из четырёх полигонов поднят на 3 и расширен на 1 со всех сторон отдельно (полигон \[–5, 0\]×\[–5, 0\] стал \[–6, 1\]×\[–6, 1\]); соседние налезают друг на друга на полосу шириной 2. 16 новых вершин, 16 стенок (стенки и на общих рёбрах), 32 полигона, 41 вершина. Вершины не общие, даже при совпадающих координатах.
- Сцена H, Height 5, Outline 2: новая грань (±12, ±12, 25); Outline –2: (±8, ±8, 25); Height 0, Outline 2: (±12, ±12, 20), то есть кольцо в той же плоскости. Во всех трёх случаях только 4 новые вершины, 4 стенки, 10 полигонов и 12 вершин; нижние вершины и невыбранные грани не изменились.

```rust
fn bevel(mesh: &mut Mesh, sel: &[FaceId], ty: ExtrudeType, height: f32, outline: f32) {
    let new_verts = extrude(mesh, sel, ty, height);   // правила Extrude
    outline_miter(mesh, &new_verts, outline);          // миттер в плоскости полигона, + наружу
}
// отдельный Outline: outline_miter по граничным вершинам выделения без создания геометрии
```

Не измерено: Bevel Local Normal на некопланарных соседних полигонах (направление Outline в плоскости каждого), отрицательная высота Bevel, Outline на непланарном полигоне.

### Результаты замеров: Chamfer рёбер (Max 2024, Тест 8)

Условия: Box 20×20×20 (сцена I — одно ребро, J — углы), Plane 2×2 (K — граница). Chamfer Type в 2024: Quad, Tri, Uniform (по умолчанию), Radial, Patch (это способы стыковки углов, режима Standard нет). Параметр профиля в интерфейсе найден как edge depth, по умолчанию 0,5 (в справке он называется Tension, но значение 0 дало плоский срез, поэтому это скорее Depth: 0 — плоско, 0,5 — гребень вынесен к исходному ребру). Запись ниже относится к Uniform; для Quad, Radial и Patch на одиночном ребре геометрия идентична, у Tri отличается (см. ниже).

**Одиночное ребро, закрытая фаска (Uniform, Depth 0,5).**

- Amount a откладывается вдоль каждого из двух смежных полигонов перпендикулярно ребру: точки A и B. Для куба 20 и ребра между верхом и фасадом (−10, −10, 20) при a = 2: A = (x, −8, 20), B = (x, −10, 18); при a = 5: (x, −5, 20) и (x, −10, 15).
- Профиль среза — квадратичная кривая Безье от A к B. Измерено при Depth 0 и 0,5: при Depth 0 точки лежат на прямой AB с шагом 1/(2S); при Depth 0,5 управляющая точка Q совпадает с точкой C исходного ребра, гребень (t = 0,5) лежит в M + 0,5·(C − M), где M — середина AB. Например, при a = 2: гребень (x, −9,5, 19,5), при S = 3 точки (−9,94444, 18,6111), (−9,77778, 19,1111), (−9,5, 19,5), (−9,11111, 19,7778), (−8,61111, 19,9444). Обобщение на другие значения Depth: гребень = M + depth·(C − M), то есть Q = M + 2·depth·(C − M). Проверено для −0,5, 0, 0,25 и 0,5; для depth > 0,5 формула не подходит (см. «Дополнение» ниже).
- Число полос: у Quad, Uniform, Radial и Patch 2·S четырёхугольников на ребро (S штук на каждой стороне гребня, точки профиля при t = k/(2S)). У Tri — S полигонов, точки профиля при t = k/S (замер I7\_tri, S = 3: 3 полигона, 4 точки профиля, гребня как отдельной вершины нет). При S = 1 у Uniform получаются два четырёхугольника.
- Атрибуты: каждая половина полосы (по S полигонов с каждой стороны гребня) полностью наследует Material ID и группу сглаживания соседнего полигона со своей стороны. Это не случайный выбор и не пересечение групп: при группах верхней грани {1,2} (=3) и фасада {2,3} (=6) полоса получила 3 и 6 (замер I9, Smooth выключен). Поэтому тест «повторяемость ID» (I10) не нужен.
- Исходные полигоны, смежные с ребром, сохраняют номера, а слоты вершин переписаны: вершины ребра заменены на A (для верхнего) и B (для фасада). Новые полигоны добавляются в конец: сначала полоса со стороны первого полигона (от его края к гребню), затем со стороны второго.
- Торцевые полигоны (левый и правый) получают на месте угловой вершины все 2S + 1 точек профиля (например, левая грань (3, 1, 10, 11, 9, 13, 12, 7) при S = 2).
- Исходные вершины ребра остаются в сетке как изолированные (в замере I1 вершины 5 и 6 не используются ни одним полигоном, координаты прежние). Нумерация старых вершин не меняется, новые добавляются в конец. У Tri старые вершины переиспользуются: вершина 5 переехала в B.
- Open: полосы удаляются, вершины профиля остаются в торцевых полигонах. При S = 1 получается 6 полигонов, 14 вершин (замер I5), при S = 3 — 6 полигонов, 22 вершины (I6).
- Предел Amount: Amount 25 на ребре, смежные рёбра которого длиной 20, дало результат как для Amount 20 (вершины (−10, −10, 0) и (−10, 10, 20) совпали с существующими вершинами 1 и 7, но не сварены). Как ведёт себя интерфейс (значение ограничивается, выдаётся сообщение), не записано.

**Угловые вершины.**

- Два срезаемых ребра в одной вершине, третье не срезается (J1, куб, верхнее ребро фасада и верхнее ребро правой грани): дополнительных полигонов нет. Полосы смыкаются по миттеру: линии смещения на верхней грани пересекаются в (8, −8, 20), линии гребней — в (9,5, −9,5, 19,5), а вершина (10, −10, 18) общая у фасада и правой грани (несрезаемое ребро укорочено на Amount).
- Три срезаемых ребра в одной вершине C = (10, −10, 20) (J2, S = 1): 3 угловых четырёхугольника (один на сектор вокруг каждой исходной грани), всего 15 полигонов, 24 вершины. Вершины угла: смещённые углы граней F (8, −8, 20), (8, −10, 18), (10, −8, 18); концы гребней e: (8, −9,5, 19,5), (9,5, −8, 19,5), (9,5, −9,5, 18); общий центр (9,25, −9,25, 19,25), то есть mean(e1, e2, e3) + 0,25·(C − mean(e)) при Depth 0,5 (зависимость центра от Depth — в «Дополнении»). Полосы рёбер заканчиваются на расстоянии a от угла.
- При S = 3 (J3) каждый сектор — сетка 4×4 точек, 3×3 = 9 четырёхугольников, 27 угловых полигонов; границы сетки — профили полос и два профиля от e к центру. Внутренние точки совпадают с патчем Куна (билинейное смешение четырёх граничных кривых) и с бикватратичным патчем Безье с точностью округления вывода (до 4·10⁻⁵; Max печатает 6 значащих цифр). Контрольная сетка 3×3 для сектора: (8, −8, 20), (9, −8, 20), (9,5, −8, 19,5) / (8, −9, 20), (8,9375, −8,9375, 19,9375), (9,5, −8,75, 19,5) / (8, −9,5, 19,5), (8,75, −9,5, 19,5), (9,25, −9,25, 19,25).
- Все 12 рёбер, S = 1 (J4): 6 + 12·2 + 8·3 = 54 полигона, 64 вершины (все 8 исходных остаются изолированными). Угловой сектор наследует ID и группу сглаживания своей исходной грани (в каждой группе по 9 полигонов).
- Четыре верхних ребра, S = 3 (J5): 30 полигонов — только полосы (4·6), угловых полигонов нет (в каждом углу сходятся ровно два срезаемых ребра).
- Конец срезаемого ребра, где сходятся другие рёбра: если вершина имеет три других ребра (valence 4, пример K3 — внутреннее ребро Plane от границы к центральной вершине), вершина раскалывается: на каждом из трёх остальных рёбер новая вершина на расстоянии a (на плоскости это (−2, 0), (0, 2), (2, 0)), конец гребня остаётся на месте исходной вершины, а в каждом секторе между несрезаемыми рёбрами появляется треугольник (смещённая вершина, конец гребня, смещённая вершина) — 2 треугольника. Соседние полигоны становятся пятиугольниками.
- Ребро на границе (K1, K2, Plane): топология и вершины не изменились — Chamfer ничего не делает (проверено при S = 1 и 3). Граничный конец внутреннего ребра (K3): на границе рёбра смещённые вершины (−2, −10) и (2, −10) и гребневая (0, −10), крышки нет.

```rust
fn chamfer_profile(a: Vec3, b: Vec3, c: Vec3, depth: f32, n: usize) -> Vec<Vec3> {
    // a, b — смещённые точки на смежных гранях, c — точка исходного ребра, n — число сегментов профиля
    let m = (a + b) * 0.5;
    let q = m + (c - m) * (2.0 * depth);      // depth = 0.5 → q = c
    (0..=n).map(|k| {
        let t = k as f32 / n as f32;
        a * (1.0 - t).powi(2) + q * (2.0 * t * (1.0 - t)) + b * (t * t)
    }).collect()
}
// Quad/Uniform/Radial/Patch: n = 2*S; Tri: n = S
```

Было не измерено (частично закрыто в «Дополнении» ниже): зависимость профиля и центра угла от Depth при значениях, отличных от 0 и 0,5; Quad, Radial, Patch, Tri на угловых вершинах (J2/J4 делались только на Uniform); Segments = 1 при Tri; Smooth (группы сглаживания при включённом флаге: в дампах I7, I11, J3, J5 группы смежных полигонов изменились, сцены были не чистыми); Invert Open; поведение Amount, превышающего половину длины ребра; Chamfer для Border и Vertex.

### Дополнение к Chamfer (Тест 8б, Max 2024)

- **Поле глубины:** допустимый диапазон от −0,5 до 1,0 (больше ввести нельзя). В режиме Tri поле заблокировано (по словам пользователя, в этом режиме оно называется edge tension).
- **Профиль одиночного ребра, S = 2, Amount 2** (гребень при t = 0,5; A = (−8, 20), B = (−10, 18), C = (−10, 20), M = (−9, 19) в плоскости YZ). Формула Q = M + 2·depth·(C − M) с квадратичной Безье совпала до 5 знаков при depth −0,5 (гребень (−8,5, 18,5), профиль впуклый), 0 (прямая), 0,25 (гребень (−9,25, 19,25), точки (−8,6875, 19,6875) и (−9,6875, 18,6875)) и 0,5.
- **depth = 1:** профиль — ломаная A → C → B: точки (−8, 20), (−9, 20), (−10, 20), (−10, 19), (−10, 18), то есть гребень в точке исходного ребра, полигоны только разбивают исходные грани. Квадратичная Безье с Q = M + 2(C − M) тут не подходит. Для depth в (0,5; 1) подтверждено замерами D075 и D09: смесь (1 − λ)·Безье(Q = C) + λ·ломаная, λ = 2·depth − 1 (даёт гребень M + depth·(C − M) и непрерывность в 0,5 и 1); не проверена.
- **Угол из трёх рёбер, S = 1, Amount 2, вершина C = (10, −10, 20).** Концы гребней eᵢ = Mᵢ + depth·(Cᵢ − Mᵢ), где Mᵢ — середина AB в сечении на расстоянии a от угла, Cᵢ — точка ребра в этом сечении. Центр угла: depth 0 — (8,667, −8,667, 18,667), центроид трёх смещённых углов граней; depth 0,5 — (9,25, −9,25, 19,25); depth 1 — сама вершина C. Формула center = mean(e) + depth²·(C − mean(e)) опровергнута замером depth 0,75; актуальное правило — в разделе «Результаты Теста 8в». Топология от depth не зависит (15 полигонов, 24 вершины); при depth 1 угловые полигоны лежат в плоскостях исходных граней.
- **Типы Quad, Radial, Patch на этом углу** (S = 1, depth 0,5) дают то же, что и Uniform: те же вершины, полигоны, ID и группы. Различия, если есть, нужно искать при S > 1 или других конфигурациях.
- **Tri** (S = 1): одно ребро — один плоский четырёхугольник между точками A и B (нет гребня); исходные вершины ребра переиспользуются (переезжают в B), изолированных нет. На угле из трёх рёбер добавляется один треугольник на трёх смещённых точках (8, −8, 20), (8, −10, 18), (10, −8, 18): 13 вершин, 10 полигонов (6 + 3 полосы + 1 треугольник). Группа сглаживания новых полигонов равна 0, и ID один на весь полигон (без деления на половины). В данных J2\_tri: верх–фасад → ID верха, верх–правая → ID верха, фасад–правая → ID фасада, треугольник → ID правой грани; для полос это полигон с меньшим номером, правило для треугольника неясно (в справке «случайный выбор соседа»).
- **Amount больше длины ребра:** окно значение не ограничивает, но геометрия дальше 20 не меняется (дамп при Amount 25 совпал с дампом при 20): смещение упирается в длину смежного ребра. Amount 11 на всех 12 рёбрах куба 20 не ограничено половиной ребра: верхняя грань стала квадратом с вершинами (±1, ±1, 20), порядок вершин отражён через центр, полосы скручены и самопересекаются; защиты от этого нет.
- **Smooth:** при выключенном Smooth группы и ID не меняются у исходных полигонов (2, 4, 8, 16, 32, 64 у куба), новые наследуют от соседей. При включённом Smooth группы пересчитываются для всего объекта по порогу угла (SM\_on: низ 1, верх 1, перед 2, правая 4, зад 2, левая 4; полоса со стороны верха — 1, со стороны фасада — 2; то есть полоса сглаживается с «своим» соседом, между половинами угла 45° — разрыв). Раскладка групп совпала со схемой автосглаживания по углу в Max; алгоритм нумерации групп и значения Smooth Type и Threshold не записаны (уточнить). Важно: в дампах I7, I11, J1–J5 этот флаг был включён (группы куба 1, 1, 2, 4, 2, 4), поэтому правило наследования групп подтверждено по чистым дампам I1, I2, I5, I8, I9, SM\_off.
- **Дальнейшие неизмеренные:** профиль и центр при depth в (0,5; 1) (нужны D075 и J2 с depth 0,75); различия Quad / Radial / Patch / Tri при S > 1 на углах; Invert Open; выбор ID для Tri на угловом треугольнике; Chamfer для Border и Vertex.

### Результаты Теста 8в (Chamfer, Max 2024)

- **Профиль при depth в (0,5; 1) подтверждён.** Одиночное ребро, S = 2, Amount 2: при depth 0,75 точки профиля (y, z) = (−8, 20), (−8,9375, 19,9375), (−9,75, 19,75), (−9,9375, 18,9375), (−10, 18); при 0,9: (−8,975, 19,975), (−9,9, 19,9), (−9,975, 18,975). Это точное совпадение с смесью (1 − λ)·Bezier(Q = C) + λ·ломаная A→C→B, λ = 2·depth − 1.
- **Центр угла и все вершины при depth 0,75** (угол из трёх рёбер, S = 1): центр (9,625, −9,625, 19,625), концы гребней (8, −9,75, 19,75), (9,75, −8, 19,75), (9,75, −9,75, 18). Это точно lerp(конфигурация при depth 0,5; конфигурация при depth 1; λ = 2·depth − 1). Обобщённое правило (подтверждено на профиле для −0,5, 0, 0,25, 0,5, 0,75, 0,9, 1 и на центре угла для 0, 0,5, 0,75, 1): положение каждой вершины кусочно-линейно зависит от depth: на \[−0,5; 0,5\] линейная интерполяция/экстраполяция между конфигурацией depth 0 (плоско) и depth 0,5 (управляющая точка = точка ребра), на \[0,5; 1\] — интерполяция между конфигурациями 0,5 и 1 (исходная форма). Для центра угла при depth ≤ 0,5 значения измерены только в 0 и 0,5, линейность между ними — гипотеза.
- **Поля окна Chamfer для рёбер** (слова пользователя): Chamfer Type, Amount, Segments, Open; у Quad вместо depth поле Tension со значением по умолчанию 1,0; у Tri это поле недоступно; Smooth есть только в режиме Edge: Smooth Type (Smooth Entire Object — по умолчанию, Smooth Chamfer Only), Threshold от 0 до 180, по умолчанию 30. Open и Invert Open взаимно исключающие: включить оба нельзя.
- **Quad** при Tension 1,0, S = 3, Amount 2: профиль плоский (точки на прямой AB с шагом 1/6), центр угла (8,667, −8,667, 18,667), то есть то же, что Uniform при depth 0; топология та же, что у Uniform (66 вершин, 51 полигон). Соответствие Tension ↔ depth для других значений не измерено (по справке Tension 0 = положение исходных полигонов).
- **Radial и Patch** при S = 3 на угле из трёх рёбер дают точно то же, что Uniform (вершины и полигоны совпали). Различия этих типов смотреть на углах с большим числом рёбер и непрямыми углами (не измерено).
- **Tri, S = 3, угол из трёх рёбер:** полосы по S = 3 полигона на ребро (точки профиля при t = k/3, без гребня), угол — треугольная сетка из S² = 9 полигонов (3 треугольника в вершинах и 6 четырёхугольников), всего 24 полигона и 29 вершин; группа сглаживания всех новых полигонов 0.
- **ID новых полигонов у Tri.** Полоса на ребре берёт ID того из двух смежных полигонов, у которого меньший номер (9 из 9 случаев в трёх углах: верх–перед–право, верх–перед–лево, низ–перед–право). Угловая заливка берёт ID одного из трёх полигонов (номера полигонов {2,3,4} → 4, {2,3,6} → 3, {1,3,4} → 1): правило не сводится к минимуму/максимуму, вероятно зависит от внутреннего порядка рёбер. Для клона достаточно детерминированного правила (например, полигон с минимальным номером) — в Max это тоже «случайный выбор».
- **Border (граница открытой сетки):** Chamfer ничего не меняет (Box без верхнего полигона: 8 вершин, 5 полигонов до и после, S = 1 и 2) — то же, что у краевого ребра.
- **Chamfer вершины** (Amount 2, вершина C = (10, −10, 20) трёхрёберная): поля Segments и Open в режиме Vertex недоступны (слова пользователя), Smooth тоже. Результат — 21 вершина (исходная вершина 6 остаётся изолированной) и 15 полигонов: 6 исходных плюс 9 новых четырёхугольников. Структура: точки на трёх рёбрах на расстоянии a (9 = (10, −10, 18), 10 = (10, −8, 20), 11 = (8, −10, 20)); на каждой из трёх исходных граней угол срезан дугой круга радиуса a с центром в смещённом угле грани (на верхней грани центр (8, −8, 20), середина дуги (9,4142, −9,4142, 20), точки дуги соединяют 11 и 10), аналогично на двух других; центр крышки (9,6667, −9,6667, 19,6667) = (центроид точек 9, 10, 11 + C) / 2; каждый из трёх секторов — треугольник из двух точек на рёбрах и центра, разбитый на 3 четырёхугольника (внутренняя точка и три середины сторон: дуга, две промежуточные точки к центру). Точные положения внутренних точек: (9,496, −9,496, 19,9318) в верхнем секторе, (9,9167, −9,9167, 18,9167), (9,9167, −8,9167, 19,9167), (8,9167, −9,9167, 19,9167) — формула не выведена. ID и группа каждого сектора — как у своей исходной грани. Две соседние вершины с промежутком 20 (VC\_two) срезаются независимо: 34 вершины, 24 полигона (18 новых).
- **Дампы, которым нельзя доверять:** J2\_open (в дампе срезано только одно ребро, два других не выделены — нужно повторить с тремя рёбрами) и I\_invopen (в дампе удалённые полигоны выглядят как undefined, остаётся один полигон, режим не воспроизводим точно). Наблюдение пользователя (не подтверждено дампами): Open удаляет полигоны, созданные фаской; Invert Open сохраняет фаску и удаляет остальную модель. Open на угле из трёх рёбер не замерен.

```rust
fn chamfer_profile(a: Vec3, b: Vec3, c: Vec3, depth: f32, n: usize) -> Vec<Vec3> {
    let m = (a + b) * 0.5;
    let pt = |k: usize, q: Vec3| {
        let t = k as f32 / n as f32;
        a * (1.0 - t).powi(2) + q * (2.0 * t * (1.0 - t)) + b * (t * t)
    };
    (0..=n).map(|k| {
        if depth <= 0.5 {
            pt(k, m + (c - m) * (2.0 * depth))          // линейно по depth, диапазон − 0.5..0.5
        } else {
            let lam = 2.0 * depth - 1.0;                // 0.5..1
            let t = k as f32 / n as f32;
            let poly = if t <= 0.5 { a + (c - a) * (2.0 * t) } else { c + (b - c) * (2.0 * t - 1.0) };
            pt(k, c) * (1.0 - lam) + poly * lam
        }
    }).collect()
}
```

### Результаты замеров: Connect рёбер (Max 2024, Тест 9)

Условия: сцена L — Plane 20×20 с сегментами 4×4, кольцо из 5 рёбер колонки x ∈ \[−5; 0\]; сцена M — кольцо из 3 рёбер разной длины (10, 14, 20); сцена N — один полигон 20×20.

- **Топология.** Старые вершины не двигаются; на каждом ребре кольца добавляется S новых вершин, и каждый полигон кольца делится на S + 1 кусков (L2: 16 + 4·3 = 28 полигонов, 40 вершин; L1: 20 полигонов, 30 вершин). Все куски наследуют Material ID и группу сглаживания разрезаемого полигона (проверено на ID и группах 1–4). Полигон сохраняет свой номер на одном куске, остальные дописываются в конец: при S = 1 номер остаётся у куска со стороны начальной вершины ребра, при S = 3 — у второго куска от начала (гипотеза: кусок с индексом S/2 при счёте от начала); дописанные куски идут по убыванию индекса (S = 3: 3, 2, 0). Нумерацию новых вершин воспроизводить не нужно: на соседних рёбрах она идёт в противоположных направлениях.
- **Положение новых вершин — дробь вдоль ребра, одинаковая для всех рёбер кольца** (в M для рёбер длиной 10, 14 и 20 одна и та же дробь). Для S вершин i = 1..S: базовая дробь i / (S + 1) (S = 1: 0,5; S = 3: 0,25, 0,5, 0,75). Pinch p масштабирует разброс вокруг середины ребра: t = 0,5 + (i/(S+1) − 0,5)·(1 + p/100); p = 50 → 0,125, 0,5, 0,875; p = −50 → 0,375, 0,5, 0,625; p = 100 → 0, 0,5, 1 (крайние линии на концах ребра); p = −100 → все линии в середине. Slide s сдвигает всю группу на −(s/100)/(S + 1) в дробях (s = 100 сдвигает на один шаг; при S = 1: 50 → 0,25, при S = 3: 50 → −0,125). Сначала Pinch, затем Slide (L11: S = 3, p = 50, s = 50 → дроби 0, 0,375, 0,75). Положительный Slide двигает группу к начальной вершине ребра; в замерах это была вершина с меньшим номером (все рёбра кольца лежали в одном направлении), поэтому правило направления для кольца, где порядок вершин чередуется, не проверено.
- **Вырождение:** если дробь равна 0 или 1 (L5, L9, L11) или все линии совпадают (L6, Pinch −100), новые вершины совпадают с существующими или друг с другом, не свариваются, а полигоны получаются нулевой ширины. Окно приняло Pinch ±100 и Slide 100; диапазоны полей и значения по умолчанию пользователь не прислал.
- **Рёбра одного полигона (сцена N, S = 1):** две выбранные стороны (в том числе противоположные) соединяются одним отрезком между серединами: смежные (N1) — отрезается угловой треугольник, противоположные (N4) — полигон делится на два четырёхугольника. Три выбранные стороны (N2) — три отрезка между серединами (по кругу), получаются 2 угловых треугольника, центральный треугольник и остаток (4 полигона); четыре стороны (N3) — четыре отрезка, ромб в центре и 4 угловых треугольника (5 полигонов). Правило: в полигоне с k ≥ 3 выбранными сторонами проводится k отрезков между серединами соседних (по кругу) выбранных сторон, при k = 2 — один отрезок. Новые вершины на плоскости получают UV по линейной интерполяции вдоль ребра ((0,5; 0), (1; 0,5) и т. д.).

```rust
fn connect_params(s: usize, pinch: f32, slide: f32) -> Vec<f32> {
    // дроби вдоль ребра, считая от начальной вершины
    (1..=s).map(|i| {
        let base = i as f32 / (s as f32 + 1.0);
        0.5 + (base - 0.5) * (1.0 + pinch / 100.0) - (slide / 100.0) / (s as f32 + 1.0)
    }).collect()
}
```

Не измерено: диапазоны полей окна (вероятно ±100), Slide −100, значения за пределами диапазона, направление Slide на кольце с чередующимся порядком вершин, кольцо через n-угольники (не 4), Connect на кольце, замкнутом вокруг объекта, Create Shapes из рёбер.

Источник: [Edit Poly (Polygon/Element), справка 2024](https://help.autodesk.com/cloudhelp/2024/ENU/3DSMax-Modifiers/files/GUID-8042EA4F-E601-4340-B2E7-518F7F9F2A77.htm).

## Операции над рёбрами

Для рёбер справка даёт самые точные формулировки, в том числе правила для Chamfer, Weld и Connect; их можно переносить в клон почти дословно, а недостающее добирать замерами.

| Операция | Параметры | Что делает с сеткой | Статус |
| --- | --- | --- | --- |
| Insert Vertex | — | Кликом добавляет вершину на видимое ребро; работает, пока команда активна | Справка |
| Remove (Backspace) | Ctrl для Clean Remove | Удаляет выбранные рёбра и объединяет полигоны, которые их использовали. Удаление одного ребра похоже на его скрытие: сетка меняется, только когда удалены все рёбра вершины или все, кроме одного, и тогда вершина удаляется, а поверхность триангулируется заново. Clean Remove удаляет и сопутствующие вершины, оставшиеся полигоны остаются плоскими. Ребро с одним и тем же полигоном по обе стороны обычно удалить нельзя; форма может измениться и появиться неплоские полигоны | Справка |
| Delete | — | Удаляет выбранные рёбра вместе с прилегающими полигонами и может оставить дыры | Справка |
| Split | — | Разделяет сетку вдоль выбранных рёбер; одиночное ребро внутри сетки ничего не меняет, потому что концевые вершины должны допускать разделение. Работает для ребра, упирающегося в границу, и для двух смежных рёбер в середине сетки, так как общую вершину можно разделить | Справка |
| Extrude | Extrusion Height, Base Width | Двигает ребро вдоль нормали и создаёт боковые полигоны: три стороны, если ребро было на границе, и четыре, если оно общее для двух полигонов. При росте высоты основание растёт до вершин, соседних с концами ребра. Несколько выбранных рёбер выдавливаются одинаково | Справка |
| Weld | Weld Threshold | Склеивает выбранные рёбра в пределах порога. Только рёбра границы, то есть с одним полигоном; операция, дающая недопустимую геометрию (ребро более чем у двух полигонов), запрещена, например нельзя склеить противоположные рёбра границы у коробки без одной стороны | Справка |
| Target Weld | — | Клик по ребру и затем по целевому ребру: первое переносится в положение второго и склеивается с ним; те же ограничения, что и у Weld | Справка |
| Chamfer | Chamfer Amount, Segments, Open | «Срезает» выбранные рёбра, создавая не менее двух новых рёбер на каждое и полигоны между ними. Новые рёбра отстоят от исходного ровно на Chamfer Amount. Segments больше 1 превращает срез в скругление (fillet) и применяется только к рёбрам и границам; Open вместо полигонов оставляет отверстие. Новым полигонам достаётся Material ID одного из соседних полигонов (выбор случайный) и группа сглаживания, равная пересечению групп всех соседей. Все выбранные рёбра срезаются одинаково | Справка; Segments по справке MAXScript |
| Bridge | Segments, Taper, Bias, Smooth, Twist | Строит полигоны-мост между парами рёбер границы; рёбра с полигоном по обе стороны не подходят. Новые полигоны выделяются автоматически; мост всегда прямой | Справка; список параметров по знанию |
| Connect | Segments, Pinch, Slide | Создаёт новые рёбра между парами выбранных рёбер одного полигона; новые рёбра не пересекаются, поэтому при выборе всех четырёх рёбер квада соединяются только соседние пары и получается ромб. Окно настроек создаёт равномерно расположенные рёбра в заданном числе | Справка; Pinch и Slide по знанию |
| Create Shape From Selection | Имя, тип Smooth или Linear | Делает сплайн, вершины которого совпадают с вершинами выбранных рёбер; пивот шейпа в центре объекта. Smooth даёт гладкие вершины, Linear — угловые. Разрывное или ветвящееся выделение даёт несколько сплайнов; на развилке Y распределение рёбер по сплайнам произвольное. В Editable Poly появляется диалог, в Edit Poly шейп создаётся сразу с текущими настройками | Справка |
| Edge Properties | Weight, Crease, Depth, Hard, Smooth | Weight и Crease управляют сглаживанием (NURMS, MeshSmooth, OpenSubdiv); Crease от 0 до 1, на 1 ребро становится жёстким. Hard задаёт группы сглаживания так, что смежные полигоны не имеют общих групп; Smooth, наоборот, даёт им общие группы; Display Hard Edges подсвечивает жёсткие рёбра | Справка |

Граничные случаи для замеров: Remove у вершины с тремя рёбрами, Chamfer с Segments больше 1 на скруглении между неплоскими полигонами, Chamfer на ребре границы, Connect при Pinch и Slide с крайними значениями, Weld на цепочке из более чем двух рёбер.

Источник: [Editable Poly (Edge), справка 2021](https://help.autodesk.com/cloudhelp/2021/ENU/3DSMax-Modeling/files/GUID-2C16FF31-BF20-450F-8163-3362A7037603.htm); значение Segments по умолчанию (1) взято из [справки MAXScript Edit\_Poly](https://help.autodesk.com/cloudhelp/2017/ENU/MAXScript-Help/files/GUID-9CA2E6DA-08C2-4279-87C9-B64351C0147E.htm).

## Вершины и границы

Операции над вершинами и границами решают три задачи: убрать или склеить элементы, соединить разрозненные части и закрыть дыры.

| Уровень | Операция | Поведение | Статус |
| --- | --- | --- | --- |
| Vertex | Remove (Backspace) | Удаляет выбранные вершины и объединяет полигоны, которые их использовали; форма может измениться, полигоны стать неплоскими | Справка |
| Vertex | Delete | Удаляет вершины вместе с прилегающими полигонами и может оставить дыры | Справка |
| Vertex | Break | Отделяет полигоны от общей вершины, давая каждому свою вершину | Знание, проверить |
| Vertex | Extrude | Двигает вершину вдоль нормали и достраивает боковые полигоны; параметры высоты и ширины основания | Справка о caddy; детали проверить |
| Vertex | Weld | Склеивает смежные выбранные вершины в пределах Weld Threshold; все рёбра подключаются к получившейся вершине. Порог сохраняется до смены или до конца сеанса; окно настроек показывает число подобъектов, которые будут склеены | Справка |
| Vertex | Target Weld | Клик по вершине и затем по соседней целевой; работает только для пары вершин, соединённых одним ребром | Справка |
| Vertex | Chamfer | Chamfer Amount и Open; Segments для вершин не применяется. Заменяет вершину полигоном, Open оставляет отверстие | Справка |
| Vertex | Connect | Соединяет выбранные вершины рёбрами внутри общего полигона; новые рёбра не пересекаются, поэтому из четырёх вершин квада соединятся только две, а для полного соединения служит Cut | Справка |
| Vertex | Remove Isolated Vertices | Удаляет вершины, не входящие ни в один полигон | Справка |
| Vertex | Remove Unused Map Verts | Удаляет неиспользуемые вершины карты, которые видны в Unwrap UVW, но не годятся для маппинга | Справка |
| Vertex | Vertex Properties (только Editable Poly) | Weight для подразделения, цвет, подсветка и прозрачность вершинных цветов, выбор вершин по цвету | Справка |
| Border | Cap | Закрывает весь контур границы одним полигоном; выбор любого открытого ребра выделяет весь замкнутый контур | Справка |
| Border | Bridge | Пары границ соединяются полигонами. Если выбрано чётное число границ, мосты строятся сразу, иначе включается режим: клик по ребру одной границы и по ребру другой. Мост прямой, новые полигоны выделяются | Справка |
| Border | Connect | Создаёт рёбра между парами выбранных рёбер границы, соединяя их от середин | Справка |
| Border | Extrude, Chamfer | Все выбранные границы обрабатываются одинаково; Chamfer имеет опцию Open | Справка |
| Border | Delete | Удаляет границу вместе со всеми прилегающими полигонами | Справка |

Граничные случаи для замеров: Weld цепочки вершин с последовательными расстояниями меньше порога, Target Weld через ребро с разными Material ID и группами сглаживания по сторонам, Cap границы из нескольких сотен рёбер и неплоской границы, Bridge двух границ с разным числом рёбер.

Источники: [Editable Poly (Vertex)](https://help.autodesk.com/cloudhelp/2015/ENU/3DSMax/files/GUID-3CF175A9-FECA-4618-82FB-59185FF92E48.htm), [Edit Poly (Border)](https://help.autodesk.com/cloudhelp/2017/ENU/3DSMax/files/GUID-42F6BF50-3B39-42D6-A159-F9A9AD57B057.htm), [Editable Poly (Border)](https://help.autodesk.com/cloudhelp/2017/ENU/3DSMax/files/GUID-797F5874-7B9C-4633-BE0B-E9CAC3BEE1E6.htm).

## Edit Geometry

Свиток Edit Geometry содержит глобальные операции, которые работают на уровне объекта и почти на всех уровнях подобъектов; различия между уровнями указаны в справке и перенесены в таблицу.

| Операция | Поведение | Статус |
| --- | --- | --- |
| Create | Объект, Polygon и Element: три и более клика задают новый полигон, правая кнопка завершает; Backspace удаляет последнюю вершину; лучше кликать против часовой стрелки, иначе полигон смотрит от камеры. Vertex: добавляет изолированные вершины на плоскость построения или на грани при привязке. Edge и Border: ребро между двумя несмежными вершинами одного полигона, которое делит его, например квад на два треугольника | Справка |
| Collapse | Склеивает вершины связных выбранных подобъектов в одну вершину в центре выделения; уровни Vertex, Edge, Border, Polygon | Справка; определение «центра» проверить |
| Attach, Attach List | Присоединяет к объекту другие объекты любых типов, не-меши конвертируются в Editable Poly; команда остаётся активной. Материалы: если у одного объекта материала нет, он наследует чужой; если есть у обоих, строится Multi/Sub-Object материал с диалогом из трёх способов объединения материалов и ID | Справка |
| Detach | Выносит выбранные подобъекты с полигонами в новый объект или элемент; в Editable Poly открывается диалог Detach, в Edit Poly используются сохранённые настройки | Справка; параметры диалога проверить |
| Slice Plane, Slice, Reset Plane | Slice Plane создаёт гизмо плоскости, Slice режет по ней и создаёт новые рёбра, Reset Plane возвращает плоскость. Срез работает как режим Operate On Polygons модификатора Slice. На уровнях Polygon и Element режутся только выбранные полигоны, чтобы разрезать весь объект, нужен другой уровень | Справка |
| Split (в группе Cut и Slice) | При включённом Split операции QuickSlice и Cut создают двойные наборы вершин по линии разреза, поэтому новые полигоны можно удалить или анимировать как отдельные элементы | Справка |
| QuickSlice | Две точки в любом вьюпорте задают линию разреза, разрез строится при движении; на уровне объекта режется всё, на Polygon и Element только выбранные полигоны | Справка |
| Cut | Рисует рёбра от полигона к полигону или внутри них; курсор показывает, к чему идёт разрез: вершина, ребро или полигон. Доступен на уровне объекта и всех подобъектов. Новый алгоритм добавляет минимум видимых рёбер: прямоугольник через четыре полигона не даёт соединяющих видимых рёбер, а внутри одного полигона даёт одно вместо семи | Справка |
| MSmooth | Мгновенно применяет сглаживание вроде MeshSmooth с NURMS к выбранной области управляющей сетки | Справка |
| Tessellate | Подразделяет полигоны по настройкам; два метода — Edge и Face | Справка |
| Make Planar | Делает выбранные подобъекты копланарными; нормаль плоскости — средняя нормаль выделения. Кнопки X, Y, Z выравнивают по плоскости локальных осей, перпендикулярной кнопке: X даёт плоскость YZ. На уровне объекта действует на все вершины | Справка |
| View Align | Выравнивает вершины по плоскости активного вьюпорта; в перспективе это плоскость, параллельная плоскости камеры и перпендикулярная ближайшему направлению взгляда | Справка |
| Grid Align | Выравнивает вершины по текущей плоскости построения: по вьюпорту при Home Grid или по активному объекту Grid | Справка |
| Relax | Сдвигает каждую вершину к среднему положению её соседей; работает как модификатор Relax, на уровне объекта для всей сетки, иначе для выделения | Справка |
| Hide Selected, Hide Unselected, Unhide All | Скрывают и показывают подобъекты; только Vertex, Polygon, Element | Справка |
| Named Selections: Copy, Paste | Переносят именованные выделения между объектами по номерам подобъектов | Справка |
| Delete Isolated Vertices | Включено по умолчанию: при удалении смежных подобъектов удаляет вершины, оставшиеся без полигонов; выключено — вершины остаются | Справка |
| Full Interactivity (только Editable Poly) | Включено по умолчанию: вьюпорт обновляется в реальном времени при работе с QuickSlice, Cut и числовыми настройками; выключено — виден только резиновый отрезок до клика | Справка |

Что осталось неизвестным и уходит в замеры: положение «центра» у Collapse, параметры диалога Detach (имя, как элемент, как клон) и их влияние на Material ID, три режима Attach Options, формулы Tessellate (Edge и Face, Tension) и Relax (Amount, Iterations, Keep Boundary Points Fixed, Save Outer Corners).

Источники: [Edit Geometry Rollout (Polymesh and Edit Poly)](https://download.autodesk.com/us/3DSmax/2012help/files/GUID-8DA624B4-32AB-473A-B5B4-77B8934DAE1-415.htm), [Editable Poly (Edge)](https://help.autodesk.com/cloudhelp/2021/ENU/3DSMax-Modeling/files/GUID-2C16FF31-BF20-450F-8163-3362A7037603.htm).

## Material ID, группы сглаживания и UV

Справка подробно описывает инструменты назначения Material ID и групп сглаживания, но почти не говорит, что получают новые полигоны после операций; это самая большая зона замеров.

Инструменты назначения (по справке):

- Material ID: Set ID задаёт номер выбранным полигонам, доступно 65 535 ID; Select ID и список по имени подматериала выбирают полигоны; имена подматериалов задаются отдельно в Multi/Sub-Object и по умолчанию не создаются; Clear Selection (включено по умолчанию) сбрасывает прежнее выделение перед новым.
- Группы сглаживания: номера групп назначаются кликом по кнопке, Select By SG выбирает полигоны группы, Clear All снимает группы с выбранных.
- Auto Smooth: два соседних полигона попадают в одну группу, если угол между их нормалями меньше порога Threshold.
- Быстрые команды на ленте: Hard убирает все полигоны модели из групп (грани видны), Smooth включает Auto Smooth 180, Smooth 30 включает Auto Smooth 30; у каждой есть вариант для выбранных полигонов на уровнях Polygon и Element.
- Рёбра: Hard задаёт группы так, что смежные полигоны не делят группу, Smooth делает их общими.

Уже известные правила для новых полигонов (справка):

- Chamfer рёбер: Material ID берётся у одного из соседних полигонов, выбор случайный; группа сглаживания — пересечение групп всех соседей.
- Attach: материалы объединяются в Multi/Sub-Object, способ переназначения ID выбирается в диалоге Attach Options.
- Preserve UVs защищает выбранные каналы карт от изменения при правке подобъектов.

| Операция | Что нужно замерить для Material ID | Для групп сглаживания | Для UV и вершинных цветов |
| --- | --- | --- | --- |
| Extrude, Bevel, Inset | ID боковых полигонов и сдвинутого основания | Группы боковых полигонов | UV боковых полигонов |
| Hinge, Extrude Along Spline | ID боковых полигонов | Группы боковых полигонов | UV боковых полигонов |
| Bridge (все уровни) | От какого полигона берётся ID моста | Группы моста | UV моста |
| Connect, Cut, Slice, QuickSlice, Tessellate | Равен ли ID новых полигонов родительскому | Наследуются ли группы | Интерполируются ли UV |
| Weld, Target Weld, Collapse | Какой ID получает объединённый полигон | Что с группами | Какие UV остаются и что со швами |
| Remove, Cap, Create | ID объединённого или нового полигона | Группы | UV нового полигона |
| Detach, Attach | Сохранение ID и порядок после объединения | Сохранение групп | Сохранение каналов |
| Chamfer (проверка справки) | Повторяемость случайного выбора соседа | Пересечение групп при пустом пересечении | UV фаски |

Предварительное правило для клона (вывод, проверяется замерами): раз каналы карт имеют свою топологию, каждая топологическая операция должна обновлять и грани карт; для первой версии разумно наследовать Material ID, группу сглаживания и UV от родительского полигона и уточнять по замерам.

Источники: [Edit Poly (Polygon/Element), справка 2024](https://help.autodesk.com/cloudhelp/2024/ENU/3DSMax-Modifiers/files/GUID-8042EA4F-E601-4340-B2E7-518F7F9F2A77.htm), [Additional Panels](https://help.autodesk.com/cloudhelp/2026/ENU/3DSMax-Modeling/files/GUID-08211584-83C4-4E9E-B6D0-F1C6769C5C4F.htm), [Editable Poly (Edge)](https://help.autodesk.com/cloudhelp/2021/ENU/3DSMax-Modeling/files/GUID-2C16FF31-BF20-450F-8163-3362A7037603.htm).

## Edit Poly и показ результата стека

Edit Poly повторяет почти все операции Editable Poly, но работает как модификатор в стеке, поэтому сохраняет историю и позволяет анимировать операции; цена — часть функций недоступна.

| Тема | Editable Poly | Edit Poly (модификатор) |
| --- | --- | --- |
| Где живёт | Базовый объект; конвертация убирает все параметры создания | Строка в стеке над любым объектом, объект остаётся параметрическим |
| Недоступно | — | Информация о вершинных цветах, свиток Subdivision Surface, настройки Weight и Crease, свиток Subdivision Displacement |
| Режимы | Одна модель работы | Model для моделирования и Animate для анимации эффектов моделирования; Max запоминает режим отдельно для каждого объекта, и он общий для всех уровней подобъектов |
| Выделение из стека | — | Use Stack Selection берёт выделение, пришедшее по стеку, и запрещает ручные правки выделения |
| Create Shape From Selection | Диалог с именем и типом Smooth или Linear | Шейп создаётся сразу по текущим настройкам |
| Detach | Открывается диалог Detach | Берутся сохранённые Detach Settings |
| Full Interactivity | Есть | Нет |

В режиме Animate параметры операций анимируются: например, Taper и Twist у Extrude Along Spline. Для каждой операции справка отмечает, анимируется ли она:

| Пометка | Операции |
| --- | --- |
| Yes (параметры анимируются) | Extrude, Bevel, Outline, Inset, Hinge From Edge, Extrude Along Spline, Chamfer, Bridge, Connect (Edge), Relax, Set Material ID, Set Smoothing Group |
| Proc (процедурная операция) | Remove, Break, Cap, Retriangulate, Flip, Auto Smooth, Weld (можно анимировать Weld Threshold) |
| No | Target Weld, Create Shape, Edit Triangulation, Insert Vertex, Hide Selected, Hide Unselected, Unhide All, Select by Material ID, Select by Smoothing Group |

Расшифровки пометки Proc в найденном фрагменте справки нет; по контексту это операция, выполняемая процедурно без собственных анимируемых параметров. Проверить.

Показ результата и вспомогательные механики:

- Show End Result на уровне подобъектов показывает итоговый объект белой сеткой, исходное выделение подобъектов жёлтой, а исходную сетку Editable Poly оранжевой.
- Модификатор, добавленный над Editable Poly (например, Symmetry), по умолчанию не виден при возврате в строку Editable Poly; чтобы видеть его эффект, включают Show End Result.
- Удержание клавиши 6 временно переводит на уровень объекта: можно повернуть объект и, отпустив клавишу, сразу вернуться к перемещению полигонов.
- Subobject Pick: одна клавиша (назначается в Customize → Hotkey Editor, группа Editable Poly Subobject Pick) переключает уровень по тому, что находится под курсором: вершина, ребро или полигон.
- Горячие клавиши операций назначаются в Customize User Interface на вкладке Keyboard в группах Edit Poly и Editable Poly.

Источники: [Edit Poly Modifier](https://help.autodesk.com/cloudhelp/2016/ENU/3DSMax/files/GUID-1230619A-8CB3-4411-B07D-C133716F61F9.htm), [Edit Poly Modifier, справка 2012](https://download.autodesk.com/us/3DSmax/2012help/files/GUID-1230619A-8CB3-4411-B07D-C133716F61F-401.htm), [Editable Poly Surface](https://download.autodesk.com/us/3DSmax/2012help/files/GUID-D05DF785-F905-453E-BF64-DB4D59A9F20-601.htm), [Editable Poly Surface, 2021](https://help.autodesk.com/cloudhelp/2021/ENU/3DSMax-Modeling/files/GUID-D05DF785-F905-453E-BF64-DB4D59A9F200.htm).

## Протокол замеров в Max 2024

Справка не раскрывает формулы и наследование данных, поэтому недостающее восстанавливается экспериментом: каждая строка ниже — тестовая сцена, результат которой однозначно определяет правило.

### Как сделать выгрузку

Скрипт dump\_poly.ms сам пишет сетку в текстовый файл в папке Temp; тот же файл отправлен в чат.

1. Сохраните код ниже в файл dump\_poly.ms.
2. В Max выберите Scripting → Run Script и укажите файл; откройте Listener клавишей F11, в нём появится строка о загрузке.
3. Подготовьте сцену по строке таблицы, выделите один Editable Poly и выполните в Listener команду dumpPoly $ "label". Метка label — короткое имя латиницей без пробелов.
4. Путь к файлу печатается в Listener; файл называется poly\_dump\_label.txt и лежит в папке, на которую указывает %TEMP%.
5. Снимайте состояние «до» (метка с base) и «после» операции; между вариантами отменяйте операцию клавишами Ctrl+Z.
6. Пришлите файлы в чат, можно одним zip-архивом.

```
fn dumpPoly obj label =
(
    if obj == undefined or classof obj != Editable_Poly then
    (
        messageBox "Select ONE object of type Editable Poly." title:"dumpPoly"
        return undefined
    )

    local path = (getDir #temp) + "\\poly_dump_" + label + ".txt"
    local f = createFile path

    format "label=%\n" label to:f
    format "node_transform=%\n" obj.transform to:f

    local nv = polyop.getNumVerts obj
    format "VERTS %\n" nv to:f
    for v = 1 to nv do
    (
        format "%\t%\n" v (polyop.getVert obj v) to:f
    )

    local nf = polyop.getNumFaces obj
    format "FACES %\n" nf to:f
    for p = 1 to nf do
    (
        format "%\t%\tmat=%\tsg=%\n" p (polyop.getFaceVerts obj p) (polyop.getFaceMatID obj p) (polyop.getFaceSmoothGroup obj p) to:f
    )

    -- map channel 0 = vertex colors, 1 = default UV
    for ch = 0 to 1 do
    (
        if polyop.getMapSupport obj ch then
        (
            local nmv = polyop.getNumMapVerts obj ch
            format "MAP % VERTS %\n" ch nmv to:f
            for mv = 1 to nmv do
            (
                format "%\t%\n" mv (polyop.getMapVert obj ch mv) to:f
            )
            format "MAP % FACES\n" ch to:f
            for p = 1 to nf do
            (
                format "%\t%\n" p (polyop.getMapFace obj ch p) to:f
            )
        )
    )

    close f
    format "Saved: %\n" path
    path
)
```

### Тест 1: Soft Selection (строка 1 таблицы)

1. Create → Geometry → Standard Primitives → Plane. Сделайте активным вьюпорт Top (клик по его названию не нужен, достаточно правого клика по пустому месту вьюпорта) и создайте плоскость перетаскиванием именно в нём, чтобы она лежала горизонтально и её нормаль совпадала с осью Z. На вкладке Modify задайте Length 100, Width 100, Length Segs 100, Width Segs 100; в окне Move Transform Type-In (F12) в блоке Absolute задайте X, Y, Z равными 0. Проверка: в Top плоскость видна как квадрат, в Front и Left как линия; в выгрузке soft\_base у всех вершин Z равен нулю.
2. Правый клик по объекту → Convert To → Convert to Editable Poly.
3. Выполните dumpPoly $ "soft\_base".
4. Включите уровень Vertex (клавиша 1) и в виде Top выберите одну вершину в центре плоскости, в точке 0, 0, 0; внизу свитка Selection должно быть написано, что выбрана одна вершина.
5. В свитке Soft Selection включите Use Soft Selection, задайте Falloff 20, выключите Edge Distance и оставьте Affect Backfacing включённым.
6. Для пары Pinch 0 и Bubble 0: выберите систему координат World, нажмите F12, в окне Move Transform Type-In в блоке Offset введите Z равным 10 и нажмите Enter; выполните dumpPoly $ "soft\_p0\_b0"; отмените сдвиг клавишами Ctrl+Z.
7. Повторите шаг 6 для пар Pinch и Bubble: 0 и 1 (метка soft\_p0\_b1), 1 и 0 (soft\_p1\_b0), –1 и 0 (soft\_pm1\_b0), 0 и –1 (soft\_p0\_bm1).

### Тест 1, повтор: пары с ненулевыми Pinch и Bubble

В присланных выгрузках для пар 0 и 1, 1 и 0, –1 и 0, 0 и –1 вершины стоят там же, где в soft\_base, то есть сдвиг на 10 до выгрузки не применился или был отменён. Перед каждым dumpPoly проверьте во вьюпорте, что область действительно приподнята, а в окне Move Transform Type-In в блоке Absolute по Z у выбранной вершины стоит 10.

Первая серия замеров шла на плоскости, созданной вертикально (в XZ мира): сдвиг по Z шёл в самой плоскости, и поэтому такую серию нельзя считать чистым тестом. Вторая серия на горизонтальной плоскости подтвердила 0 и 0, а в выгрузках четырёх пар смещения снова не было; третья серия (с Absolute Z) дала рабочие выгрузки для –1 и 0 и 0 и –1. Чтобы не зависеть от Ctrl+Z, для каждой пары задавайте в Move Transform Type-In поле Absolute Z равным 10, снимайте dumpPoly, затем возвращайте Absolute Z в 0, и только после этого меняйте Pinch или Bubble.

Сверка с встроенной функцией: скрипт ниже вызывает affectRegionVal и пишет значения в файл; их надо сравнить с формулой из раздела Soft Selection.

```
local_path = (getDir #temp) + "\\affect_check.txt"
f = createFile local_path
for pb in #([0,0],[0,1],[1,0],[-1,0],[0,-1]) do
(
    format "pinch=% bubble=%\n" pb.x pb.y to:f
    for d in #(0,1,2,4,6,8,10,12,14,16,18,19,19.9,20) do
        format "d=%\tw=%\n" d (affectRegionVal d 20.0 pb.x pb.y) to:f
)
close f
format "Saved: %\n" local_path
```

### Тест 2: единицы и пространство Falloff, Edge Distance (строка 2 таблицы)

Во всех вариантах Pinch 0, Bubble 0, Falloff 20, выбрана одна центральная вершина, вершина двигается по World Absolute Z от 0 до 10 (без Ctrl+Z), после дампа Z возвращается в 0, параметры меняются только при Z, равном 0. Для этого теста нужен тот же горизонтальный Plane 100×100 с сегментами 100×100, конвертированный в Editable Poly, без Reset XForm и без модификаторов.

1. Масштаб объекта 200 процентов. Выйдите из уровня подобъектов (повторный клик по активному уровню в стеке), нажмите F12 и в окне Scale Transform Type-In задайте в блоке Absolute X, Y, Z равными 200. Войдите на уровень Vertex, выберите центральную вершину (в Selection написано, что выбрана одна), включите Use Soft Selection. В Move Transform Type-In в World задайте Absolute Z = 10, Enter, выполните dumpPoly $ "s2\_uniform", верните Absolute Z в 0.
2. Неравномерный масштаб. Выйдите на уровень объекта, в Scale Transform Type-In задайте X = 200, Y = 100, Z = 100; вернитесь на уровень Vertex (центральная вершина остаётся выбранной), Absolute Z = 10, Enter; dumpPoly $ "s2\_xonly"; Absolute Z в 0.
3. Верните масштаб объекта на 100, 100, 100.
4. Включите Edge Distance со значением 3 (Falloff остаётся 20): Absolute Z = 10, dumpPoly $ "ed3", Absolute Z = 0.
5. То же для Edge Distance 5 (метка ed5) и Edge Distance 30 (метка ed30).

По дампам я выясню, меряется ли Falloff в мировых или локальных единицах (круг или эллипс при неравномерном масштабе), и как Edge Distance меняет метрику (рёбра вместо прямой) и границу области.

### Тест 3: несколько выбранных вершин (строка 3 таблицы)

Верните масштаб объекта 100, 100, 100, выключите Edge Distance, оставьте Falloff 20, Pinch 0, Bubble 0.

1. В виде Top выберите вершины в точках (–15, 0, 0) и (15, 0, 0): выберите одну вершину, проверьте в F12 её Absolute X, Y, Z, затем добавьте вторую кликом с Ctrl. Выделено должно быть ровно две вершины.
2. Включите Use Soft Selection, в Move Transform Type-In в World задайте Absolute Z = 10 (для выделения из двух вершин это сдвиг центра на ту же величину, вершины двигаются на 10), Enter; dumpPoly $ "multi\_30"; Absolute Z в 0.
3. Выберите вершины (–5, 0, 0) и (5, 0, 0), сдвиньте на Absolute Z = 10; dumpPoly $ "multi\_10"; Absolute Z в 0.

В первом варианте середина отрезка между вершинами стоит на расстоянии 15 от каждой: вес даст ответ, берётся ли ближайшая, центр выделения или сумма. Во втором области влияния пересекаются, и видно, смешиваются ли веса максимумом или сложением.

### Тест 3, повтор: несколько вершин при выключенном Edge Distance

Сцена та же (Plane 100×100, сегменты 100×100, масштаб 100%). В Soft Selection Edge Distance выключен, Falloff 20, Pinch 0, Bubble 0. Дальше те же шаги, что в тесте 3: вершины (–15, 0, 0) и (15, 0, 0), Absolute Z = 10, dumpPoly $ "multi\_30\_off", Z в 0; затем (–5, 0, 0) и (5, 0, 0), Absolute Z = 10, dumpPoly $ "multi\_10\_off", Z в 0.

### Тест 4: Edge Distance на сетке с шагом 2

1. Удалите или скройте текущий Plane. В виде Top создайте новый Plane, перетащив его в этом виде; на вкладке Modify задайте Length 100, Width 100, Length Segs 50, Width Segs 50; в F12 в Absolute положение 0, 0, 0. Теперь шаг сетки равен 2, центральная вершина лежит в (0, 0, 0). Конвертируйте в Editable Poly.
2. Выберите центральную вершину (одну), включите Use Soft Selection, Falloff 20, Pinch 0, Bubble 0, Edge Distance включён со значением 3.
3. Absolute Z = 10, Enter, dumpPoly $ "g2\_ed3", Absolute Z в 0.
4. Edge Distance 30: Absolute Z = 10, dumpPoly $ "g2\_ed30", Absolute Z в 0.

Если путь считается суммой длин рёбер, вершина соседняя по ребру получит w(2) = 0.972; если числом рёбер, то w(1) = 0.99275. При значении 30 область ограничена Falloff 20, то есть 10 рёбер в первом случае.

### Тест 5: Extrude (строка 4 таблицы)

В выгрузках будут видны: позиции вершин, число и состав новых полигонов, их Material ID и группы сглаживания. Из них выясняется: средняя нормаль группы взвешена по площади или нет, как двигаются общие вершины в Local Normal, что делает By Polygon с соседними полигонами, наследуются ли ID и группы у боковых полигонов, что происходит при отрицательной высоте и остаётся ли основание.

**Сцена A (полигоны под прямым углом, разная площадь).** В виде Top создайте Box, перетащив его в этом виде; Length 20, Width 20, Height 40, все сегменты 1; положение 0, 0, 0; конвертируйте в Editable Poly. В Statistics (клавиша 7) Polys = 6. У примитива у каждой грани свой Material ID и своя группа сглаживания, ничего назначать не нужно.

1. dumpPoly $ "base\_a".
2. Уровень Polygon (клавиша 4). В Perspective выберите верхнюю грань и с Ctrl переднюю грань (ту, что смотрит в вид Front); выбрано ровно 2 полигона.
3. В свитке Edit Polygons нажмите кнопку Settings рядом с Extrude. В окне задайте Extrusion Type = Group, Height = 10, нажмите OK; dumpPoly $ "a\_group\_h10"; Ctrl+Z.
4. То же с Extrusion Type = Local Normal, Height 10 (метка a\_local\_h10) и By Polygon, Height 10 (метка a\_bypoly\_h10); после каждого Ctrl+Z.
5. Extrusion Type = Group, Height –10 (метка a\_group\_hm10); Ctrl+Z.

Проверьте после каждого Ctrl+Z: в Statistics снова 6 полигонов, выделение сохранилось.

**Сцена B (соседние копланарные полигоны).** Создайте другой Box: Length 20, Width 20, Height 20, Length Segs 2, Width Segs 2, Height Segs 1; положение 0, 0, 0; конвертируйте в Editable Poly (старый удалите или скройте). Polys = 16.

1. dumpPoly $ "base\_b".
2. Уровень Polygon, выберите два соседних (общее ребро) полигона на верхней грани (любые два из четырёх).
3. Settings у Extrude: Group, Height 10, OK, dumpPoly $ "b\_group\_h10", Ctrl+Z; затем Local Normal (b\_local\_h10) и By Polygon (b\_bypoly\_h10), каждый раз Height 10 и Ctrl+Z.

Всего девять файлов: base\_a, a\_group\_h10, a\_local\_h10, a\_bypoly\_h10, a\_group\_hm10, base\_b, b\_group\_h10, b\_local\_h10, b\_bypoly\_h10.

**Тест 5б: Local Normal на пирамиде (неперпендикулярные нормали).** Create → Geometry → Extended Primitives → Pyramid; в виде Top, Width 20, Depth 20, Height 20, все сегменты 1, положение 0, 0, 0; в Editable Poly; Polys = 5 (основание и четыре треугольника).

1. dumpPoly $ "base\_c".
2. Уровень Polygon, выберите две соседние боковые грани. Settings у Extrude: Local Normal, Height 10, OK, dumpPoly $ "c\_local2\_h10", Ctrl+Z.
3. Выберите все четыре боковые грани (без основания). Local Normal, Height 10, OK, dumpPoly $ "c\_local4\_h10", Ctrl+Z.

Три файла: base\_c, c\_local2\_h10, c\_local4\_h10. Первый покажет, как смещается вершина между двумя неперпендикулярными нормалями, второй — вершина-верхушка, общая для четырёх полигонов.

### Тест 6: Inset (строка 5 таблицы)

Во всех сценах плоскость создаётся в виде Top (перетаскиванием в этом виде), положение 0, 0, 0, затем Convert to Editable Poly; предыдущую сцену удаляйте или прячьте. Inset запускается кнопкой Settings рядом с Inset в свитке Edit Polygons (Inset Type: Group или By Polygon, Inset Amount), после дампа — Ctrl+Z. Выделяйте полигоны на уровне Polygon (клавиша 4).

**Сцена D (прямоугольник 20×10, прямые углы).** Plane, Length 10, Width 20, сегменты 1×1 (вершины в (±10, ±5)).

1. dumpPoly $ "base\_d". Выберите единственный полигон.
2. Inset: Group, Amount 1, OK; dumpPoly $ "d\_group\_a1"; Ctrl+Z.
3. Inset: Group, Amount 6 (больше половины короткой стороны), OK; dumpPoly $ "d\_group\_a6"; Ctrl+Z.

**Сцена E (выпуклый четырёхугольник с углами не 90°).** Plane 20×20, сегменты 1×1. На уровне Vertex выберите вершину (10, 10, 0) и в F12 в Absolute задайте X = 20 (Y остаётся 10). Углы четвертирования: ±90°, 116.6° и 63.4°.

1. dumpPoly $ "base\_e". Уровень Polygon, выберите полигон.
2. Inset: Group, Amount 1, OK; dumpPoly $ "e\_group\_a1"; Ctrl+Z.

**Сцена F (вогнутая группа, L-образная).** Plane 20×20, сегменты 2×2 (четыре полигона по 10×10). Для каждого полигона задайте Material ID в свитке Polygon: Material IDs (Set ID): полигон с центром (–5, 5) — ID 2, (5, 5) — ID 3, (–5, –5) — ID 4, (5, –5) — ID 1.

1. dumpPoly $ "base\_f". Выберите три полигона с ID 2, 3 и 4 (без (5, –5)); они образуют L-образную форму с вогнутым углом в вершине (0, 0).
2. Inset: Group, Amount 1, OK; dumpPoly $ "f\_group\_a1"; Ctrl+Z.
3. Inset: By Polygon, Amount 1, OK; dumpPoly $ "f\_bypoly\_a1"; Ctrl+Z.

Всего восемь файлов: base\_d, d\_group\_a1, d\_group\_a6, base\_e, e\_group\_a1, base\_f, f\_group\_a1, f\_bypoly\_a1. Из них будет видно: задаёт ли Amount расстояние по перпендикуляру к рёбру или смещение вершины по биссектрисе, как ведут себя острый, тупой и вогнутый углы, что происходит при Amount больше половины ширины, что делает By Polygon с внутренними рёбрами группы и какие Material ID и группы сглаживания получают новые полигоны.

### Тест 7: Outline и Bevel (строка 6 таблицы)

Сцены создаются заново. Плоскость и Box — в виде Top перетаскиванием в этом виде, положение 0, 0, 0, затем Convert to Editable Poly; предыдущую сцену удаляйте или прячьте. Кнопки Settings рядом с Outline и с Bevel в свитке Edit Polygons: у Outline поле Outline Amount, у Bevel — Bevel Type (Group, Local Normal, By Polygon), Height, Outline Amount. После каждого дампа — Ctrl+Z.

**Сцена G (группа 2×2 на плоскости).** Plane 20×20, Length Segs 4, Width Segs 4 (16 полигонов по 5×5, 25 вершин). На уровне Polygon выберите четыре центральных полигона (блок 2×2 вокруг точки 0, 0, 0): клик по одному и Ctrl+клик по трём остальным; выбрано ровно 4.

1. dumpPoly $ "base\_g".
2. Outline, Amount 1, OK; dumpPoly $ "g\_outline\_p1"; Ctrl+Z.
3. Outline, Amount –1, OK; dumpPoly $ "g\_outline\_m1"; Ctrl+Z.
4. Bevel: Group, Height 3, Outline Amount 1, OK; dumpPoly $ "g\_bevel\_group"; Ctrl+Z.
5. Bevel: Local Normal, Height 3, Outline Amount 1; dumpPoly $ "g\_bevel\_local"; Ctrl+Z.
6. Bevel: By Polygon, Height 3, Outline Amount 1; dumpPoly $ "g\_bevel\_bypoly"; Ctrl+Z.

**Сцена H (Box, один полигон в объёме).** Box 20×20×20, все сегменты 1; выберите верхнюю грань.

1. dumpPoly $ "base\_h".
2. Outline, Amount 2; dumpPoly $ "h\_outline\_p2"; Ctrl+Z. Затем Amount –2; dumpPoly $ "h\_outline\_m2"; Ctrl+Z.
3. Bevel (Group), Height 5, Outline Amount 2; dumpPoly $ "h\_bevel\_h5\_o2"; Ctrl+Z.
4. Bevel (Group), Height 5, Outline Amount –2; dumpPoly $ "h\_bevel\_h5\_om2"; Ctrl+Z.
5. Bevel (Group), Height 0, Outline Amount 2; dumpPoly $ "h\_bevel\_h0\_o2"; Ctrl+Z.

Всего 12 файлов: base\_g, g\_outline\_p1, g\_outline\_m1, g\_bevel\_group, g\_bevel\_local, g\_bevel\_bypoly, base\_h, h\_outline\_p2, h\_outline\_m2, h\_bevel\_h5\_o2, h\_bevel\_h5\_om2, h\_bevel\_h0\_o2.

### Тест 8 — Chamfer рёбер (строка 7 таблицы)

Цель: расстояние новых рёбер от исходного, число и порядок новых полигонов, Segments, Tension, Open, угловые вершины (2, 3 и 12 рёбер), ребро на границе, ID/SG/UV фаски, повторяемость «случайного» ID.

Общее: сцены создаются заново; после каждого варианта — `dumpPoly $ "метка"` и Ctrl+Z (отмена Chamfer; выделение ребра обычно остаётся, но проверяйте). Chamfer открывается кнопкой Settings рядом с Chamfer в Modify → Edit Edges; значения вводятся в окне (caddy), подтверждаются OK. Запишите, какие поля есть в окне (Chamfer Type, Amount, Segments, Tension, Smooth, Open и т. д.) и их значения по умолчанию.

**Подготовка сцены I.**

1. Create → Box 20×20×20, все сегменты 1, позиция (0, 0, 0). Convert To Editable Poly.
2. Polygon → верхний полигон → Set ID = 1; передний (виден в Front, y = −10) → Set ID = 2; правый (x = +10) → Set ID = 3. Остальные не менять.
3. Edge → выберите верхнее ребро передней грани (в Front — верхняя горизонтальная линия, от (−10, −10, 20) до (10, −10, 20)). Оно лежит между полигонами с ID 1 и 2.
4. Базовый дамп: `dumpPoly $ "I_base"`.

**Сцена I (одно ребро).** Метка, затем параметры:

- I1: Chamfer Type = Uniform (по умолчанию; в списке Quad, Tri, Uniform, Radial, Patch — это способы стыковки углов, справка 2024; Standard нет), Amount 2, Segments 1, Open выкл., Smooth выкл. (Smooth выключен во всех вариантах, кроме I11). Запишите значения по умолчанию всех полей, включая Depth, если оно есть.
- I2: Amount 2, Segments 3, Tension по умолчанию (запишите значение).
- I3: Amount 2, Segments 3, Tension 0.
- I4: Amount 2, Segments 3, Tension 0.5.
- I5: Amount 2, Segments 1, Open вкл.
- I6: Amount 2, Segments 3, Open вкл.
- I7: перебор типов Chamfer Type для одного ребра: Quad, Tri, Radial, Patch (Uniform уже в I2), Amount 2, Segments 3 (метки I7\_quad, I7\_tri, I7\_radial, I7\_patch). На одном ребре тип может ничего не менять — это тоже результат. Если у типа меняются или пропадают поля окна, запишите это (по справке Tension действует только на Quad и Uniform). I11: как I1, но Smooth включён; запишите Smooth Type и Smooth Threshold по умолчанию.
- I8: Amount 25 (больше длины рёбер), Segments 1. Запишите, что делает Max: ограничивает значение, выдаёт ошибку или даёт самопересечение.

Если Tension недоступен при каких-то значениях, запишите допустимый диапазон. Для I1 после дампа повторите ещё раз с Amount 5 (метка `I1_a5`).

**Проверка пересечения групп сглаживания (I9).** Верхний полигон: Clear All, затем включите группы 1 и 2. Передний: Clear All, затем 2 и 3. Выберите то же ребро, Chamfer Amount 2, Segments 1, дамп `I9`, Ctrl+Z. Ожидание по справке: у фаски группа 2.

**Повторяемость ID (I10).** В Listener выполните один раз:

```
fn reportNew obj n0 = (
  for f = n0+1 to polyop.getNumFaces obj do
    format "face % mat=% sg=%\n" f (polyop.getFaceMatID obj f) (polyop.getFaceSmoothGroup obj f)
)
```

Вернитесь к состоянию сцены I (ID верхней 1, передней 2, группы сглаживания по умолчанию — для этого после I9 сделайте Ctrl+Z до I\_base либо пересоздайте сцену). Затем десять раз: выделить ребро, Chamfer Amount 2, Segments 1, OK, в Listener `reportNew $ 6`, Ctrl+Z. Пришлите десять строк вывода (скопируйте текст из Listener в файл `I10.txt`).

**Сцена J (углы).** Новый Box 20×20×20, Editable Poly. Всё с Amount 2, если не указано иное.

- J1: два ребра, сходящиеся в углу (10, −10, 20): верхнее ребро передней грани и верхнее ребро правой грани. Segments 1.
- J2: три ребра в этой вершине (добавьте вертикальное ребро передней-правой грани). Segments 1.
- J3: те же три ребра, Segments 3.
- J4: все 12 рёбер (Ctrl+A в режиме Edge). Segments 1.
- J5: четыре верхних ребра (кольцо верхней грани), Segments 3.

Дамп после каждого, Ctrl+Z между ними.

Перебор типов на углах: для каждого из пяти типов (Uniform, Quad, Tri, Radial, Patch) сделайте J2 и J4 при Segments 1 (метки J2\_uniform, J4\_uniform, J2\_quad, J4\_quad, J2\_tri, J4\_tri, J2\_radial, J4\_radial, J2\_patch, J4\_patch); J1, J3 и J5 — с типом Uniform. Для Uniform и Quad J3 повторите ещё раз с Tension 0 (метки J3\_uniform\_t0, J3\_quad\_t0), для Tri, Radial, Patch сделайте J3 с Segments 3 (J3\_tri, J3\_radial, J3\_patch). Тип, скорее всего, влияет на топологию в вершинах пересечения рёбер; это проверяется замером.

**Сцена K (граница).** Create → Plane 20×20, Length Segs 2, Width Segs 2 (4 полигона, 9 вершин), позиция (0, 0, 0), в Top. Convert To Editable Poly.

- K1: краевое ребро — нижняя сторона, левая половина (от (−10, −10, 0) до (0, −10, 0)); Amount 2, Segments 1.
- K2: то же ребро, Segments 3.
- K3: внутреннее ребро, идущее от центральной вершины к границе (от (0, −10, 0) до (0, 0, 0)); Amount 2, Segments 1.

Отправьте дампы (zip с метками I\_base, I1…I9, I11, I1\_a5, I7\_\*, J1…J5, J2\_\*, J4\_\*, J3\_\*, K1…K3) и файл I10.txt. Для I8 и пунктов с ошибками — текстом, что показал Max.

### Тест 8б — Chamfer, дополнительные замеры

Всё на Uniform, если не указано иное. Smooth выключен везде, кроме последнего пункта. Каждый вариант: Chamfer Settings → значения → OK → dumpPoly → Ctrl+Z. Перед сериями создавайте свежий Box 20×20×20 (Editable Poly) с ID и группами по умолчанию.

1. Глубина на одном ребре (сцена I, верхнее ребро фасада, Amount 2, Segments 2): значения edge depth 0 (метка D0), 0,25 (D025), 1 (D1) и 2 (D2, если допустимо). Если поле принимает отрицательные значения — ещё −0,5 (Dm05). Запишите допустимый диапазон и как называется поле.
2. Центр угла (J2: три ребра в вершине (10, −10, 20), Segments 1, Amount 2): depth 0 (J2\_d0) и depth 1 (J2\_d1).
3. Типы на угле (J2, Segments 1, depth по умолчанию): Quad (J2\_quad), Tri (J2\_tri), Radial (J2\_radial), Patch (J2\_patch). Для Tri отдельно одиночное ребро с Segments 1 (I7\_tri\_s1).
4. Большой Amount: на все 12 рёбер (J4), Segments 1, Amount 11 (J4\_a11). Для сцены I с Amount 25 запишите, что показывает окно: сообщение, ограничение значения или ничего.
5. Smooth (чистая сцена, одно ребро, Segments 1, Amount 2): Smooth выключен (SM\_off), Smooth включён с Smooth Type и Threshold по умолчанию (SM\_on); запишите значения полей. Дамп должен показывать группы всех полигонов.

Пришлите zip с дампами и текстом по пунктам 1 и 4.

### Тест 8в — Chamfer, закрывающие замеры

Общее: Chamfer Type = Uniform, edge depth 0,5, Open, Invert Open и Smooth выключены, если не указано иное. Каждый вариант: выделить, Chamfer Settings, значения, OK, `dumpPoly $ "метка"`, Ctrl+Z. Сцена: свежий Box 20×20×20, Editable Poly (ID и группы по умолчанию). Рёбра: «ребро» — верхнее ребро передней грани, от (−10, −10, 20) до (10, −10, 20); «угол» — три ребра в вершине (10, −10, 20): это ребро, верхнее ребро правой грани и вертикальное ребро между передней и правой гранями.

1. Глубина между 0,5 и 1 на одном ребре, Amount 2, Segments 2: depth 0,75 (D075) и 0,9 (D09).
2. Центр угла: угол, Segments 1, Amount 2, depth 0,75 (J2\_d075).
3. Типы на угле при Segments 3 (Amount 2, depth по умолчанию): J2\_s3\_uniform, J2\_s3\_quad, J2\_s3\_radial, J2\_s3\_patch, J2\_s3\_tri.
4. ID у Tri на других углах (Segments 1, Amount 2, Tri): угол в вершине (−10, −10, 20) — верхнее ребро передней грани, верхнее ребро левой грани и вертикальное ребро между передней и левой гранями (Tri\_B); угол в вершине (10, −10, 0) — нижнее ребро передней грани, нижнее ребро правой грани и вертикальное ребро между ними (Tri\_C).
5. Open на угле: угол, Segments 1, Amount 2, Open включён (J2\_open). Invert Open на одном ребре: ребро, Segments 2, Amount 2, Open и Invert Open включены (I\_invopen).
6. Chamfer границы (Border): новый Box, удалите верхний полигон клавишей Delete, перейдите в режим Border, выделите образовавшуюся границу, Chamfer Amount 2, Segments 1 (BO\_s1); затем Segments 2 (BO\_s2).
7. Chamfer вершины: новый Box, режим Vertex, вершина (10, −10, 20), Chamfer Amount 2, Open выключен (VC) и включён (VC\_open). Затем две вершины (10, −10, 20) и (10, 10, 20) (VC\_two), Amount 2, Open выключен.
8. Smooth: запишите, как называются поля Smooth Type и Threshold в окне и их значения по умолчанию.

Пришлите zip с дампами и текст по пункту 8.

### Тест 9 — Connect рёбер (строка 8 таблицы)

Цель: положение новых рёбер по Segments, Pinch и Slide, диапазоны параметров, поведение на неравных рёбрах, смежные рёбра одного полигона, число и порядок новых вершин и полигонов, наследование ID, групп и UV.

Общее: каждый вариант — Connect Settings, значения, OK, `dumpPoly $ "метка"`, Ctrl+Z. Перед каждым вариантом проверяйте в окне все три поля (Segments, Pinch, Slide) — они запоминаются и не сбрасываются. Запишите допустимые диапазоны полей и значения по умолчанию.

**Сцена L (кольцо рёбер).** Create → Plane 20×20, Length Segs 4, Width Segs 4 (16 полигонов, 25 вершин), позиция (0, 0, 0), в Top. Convert To Editable Poly. В режиме Polygon задайте четырём полигонам колонки x от −5 до 0 снизу вверх (y от −10 до 10) Material ID 1, 2, 3, 4 и группы сглаживания 1, 2, 3, 4 (Clear All, потом одна группа). Далее режим Edge: выделите нижнее краевое ребро этой колонки (от (−5, −10, 0) до (0, −10, 0)) и нажмите Ring — выделится 5 параллельных рёбер (y = −10, −5, 0, 5, 10). Базовый дамп: `L_base`.

Варианты (Segments / Pinch / Slide): L1 — 1/0/0; L2 — 3/0/0; L3 — 3/50/0; L4 — 3/−50/0; L5 — 3/100/0; L6 — 3/−100/0; L7 — 3/0/50; L8 — 3/0/−50; L9 — 3/0/100; L10 — 1/0/50; L11 — 3/50/50.

**Сцена M (неравные рёбра).** Plane 20×20, Length Segs 2, Width Segs 2, Editable Poly. Перенесите вершину (10, 10, 0) в (20, 10, 0) и вершину (10, 0, 0) в (14, 0, 0) (Move с Absolute). Выделите кольцо рёбер из нижнего краевого ребра правой колонки (от (0, −10, 0) до (10, −10, 0)) + Ring (3 ребра разной длины: 10, 14, 20). Дампы: `M_base`; M1 — 1/0/0; M2 — 1/0/50; M3 — 3/50/0; M4 — 3/0/50.

**Сцена N (рёбра одного полигона).** Plane 20×20, по 1 сегменту, Editable Poly (один полигон). Segments 1, Pinch 0, Slide 0: N1 — два смежных ребра (нижнее и правое); N2 — три ребра (нижнее, правое, верхнее); N3 — все четыре ребра; N4 — только нижнее и верхнее (противоположные).

Пришлите zip с дампами и текст по диапазонам полей Connect.

### Тест 10 — Weld и Target Weld (строка 9 таблицы)

Цель: порог Weld (включает ли границу, строгий ли знак неравенства), положение вершины после склейки, поведение цепочки из трёх вершин, номера вершин и полигонов после, Target Weld (куда переезжает вершина, дальняя склейка, склейка смежных вершин).

Сцены строятся скриптом: каждая вершина на оси X — угол своего отдельного треугольника (треугольник i: вершины (x, 0, 0), (x, 10, 0), (x + 10, 10, 0); ID и группа сглаживания по номеру i). Вершины для склейки — первые вершины треугольников: номера 1, 4, 7. Скопируйте в Listener один раз:

```
fn buildTris xs = (
  local vs = #(), fs = #()
  for i = 1 to xs.count do (
    local x = xs[i]
    local b = (i - 1) * 3
    append vs [x, 0, 0]
    append vs [x, 10, 0]
    append vs [x + 10, 10, 0]
    append fs [b + 1, b + 2, b + 3]
  )
  local o = mesh vertices:vs faces:fs
  convertToPoly o
  for i = 1 to xs.count do (
    polyop.setFaceMatID o i i
    polyop.setFaceSmoothGroup o i (bit.shift 1 (i - 1))
  )
  select o
  o
)
fn selVerts o ids = (
  max modify mode
  select o
  subObjectLevel = 1
  o.EditablePoly.SetSelection #Vertex (ids as bitarray)
)
```

**Сцена W1 (пара, расстояние 0,5).** Выполните `o = buildTris #(0, 0.5)`, затем `selVerts o #(1, 4)`, `dumpPoly o "W1_base"`. Weld Settings, Weld Threshold, OK, дамп, Ctrl+Z для порогов 0,3 (W1\_t03), 0,49 (W1\_t049), 0,5 (W1\_t05), 0,51 (W1\_t051), 0,9 (W1\_t09). После Ctrl+Z проверяйте, что выделены вершины 1 и 4 (иначе снова `selVerts o #(1, 4)`).

**Сцена W2 (цепочка, шаг 0,4).** Удалите объект, `o = buildTris #(0, 0.4, 0.8)`, `selVerts o #(1, 4, 7)`, `dumpPoly o "W2_base"`. Пороги: 0,3 (W2\_t03), 0,41 (W2\_t041), 0,5 (W2\_t05), 0,85 (W2\_t085), 0,9 (W2\_t09).

**Target Weld.** Включите Target Weld, нажмите на вершину-источник, протяните к вершине-цели, отпустите, нажмите правую кнопку для выхода из режима, дамп, Ctrl+Z. В W1 (вершины 1 и 4 — приблизьте вид до видимости двух точек): TW\_a — источник вершина 1 (x = 0), цель вершина 4 (x = 0,5); TW\_b — наоборот. TW\_adj: в W1 источник вершина 1, цель вершина 2 (x = 0, y = 10, смежная с первой по ребру того же треугольника). TW\_far: новая сцена W3 = `buildTris #(0, 20)` (дамп `W3_base`), источник вершина 1 (0, 0, 0), цель вершина 4 (20, 0, 0). Если Max не даёт склеить, запишите, что показывает курсор и что происходит.

Пришлите zip с дампами (W1\_base, W1\_t03, W1\_t049, W1\_t05, W1\_t051, W1\_t09, W2\_base, W2\_t03, W2\_t041, W2\_t05, W2\_t085, W2\_t09, TW\_a, TW\_b, TW\_adj, W3\_base, TW\_far), текст ошибок Listener, если были, и значение Weld Threshold по умолчанию.

### Результаты замеров: Weld и Target Weld (Max 2024, Тест 10)

**Weld (кнопка с порогом), только по выбранным вершинам.**

- Условие склейки строгое: расстояние d < порога. При d = 0,5: порог 0,3, 0,49 и 0,5 — ничего не склеилось; порог 0,51 и 0,9 — склеились. Невыбранные вершины (на тех же расстояниях) не склеиваются.
- Позиция склеенной вершины: для двух вершин (0 и 0,5) — середина 0,25; для трёх (0, 0,4, 0,8) — 0,4. Уточнено в Тесте 10б (W4): среднее арифметическое, не центр bbox.
- Цепочка не замыкается транзитивно: вершины на 0, 0,4, 0,8 (шаг 0,4). Порог 0,3 — ничего. Порог 0,41 и 0,5 — склеены только вершины 1 и 4 (в точку 0,2), вершина 7 осталась на месте, хотя до вершины 4 ей 0,4 < порога. Порог 0,85 и 0,9 — все три в одну точку 0,4. Значит это не «связные компоненты по порогу». Уточнено в «Результатах Теста 10б» ниже.
- Нумерация: в кластере выживает вершина-«зерно» (не всегда с наименьшим индексом, см. «Результаты Теста 10б»), остальные удаляются, индексы остальных вершин сжимаются с сохранением порядка. Пример W2 порог 0,85: вершины 1, 4, 7 → одна, и новые 1…7 = старые 1, 2, 3, 5, 6, 8, 9. Грани: число и порядок прежние, индексы переписаны, Material ID и SG не менялись (ни одна грань не выродилась).

**Target Weld.**

- Перетаскиваемая (исходная) вершина выживает и переезжает в позицию цели, вершина-цель удаляется. TW\_a (источник 1, цель 4): вершина 1 в (0,5, 0, 0), индексы 1…5 = старые 1, 2, 3, 5, 6. TW\_b (источник 4, цель 1): вершина 4 переехала в (0,0,0) и стала индексом 3 (старая 1 удалена): новые 1…5 = старые 2, 3, 4, 5, 6.
- Расстояние в мировых координатах не ограничено: TW\_far (расстояние 20) склеился, вершина в (20, 0, 0).
- Смежные вершины одного треугольника (TW\_adj: источник 1, цель 2): грань выродилась и удалена (остался 1 полигон из 2). Вершины не удаляются: склеенная вершина (0,10,0) и вершина (10,10,0) остались без граней (изолированные), то есть «точка висит в воздухе». Удаляет их отдельная операция Remove Isolated Vertices.

```rust
// Weld: кластер вершин -> одна; позиция (гипотеза: среднее), выживает минимальный индекс
fn weld_selected(mesh: &mut PolyMesh, selected: &[VertId], threshold: f32) {
    // условие: dist(a, b) < threshold (строго)
    // порядок и тип кластера уточняется в Тесте 10б
}

// Target Weld: источник выживает и переезжает в позицию цели
fn target_weld(mesh: &mut PolyMesh, source: VertId, target: VertId) {
    mesh.verts[source].pos = mesh.verts[target].pos;
    for f in mesh.faces.iter_mut() {
        for v in f.verts.iter_mut() { if *v == target { *v = source; } }
        f.dedup_consecutive();           // n-угольник теряет вершину (гипотеза, 10б)
    }
    mesh.faces.retain(|f| f.verts.len() >= 3); // треугольник вырождается -> грань удалена
    mesh.remove_vertex_and_reindex(target);    // изолированные вершины НЕ удаляются
}
```

### Тест 10б — Weld: тип кластера, позиция, вырождение граней

Загрузите `build_quad.ms` (Scripting → Run Script) после `dump_poly.ms` и `build_tris.ms`. В каждом варианте: выделить вершины `selVerts`, Weld Settings, порог, OK, `dumpPoly`, Ctrl+Z.

- W4 (среднее или центр bbox): `o = buildTris #(0, 0.1, 0.8)`, `selVerts o #(1, 4, 7)`, порог 0,9, дамп `W4_t09`. Ожидание: среднее 0,3, центр bbox 0,4.
- W2 при пороге 0,7 (зерно или центр): `o = buildTris #(0, 0.4, 0.8)`, `selVerts o #(1, 4, 7)`, порог 0,7, дамп `W2_t07`.
- W5 (порядок индексов или ближайшая пара): `o = buildTris #(0.4, 0, 0.85)`, `selVerts o #(1, 4, 7)`, порог 0,5, дамп `W5_t05`.
- D1 (треугольник теряет две вершины): `o = buildTris #(0)`, `selVerts o #(1, 2)`, порог 11, дамп `D1_t11`.
- D2 (квад, склейка соседних): `o = buildQuad 0.4 10`, `dumpPoly o "D2_base"`, `selVerts o #(1, 2)`, порог 0,5, дамп `D2_t05`.
- D3 (квад, склейка диагональных): `o = buildQuad 0.4 0.4`, `dumpPoly o "D3_base"`, `selVerts o #(1, 3)`, порог 0,6, дамп `D3_t06`.

### Результаты Теста 10б (Weld: кластер, позиция, вырождение граней)

Этот раздел уточняет и заменяет часть выводов раздела «Результаты замеров: Weld и Target Weld» выше (про выживающую вершину и тип кластера).

- **Позиция склеенной вершины = среднее арифметическое** позиций кластера. W4: вершины на x = 0, 0,1, 0,8, порог 0,9 → одна вершина в x = 0,3 (центр bbox дал бы 0,4). W5: 0,4 и 0 → 0,2.
- **Кластер строится не по цепочке и не от центра.** W2, порог 0,7: склеились только вершины 1 и 4 (0 и 0,4 → 0,2), вершина 7 (0,8) осталась, хотя расстояние от неё до центра 0,2 всего 0,6 < 0,7. Значит расстояние считается до исходной позиции «зерна», а не до центра уже склеенной группы.
- **Выживающая вершина — зерно, а не вершина с наименьшим индексом.** W5 (вершины 1, 4, 7 на x = 0,4; 0; 0,85, порог 0,5): склеились 1 и 4 (в 0,2), вершина 7 осталась; склеенная вершина получила новый индекс 3, то есть выжила старая вершина 4 (x = 0), а старая вершина 1 (x = 0,4) удалена. Во всех остальных сценах зерно с наименьшим x совпадало с наименьшим индексом. Если бы зерном была вершина 1, она поглотила бы и 4 (расстояние 0,4), и 7 (0,45) — этого не произошло.
- **Рабочая модель (Weld):** выбранные вершины упорядочиваются по возрастанию координаты (ключ сортировки точно не определён: возможно x, возможно (x, y, z); см. Тест 10в). Берётся первая необработанная вершина как зерно; в её кластер входят все ещё свободные выбранные вершины, чьё расстояние до исходной позиции зерна строго меньше порога. Позиция кластера — среднее, выживает зерно, остальные удаляются, индексы сжимаются. Модель согласуется со всеми сценами W1, W2, W4, W5. Альтернатива («полная связность» с объединением ближайших пар) отличается от модели на тройке 0 / 0,6 / 0,9 при пороге 0,7 (W6 в Тесте 10в).
- **Вырождение граней.** D1: треугольник, вершины 1 и 2 склеены → грань удалена (FACES 0), склеенная вершина (0,5,0) и вершина (10,10,0) остались как изолированные. D2: квад (0,0), (0,4;0), (0,4;10), (0;10), склеены вершины 1 и 2 → остался треугольник #(1,2,3), ID и SG сохранены (n-угольник теряет одну вершину). D3: квад 0,4×0,4, склеены диагональные вершины 1 и 3 (расстояние 0,566 < 0,6) → в дампе VERTS 0, FACES 0: объект опустел целиком, включая невыбранные вершины 2 и 4. Причина не выяснена (в отличие от D1, где изолированные вершины остались); нужен ответ пользователя, что он увидел во вьюпорте.

### Тест 10в — ключ сортировки зерна и тройка 0 / 0,6 / 0,9

Загрузите `helpers2.ms` (Scripting → Run Script) после `dump_poly.ms` и `build_tris.ms`. В каждом варианте: `selVerts o #(1, 4)` (или `#(1, 4, 7)` для тройки), Weld Settings, порог, OK, `dumpPoly`, Ctrl+Z.

- W6: `o = buildTris #(0, 0.6, 0.9)`, `selVerts o #(1, 4, 7)`, порог 0,7, дамп `W6_t07`. Модель «зерно по сортировке»: склеятся 1 и 4 в 0,3; «полная связность с ближайшей парой»: склеятся 4 и 7 в 0,75.
- S1: `o = buildPts #([-5,0,0], [-4.8,0.5,0])`, `selVerts o #(1, 4)`, порог 1, дамп `S1_t1`. Ключ x: зерно вершина 1; ключ расстояние до начала координат: вершина 4.
- S2: `o = buildPts #([5,0,0], [4.8,0.5,0])`, `selVerts o #(1, 4)`, порог 1, дамп `S2_t1`. Ключ x: вершина 4; ключ y: вершина 1.
- S3: `o = buildPts #([5,0,0.5], [5,0,0])`, `selVerts o #(1, 4)`, порог 1, дамп `S3_t1`. x и y равны, ключ z: вершина 4; по индексу: вершина 1.
- S4: `o = buildPts #([5,0.5,0], [5,0,0])`, `selVerts o #(1, 4)`, порог 1, дамп `S4_t1`. x равен, ключ y: вершина 4; по индексу: вершина 1.

По новому индексу склеенной вершины в дампе видно, кто выжил: новый индекс 1 — старая вершина 1; новый индекс 3 — старая вершина 4.

### Тест 11 — Collapse (строка 10 таблицы)

Цель: положение вершины после Collapse (среднее или центр bbox), что делается с несвязными вершинами и с вершинами через диагональ полигона, как Collapse работает в режимах ребра и полигона, что происходит с гранями. Кнопка Collapse находится в свитке Edit Geometry, действует в режимах вершины, ребра и полигона. Сцена: сетка 4×4 (`buildGrid`), вершины в целых координатах от −2 до 2. Перед каждым вариантом создавайте сетку заново (`delete $*`, затем `o = buildGrid()`), дамп `G_base` сделайте один раз.

- C1 (вершины, L-образная цепочка): `selNear o #([-1,-1,0], [0,-1,0], [0,0,0])`, Collapse, дамп `C1`. Среднее: (−0,333; −0,667), центр bbox: (−0,5; −0,5).
- C2 (пара рядом и одиночная): `selNear o #([0,1,0], [1,1,0], [-2,-2,0])`, Collapse, дамп `C2`.
- C3 (диагональ полигона): `selNear o #([0,0,0], [1,1,0])`, Collapse, дамп `C3`. Если Max ничего не делает, запишите это.
- C4 (рёбра, цепочка из двух): `selEdgesNear o #(#([0,0,0],[1,0,0]), #([1,0,0],[1,1,0]))`, Collapse, дамп `C4`.
- C5 (один полигон): `selFacesNear o #([0.5,0.5,0])`, Collapse, дамп `C5`.
- C6 (три смежных полигона уголком): `selFacesNear o #([0.5,0.5,0], [1.5,0.5,0], [1.5,1.5,0])`, Collapse, дамп `C6`.

### Результаты Теста 10в (Weld: ключ «зерна») и Теста 11 (Collapse)

**Weld, дополнение.**

- W6 (вершины на x = 0; 0,6; 0,9, порог 0,7): склеились 1 и 4 (в 0,3), вершина 7 осталась. Это опровергает «объединение ближайшей пары»: тогда склеились бы 4 и 7 (расстояние 0,3). Подтверждается модель «зерно + все свободные выбранные вершины в радиусе порога от исходной позиции зерна».
- Какая вершина становится зерном и выживает. Выживание видно по новому индексу склеенной вершины (1 — старая вершина 1, 3 — старая вершина 4). Данные: S1 (вершины 1: (−5; 0), 4: (−4,8; 0,5)) → выжила 1. S2 (1: (5; 0), 4: (4,8; 0,5)) → выжила 1, хотя по x младше вершина 4. S3 (1: (5; 0; 0,5), 4: (5; 0; 0)) → выжила 4 (z меньше). S4 (1: (5; 0,5; 0), 4: (5; 0; 0)) → выжила 4 (y меньше). W5 (1: x = 0,4, 4: x = 0, y и z равны) → выжила 4 (x меньше). Вывод: зерном становится вершина, первая по возрастанию координат, главный ключ y (S2 показывает, что y важнее x), затем x и z. Порядок между x и z не проверен (нужна сцена, где y равны, а x и z дают противоположный порядок). Причина именно такой сортировки неизвестна; для клона достаточно ключа (y, x, z).
- Позиция склеенной вершины в S1–S4: среднее арифметическое (например, (−4,9; 0,25)), как и раньше. Остальные вершины не двигаются.

```rust
// Weld: порядок и кластеры (проверено W1, W2, W4, W5, W6, S1–S4, D1, D2)
fn weld_selected(mesh: &mut PolyMesh, selected: &[VertId], threshold: f32) {
    let mut order = selected.to_vec();
    order.sort_by(|&a, &b| {
        let (pa, pb) = (mesh.pos(a), mesh.pos(b));
        (pa.y, pa.x, pa.z).partial_cmp(&(pb.y, pb.x, pb.z)).unwrap()
    });
    let mut used = std::collections::HashSet::new();
    for &seed in &order {
        if used.contains(&seed) { continue; }
        let p0 = mesh.pos(seed); // расстояние считается до ИСХОДНОЙ позиции зерна
        let cluster: Vec<_> = order.iter().copied()
            .filter(|v| !used.contains(v) && (*v == seed || p0.distance(mesh.pos(*v)) < threshold))
            .collect();
        used.extend(cluster.iter().copied());
        let mean = cluster.iter().map(|&v| mesh.pos(v)).sum::<Vec3>() / cluster.len() as f32;
        mesh.merge_into(seed, &cluster, mean); // остальные удаляются, индексы сжимаются
    }
    mesh.drop_degenerate_faces();            // меньше 3 различных вершин — грань удаляется
}
```

**Collapse (Max 2024; сетка 4×4, вершины в целых координатах от −2 до 2, все ID и SG равны 1).**

- Collapse склеивает только вершины, связанные рёбрами между выбранными вершинами. C3 (выбраны (0,0) и (1,1), диагональ полигона, общего ребра нет): Max ничего не сделал, дамп совпадает с G\_base. C2 (смежная пара и одиночная вершина (−2,−2)): пара склеилась, одиночная вершина осталась на месте.
- Положение — среднее арифметическое позиций вершин. C1 (вершины (−1,−1), (0,−1), (0,0)): (−0,3333; −0,6667), центр bbox был бы (−0,5; −0,5). C2: (0,5; 1). C4 (в режиме рёбер выбраны рёбра (0,0)–(1,0) и (1,0)–(1,1)): (0,6667; 0,3333) — среднее трёх вершин цепочки, а не середин рёбер. C5 (один полигон): центр (0,5; 0,5).
- Грани. Порядок граней сохраняется, склеенные вершины в петле грани заменяются одной, подряд идущие дубликаты убираются (квад теряет вершину и становится треугольником, например (7,2,3,8) → (2,3,7): начало петли может сдвигаться, цикл тот же), грань с менее чем тремя различными вершинами удаляется, остальные номера сжимаются. C1: 16 → 15 граней (удалена грань (12,7,8,13), у которой три вершины из трёх выбранных). C4: 16 → 15. C5: 16 → 15. C6: 16 → 12. Material ID и SG остальных граней не меняются. Collapse полигоны не объединяет, он только удаляет выродившиеся.
- Индекс склеенной вершины. C1: место вершины 7 или 8 (из выбранных 7, 8, 13), C4: 13 или 14 (из 13, 14, 19), C2: 18 или 19. В режиме полигона (C5, вершины 13, 14, 18, 19) склеенная вершина заняла место 18 или 19, но не 13 и не 14, то есть не наименьший индекс. Точное правило выбора не установлено (гипотеза «ближайшая к центру» опровергнута C7: из вершин 19, 20, 24 выжила не ближайшая к центру); для клона индекс выжившей вершины не важен.
- Режим полигона (C6: выбраны три полигона уголком, центры (0,5; 0,5), (1,5; 0,5), (1,5; 1,5)): склеились 7 вершин (все вершины двух первых полигонов и вершина (1;2) третьего), позиция — их среднее (1; 0,714286). Угловая вершина (2;2) третьего полигона не склеилась и осталась изолированной (в нижнем списке она последняя). Гипотеза: склеиваются вершины, связанные рёбрами выбранных полигонов, которые не лежат на границе сетки (у угловой вершины оба ребра граничные). Подтверждено в Тесте 12б (C7): у углового полигона (центр (1,5; 1,5)) склеились три вершины (1,1), (2,1), (1,2) в точку (1,333; 1,333), угловая вершина (2,2) осталась изолированной; значит, склеиваются вершины, связанные внутренними рёбрами полигона (рёбра границы сетки не считаются).
- Каналы карт. Число вершин карты не изменилось (25), но у всех граней, затрагивающих склеенную вершину, карта теперь ссылается на одну новую вершину карты со средним UV (C1: (0,4167; 0,3333) — среднее UV трёх вершин; C5: (0,625; 0,625); C6: (0,75; 0,6786)). Прежние вершины карты остаются в списке, но их не использует ни одна грань. Номера перезаписанных вершин карты: C1 — 8, C2 — 19, C4 — 14, C5 — 19, C6 — 19, C7 — 20; правило не найдено, для клона не важно. Швы UV (разрывы карты) не проверялись.

```rust
// Collapse: группа = связная компонента выбранных вершин по рёбрам между ними
fn collapse(mesh: &mut PolyMesh, selected: &VertSet) {
    for group in mesh.connected_components_via_edges(selected) {
        if group.len() < 2 { continue; }            // одиночная вершина не меняется
        let mean = group.iter().map(|&v| mesh.pos(v)).sum::<Vec3>() / group.len() as f32;
        let mean_uv = mesh.map_mean(&group);        // новая вершина карты, одна на все грани
        let keep = mesh.nearest_to(&group, mean);   // при равенстве — больший индекс
        mesh.merge_into(keep, &group, mean);
        mesh.set_map_vertex(keep, mean_uv);
    }
    mesh.drop_degenerate_faces();
}
```

### Тест 12 — Remove и Clean Remove (строка 11 таблицы)

Цель: какой ID и SG получает объединённый полигон, что остаётся с вершинами (Remove и Clean Remove), как ведёт себя Remove для вершины, что происходит с граничным ребром. Загрузите `helpers3.ms` после `helpers2.ms`. Перед каждым вариантом: `delete $*`, `o = buildGrid()`, `tagFaces o` (у полигона номер i будет Material ID i и SG с битом i). Один раз сделайте дамп `RG_base`. Remove в Editable Poly находится в свитке Edit Edges (для рёбер) или Edit Vertices (для вершин), горячая клавиша Backspace; Clean Remove — Ctrl+Backspace или клик по кнопке с зажатым Ctrl.

- R1 (внутреннее ребро): `selEdgesNear o #(#([0,0,0],[0,1,0]))`, Remove, дамп `R1`.
- R2 (ребро от границы к внутренней вершине): `selEdgesNear o #(#([0,-2,0],[0,-1,0]))`, Remove, дамп `R2`.
- R3 (то же ребро, Clean Remove): `selEdgesNear o #(#([0,-2,0],[0,-1,0]))`, Ctrl+Backspace, дамп `R3`.
- R4 (все четыре ребра вершины): `selEdgesNear o #(#([0,0,0],[1,0,0]), #([0,0,0],[-1,0,0]), #([0,0,0],[0,1,0]), #([0,0,0],[0,-1,0]))`, Remove, дамп `R4`.
- R5 (те же четыре ребра, Clean Remove): Ctrl+Backspace, дамп `R5`.
- R6 (три ребра из четырёх, без ребра (0,0)–(0,−1)): `selEdgesNear o #(#([0,0,0],[1,0,0]), #([0,0,0],[-1,0,0]), #([0,0,0],[0,1,0]))`, Remove, дамп `R6`.
- R7 (вершина): `selNear o #([0,0,0])`, Remove, дамп `R7`.
- R8 (граничная вершина): `selNear o #([0,-2,0])`, Remove, дамп `R8`.
- R9 (граничное ребро): `selEdgesNear o #(#([-2,0,0],[-2,1,0]))`, Remove, дамп `R9`. Если Max ничего не делает, напишите об этом.
- R10 (цепочка из трёх полигонов): `selEdgesNear o #(#([0,0,0],[0,1,0]), #([1,0,0],[1,1,0]))`, Remove, дамп `R10`.

### Тест 12б — проверка границы у Collapse (по желанию)

На новой сетке `buildGrid()`: `selFacesNear o #([1.5,1.5,0])` (угловой полигон), Collapse, дамп `C7`. Ожидание по гипотезе: склеились три вершины полигона, угловая вершина (2;2) осталась изолированной.

### Результаты Теста 12 (Remove и Clean Remove, Max 2024)

Сцена: сетка 4×4 (`buildGrid`), у полигона i Material ID = i и SG = 2^(i−1); вершины в целых координатах от −2 до 2.

- **Remove ребра между двумя полигонами (R1)** объединяет их в один n-угольник. Номер полигона в списке и Material ID берутся у меньшего из двух (полигоны 10 и 11 → 10); SG — побитовое ИЛИ (512 | 1024 = 1536). Второй полигон исчезает, нумерация сжимается. Вершины остаются (25). Контур = контур меньшего полигона, в который вставлена цепочка вершин второго: (17,12,13,18) → (17,12,13,14,19,18).
- **Цепочка из трёх полигонов (R10, два параллельных ребра):** один полигон с ID 10 (наименьший) и SG = 512 | 1024 | 2048 = 3584, 14 полигонов, вершины 25.
- **Remove и Clean Remove отличаются на вершинах, оставшихся с двумя рёбрами.** R2 (ребро от границы (0,−2)–(0,−1), Remove): объединённый шестиугольник сохраняет граничную вершину (0,−2) в контуре (25 вершин, ID 2, SG 6). R3 (то же ребро, Clean Remove): эта вершина удалена (24 вершины), получился пятиугольник.
- **Remove всех рёбер вершины (R4), Clean Remove (R5), Remove трёх рёбер из четырёх (R6) и Remove вершины (R7) дают одну и ту же геометрию:** вершина (0,0) удалена (24 вершины), четыре полигона слиты в 8-угольник с номером 6, SG = 32 | 64 | 512 | 1024 = 1632, всего 13 полигонов. То есть вершина удаляется, когда у неё удалены все рёбра или все, кроме одного. Clean Remove здесь не отличается от Remove.
- **Material ID при слиянии зависит от способа.** Рёбра (R1, R2, R3, R4, R5, R6, R10): ID наименьшего из слитых полигонов (R4: 6). Remove вершины (R7): ID 7, хотя номер полигона в списке 6. R8 (Remove граничной вершины (0,−2), два полигона 2 и 3): вершина удалена (24 вершины), пятиугольник с номером 2, SG 6, ID 3 (больший). Гипотеза для вершины: основой становится полигон, в контуре которого удаляемая вершина стоит раньше всего (R7: полигон 7 = (13,8,9,14), вершина первая; R8: полигон 3 = (8,3,4,9), вершина вторая против третьей у полигона 2); контур объединённого полигона — контур основы без удаляемой вершины с вставленной цепочкой вершин остальных полигонов. Номер в списке всегда наименьший из слитых полигонов.
- **R9 (граничное ребро):** Max ничего не делает, дамп совпадает с базой.
- **Карты:** вершины карты не удаляются (25), у объединённого полигона грань карты строится из тех же индексов вершин карты, что и грань геометрии; UV не меняются.

```rust
// Remove рёбер. clean = true (Ctrl) дополнительно убирает вершины степени 2
fn remove_edges(mesh: &mut PolyMesh, edges: &EdgeSet, clean: bool) {
    for e in edges.iter() {
        let (fa, fb) = match mesh.edge_faces(e) { (Some(a), Some(b)) if a != b => (a, b), _ => continue }; // граничное ребро: нет эффекта
        let keep = fa.min(fb);                     // номер, Material ID, начало контура
        mesh.faces[keep].sg |= mesh.faces[fa.max(fb)].sg;
        mesh.splice_loop(keep, fa.max(fb), e);     // вставка цепочки вершин второго полигона
        mesh.remove_face(fa.max(fb));
    }
    mesh.remove_verts_with_no_edges_left_but_one();  // вершина удаляется, если у неё осталось не более одного ребра
    if clean { mesh.remove_degree2_verts_of_changed_faces(); }
}
```

### Тест 13 — Retriangulate (строка 12 таблицы)

Показатель в дампе: триангуляцию видно только через снимок в сетку, поэтому нужен `helpers4.ms` (функции `buildPoly` и `dumpTris`). Загрузите его после `dump_poly.ms` (Scripting → Run Script). `dumpTris` пишет файл `tris_dump_<метка>.txt` в папку Temp (в Listener будет путь).

Два многоугольника:

- C-образная фигура из 8 вершин: `o = buildPoly #([0,0,0],[6,0,0],[6,2,0],[2,2,0],[2,4,0],[6,4,0],[6,6,0],[0,6,0])`.
- Четырёхлучевая звезда из 8 вершин: `o = buildPoly #([3,0,0],[0.7,0.7,0],[0,3,0],[-0.7,0.7,0],[-3,0,0],[-0.7,-0.7,0],[0,-3,0],[0.7,-0.7,0])`.

Для каждой фигуры (метки CS\_ для C-образной, ST\_ для звезды):

1. `dumpTris o "CS_base"` — исходная триангуляция сразу после создания.
2. Выполните `format "%\n" o.enableEnhancedRetriangulation`, запишите значение по умолчанию.
3. `o.enableEnhancedRetriangulation = true`, уровень Polygon (клавиша 4), выделите единственный полигон, нажмите Retriangulate (свиток Edit Polygons), `dumpTris o "CS_on"`, Ctrl+Z.
4. `o.enableEnhancedRetriangulation = false`, снова Retriangulate, `dumpTris o "CS_off"`, Ctrl+Z.

То же для звезды (ST\_base, ST\_on, ST\_off). Если Max пишет ошибку в Listener, пришлите текст. Если дампы с разными метками совпадают, это тоже результат, ничего повторять не нужно.

**Папка дампов (обновление).** Дампы больше не пишутся в системную Temp (на машине пользователя это C:\\Windows\\Temp, где файлы теряются и могут быть очищены). Обновлённые `dump_poly.ms` и `helpers4.ms` пишут в папку из глобальной переменной `dumpDir`, по умолчанию `C:\MaxDumps` (создаётся сама); другую папку можно задать командой `dumpDir = "D:\\MyDumps"` в Listener после загрузки скрипта. Во всех инструкциях выше слова «папка Temp» теперь означают `dumpDir`. Ответ пользователя на тест 13: `enableEnhancedRetriangulation` по умолчанию равно true (шаг 2 можно пропустить).

### Результаты Теста 13 (Retriangulate, Max 2024)

Фигуры: C-образная из 8 вершин (0,0), (6,0), (6,2), (2,2), (2,4), (6,4), (6,6), (0,6) и четырёхлучевая звезда из 8 вершин (3,0), (0,7;0,7), (0,3), (−0,7;0,7), (−3,0), (−0,7;−0,7), (0,−3), (0,7;−0,7). `enableEnhancedRetriangulation` по умолчанию true. Треугольники (номера вершин с 1):

- C-образная, сразу после создания (CS\_base) и после Retriangulate при true (CS\_on) совпадают: (2,3,4), (1,2,4), (1,4,5), (5,6,7), (5,7,8), (1,5,8); диагонали 1–4, 1–5, 2–4, 5–7, 5–8.
- C-образная после Retriangulate при false (CS\_off): (1,2,3), (1,3,4), (5,6,7), (5,7,8), (4,5,8), (1,4,8); диагонали 1–3, 1–4, 4–8, 5–7, 5–8.
- Звезда: ST\_base, ST\_on и ST\_off одинаковы: (2,3,4), (4,5,6), (6,7,8), (4,6,8), (2,4,8), (1,2,8); диагонали 2–4, 4–6, 6–8, 2–8 и 4–8.

Выводы. (1) При false триангуляция делается старым алгоритмом; при true — улучшенным, и такая же триангуляция делается при создании полигона (скриптом). (2) Старый алгоритм — отсечение «ушей»: сканируем циклический список вершин, сканирование начинается с первой вершины, после отсечения уха следующий поиск начинается с вершины, следующей за удалённой (ухом считается выпуклая вершина, в треугольнике которого нет других вершин). Этот вариант точно воспроизводит CS\_off и звезду (проверено перебором четырёх вариантов сканирования; три других не подходят). (3) Улучшенный алгоритм даёт оптимальную триангуляцию: восемь возможных триангуляций C-фигуры её выбор — один из двух с наименьшей суммой длин диагоналей (19,07; старый дал 20,93), у звезды из 30 вариантов один из двух с наименьшей суммой (7,58); то же совпадает с максимизацией минимального угла (везде есть ничьи, поэтому однозначно не различить). Правило разрыва ничьих не найдено: стандартные варианты обхода ДП (с минимальным или максимальным k) не воспроизводят наблюдение. Для клона безопасно делать оптимальную по сумме длин диагоналей триангуляцию, тесты CS\_base и ST — эталоны для сравнения; визуально всё полигоны выглядят одинаково, разница видна только у неплоских полигонов.

```rust
// Retriangulate, старый режим (enableEnhancedRetriangulation = false): отсечение ушей
fn ear_clip_legacy(poly: &[Vec2]) -> Vec<[usize; 3]> {
    let mut idx: Vec<usize> = (0..poly.len()).collect();
    let (mut tris, mut k) = (Vec::new(), 0usize);
    while idx.len() > 3 {
        let n = idx.len();
        // первое ухо из набора, сканируя по кругу начиная с k
        let e = (0..n).map(|s| (k + s) % n).find(|&i| is_ear(poly, &idx, i)).unwrap();
        tris.push([idx[(e + n - 1) % n], idx[e], idx[(e + 1) % n]]);
        idx.remove(e);
        k = (e + 1) % idx.len(); // следующий поиск — с вершины после удалённой
    }
    tris.push([idx[0], idx[1], idx[2]]);
    tris
}
```

### Тест 14 — By Angle и преобразование уровней выделения (строка 13 таблицы)

Загрузите `helpers5.ms` после `dump_poly.ms`, `helpers2.ms` и `helpers3.ms`. Он добавляет `buildFold` (полоса квадратов, сложенная по рёбрам на заданные углы) и `dumpSel` (пишет в `dumpDir` файл `sel_dump_<метка>.txt` с выделением вершин, рёбер и полигонов). В свитке Selection выключите Ignore Backfacing.

**Часть A: By Angle.** Уровень Polygon, включите By Angle, в поле Angle введите значение, перед каждым кликом снимите выделение (клик по пустому месту), кликните по первому (левому, x от 0 до 1) полигону, затем `dumpSel o "метка"`.

- A1: `o = buildFold #(20, 20, 20)` (4 полигона, наклон от первого 0°, 20°, 40°, 60°). Angle 15 → `A1_15`; Angle 25 → `A1_25`; Angle 45 → `A1_45`. Разница покажет, сравнивается ли угол между соседними полигонами (на 25 выбраны все четыре) или угол к кликнутому полигону (на 25 только 1 и 2).
- A2: `o = buildFold #(30)` (2 полигона). Angle 29.9 → `A2_299`; Angle 30 → `A2_30`; Angle 30.1 → `A2_301`. Определяет строгость неравенства.

**Часть B: преобразование уровней.** Сцена: `delete $*`, `o = buildGrid()`, `tagFaces o`. Клик по кнопке уровня в свитке Selection с зажатым Ctrl превращает выделение в новый уровень; с зажатыми Ctrl и Shift преобразование строгое. Перед каждым вариантом заново выделяйте исходные подобъекты командой из таблицы, нажмите кнопку целевого уровня с Ctrl (метка `_c`) или с Ctrl+Shift (метка `_cs`) и сделайте `dumpSel o`.

- B1 — два смежных полигона → Vertex: `selFacesNear o #([0.5,0.5,0],[1.5,0.5,0])`; метки `B1_c`, `B1_cs`.
- B2 — те же два полигона → Edge; метки `B2_c`, `B2_cs`.
- B3 — четыре вершины одного полигона → Polygon: `selNear o #([0,0,0],[1,0,0],[0,1,0],[1,1,0])`; метки `B3_c`, `B3_cs`.
- B4 — те же четыре вершины → Edge; метки `B4_c`, `B4_cs`.
- B5 — четыре ребра контура одного полигона → Polygon: `selEdgesNear o #(#([0,0,0],[1,0,0]), #([1,0,0],[1,1,0]), #([1,1,0],[0,1,0]), #([0,1,0],[0,0,0]))`; метки `B5_c`, `B5_cs`.

Если комбинация Ctrl+Shift не даёт отличия от Ctrl, запишите это.

### Результаты Теста 14 (By Angle и преобразование уровней, Max 2024)

**By Angle.**

- Угол сравнивается между соседними полигонами (по цепочке расширения), а не с кликнутым. Полоса из 4 полигонов с изломами 20° (наклон от кликнутого 0°, 20°, 40°, 60°): Angle 15 → выбран только 1; Angle 25 → выбраны все четыре (хотя угол кликнутого до четвёртого 60°); Angle 45 → все четыре.
- Неравенство нестрогое: излом ровно 30° при Angle 30 выбирается (выбраны 1 и 2, то же при 30,1), условие «угол ≤ Angle», с погрешностью вещественной арифметики. Метка «A2\_229» в архиве дала лишь полигон 1; если вводилось 29,9, это подтверждает переход именно на 30.

**Преобразование уровней (сетка 4×4, полигоны 11 и 12 — два смежных квадрата с центрами (0,5; 0,5) и (1,5; 0,5)).**

- **Ctrl+клик по кнопке уровня («мягкое» преобразование):** подобъект целевого уровня выбирается, если с ним связан ХОТЯ БЫ ОДИН выбранный подобъект исходного уровня. Данные: два полигона → Vertex: 6 вершин (все вершины этих полигонов); два полигона → Edge: 7 рёбер; четыре вершины одного полигона → Polygon: 9 полигонов (все, касающиеся хотя бы одной из этих вершин); те же вершины → Edge: 12 рёбер (все рёбра, выходящие из этих вершин); четыре рёбра контура полигона → Polygon: 5 полигонов (сам полигон и четыре соседа по рёбрам).
- **Ctrl+Shift+клик («строгое» преобразование):** подобъект выбирается, только если ВСЕ связанные с ним подобъекты исходного уровня выбраны. Два полигона → Vertex: 0 вершин (ни у одной вершины все соседние полигоны не выбраны), выделение пустое; два полигона → Edge: 2 ребра (общее ребро и граничное ребро (2,0)–(2,1), у которого единственный соседний полигон выбран); четыре вершины → Polygon: 1 полигон (все его вершины выбраны); те же вершины → Edge: 4 ребра (оба конца выбраны); четыре рёбра → Polygon: 1 полигон (все его рёбра выбраны). Граничные подобъекты считаются по числу реальных соседей (у граничного ребра сосед один).
- Старое выделение на прежнем уровне сохраняется при преобразовании (в дампах видно и старые выбранные полигоны), а в клоне достаточно хранить только выделение текущего уровня.

```rust
/// Преобразование уровня выделения. strict = Ctrl+Shift
fn convert_selection(mesh: &Mesh, from: Level, to: Level, sel: &Set<usize>, strict: bool) -> Set<usize> {
    (0..mesh.count(to)).filter(|&t| {
        let inc = mesh.incident(to, from, t);      // подобъекты уровня from, связанные с t
        if strict { !inc.is_empty() && inc.iter().all(|s| sel.contains(s)) }
        else      { inc.iter().any(|s| sel.contains(s)) }
    }).collect()
}
```

### Тест 15 — Tessellate и Cap

Загрузите (при сбросе Max) `dump_poly.ms`, `helpers2.ms`, `helpers3.ms`, `helpers4.ms`. Tessellate — кнопка в свитке Edit Geometry (сначала выделите полигоны на уровне Polygon), кнопка Settings рядом открывает окно с типом Edge или Face и Tension. После каждого варианта `dumpPoly`, Ctrl+Z.

- TQ (один квад): `o = plane length:4 width:4 lengthsegs:1 widthsegs:1`, `convertToPoly o`, `dumpPoly o "TQ_base"`, выделите полигон; Tessellate Edge, Tension 0 → `TQ_edge`; Face, Tension 0 → `TQ_face`.
- TT (треугольник): `o = buildTris #(0)`, выделите полигон; Edge → `TT_edge`, Face → `TT_face`.
- TP (пятиугольник): `o = buildPoly #([0,0,0],[4,0,0],[5,3,0],[2,5,0],[-1,3,0])`; Edge → `TP_edge`, Face → `TP_face`.
- TG (центральный полигон сетки, соседи влияют на натяжение): `delete $*`, `o = buildGrid()`, `tagFaces o`, `selFacesNear o #([0.5,0.5,0])`. Edge: Tension 0 → `TG_edge_t0`; 25 → `TG_edge_t25`; −25 → `TG_edge_tm25`; 100 → `TG_edge_t100`. Face: Tension 0 → `TG_face_t0`; 25 → `TG_face_t25`.
- CP (Cap): `delete $*`, `o = buildGrid()`, `tagFaces o`, `polyop.deleteFaces o #{11}` (дыра в центре), `dumpPoly o "CP_base"`; уровень Border (клавиша 3), кликните по границе дыры, Cap, `dumpPoly o "CP_cap"`. Далее тот же тест с двумя удалёнными смежными полигонами `#{11, 12}` → метка `CP2_cap`.

### Результаты Теста 15 (Tessellate и Cap, Max 2024)

**Tessellate.** В режиме Face поле Tension заблокировано (доступно только в Edge). Треугольник и пятиугольник проверялись с Tension 0.

- **Edge, n-угольник → n четырёхугольников.** На каждом ребре создаётся вершина в середине, в центре — вершина в среднем арифметическом вершин полигона (пятиугольник (0,0), (4,0), (5,3), (2,5), (−1,3) → (2; 2,2); треугольник (0,0), (0,10), (10,10) → (3,333; 6,667)). Каждый новый четырёхугольник содержит угол полигона, прилегающие к нему середины двух рёбер и центр: для угла loop\[i\] грань (mid(loop\[i−1\], loop\[i\]), loop\[i\], mid(loop\[i\], loop\[i+1\]), центр). Новые вершины добавляются в конец: середины рёбер в порядке обхода контура (ребро i между loop\[i\] и loop\[i+1\]), последней — центр. Новые грани идут в порядке углов loop\[1\], loop\[2\], …, loop\[n−1\], loop\[0\].
- **Face, n-угольник → n треугольников** (loop\[i\], loop\[i+1\], центр), i от 0 до n−1; добавляется одна вершина — центр (среднее вершин). Рёбра не делятся, соседи не меняются.
- **Соседи в Edge.** Середина общего ребра вставляется в полигоны-соседи (четыре соседних квадрата сетки стали пятиугольниками, ID и SG у них прежние).
- **ID, SG, UV.** Все новые грани наследуют Material ID и SG исходного полигона (на сетке все четыре с ID 11 и SG 1024). Исходная грань удаляется, новые добавляются в конец списка, нумерация остальных сжимается. UV новых вершин — интерполяция (середины рёбер и центр квада — (0,5; 0) … (0,5; 0,5)).
- **Tension на плоской сетке влияния не имеет:** Tension 25, −25 и 100 дадим позиции точно такие же, как Tension 0 (если бы новые вершины сглаживались по соседям, на равномерной плоской сетке позиции тоже совпадают), поэтому сцена неинформативна; формула нужна на неплоской сетке (Тест 16).

```rust
fn tessellate_edge(mesh: &mut PolyMesh, face: FaceId) {
    let lp = mesh.face_loop(face);                 // [v0, v1, ..., v_{n-1}]
    let n = lp.len();
    let mids: Vec<VertId> = (0..n).map(|i| mesh.split_edge_at_mid(lp[i], lp[(i + 1) % n])).collect(); // новая вершина вставляется и в соседа
    let c = mesh.add_vertex(mesh.mean_pos(&lp));
    let attrs = mesh.face_attrs(face);
    mesh.remove_face(face);
    for k in 1..=n {
        let i = k % n;                             // угол loop[1], loop[2], ..., loop[0]
        mesh.add_face(&[mids[(i + n - 1) % n], lp[i], mids[i], c], attrs);
    }
}
fn tessellate_face(mesh: &mut PolyMesh, face: FaceId) {
    let lp = mesh.face_loop(face);
    let c = mesh.add_vertex(mesh.mean_pos(&lp));
    let attrs = mesh.face_attrs(face);
    mesh.remove_face(face);
    for i in 0..lp.len() { mesh.add_face(&[lp[i], lp[(i + 1) % lp.len()], c], attrs); }
}
```

**Cap (сетка 4×4, удалён полигон 11).**

- Одиночная дыра (CP): добавлен полигон с тем же контуром и той же ориентацией, что у удалённого (нормаль вверх): (14, 19, 18, 13). Новых вершин нет, полигон добавляется в конец списка. Material ID крышки = 7 (наименьший из ID соседей 7, 10, 12, 15), SG = 1024 — это бит, который не использует ни один полигон объекта (соседи имеют 64, 512, 2048, 16384). Гипотеза: SG = наименьший свободный бит вообще в объекте; ID = наименьший ID соседей или ID соседа по первому ребру контура (различить тестом 16).
- CP2 (удалены полигоны 11 и 12; 12 стоит у границы сетки) — некорректная сцена: край дыры слился с внешним краем сетки в один контур из 20 рёбер, и Cap строит один 20-угольный полигон, перекрывающий существующую геометрию (ID 1, SG 1024; оба бита 1024 и 2048 были свободны, взят меньший — то же правило). Cap строится по контуру без проверки самопересечений.

### Тест 16 — Tessellate Tension на неплоском объекте и правила Cap

**Tension.** `delete $*`, создайте Box в Top 4×4×4 с одним сегментом: `o = box length:4 width:4 height:4 lengthsegs:1 widthsegs:1 heightsegs:1`, `convertToPoly o`, уровень Polygon, выделите верхнюю грань (полигон, у которого z = 4), Tessellate Edge: Tension 0 → `TB_t0`; 25 → `TB_t25`; −25 → `TB_tm25`; 100 → `TB_t100`. Запишите значение Tension по умолчанию и диапазон поля.

**Cap, правила ID и SG.** Дура должна быть только внутри сетки, не у границы. В каждом варианте: `delete $*`, `o = buildGrid()`, затем команды таблицы, `polyop.deleteFaces o #{11}`, уровень Border, клик по границе дыры, Cap, `dumpPoly o "метка"`.

- CQ1 (ID): `tagFaces o`, затем `polyop.setFaceMatID o 7 20`, `polyop.setFaceMatID o 10 3`, `polyop.setFaceMatID o 12 9`, `polyop.setFaceMatID o 15 30` → `CQ1`.
- CQ2 (SG у всех = 1): `for f = 1 to 16 do (polyop.setFaceSmoothGroup o f 1)` → `CQ2`.
- CQ3 (SG у всех = 0): `for f = 1 to 16 do (polyop.setFaceSmoothGroup o f 0)` → `CQ3`.

## Результаты Теста 16 (Tessellate Tension и Cap, Max 2024)

**Tension (Tessellate, режим Edge).** По умолчанию 0, диапазон не ограничен (от −∞ до +∞). В режиме Face поле заблокировано.

Box 4×4×4 (1 сегмент), тесселяция верхнего полигона (z = 4) в режиме Edge:

| Tension | z центральной вершины |
| --- | --- |
| −25 | 3 |
| 0 | 4 |
| 25 | 5 |
| 100 | 8 |

Смещение линейно: `z = 4 + 4·Tension/100`. Сдвиг идёт по +Z, то есть наружу по нормали полигона (положительное значение даёт выпуклость). Вершины на серединах рёбер (9–12) не сместились ни при каком значении, они остаются на рёбрах. Остальная топология совпадает с Tension = 0, на боковые полигоны Tension не влияет.

В Тесте 15 на плоской сетке центры не сдвинулись вообще (смещение 0). Значит, смещение зависит от окружения полигона (углов к соседям), а не только от длины рёбер. Множитель 4 в Box может быть длиной ребра, высотой box, расстоянием до центров соседних полигонов и т.п.: на одном примере различить нельзя. Точная формула будет определена в Тесте 17.

**Cap (проверено на сетке 4×4, дыра строго внутри).** Дампы CQ1–CQ3 (CQ2 и CQ3 выполнялись поверх CQ1, Material ID сохранились):

- Топология: новый полигон повторяет контур дыры `(14,19,18,13)`, новых вершин нет, полигон дописывается в конец списка.
- Material ID: в CQ1 соседи имели ID 20 (полигон 7, снизу), 3 (полигон 10, слева), 9 (полигон 12, справа), 30 (полигон 15, сверху). Cap получил 20: это не минимальный, не максимальный и не частый ID, а ID соседа у замыкающего ребра контура Cap (гипотезу «сосед с наименьшим номером» опроверг Тест 17: см. «Результаты Теста 17»).
- Smoothing Group: CQ1 → 1024 (бит, свободный во всём объекте; соседи используют 64, 512, 2048 и 32768), CQ2 (все остальные SG = 1) → 2, CQ3 (все SG = 0) → 1. Правило: **младший бит, не занятый ни одним полигоном объекта** (глобально, не только среди соседей). Поведение при полностью занятых 32 битах не проверялось.

```rust
/// Cap: заполнить дыру (граничный контур) одним полигоном (правило подтверждено на 8 сценах, Тесты 15–18).
/// Индекс ребра в Max (эмпирически): обход полигонов по порядку, рёбра каждого
/// полигона (loop[i], loop[i+1]); ребро получает номер при первом появлении.
fn cap(mesh: &mut PolyMesh, border_edges: &HashSet<Edge>) {
    let order = mesh.edge_first_appearance_order();            // HashMap<Edge, usize>
    let start = border_edges.iter().min_by_key(|e| order[*e]).unwrap();
    // соседний полигон проходит ребро a -> b, Cap проходит b -> a
    let (face, a, _b) = mesh.face_owning_edge(start);
    let mat_id = mesh.faces[face].mat_id;
    // контур Cap начинается с a и идёт по границе в направлении, противоположном
    // обходу соседних полигонов; замыкающее ребро контура loop[n-1] -> loop[0] и есть start
    let loop_ = mesh.trace_border_loop_from(a, border_edges);
    let used: u32 = mesh.faces.iter().fold(0, |acc, f| acc | f.smoothing_groups);
    let sg = (0..32).map(|b| 1u32 << b).find(|bit| used & bit == 0).unwrap_or(0);
    mesh.faces.push(Face { verts: loop_, mat_id, smoothing_groups: sg });
}

/// Tessellate Edge: новое положение центра (гипотеза, совпала со всеми 8 сценами Box из Тестов 16–18;
/// уточняется Тестом 19). Направление — не нормаль полигона, а векторная сумма по рёбрам.
fn tessellate_edge_center(mesh: &PolyMesh, face: FaceId, tension: f32) -> Vec3 {
    let p = mesh.face_positions(face);
    let n = p.len();
    let c = p.iter().copied().sum::<Vec3>() / n as f32;
    let mut sum = Vec3::ZERO;
    for e in 0..n {
        let mid = (p[e] + p[(e + 1) % n]) * 0.5;
        if let Some(nb) = mesh.neighbor_across_edge(face, e) {
            sum += 2.0 * (mesh.face_centroid(nb) - mid);   // рёбра без соседа дают 0
        }
    }
    c - sum / n as f32 * (tension / 100.0)
}
```

## Тест 17 — формула Tension и проверка правила ID у Cap

Скрипты те же: `helpers3.ms`, `dump_poly.ms`. Дампы идут в `C:\MaxDumps`.

**17А. Tension (5 дампов).** Для каждого варианта: `delete $*`, создать box, `convertToPoly o`, затем `select o`, `subObjectLevel = 4`, `o.EditablePoly.SetSelection #Face #{2}` (верхний полигон), Tessellate Settings → Edge, Tension = 100, OK, затем `dumpPoly o "метка"`.

| Метка | Box |
| --- | --- |
| TH2 | `box length:4 width:4 height:2 lengthsegs:1 widthsegs:1 heightsegs:1` |
| TH8 | `box length:4 width:4 height:8 lengthsegs:1 widthsegs:1 heightsegs:1` |
| TW8 | `box length:8 width:8 height:4 lengthsegs:1 widthsegs:1 heightsegs:1` |
| TR84 | `box length:8 width:4 height:4 lengthsegs:1 widthsegs:1 heightsegs:1` |
| TSG1 | Box 4×4×4 как в Тесте 16, перед тесселяцией выполнить `for f = 1 to 6 do polyop.setFaceSmoothGroup o f 1` |

**17Б. Cap на Box (2 дампа).** `delete $*`, box 4×4×4 (1 сегмент), `convertToPoly o`, `polyop.deleteFaces o #{2}` (верхний полигон), уровень Border, клик по границе, Cap, `dumpPoly o "CB_top"`. Затем то же самое, но `polyop.deleteFaces o #{1}` (нижний полигон), метка `CB_bot`.

Ожидание по гипотезам: Material ID нового полигона = ID соседа с наименьшим индексом (передняя грань, ID 5), SG = 1 (бит 1 в box свободен).

## Результаты Теста 17 (Tension и Cap на Box, Max 2024)

**Нумерация полигонов у Box после convertToPoly:** 1 — низ (ID 2), 2 — верх (ID 1), 3 — перед (ID 5), 4 — право (ID 4), 5 — зад (ID 6), 6 — лево (ID 3). Вершины 1–4 внизу (z = 0), 5–8 вверху. В инструкции Теста 17 верх был ошибочно указан как полигон 6 (это левая грань); в 17Б из-за этого в CB\_top удалился левый полигон. Инструкция исправлена на `#{2}`, а дамп CB\_top оказался полезен как ещё одна точка данных (удалён левый полигон).

**Tension (Edge, Tension = 100, верхний полигон).** Смещение центральной вершины по нормали:

| Сцена | Смещение центра |
| --- | --- |
| Box 4×4×2 (TH2) | +2 |
| Box 4×4×8 (TH8) | +8 |
| Box 8×8×4 (TW8) | +4 |
| Box 8×4×4 (TR84) | +4 |
| Box 4×4×4, все SG = 1 (TSG1) | +4 |

Вывод: смещение равно `Tension/100 × H`, где H — «глубина» соседних полигонов под плоскостью (высота box). От размеров основания (TW8, TR84) и от Smoothing Groups (TSG1) оно не зависит. Вершины на серединах рёбер не сдвигаются ни в одной сцене. Для ортогональных соседей разные формулы H (длина боковых рёбер, глубина центров соседей, умноженная на 2) совпадают, различать их будет Тест 18.

**Cap, правило Material ID уточнено.** Данные:

| Сцена | Контур Cap | Соседи (ID) | Результат |
| --- | --- | --- | --- |
| Сетка, дыра (CQ1) | (14,19,18,13) | справа 9, сверху 30, слева 3, снизу 20 | 20 (ребро 13–14) |
| Box, удалён низ (CB\_bot) | (3,4,2,1) | зад 6, право 4, перед 5, лево 3 | 3 (ребро 1–3, лево) |
| Box, удалено лево (CB\_top) | (1,5,7,3) | перед 5, верх 1, зад 6, низ 2 | 2 (ребро 3–1, низ) |

Гипотезы «наименьший ID», «ID соседа с наименьшим индексом» и «ID соседа у ребра с наименьшей парой вершин» опровергнуты. Во всех трёх случаях (и в Тесте 15) ID берётся у полигона, прилегающего к **замыкающему ребру контура** (`loop[n-1] → loop[0]`). С какой вершины Max начинает контур, пока не ясно (14, 3 и 1 не совпадают с «минимальной» вершиной), это определяет Тест 18Б.

SG во всех сценах подтвердил правило «младший бит, не занятый ни одним полигоном объекта»: CB\_bot и CB\_top → 1 (SG 1 в box не используется).

## Тест 18 — формула глубины H для Tension и начало контура Cap

**18А. Tension на неортогональных соседях (5 дампов).** Везде: `delete $*`, создать указанный объект, затем `select o`, `subObjectLevel = 4`, выделить верхний полигон, Tessellate Settings → Edge, Tension = 100, OK, затем `o = selection[1]` и `dumpPoly o "метка"`. Для box верхний полигон — `o.EditablePoly.SetSelection #Face #{2}`.

Box везде `o = box length:4 width:4 height:4 lengthsegs:1 widthsegs:1 heightsegs:1` + `convertToPoly o`, затем:

| Метка | Подготовка |
| --- | --- |
| TF1 (верх уже, стороны наклонены внутрь) | `for v in #(5,6,7,8) do (p = polyop.getVert o v; polyop.setVert o v [p.x*0.5, p.y*0.5, p.z])` |
| TF2 (верх шире, нависает) | то же, но `[p.x*1.5, p.y*1.5, p.z]` |
| TF3 (верх наклонён) | `for v in #(5,6) do (p = polyop.getVert o v; polyop.setVert o v [p.x, p.y, 2])` |
| TN1 (у верха один сосед) | `polyop.deleteFaces o #{3,4,5}` (перед, право, зад); остаётся левая грань |
| TH6 (шестиугольный верх) | вместо box: `o = cylinder radius:2 height:4 sides:6 heightsegs:1 capsegs:1`, `convertToPoly o`; верхний полигон: `b = 1`, `for f = 1 to polyop.getNumFaces o do if (polyop.getFaceCenter o f).z > (polyop.getFaceCenter o b).z do b = f`, `o.EditablePoly.SetSelection #Face #{b}` |

Если у цилиндра верх оказался набором треугольников, а не одним n-угольником, напишите об этом.

**18Б. Начало контура Cap (4 дампа).** Box 4×4×4 как в Тесте 16. Для k = 2, 3, 4, 5: `delete $*`, создать box, `convertToPoly o`, `polyop.deleteFaces o #{k}`, уровень Border, клик по границе, Cap, `o = selection[1]`, `dumpPoly o "CB_dk"` (метки CB\_d2 … CB\_d5). Вместе с уже имеющимися CB\_bot (k = 1) и CB\_top (k = 6) получатся все шесть случаев.

## Результаты Теста 18 (Tension на неортогональных соседях и начало контура Cap)

**Tension (Edge, Tension = 100, верхний полигон Box 4×4×4, сдвиг центра от среднего по вершинам):**

| Сцена | Центр до / после | Сдвиг |
| --- | --- | --- |
| TF1: верх сужен до ±1, бока наклонены внутрь | (0,0,4) → (0,0,8) | (0,0,+4) |
| TF2: верх расширен до ±3, нависает | (0,0,4) → (0,0,8) | (0,0,+4) |
| TF3: верх наклонён (передние вершины z = 2, задние z = 4) | (0,0,3) → (0,0,6) | (0,0,+3) |
| TN1: у верха только один сосед (левый) | (0,0,4) → (0,0,5) | (0,0,+1) |

Наблюдения:

- Сдвиг **не по нормали полигона**. В TF3 нормаль наклонена к оси Y, а сдвиг чисто по Z. Не зависит он и от длины боковых рёбер: в TF1 и TF2 рёбра длиной √18 ≈ 4,243, а сдвиг равен 4.
- Вершины на серединах рёбер во всех сценах остаются на рёбрах.
- TN1: рёбра без соседа (граница сетки) дают нулевой вклад, а сумма делится на число всех рёбер полигона (1/4 от полного сдвига в 4 на боксе).

**Рабочая формула (верна для всех 9 сцен Box из Тестов 16–18):** `center' = c − (Tension/100) · (1/n) · Σ_e 2·(centroid(neighbor_e) − mid(e))`, где c — среднее вершин полигона, n — число его рёбер, mid(e) — середина ребра, neighbor\_e — полигон за этим рёбром (если его нет, слагаемое = 0). Отдельно не проверено: в плоскости полигона сдвиг (корневой полигон сетки с двумя соседями), нечётные n-угольные соседи (вариант «центроид соседа» против «рёбра в концах общего ребра»; для четырёхугольников они тождественны) и шестиугольный полигон. TH6 в этом тесте не был тесселирован (в дампе исходный цилиндр), повторяется в Тесте 19.

**Cap, правило замыкающего ребра раскрыто полностью.** Дампы CB\_d2, CB\_d3, CB\_d4 (CB\_d5 без Cap, не нужен). Все шесть случаев Box (удалён полигон 1, 2, 3, 4 или 6) и оба сеточных совпадают с правилом:

1. Пронумеруйте рёбра в порядке первого появления: обходим полигоны по номерам (до удаления), рёбра каждого — `(loop[i], loop[i+1])`.
2. Из рёбер границы дыры возьмите ребро с наименьшим таким номером. Его соседний полигон даёт Material ID.
3. Если сосед обходит это ребро как a→b, то контур Cap начинается с a и идёт по границе в направлении от a к следующей вершине не через b; последнее ребро контура (`loop[n-1] → loop[0]`) — это и есть b → a.

Проверка по дампам (ребро → ID соседа → контур): низ удалён: ребро 1–3 → ID 3 → (3,4,2,1); верх удалён: 5–6 → ID 5 → (6,8,7,5); перед удалён: 1–2 → ID 2 → (2,6,5,1); право удалено: 2–4 → ID 2 → (4,8,6,2); лево удалено: 1–3 → ID 2 → (1,5,7,3); сетка: 13–14 → ID 20 → (14,19,18,13). Rust `cap` в документе обновлён. Ранее высказанные гипотезы (наименьший индекс соседа, наименьший ID) опровергнуты.

## Тест 19 — Tension: плоскостной сдвиг, пятиугольный сосед, шестиугольник

Все варианты: Tessellate → Edge, Tension = 100. Перед `dumpPoly` выполняйте `o = selection[1]`.

- **TG1 (угловой полигон сетки).** `delete $*`, `o = buildGrid()`, `select o`, `subObjectLevel = 4`, `o.EditablePoly.SetSelection #Face #{1}`, Tessellate Edge, Tension 100, дамп `TG1`. По формуле центр должен уйти с (−1.5, −1.5) в (−1.75, −1.75) в плоскости. Если не уйдёт, формулу надо переделывать.
- **TG2 (полигон у края сетки).** То же, но `#{2}`, дамп `TG2`.
- **TP5 (пятиугольный сосед).** `delete $*`, `o = box length:4 width:4 height:4 lengthsegs:1 widthsegs:1 heightsegs:1`, `convertToPoly o`, затем `es = (polyop.getEdgesUsingVert o #{1}) * (polyop.getEdgesUsingVert o #{2})` и `polyop.divideEdge o (es as array)[1] 0.25` (в нижнем ребре передней грани появится вершина, передняя грань станет пятиугольником). Верхний полигон всё ещё `#{2}`, дамп `TP5`.
- **TH6 (повтор).** `delete $*`, `o = cylinder radius:2 height:4 sides:6 heightsegs:1 capsegs:1`, `convertToPoly o`, затем `b = 1`, `for f = 1 to polyop.getNumFaces o do if (polyop.getFaceCenter o f).z > (polyop.getFaceCenter o b).z do b = f`, `select o`, `subObjectLevel = 4`, `o.EditablePoly.SetSelection #Face #{b}`, Tessellate Edge Tension 100 (убедитесь, что операция применилась и число полигонов стало больше), дамп `TH6`.

## Результаты Теста 19 (Tessellate Tension: формула подтверждена)

- **TG1** (угловой полигон сетки, Tension 100): центр оказался в (−1.75, −1.75, 0), точно как предсказано формулой. Сдвиг чисто в плоскости, по нормали — нет.
- **TG2** (полигон у края, нижнее ребро без соседа): центр (−0.5, −1.5) → (−0.5, −1.75), предсказание формулы совпало точно.
- **TH6** (шестиугольная верхушка цилиндра высотой 4): центр (0,0,4) → (0,0,8), совпадает с формулой при n = 6. Полигон даёт 6 четырёхугольников `(mid[i-1], v[i], mid[i], center)`, соседние грани стали пятиугольниками.
- **TP5** был снят до Tessellate (в дампе только разбитое ребро низа: вершина 9 = (1,−2,0), передняя грань — пятиугольник). Предсказания для повтора: модель «центроид соседа» даёт центр (−0.1, 0, 8.2), модель «рёбра у концов общего ребра» — (0, 0, 8). Текущая реализация `tessellate_edge_center` использует центроид соседа, пока не проверено на нечётных соседях (неважно для четырёхугольников).

Итог: формула Tension в режиме Edge подтверждена на 12 сценах (Box, наклоны, угловой и краевой полигон сетки, n = 4 и n = 6), осталась одна мелочь (нечётный сосед TP5).

## Тест 20 — Detach и Attach

Скрипты: `helpers2.ms` (`buildGrid`), `helpers3.ms` (`tagFaces`), `dump_poly.ms`. Дампы в `C:\MaxDumps`. Перед каждым `dumpPoly` — `o = selection[1]` только для исходного объекта; новый объект берём по имени.

**20А. Detach в новый объект (2 дампа).** `delete $*`, `o = buildGrid()`, `tagFaces o`, `select o`, `subObjectLevel = 4`, `o.EditablePoly.SetSelection #Face #{6,7}`, кнопка Detach (Edit Geometry). В диалоге имя `D1`, «Детач в элемент» выключен, «Клон» (если есть) выключен. После OK: `o = getNodeByName "Plane001"` (имя сетки, если отличается — своё; узнать: `print o.name` до Detach), `dumpPoly o "DT_orig"`, `dumpPoly (getNodeByName "D1") "DT_new"`.

**20Б. Detach To Element (1 дамп).** То же, но в диалоге включить «Detach To Element». Дамп `DT_elem`.

**20В. Clone (если в диалоге есть галочка клона; 2 дампа).** Как 20А, но с включённым Clone: `DT_cl_orig` и `DT_cl_new`.

**20Г. Attach (1 дамп).** `delete $*`, `o = buildGrid()`, `tagFaces o`, `b = box length:2 width:2 height:2 pos:[5,0,0]`, `convertToPoly b`, `rotate b (eulerAngles 0 0 90)`, `select o`, `subObjectLevel = 0`, кнопка Attach → клик по box (если появится диалог, напишите что в нём), выйти из режима Attach (ESC), `o = selection[1]`, `dumpPoly o "AT"`.

**Повтор TP5 (1 дамп).** Как в Тесте 19, но после `divideEdge` верхний полигон `#{2}` должен быть тесселирован (Edge, Tension 100), затем дамп. В дампе должно быть 14 вершин.

## Результаты Теста 20 (частичные: Tessellate, Detach To Element, Attach)

**TP5 повтор (пятиугольный сосед).** Центр получился (−0.1, 0, 8.2), точно как у модели «центроид соседа». Формула Tension в `tessellate_edge_center` подтверждена полностью (13 сцен), Tessellate закрыт. Передняя грань стала шестиугольником `(1,9,2,6,10,5)`: середина ребра вставляется в соседа.

**Detach (в новый объект), сторона исходного объекта (дамп DT\_new, это не новый объект, а сетка после Detach):** полигоны 6 и 7 удалены, нумерация уплотнена (14 полигонов), ID и SG оставшихся не изменились, все 25 вершин остались (каждая используется соседями; удаление вершин, нужных только удалённым полигонам, эта сцена не проверяет). В канале UV остались 6 «сирот»-копий map-вершин (26–31, UV вершин 7, 8, 9, 12, 13, 14). Объяснение: Max сначала делает «Detach To Element», потом переносит элемент в новый объект, а геометрические копии вершин удаляются, а map-вершины остаются. Новый объект D1 не выгружался, требуется повтор (см. ниже).

**Detach To Element (DT\_elem):** требуемые вершины дублируются (для двух смежных полигонов 6 копий, общее ребро дублируется один раз), новые вершины 26–31 дописываются в порядке возрастания индекса оригинала (7, 8, 9, 12, 13, 14). Полигоны **остаются на тех же номерах** (6 и 7), просто теперь ссылаются на новые вершины: `(12,7,8,13)` → `(29,26,27,30)`. ID и SG не меняются. Канал UV: копии map-вершин 26–31 с тем же UV, карта-полигоны зеркалят геометрию. Если операцию повторить на тех же полигонах (уже отдельный элемент), геометрия не меняется, но каждый запуск добавляет ещё 6 map-вершин (дампы DT\_cl\_\*: 37 и 43 map-вершины, геометрия 31 вершина остаётся). Вывод: эти два дампа «клона» не сняты с чистой сцены и ничего не говорят о Clone, требуется повтор.

**Attach (AT):** диалога нет, кнопка Settings рядом открывает окно Attach List (выбор объектов по имени). Действия для клона: вершины присоединяемого объекта дописываются в конец (26–33) в исходном порядке и переводятся в локальные координаты основного (box в (5,0,0), повёрнут на 90°: начальная вершина (−1,−1,0) → (6,−1,0)); полигоны дописываются в конец (17–22) с сохранением Material ID и SG исходного объекта (без перенумерации и без пересчёта SG); цикл обхода полигонов не меняется. Если у присоединяемого объекта нет канала UV, для его полигонов создаются map-вершины 26–33, равные исходным локальным координатам вершин box до преобразования (например (−1,−1,0)) — важно для клона, чтобы не путать с нормальным UV.

## Тест 20 (повтор Detach): как не путаться с объектами

Причина путаницы: после Detach неясно, какой объект выбран и какая переменная `o` к нему относится. Решение: функция `dumpAll "метка"` из `helpers7.ms` выгружает ВСЕ Editable Poly объекты сцены в файлы `poly_dump_<метка>_<имя объекта>.txt`. После каждой операции — одна команда `dumpAll`, ничего выбирать не нужно. Каждый вариант начинать с `delete $*`, без Ctrl+Z и без повторных операций на одной сцене.

**ХА. Detach в новый объект.** 1) `delete $*`, `o = buildGrid()`, `tagFaces o`. 2) `select o`, `subObjectLevel = 4`, `o.EditablePoly.SetSelection #Face #{6,7}`. 3) Кнопка Detach → в диалоге имя `D1`; все галочки выключены, OK. 4) `dumpAll "XA"`. Ожидаются файлы `XA_<имя сетки>` и `XA_D1`.

**ХБ. Detach + Clone.** 1) то же со `delete $*`, сетка, `tagFaces`, выбор полигонов 6 и 7. 2) Detach → имя `D2`, включить галочку Clone (если её нет — скажите, какие галочки есть). 3) `dumpAll "XB"`.

## Результаты Теста 20 (продолжение): Detach в новый объект и Clone

**Detach (без Clone), сетка 4×4, полигоны 6 и 7 в объект D1:**

- Новый объект получает только вершины выбранных полигонов (6 штук), в **порядке возрастания индекса в исходном объекте** (вершины 7, 8, 9, 12, 13, 14 → 1–6). Полигоны переиндексируются в своём порядке (`(12,7,8,13)` → `(4,1,2,5)`), Material ID и SG **сохраняются** (6/32 и 7/64), не сбрасываются.
- UV: map-вершины нового объекта — 6 штук в том же порядке, что и геометрия; map-полигоны зеркалят геометрию.
- Трансформация нового объекта равна трансформации исходного (здесь тождественная), пивот не переносится в центр нового объекта, координаты вершин не меняются.
- Исходный объект: полигоны 6 и 7 удалены, нумерация сжата, все 25 вершин на месте (все используются соседями). В канале UV остались 6 неиспользуемых map-вершин (26–31), точные копии UV вершин 7, 8, 9, 12, 13, 14 в том же порядке (для клона не важно: стоит лишь не переиспользовать эти индексы).

**Detach с Clone (D2):** исходный объект **не меняется** (16 полигонов, 25 вершин) кроме 6 новых неиспользуемых map-вершин. Новый объект содержит те же 2 полигона с теми же ID и SG, но вершины пронумерованы **по порядку первого появления в контурах полигонов**: (−1,0), (−1,−1), (0,−1), (0,0), (1,−1), (1,0); полигоны `(1,2,3,4)` и `(4,3,5,6)`. То есть вершины нумеруются по-разному: при переносе в порядке индекса, при клоне — по обходу полигонов. Для геометрии это незначительный нюанс.

```rust
/// Detach полигонов в новый объект. clone=false: полигоны удаляются из источника.
fn detach_faces(src: &mut PolyMesh, faces: &BTreeSet<FaceId>, clone: bool) -> PolyMesh {
    // вершины: clone=false -> по возрастанию исходного индекса; clone=true -> по первому появлению в контурах
    let mut used: Vec<VertId> = Vec::new();
    for &f in faces { for &v in &src.faces[f].verts { if !used.contains(&v) { used.push(v); } } }
    if !clone { used.sort(); }
    let remap: HashMap<VertId, VertId> = used.iter().enumerate().map(|(i, &v)| (v, i)).collect();
    let mut out = PolyMesh::new();
    out.transform = src.transform;                       // пивот и трансформ не сдвигаются
    for &v in &used { out.verts.push(src.verts[v]); }
    for &f in faces {
        let mut nf = src.faces[f].clone();
        nf.verts = nf.verts.iter().map(|v| remap[v]).collect();   // ID, SG копируются как есть
        out.faces.push(nf);
    }
    if !clone { src.remove_faces(faces); src.remove_isolated_vertices_from(&used); } // нули в дампе: вершины, нужные соседям, остаются
    out
}
```

## Тест 21 — Grow, Shrink, Loop, Ring (один автоматический запуск)

Файл `test21.ms` сам строит сцены (сетка 4×4, Box 1 и 2 сегмента, цилиндр 6 граней), выбирает подобъекты, выполняет операции и пишет дампы выделения (`sel_dump_*.txt`) в папку `C:\MaxDumps`. Загрузить по очереди `dump_poly.ms`, `helpers2.ms`, `helpers5.ms`, затем `test21.ms` (Scripting → Run Script). Вручную ничего выделять не нужно. Если в Listener появится «ОШИБКА: операция ... не удалась», нужны вывод Listener и та метка; тогда сделаем эту операцию вручную.

Что измеряется: Grow (вершины, рёбра, полигоны; повторный вызов, угол и край сетки), Shrink (те же уровни), Loop и Ring (внутреннее и приграничное ребро сетки, Box с валентностью 3 в углах, цилиндр).

## Результаты Теста 21 (Grow, Shrink, Loop, Ring, Max 2024)

Кнопки вызываются из скрипта как `o.EditablePoly.ButtonOp #GrowSelection` / `#ShrinkSelection` / `#SelectEdgeLoop` / `#SelectEdgeRing` (обычные кнопки Selection rollout). Сетка 4×4: вершина = `(y+2)·5 + (x+2) + 1`.

**Grow (топологически, на один шаг за нажатие):**

- **Вершины:** добавляются все вершины, соединённые рёбром с выделенными. Из {13}: шаг 1 → 5 вершин («ромб»), шаг 2 → 13, шаг 3 → 21 (сеточное расстояние ≤3 по рёбрам). Из угла {1} → {1,2,6}; из краевой {3} → {2,3,4,8}.
- **Рёбра:** добавляются все рёбра, имеющие общую вершину с выделенными. Из ребра 12–13: шаг 1 → 7 рёбер, шаг 2 → 22 (точно замыкание по общей вершине, проверено расчётом).
- **Полигоны:** добавляются все полигоны, имеющие хотя бы одну общую вершину (включая диагональные соседи). Из полигона 6 → блок 3×3 (9 полигонов), затем все 16; из углового полигона 1 → {1,2,5,6}.

**Shrink:**

- **Вершины:** вершина остаётся, если выделены все вершины, соединённые с неё рёбрами. Блок 3×3 → {13} → пусто. Вершины 1–15 (3 ряда) → 1–10: краевые вершины сетки не штрафуются (у них просто меньше соседей).
- **Полигоны:** ряд полигонов 1–8 → 1–4; блоки {6,7,10,11} и {5–12} → пусто. Точное правило (соседи по рёбру или по вершине) уточняется в Тесте 22.
- **Рёбра:** все 12 рёбер блока 3×3 → пусто (точное правило тоже в Тесте 22).

**Loop (все рёбра цепочки в оба направления):**

- Внутреннее ребро 12–13 → вся строка (4 ребра), цепочка проходит через вершины валентности 4 прямо (к противоположному ребру в цикле) и останавливается на границе сетки.
- Граничное ребро 1–2 → вся граница вдоль этого края (4 ребра): через граничную вершину валентности 3 цепочка продолжается по границе (к следующему граничному ребру), на углу (валентность 2) останавливается.
- Box 1 сегмент: ребро 5–6 → только само ребро (вершины валентности 3 без границы останавливают).
- Box 2×2×2: среднее ребро верхней грани → замкнутое кольцо из 8 рёбер вокруг коробки; ребро вдоль жёсткого ребра коробки → 2 ребра (до углов валентности 3).
- Цилиндр (6 граней, 2 сегмента по высоте): вертикальное ребро → 2 ребра без перехода на крышки (крышка — n-угольник, валентность 3).

**Ring (рёбра, параллельные через четырёхугольные полигоны):**

- Ребро 12–13 → 5 рёбер (вертикальный столбец от низа до верха сетки, включая крайние граничные). Граничное ребро 1–2 → 5 рёбер первого столбца.
- Box 1 сегмент: ребро 5–6 → 4 параллельных ребра (кольцо вокруг коробки замыкается). Box 2×2×2: → 8 рёбер (кольцо). Цилиндр: вертикальное ребро → 6 рёбер (кольцо по всем 6 сторонам в одном ярусе).

```rust
/// Grow для вершин: соседи по ребру; для рёбер: общая вершина; для полигонов: общая вершина.
fn grow_verts(m: &PolyMesh, sel: &BitSet) -> BitSet {
    let mut out = sel.clone();
    for e in m.edges() { if sel.contains(e.a) || sel.contains(e.b) { out.insert(e.a); out.insert(e.b); } }
    out
}
fn grow_edges(m: &PolyMesh, sel: &BitSet) -> BitSet {
    let vs: BitSet = sel.iter().flat_map(|e| [m.edge(e).a, m.edge(e).b]).collect();
    m.edges_with_ids().filter(|(_, e)| vs.contains(e.a) || vs.contains(e.b)).map(|(i, _)| i).collect()
}
fn grow_faces(m: &PolyMesh, sel: &BitSet) -> BitSet {
    let vs: BitSet = sel.iter().flat_map(|f| m.faces[f].verts.clone()).collect();
    m.faces_with_ids().filter(|(_, f)| f.verts.iter().any(|v| vs.contains(*v))).map(|(i, _)| i).collect()
}
/// Shrink для вершин: остаётся вершина, у которой все вершины-соседи по рёбру выделены.
fn shrink_verts(m: &PolyMesh, sel: &BitSet) -> BitSet {
    sel.iter().filter(|&v| m.vert_neighbors(v).all(|n| sel.contains(n))).collect()
}

/// Loop от ребра: в оба направления.
/// валентность 4 -> противоположное ребро в цикле; граничная вершина валентности 3 (2 граничных ребра) ->
/// следующее граничное ребро; иначе стоп.
fn edge_loop(m: &PolyMesh, start: EdgeId) -> Vec<EdgeId> { /* шаг в обе стороны, до стопа или замыкания */ vec![] }
/// Ring: через каждый четырёхугольный полигон в противоположное ребро; не-четырёхугольник или граница — стоп.
fn edge_ring(m: &PolyMesh, start: EdgeId) -> Vec<EdgeId> { vec![] }
```

## Тест 22 — Shrink по рёбру/вершине и Loop/Ring через полюс и треугольники

Файл `test22.ms` (загружены те же `dump_poly.ms`, `helpers2.ms`, `helpers5.ms`; один Run Script). Метки: SV4 (все вершины кроме центра), SF4 (все полигоны кроме углового), SE2 (все рёбра кроме одного), LP4/RG3/LP5 (Loop и Ring через вершину валентности 5 и через треугольник после Tessellate Face), дамп `T22_tess`.

## Результаты Теста 22 (уточнения Shrink, Loop, Ring) — выбор подобъектов закрыт

**Shrink — точные правила:**

- **Вершины (SV4):** все вершины, кроме 13 → удалились 13 и её 4 соседа по рёбру (8, 12, 14, 18); диагональные (7, 9, 17, 19) остались. Правило: вершина остаётся, если выделены все вершины, соединённые с ней рёбром.
- **Полигоны (SF4):** все полигоны, кроме 16 → удалились также 11, 12, 15, то есть включая диагональный сосед 11. Правило: полигон остаётся, если выделены все полигоны, имеющие с ним хотя бы одну общую вершину (симметрично Grow).
- **Рёбра (SE2):** все рёбра, кроме 12–13 → 33 из 40, удалены 12–13 и 6 рёбер, имеющих с ним общую вершину. Правило: ребро остаётся, если выделены все рёбра, имеющие с ним общую вершину.

Итого Shrink — обратная операция к Grow: Grow(дополнение) = дополнение Shrink. В итоге `shrink(S) = ¬ grow(¬ S)`, где grow — тот же, что в Grow на том же уровне (вершины — по рёбру, рёбра и полигоны — по общей вершине); это удобная форма для реализации.

**Loop/Ring через полюс и треугольники** (сетка после Tessellate Face для полигона 6, у его угловых вершин валентность 5):

- Loop от ребра 6–7 и от ребра 7–8 → только само ребро: цепочка **останавливается на вершине валентности ≠ 4** (внутри сетки полюс стоп).
- Ring от ребра 7–8 → ребро и противоположное в четырёхугольнике ниже (2–3); со стороны треугольника цепочка **останавливается** (Ring проходит только через четырёхугольники).

**Tessellate (Face) подтверждён ещё раз:** полигон `(12,7,8,13)` → четыре треугольника `(12,7,26)`, `(7,8,26)`, `(8,13,26)`, `(13,12,26)` в конце списка, новая вершина 26 = центр, в канале UV вершина 26 с UV центра.

## Тест 23 — Bridge, Relax, Subdivision Surface (NURMS), один автоматический запуск

Файл `test23.ms`. Перед ним загружаются: `dump_poly.ms`, `build_tris.ms`, `build_quad.ms`, `helpers2.ms`, `helpers4.ms`, `helpers5.ms` (по очереди, Scripting → Run Script). Затем `test23.ms` целиком. Ничего выделять вручную не нужно.

Сцены и метки:

- **Bridge Polygon** (два квадрата 4×4 в z = 0 и z = 6, нормали смотрят друг на друга): BP1 (по умолчанию), BP2 (Segments 3), BP3/BP4 (Segments 4, Taper +50/−50), BP5/BP6 (Segments 4, Bias +50/−50), BP7/BP8/BP9 (Twist 1 = 1, Twist 2 = 1, Twist 1 = 2), BP10 (Segments 3, Smooth Threshold 5).
- **Bridge Border:** BB1, BB2 (Segments 2). **Bridge Edge:** BE1, BE2 (Segments 3, Taper 30, Bias 20).
- **Relax** (сетка 4×4 с возмущёнными вершинами): RL\_base (до), RL1 (Amount 0.5, Iterations 1, Hold Boundary Points вкл), RL2 (Amount 1), RL3 (Iterations 3), RL4 (Hold Boundary выкл), RL5 (Amount −0.5), RL6 (Hold Outer Points вкл), RL7 (Amount 0.25), RL8 (выделена одна вершина 13).
- **Subdivision Surface (NURMS)** через `snapshotAsMesh`: NU1 (Box, Iterations 1), NU2 (Iterations 2), NU3 (Smoothness 0.5), NU4 (Smoothness 0), NU5 (сетка 4×4 — поведение на границе).

Имена свойств (по справке Autodesk): `bridgeSegments`, `bridgeTaper`, `bridgeBias`, `bridgeSmoothThreshold` (45), `bridgeAdjacentAngle` (45), `bridgeReverseTriangle`, `bridgeTwist1/2`; `relaxAmount` (0.5), `relaxIterations` (1), `relaxHoldBoundaryPoints` (true), `relaxHoldOuterPoints` (false); `surfSubdivide`, `iterations`, `surfaceSmoothness`. Если какое-то свойство в Max 2024 называется по-другому, скрипт напечатает в Listener «свойство ... не установлено» с текстом ошибки, этот вывод нужно прислать вместе с дампами.

## Результаты Теста 23 (Bridge, Relax, NURMS)

**Оговорка по сцене Bridge.** `polyop.flipNormals` в `test23.ms` не развернул верхний квадрат: оба смотрели в +Z, и боковые грани получились перекрученными. Правила ниже (сегменты, Taper, Twist, порядок, SG) измерены на этой сцене; парование вершин при встречных нормалях — в результатах Теста 24.

**Bridge (полигоны и границы), S сегментов:**

- Кольцо k (t = k/S) — линейная интерполяция спаренных вершин: `P_i(t) = lerp(A_i, B_i, t)`.
- Taper: кольцо масштабируется от своего центра C: `P' = C + (P − C)·(1 + Taper·t·(1−t))`. Taper берётся как есть, без деления на 100 (проверено ±50).
- Bias при Taper = 0 не влияет ни на что (±50). Формула Bias вместе с Taper — в результатах Теста 24.
- Выбранные полигоны удаляются. Новые вершины идут кольцо за кольцом, боковые грани дописываются в конец: все стороны одного кольца, затем следующего.
- Боковая грань: `(a_k, a_k+1, b, b')`, где (b, b’) — ребро второго контура в его собственном направлении; второй контур обходится в обратную сторону.
- Twist 1 = n сдвигает начало первого контура на n рёбер, Twist 2 = n — второго.
- SG боковых граней: два младших свободных бита объекта, чередуются по сторонам; вдоль сегментов сторона сохраняет свой бит. Порог Smooth 5 при 90° между сторонами ничего не меняет. Material ID — в результатах Теста 24.

**Bridge Edge:** только сегменты (линейная интерполяция). Taper и Bias не действуют. Грань получает один свободный бит SG.

**Relax (совпадает точно):** `P' = P + Amount·(avg(соседи по ребру) − P)`, все вершины обновляются одновременно (Jacobi), Iterations повторяет шаг. Amount < 0 раздувает. Hold Boundary Points фиксирует граничные вершины. Двигаются только выделенные. Правило Hold Outer Points — в результатах Теста 24.

**NURMS (Use NURMS Subdivision):**

- При Smoothness 1.0 это стандартный Catmull-Clark: Box, 1 и 2 итерации совпали (26 и 98 вершин, расхождение до 5e-6).
- На открытой сетке прямая граница и угловые вершины остаются на месте: угол не скругляется.
- Smoothness 0.5 и 0.0 на кубе не подразбивают вовсе (8 вершин). Порог адаптивности — в результатах Теста 24.

## Результаты Теста 24 (Bridge, Bias, Relax, NURMS)

Прогон без ошибок. Формулы ниже проверены по дампам Max 2024.

**Bridge при встречных нормалях**

- Равное число вершин: пары выбираются по геометрии, а не по номерам вершин. Повороты 10° и 40° дают ту же пару, 50°, 100° и 180° переключают на ближайшую по углу. Порядок создания полигонов не важен. Случай ровно 45° не измерен.
- Разное число вершин n < K: все промежуточные кольца имеют K вершин. Треугольники (K − n штук) появляются только в полосе у меньшей границы.
- Пары при разном числе: вершина i большего кольца идёт к вершине ceil(i·n/K) меньшего, по кругу от стартовой пары (проверено 3/4, 5/4, 6/4, 8/4). Правило выбора стартовой пары не установлено.
- Промежуточные вершины лежат на линейной интерполяции пары.
- Material ID у Bridge Polygon берётся не из удаляемых полигонов, а из соседних граней (см. Тест 26). Без соседних граней получается 1.
- Material ID у Bridge Border: ID одной из соседних граней + 1 (см. Тест 26).
- Группы сглаживания: два бита чередуются по кольцу. У Border они не совпадают с битами соседних граней (получено 4 и 8 при соседних 1 и 2).

**Bias вместе с Taper** (21 комбинация, отклонение до 3e-5)

```
t = k / Segments
p = 1 / (1 - log2(1 - |Bias| / 100))
u = Bias <= 0 ? 1 - (1 - t)^p : 1 - t^p
s = 1 + Taper * u * (1 - u)
P' = C + (P - C) * s      // C - центр кольца; s < 0 выворачивает кольцо
```

Положение колец вдоль моста от Bias не меняется. Значения Bias ±100 не измерялись.

**Relax, Hold Outer Points**

Вершина удерживается, если сумма внутренних углов граней при ней меньше 360°. Вогнутый угол грани считается как 360° − θ. Набор удерживаемых пересчитывается на каждой итерации. Случай ровно 360° не измерен.

```rust
for _ in 0..iterations {
    let held: Vec<bool> = (0..n)
        .map(|v| hold_outer && interior_angle_sum(&pos, v) < std::f32::consts::TAU)
        .collect();
    pos = (0..n)
        .map(|v| if held[v] || !selected[v] || (hold_boundary && boundary[v]) { pos[v] }
                 else { pos[v] + (neighbor_avg(&pos, v) - pos[v]) * amount })
        .collect();
}
```

**NURMS, Smoothness < 1 (адаптивность)**

- Ребро считается острым, если Smoothness > (1 + cos θ) / 2, где θ - угол между нормалями углов двух граней в вершине (уточнено Тестом 42).
- Пороги: θ = 15° → 0.983, 30° → 0.933, 45° → 0.854, 60° → 0.75, 90° → 0.5, 120° → 0.25, 150° → 0.067.
- Вершина подразбивается, если у неё есть хотя бы одно острое ребро. Ребро получает серединную точку, если подразбивается хотя бы один его конец.
- Неподразбиваемые вершины не двигаются. При Smoothness 1.0 подразбивается всё, включая плоские участки.
- Не измерено: частичное подразбиение при 2+ итерациях (одна итерация проверена Тестом 42).

## Результаты Теста 25 (Bridge: остатки)

**Пары вершин при разном числе n < K**

- Второе кольцо поворачивается под лучшее геометрическое совмещение. Распределение лишних вершин закреплено за номерами вершин первого кольца (первой созданной грани).
- Первое кольцо меньшее: вершина j большего идёт к вершине ceil(j·n/K) меньшего (проверено 4/3 и 4→5, 6, 7).
- Первое кольцо большее, вершины с общей парой (номера с 0): 4→3: {1,2}; 5→4: {1,2}; 6→4: {1,2} и {4,5}; 7→4: {0,1}, {2,3}, {5,6}.
- Ничья ровно 45°: результат зависит от внутренней нумерации вершин. В клоне достаточно любого детерминированного выбора.

**Четыре полигона:** соединяются геометрически, с наименьшей суммой расстояний между парами, порядок создания не важен.

**Twist** берётся по модулю числа вершин, отрицательные значения допустимы.

**Smooth (порог):** соседние боковые грани получают общую группу, если угол между их нормалями меньше порога. Иначе два бита чередуются. Ровно на пороге результат неустойчив.

**Reverse Triangulation:** на скрученных мостах (0°, ±30°) триангуляция не изменилась.

**Bridge Edge с разным числом рёбер**

- Квадов столько же, сколько рёбер на большей стороне.
- Лишние треугольники в полосе у короткой стороны сходятся веером в одну её крайнюю вершину.
- Все новые грани получают одну группу сглаживания.

**Ещё открыто:** Bridge Adjacent и Material ID разобраны в Тесте 26.

## Результаты Теста 26 (Bridge: Adjacent и Material ID)

**Bridge Polygon, Material ID:** новые грани получают ID граней, окружающих отверстия. Проверено 6 вариантов туннеля в коробке: окружение 7, 3 или 1, крышки с любыми другими ID - результат всегда равен ID окружения. Случай с разными ID вокруг отверстия не измерен.

**Bridge Border, Material ID:** во всех замерах результат равен ID одной из соседних граней + 1, все новые грани получают один ID. Какая соседняя грань берётся, по замерам не установлено: это зависит от внутреннего порядка. Прибавка 1 похожа на ошибку Max; в клоне решить, повторять ли её.

**Bridge Edge, Adjacent** (дыра в плоскости, соседние рёбра под 90°):

- Adjacent 91 и 180: два соседних ребра соединяются треугольником.
- Adjacent 0, 45, 89 с двумя соседними рёбрами: объект исчезает из сцены при вызове Bridge из скрипта.
- Все 12 рёбер дыры: объект исчезает при 0, 45, 89 и 91.
- Для клона: если соединять нечего, оставлять объект без изменений. Значение Adjacent сравнивать с углом между рёбрами: соединять, если угол не больше Adjacent. Это расходится со справкой Autodesk (там минимальный угол), поэтому правило не считать подтверждённым.

## Результаты Теста 27 (Break)

Проверено через `polyop.breakVerts` на 13 сценах (Plane 4×4, Box, Sphere, «бабочка»). Модель ниже воспроизвела грани, вершины, число рёбер и число map-вершин во всех 13 случаях без расхождений.

### Правило

- Выделенные вершины обрабатываются по возрастанию номера.
- Для вершины берутся все грани, которые её используют, по возрастанию номера. Первая грань сохраняет старую вершину, каждая следующая получает новую копию в конце списка вершин.
- Копии стоят в той же точке, без смещения.
- Соседство граней и выделение соседних вершин не влияют: отдельную копию получает каждый угол грани.
- Вершина с одной гранью (например, угол Plane) не меняется.
- Вершина, соединяющая две грани без общего ребра («бабочка»), тоже разделяется: V +1, E без изменений.

Число новых вершин равно сумме (число граней вершины − 1). Число новых рёбер равно числу внутренних рёбер (с двумя гранями), у которых разорван хотя бы один конец.

| Сцена | V | E |
| --- | --- | --- |
| Plane, внутренняя вершина | 25 → 28 | 40 → 44 |
| Plane, вершина на краю | 25 → 26 | 40 → 41 |
| Plane, угол | без изменений | без изменений |
| Plane, две соседние | 25 → 31 | 40 → 47 |
| Plane, все вершины | 25 → 64 | 40 → 64 |
| Box, один угол | 8 → 10 | 12 → 15 |
| Box, все вершины | 8 → 24 | 12 → 24 |
| Sphere (8 сегментов), полюс | 26 → 33 | 56 → 64 |

### Что сохраняется

- Номера граней, порядок углов, Material ID и группы сглаживания не меняются. Мёртвых вершин не появляется.
- UV: на каждую новую вершину создаётся новая map-вершина в том же порядке, даже если у угла уже была своя (Box с отдельными UV-островами). Старая map-вершина тогда остаётся неиспользуемой.
- Выделение: выделенными остаются только исходные вершины, новые копии не выделены.

### Rust

```rust
/// faces[f] — номера вершин грани; uv[f] — map-вершины тех же углов.
fn break_verts(
    pos: &mut Vec<[f32; 3]>,
    map: &mut Vec<[f32; 3]>,
    faces: &mut [Vec<usize>],
    uv: &mut [Vec<usize>],
    selected: &std::collections::BTreeSet<usize>,
) {
    for &v in selected {
        let mut first = true;
        for f in 0..faces.len() {
            let Some(c) = faces[f].iter().position(|&x| x == v) else { continue };
            if first {
                first = false;
                continue;
            }
            faces[f][c] = pos.len();
            pos.push(pos[v]);
            let m = uv[f][c];
            uv[f][c] = map.len();
            map.push(map[m]);
        }
    }
}
```

Рёбра после этого перестраиваются по граням. Для большой сетки вместо перебора всех граней нужен список граней вершины, отсортированный по номеру.

### Не проверено

- Кнопка Break в интерфейсе: возможны отличия от `polyop.breakVerts`, прежде всего в выделении после операции.
- Нумерация новых рёбер, значения UV-координат, остальные map-каналы.
- Изолированная вершина без граней.
- Выбирает ли Max первую грань по номеру или по внутреннему списку граней вершины: в тестах они совпадают.

## Результаты Теста 28 (Split)

Проверено 13 сцен (Plane 4×4, Box) двумя способами: `polyop.splitEdges` и `EditablePoly.splitEdges`. Результаты обоих совпали. Модель ниже воспроизвела все 26 прогонов: вершины, их нумерацию, грани и рёбра. Правило выбора «кто оставляет старую вершину» подобрано по этим же данным.

### Что разделяется

- Для каждой вершины веер граней режется по разрезаемым рёбрам. Край сетки тоже считается разрезом.
- Если веер распался на k частей, появляется k − 1 новых вершин в той же точке.
- Одно внутреннее ребро, у которого оба конца внутренние, не меняет ничего. Так же не меняют ничего одно краевое ребро и одно ребро Box.
- Ребро раздваивается, только если разделился хотя бы один его конец.
- Вершины посередине рёбер не добавляются, хотя в справке MAXScript для `splitEdges` сказано о разделении посередине.

| Сцена | V | E |
| --- | --- | --- |
| Два ребра по прямой | 25 → 26 | 40 → 42 |
| Ребро от края внутрь (один конец на краю) | 25 → 26 | 40 → 41 |
| Крест из 4 рёбер | 25 → 28 | 40 → 44 |
| Весь ряд из 4 рёбер | 25 → 30 | 40 → 44 |
| Контур квада | 25 → 29 | 40 → 44 |
| Все рёбра Plane | 25 → 64 | 40 → 64 |
| Контур верха Box | 8 → 12 | 12 → 16 |
| Все рёбра Box | 8 → 24 | 12 → 24 |

### Нумерация

- Вершины обрабатываются по возрастанию номера, новые добавляются в конец.
- Веер обходится против часовой стрелки (вид снаружи).
- У краевой вершины обход начинается сразу после разрыва. У внутренней в тестах подошло начало от ребра к соседу с наименьшим номером.
- Первая часть, начинающаяся с разреза, сохраняет старую вершину. Следующие получают новые по порядку обхода. Это **не** то же правило, что у Break.
- Старый номер ребра остаётся за первой гранью ребра. Копии для второй грани добавляются в конец по возрастанию номера исходного ребра.

### Атрибуты

- Material ID, группы сглаживания и номера граней не меняются.
- Map-вершины UV **не** разделяются: грани продолжают ссылаться на прежние. Этим Split отличается от Break.
- Выделенными остаются только исходные номера рёбер, новые копии не выделены.

### Rust

Код скомпилирован и дал те же грани и число вершин во всех 13 сценах.

```rust
use std::collections::{BTreeMap, BTreeSet};

/// Ребро без направления: (меньшая вершина, большая).
pub type Edge = (usize, usize);
pub fn edge(a: usize, b: usize) -> Edge { (a.min(b), a.max(b)) }

/// faces[f] — вершины грани против часовой стрелки (вид снаружи).
/// Только манифолдная сетка: по одному вееру граней на вершину.
pub fn split_edges(pos: &mut Vec<[f32; 3]>, faces: &mut [Vec<usize>], cut: &BTreeSet<Edge>) {
    let src = faces.to_vec();
    // вершина -> { следующая по грани -> (предыдущая, грань) }
    let mut fans: BTreeMap<usize, BTreeMap<usize, (usize, usize)>> = BTreeMap::new();
    for (f, vs) in src.iter().enumerate() {
        let n = vs.len();
        for i in 0..n {
            fans.entry(vs[i]).or_default().insert(vs[(i + 1) % n], (vs[(i + n - 1) % n], f));
        }
    }
    for (v, fan) in fans {
        let prevs: BTreeSet<usize> = fan.values().map(|s| s.0).collect();
        // край: первый сектор после разрыва; иначе ребро к младшему соседу
        let open = fan.keys().copied().find(|n| !prevs.contains(n));
        let start = open.unwrap_or_else(|| *fan.keys().next().unwrap());
        let mut sectors = Vec::new(); // (начинается с разреза?, грань)
        let mut n = start;
        while let Some(&(prev, f)) = fan.get(&n) {
            sectors.push((cut.contains(&edge(v, n)) || open == Some(n), f));
            n = prev;
            if n == start { break; }
        }
        let Some(first) = sectors.iter().position(|s| s.0) else { continue };
        sectors.rotate_left(first);
        let mut copy = v;
        for (i, &(blocked, f)) in sectors.iter().enumerate() {
            if i > 0 && blocked {
                copy = pos.len();
                pos.push(pos[v]);
            }
            if copy != v {
                let c = src[f].iter().position(|&x| x == v).unwrap();
                faces[f][c] = copy;
            }
        }
    }
}
```

### Не проверено

- Кнопка Split в интерфейсе: `ButtonOp #Split` из скрипта не распознаётся.
- Неманифолдные случаи («бабочка», ребро с тремя гранями).
- Начало обхода у внутренней вершины на сетках с другой нумерацией. Влияет только на номера, не на форму.

## Результаты Теста 29 (Insert Vertex)

Проверено 15 случаев (Plane 4×4, Box): `polyop.divideEdge` (7 на Plane и 1 на Box), `EditablePoly.insertVertexInEdge` (1) и `polyop.divideFace` (6). Модель и код на Rust воспроизвели позиции, нумерацию, грани, UV, Material ID и группы сглаживания во всех 15. Для `divideFace` позиция новой вершины бралась из дампа, она разобрана отдельно ниже.

### Вершина на ребре

- Позиция: v1 + (v2 − v1)·t, где (v1, v2) — вершины ребра в порядке его хранения, а не в порядке выбора.
- t **не ограничивается**: при 1.5 вершина уходит за конец ребра. При t = 0 или 1 появляется совпадающая вершина и ребро нулевой длины.
- Новая вершина получает следующий номер. Старое ребро становится (v1, новая), новое ребро (новая, v2) добавляется в конец.
- Вершина вставляется между концами ребра во все грани с этим ребром. Число граней не меняется, квад становится пятиугольником.
- UV интерполируются с тем же t. На UV-шве (Box) у каждой стороны своя новая map-вершина, без шва она общая.
- `insertVertexInEdge` дал тот же результат, что и `divideEdge`.

### Вершина внутри грани

- Грань заменяется n треугольниками (vᵢ, vᵢ₊₁, новая) в порядке вершин грани. Они добавляются в конец, а старая грань помечается удалённой.
- Треугольники наследуют Material ID и группы сглаживания старой грани.
- Новые рёбра по порядку: (v₁, c), (c, v₀), затем (vᵢ, c) для i = 2…n−1.
- UV новой вершины соответствуют её итоговой позиции на грани.
- Точка над гранью проецируется на неё.
- Точка на ребре грани не обрабатывается особо: получается вырожденный треугольник.
- Точка (1.5, −0.5) вне квада с x от 0 до 1 дала (1, −0.667), а не ближайшую (1, −0.5). Это совпадает с обрезкой отрицательных барицентрических координат в треугольнике (8, 9, 14). Гипотеза по одной точке.

### Rust

```rust
use std::collections::HashMap;

pub type P = [f32; 3];

#[derive(Clone)]
pub struct Face {
    pub verts: Vec<usize>, // против часовой стрелки
    pub uv: Vec<usize>,    // map-вершины тех же углов
    pub mat: u16,
    pub sg: u32,
}

fn lerp(a: P, b: P, t: f32) -> P {
    std::array::from_fn(|i| a[i] + (b[i] - a[i]) * t)
}

/// Вершина на ребре (a, b); порядок a -> b задаёт само ребро.
/// t не ограничивается: вне [0, 1] точка уходит за концы ребра, как в Max.
pub fn divide_edge(pos: &mut Vec<P>, map: &mut Vec<P>, faces: &mut [Face], a: usize, b: usize, t: f32) -> usize {
    let new = pos.len();
    pos.push(lerp(pos[a], pos[b], t));
    let mut made = HashMap::new(); // (uv у a, uv у b) -> новая map-вершина
    for f in faces.iter_mut() {
        let n = f.verts.len();
        let Some(i) = (0..n).find(|&i| {
            let (x, y) = (f.verts[i], f.verts[(i + 1) % n]);
            (x == a && y == b) || (x == b && y == a)
        }) else { continue };
        let j = (i + 1) % n;
        let (ia, ib) = if f.verts[i] == a { (i, j) } else { (j, i) };
        let key = (f.uv[ia], f.uv[ib]);
        let m = *made.entry(key).or_insert_with(|| {
            map.push(lerp(map[key.0], map[key.1], t));
            map.len() - 1
        });
        f.verts.insert(i + 1, new);
        f.uv.insert(i + 1, m);
    }
    new
}

/// Вершина внутри грани: грань заменяется веером треугольников.
/// p и uv уже должны лежать на поверхности грани.
pub fn divide_face(pos: &mut Vec<P>, map: &mut Vec<P>, faces: &mut Vec<Face>, f: usize, p: P, uv: P) -> usize {
    let new = pos.len();
    pos.push(p);
    let m = map.len();
    map.push(uv);
    let old = faces.remove(f);
    let n = old.verts.len();
    for i in 0..n {
        let j = (i + 1) % n;
        faces.push(Face {
            verts: vec![old.verts[i], old.verts[j], new],
            uv: vec![old.uv[i], old.uv[j], m],
            mat: old.mat,
            sg: old.sg,
        });
    }
    new
}
```

### Не проверено

- Кнопка Insert Vertex в интерфейсе (клик мышью).
- Неплоские и вогнутые грани, точка вне грани в общем случае.
- Дополнительные каналы map.

## Результаты Тестов 30–31 (Flip)

Проверены `polyop.flipNormals` (7 сцен) и `ButtonOp #FlipNormals` на уровнях Polygon и Element (по 7 сцен). Модель ниже совпала со всеми прогонами по вершинам, граням, UV, рёбрам и нормалям.

### Что меняется

- Порядок вершин грани меняется на обратный, первая вершина остаётся: (a, b, c, d) → (a, d, c, b). UV разворачиваются так же, нормаль меняет знак.
- Вершины, номера граней, Material ID и группы сглаживания не меняются.
- Ребро между двумя развёрнутыми гранями остаётся одним. Его направление берётся по первой грани ребра.
- Ребро между развёрнутой и неразвёрнутой гранями **раздваивается**: старый номер остаётся у первой грани ребра, копия для второй добавляется в конец по возрастанию исходного номера. Вершины остаются общими, поэтому получаются два открытых края на одном месте.

### Выделение

- Уровень Polygon: разворачиваются только выбранные грани. Кнопка даёт тот же результат, что и `polyop.flipNormals`.
- Уровень Element: выделение расширяется до целых элементов. Одна выбранная грань разворачивает весь элемент, поэтому раздвоенных рёбер не появляется.

### Rust

```rust
use std::collections::{BTreeMap, BTreeSet};

/// Разворот граней: порядок обхода обратный, первая вершина остаётся.
/// uv — map-вершины тех же углов, разворачиваются так же.
pub fn flip_faces(verts: &mut [Vec<usize>], uv: &mut [Vec<usize>], sel: &BTreeSet<usize>) {
    for &f in sel {
        verts[f][1..].reverse();
        uv[f][1..].reverse();
    }
}

/// Кнопка на уровне Element: выделение расширяется до целых элементов
/// (граней, связанных общими рёбрами).
pub fn grow_to_elements(verts: &[Vec<usize>], sel: &BTreeSet<usize>) -> BTreeSet<usize> {
    let mut by_edge: BTreeMap<(usize, usize), Vec<usize>> = BTreeMap::new();
    for (f, vs) in verts.iter().enumerate() {
        for i in 0..vs.len() {
            let (a, b) = (vs[i], vs[(i + 1) % vs.len()]);
            by_edge.entry((a.min(b), a.max(b))).or_default().push(f);
        }
    }
    let mut out = sel.clone();
    let mut queue: Vec<usize> = sel.iter().copied().collect();
    while let Some(f) = queue.pop() {
        let vs = &verts[f];
        for i in 0..vs.len() {
            let (a, b) = (vs[i], vs[(i + 1) % vs.len()]);
            for &g in &by_edge[&(a.min(b), a.max(b))] {
                if out.insert(g) {
                    queue.push(g);
                }
            }
        }
    }
    out
}
```

Код ищет соседей по паре вершин. В сетке с раздвоенными рёбрами соседство надо брать из таблицы рёбер.

### Не проверено

- Границы элемента после частичного разворота (есть ли связь через раздвоенные рёбра).
- Повторный Flip той же части: сливаются ли раздвоенные рёбра обратно.
- Режим Flip Normal по клику, дополнительные каналы map.

## Результаты Теста 32 (Make Planar)

Тесты 32 и 33 (сетка 4×4, искажённый куб, смешанная сетка с треугольником и вогнутой гранью, трансформированный объект, замкнутый куб), ошибок нет. Модель на Rust повторяет позиции с расхождением до 4,1e-6 (точность дампа); исключение — вырожденный случай «все рёбра куба».

### Общие правила

- Двигаются только вершины выделения: ортогональная проекция `p' = p − ((p − c)·n)·n` на **одну** плоскость, даже если части выделения не связаны.
- Грани, рёбра, номера, UV-индексы, Material ID, SG и выделение не меняются.
- Кнопка Make Planar (`ButtonOp #MakePlanar`) и `polyop.makeVertsPlanar` / `makeEdgesPlanar` / `makeFacesPlanar` дают одинаковый результат.

### Плоскость по уровням

| Уровень | Нормаль n | Точка c |
| --- | --- | --- |
| Вершины | нормированная сумма нормалей выбранных вершин | среднее выбранных вершин |
| Рёбра | сумма по рёбрам нормированных (сумма единичных нормалей смежных граней) | среднее середин выбранных рёбер (общая вершина считается по разу на каждое ребро) |
| Полигоны | сумма векторных площадей граней (Ньюэлл) | среднее по углам выбранных граней (вершина считается по разу на каждую грань) |

Нормаль вершины здесь: сумма единичных нормалей прилегающих углов, взвешенных на величину угла, затем нормировка.

Это не плоскость наименьших квадратов: даже 2 или 3 выбранные вершины сдвигаются, хотя через них всегда можно провести плоскость.

### Кнопки X, Y, Z

`#MakePlanarInX/Y/Z` есть и в Editable Poly. Выбранной координате всех вершин выделения присваивается среднее по **уникальным** вершинам (не так, как у точки c для рёбер и полигонов). Оси локальные: при повёрнутом объекте выравнивание идёт по его осям, а не по мировым.

### Rust

```rust
/// Нормаль плоскости из суммы нормалей. Если сумма взаимно погасилась, Max берёт ось X
/// (проверено для граней и вершин замкнутого куба).
fn plane_normal(sum: V3, scale: f64) -> V3 {
    if dot(sum, sum).sqrt() <= 1e-6 * scale { [1.0, 0.0, 0.0] } else { unit(sum).unwrap_or([1.0, 0.0, 0.0]) }
}
fn project(p: &mut [V3], verts: &[usize], c: V3, n: V3) {
    for &v in verts { p[v] = sub(p[v], mul(n, dot(sub(p[v], c), n))); }
}
fn unique(mut v: Vec<usize>) -> Vec<usize> { v.sort_unstable(); v.dedup(); v }

pub fn planar_verts(p: &mut [V3], faces: &[Vec<usize>], sel: &[usize]) {
    if sel.is_empty() { return }
    let n = sel.iter().fold([0.0; 3], |s, &v| add(s, vertex_normal(p, faces, v)));
    let n = plane_normal(n, sel.len() as f64);
    let c = mean(sel.iter().map(|&v| p[v]));
    project(p, sel, c, n);
}
pub fn planar_edges(p: &mut [V3], faces: &[Vec<usize>], sel: &[[usize; 2]]) {
    if sel.is_empty() { return }
    let mut n = [0.0; 3];
    for &[a, b] in sel {
        let adj = faces.iter().filter(|f| f.contains(&a) && f.contains(&b));
        let e = adj.fold([0.0; 3], |s, f| add(s, unit(face_area_normal(p, f)).unwrap_or([0.0; 3])));
        n = add(n, unit(e).unwrap_or([0.0; 3]));
    }
    let n = plane_normal(n, sel.len() as f64);
    // среднее по концам рёбер С ПОВТОРАМИ (то же, что среднее середин), а не по уникальным вершинам
    let c = mean(sel.iter().flatten().map(|&v| p[v]));
    let verts = unique(sel.iter().flatten().copied().collect());
    project(p, &verts, c, n);
}
pub fn planar_faces(p: &mut [V3], faces: &[Vec<usize>], sel: &[usize]) {
    if sel.is_empty() { return }
    let n = sel.iter().fold([0.0; 3], |s, &f| add(s, face_area_normal(p, &faces[f])));
    let scale = sel.iter().map(|&f| { let a = face_area_normal(p, &faces[f]); dot(a, a).sqrt() }).sum();
    let n = plane_normal(n, scale);
    // среднее по углам выбранных граней: вершина считается по разу в каждой грани
    let c = mean(sel.iter().flat_map(|&f| faces[f].iter()).map(|&v| p[v]));
    let verts = unique(sel.iter().flat_map(|&f| faces[f].iter().copied()).collect());
    project(p, &verts, c, n);
}
/// Make Planar X / Y / Z: axis = 0, 1, 2. Среднее по уникальным вершинам.
pub fn planar_axis(p: &mut [V3], verts: &[usize], axis: usize) {
    let c = mean(verts.iter().map(|&v| p[v]));
    for &v in verts { p[v][axis] = c[axis]; }
}
```

Все расчёты идут в локальных координатах объекта: поворот, неравномерный масштаб и перенос на результат не влияют.

### Уточнения (Тест 33)

- Граничное ребро берёт нормаль своей единственной грани. Вогнутые грани и углы особой обработки не требуют.
- Значения UV-вершин не меняются.
- Сумма нормалей равна нулю (все грани или все вершины куба, две противоположные грани): плоскость с нормалью (1,0,0) через точку c.
- Все 12 рёбер куба: Max выровнял по Z (нормаль 0,0,±1). Вероятно, это остаток округления float; Rust-модель берёт здесь X и расходится с Max.

## Результаты Теста 34 (Slice)

38 прогонов (сетка 2×2 плоская и неплоская, куб, смешанная сетка с вогнутой гранью), ошибок нет. Модель на Rust повторяет позиции и UV (расхождение до 1,7e-6), номера вершин, рёбер и граней, выделение.

### Способы вызова

- `polyop.slice obj faces (ray point normal)`, `obj.EditablePoly.slice normal point flaggedFacesOnly:` и режим Slice Plane с кнопкой Slice дают одинаковый результат.
- Плоскость интерфейса и кнопки задаётся в локальных координатах объекта.
- Режется весь объект. Только на уровне Polygon режутся выделенные грани; выделенные вершины на уровне Vertex разрез не ограничивают.
- После Reset Plane на кубе 2×2×2 плоскость: нормаль (0,0,1), центр куба, size 1,04.

### Алгоритм

1. Для каждой вершины считается расстояние до плоскости. При |d| ≤ порога вершина лежит на плоскости и **не сдвигается**. Порог: 0,0001 ещё прилипает, 0,001 уже режется (в модели 1e-4).
2. На каждом ребре затронутой грани с вершинами по разные стороны создаётся вершина с t = dA / (dA − dB). Новые вершины нумеруются в порядке номеров рёбер. Вершина вставляется и в соседние невыделенные грани.
3. Ребро (a, b) становится (a, v), ребро (v, b) добавляется в конец.
4. Грань с вершинами по обе стороны режется: точки на плоскости сортируются вдоль линии пересечения и соединяются попарно внутри контура. Вогнутая грань может дать несколько разрезов.
5. Новая грань получает участок контура между позициями концов разреза i < j. Прежняя грань сохраняет номер и участок, содержащий первую вершину контура. Material ID, SG и выделение наследуются.
6. Неплоские грани: новые вершины только на рёбрах, внутри грани ничего не добавляется. UV интерполируются линейно по ребру.

### Выделение и возвращаемое значение

- Выделяются все вершины затронутых граней, лежащие на плоскости (и старые тоже), и новые рёбра разреза. Прежнее выделение вершин остаётся.
- `true`, если есть вершины по обе стороны, даже когда геометрия не изменилась (разрез по существующим рёбрам). Касание верхней грани куба или промах: `false`.

### Split

- Вершины на линии разреза раздваиваются: копии получают грани **отрицательной** стороны (против нормали), положительная сторона и невыделенные соседи сохраняют прежние вершины.
- Это действует и при разрезе по существующим рёбрам без новых граней.
- Новые рёбра копий нумеруются по возрастанию пары (меньшая, большая вершина).
- Грань выделенной стороны отделяется и от невыделенного соседа.

### Rust

```rust
fn chords(p: &[V3], f: &Face, side: &[i8], n: V3) -> Vec<(usize, usize)> {
    let k = f.v.len();
    if !(f.v.iter().any(|&v| side[v] > 0) && f.v.iter().any(|&v| side[v] < 0)) { return vec![]; }
    let mut fnrm = [0.0; 3];
    for i in 0..k {
        let c = cross(p[f.v[i]], p[f.v[(i+1) % k]]);
        fnrm = [fnrm[0]+c[0], fnrm[1]+c[1], fnrm[2]+c[2]];
    }
    let dir = cross(n, fnrm);
    let drop = (0..3).max_by(|&a, &b| fnrm[a].abs().total_cmp(&fnrm[b].abs())).unwrap();
    let (x, y) = ((drop+1) % 3, (drop+2) % 3);
    let inside = |q: V3| {
        let mut r = false;
        for i in 0..k {
            let (a, b) = (p[f.v[i]], p[f.v[(i+1) % k]]);
            if (a[y] > q[y]) != (b[y] > q[y]) && q[x] < a[x] + (q[y]-a[y]) / (b[y]-a[y]) * (b[x]-a[x]) { r = !r; }
        }
        r
    };
    let mut on: Vec<usize> = (0..k).filter(|&i| side[f.v[i]] == 0).collect();
    on.sort_by(|&i, &j| dot(p[f.v[i]], dir).total_cmp(&dot(p[f.v[j]], dir)));
    let mut res: Vec<(usize, usize)> = on.windows(2).filter_map(|w| {
        let (i, j) = (w[0].min(w[1]), w[0].max(w[1]));
        let adjacent = j - i == 1 || (i == 0 && j == k-1);
        (!adjacent && inside(lerp(p[f.v[i]], p[f.v[j]], 0.5))).then_some((i, j))
    }).collect();
    res.sort_unstable();
    res
}

/// normal и point в локальных координатах; mask = None: все грани.
pub fn slice(m: &mut Mesh, normal: V3, point: V3, mask: Option<&[bool]>, split: bool) -> bool {
    let len = dot(normal, normal).sqrt();
    let n = [normal[0]/len, normal[1]/len, normal[2]/len];
    let nf = m.faces.len();
    let mut affected: Vec<bool> = (0..nf).map(|i| mask.map_or(true, |s| s[i])).collect();
    let d: Vec<f64> = m.p.iter().map(|&q| dot(n, sub(q, point))).collect();
    let mut side: Vec<i8> = d.iter().map(|&x| if x > ON_PLANE { 1 } else if x < -ON_PLANE { -1 } else { 0 }).collect();
    let used: Vec<usize> = (0..nf).filter(|&i| affected[i]).flat_map(|i| m.faces[i].v.clone()).collect();
    let both = used.iter().any(|&v| side[v] > 0) && used.iter().any(|&v| side[v] < 0);

    // 1. Новые вершины на рёбрах в порядке номеров рёбер
    for e in 0..m.edges.len() {
        let [a, b] = m.edges[e];
        if side[a] * side[b] >= 0 { continue; }
        if !(0..nf).any(|i| affected[i] && edge_pos(&m.faces[i], a, b).is_some()) { continue; }
        let t = d[a] / (d[a] - d[b]);
        let v = m.p.len();
        m.p.push(lerp(m.p[a], m.p[b], t));
        side.push(0);
        m.vsel.push(false);
        let mut made: Vec<(usize, usize, usize)> = vec![]; // (uv у a, uv у b, новая)
        for f in m.faces.iter_mut() {
            let Some(i) = edge_pos(f, a, b) else { continue };
            if !f.uv.is_empty() {
                let j = (i+1) % f.v.len();
                let (ua, ub) = if f.v[i] == a { (f.uv[i], f.uv[j]) } else { (f.uv[j], f.uv[i]) };
                let u = match made.iter().find(|x| x.0 == ua && x.1 == ub) {
                    Some(x) => x.2,
                    None => {
                        m.uv.push(lerp(m.uv[ua], m.uv[ub], t));
                        made.push((ua, ub, m.uv.len()-1));
                        m.uv.len()-1
                    }
                };
                f.uv.insert(i+1, u);
            }
            f.v.insert(i+1, v);
        }
        m.edges[e] = [a, v];
        m.edges.push([v, b]);
        m.esel.push(m.esel[e]);
    }

    // 2. Разрезание граней
    for fi in 0..nf {
        if !affected[fi] { continue; }
        let cuts = chords(&m.p, &m.faces[fi], &side, n);
        let ids: Vec<(usize, usize)> = cuts.iter().map(|&(i, j)| (m.faces[fi].v[i], m.faces[fi].v[j])).collect();
        for (a, b) in ids {
            let f = m.faces[fi].clone();
            let pa = f.v.iter().position(|&v| v == a).unwrap();
            let pb = f.v.iter().position(|&v| v == b).unwrap();
            let (i, j) = (pa.min(pb), pa.max(pb));
            let take = |s: &[usize]| if s.is_empty() { vec![] } else { s[i..=j].to_vec() };
            let keep = |s: &[usize]| if s.is_empty() { vec![] } else { [&s[..=i], &s[j..]].concat() };
            let new = Face { v: take(&f.v), uv: take(&f.uv), ..f };
            m.edges.push([new.v[0], *new.v.last().unwrap()]);
            m.esel.push(true);
            m.faces[fi] = Face { v: keep(&f.v), uv: keep(&f.uv), ..f };
            m.faces.push(new);
            affected.push(true);
        }
    }

    let mut on: Vec<usize> = (0..m.faces.len()).filter(|&i| affected[i])
        .flat_map(|i| m.faces[i].v.clone()).filter(|&v| side[v] == 0).collect();
    on.sort_unstable();
    on.dedup();
    for &v in &on { m.vsel[v] = true; }

    // 3. Split: копии достаются граням отрицательной стороны
    if split {
        let neg: Vec<bool> = m.faces.iter().enumerate()
            .map(|(i, f)| affected[i] && f.v.iter().any(|&v| side[v] < 0)).collect();
        let mut copy = vec![usize::MAX; m.p.len()];
        for &v in &on {
            let in_neg = m.faces.iter().zip(&neg).any(|(f, &g)| g && f.v.contains(&v));
            let elsewhere = m.faces.iter().zip(&neg).any(|(f, &g)| !g && f.v.contains(&v));
            if in_neg && elsewhere {
                copy[v] = m.p.len();
                m.p.push(m.p[v]);
                m.vsel.push(true);
            }
        }
        let ren = |v: usize| if v < copy.len() && copy[v] != usize::MAX { copy[v] } else { v };
        let mut added: Vec<[usize; 2]> = vec![];
        for e in 0..m.edges.len() {
            let [a, b] = m.edges[e];
            if ren(a) == a && ren(b) == b { continue; }
            let dir_in = |want: bool| m.faces.iter().zip(&neg).filter(|(_, &g)| g == want).find_map(|(f, _)| {
                edge_pos(f, a, b).map(|i| [f.v[i], f.v[(i+1) % f.v.len()]])
            });
            match (dir_in(true), dir_in(false)) {
                (Some([x, y]), Some(other)) => {
                    m.edges[e] = other;
                    added.push([ren(x), ren(y)]);
                }
                (Some(_), None) => m.edges[e] = [ren(a), ren(b)],
                _ => {}
            }
        }
        added.sort_by_key(|&[a, b]| (a.min(b), a.max(b)));
        for e in added { m.edges.push(e); m.esel.push(false); }
        for &v in &on {
            if copy[v] == usize::MAX { continue; }
            let mut made: Vec<(usize, usize)> = vec![];
            for (f, &g) in m.faces.iter_mut().zip(&neg) {
                if !g { continue; }
                let Some(i) = f.v.iter().position(|&x| x == v) else { continue };
                f.v[i] = copy[v];
                if f.uv.is_empty() { continue; }
                let old = f.uv[i];
                f.uv[i] = match made.iter().find(|x| x.0 == old) {
                    Some(x) => x.1,
                    None => { m.uv.push(m.uv[old]); made.push((old, m.uv.len()-1)); m.uv.len()-1 }
                };
            }
        }
    }
    both
}
```

Вспомогательное: `V3 = [f64; 3]`, `ON_PLANE = 1e-4`; `Mesh { p, uv, faces, edges: Vec<[usize; 2]>, vsel, esel }`, `Face { v, uv, mat, sg, sel }`; `edge_pos(f, a, b)` возвращает позицию в контуре, где грань содержит ребро (a, b) в любом направлении.

### Особенность MaxScript и что не проверено

- `polyop.slice` с узлом принимает луч в мировых координатах, но для объекта с поворотом и мировым масштабом плоскость получается геометрически неточной. Наблюдаемая нормаль: n\_local = норм((M·n) ⊙ s), где M: строки матрицы объекта, s: их длины (один трансформ). Клону это повторять не нужно: кнопка работает в локальных координатах.
- Не проверено: точное значение порога; грань, которую плоскость касается вершиной или пересекает вдоль своего ребра вместе с другим разрезом; несколько копланарных вершин подряд; QuickSlice; Slice на Edit Poly modifier.

## Результаты Теста 35 (Cut)

Проверены `EditablePoly.cutEdges / cutVertices / cutFaces` (32 случая, без ошибок). Модель на Rust совпала с Max в 31 случае: вершины с расхождением не более 1e-5, грани (порядок вершин, Material ID, SG, UV), рёбра и выделение рёбер. Единственное расхождение: `v_nearVert`.

### Алгоритм

1. Плоскость разреза проходит через начальную точку, конечную точку и направление взгляда: n = норм((end − start) × view).
2. Разрез идёт от начала к концу по грани за раз. Выход из грани: ближайшее по ходу пересечение контура с плоскостью (ребро или вершина), хорда должна лежать внутри грани (важно для вогнутых).
3. На каждом шаге: сначала делится выходное ребро (прежний номер получает половина (v1, новая), в конец добавляется (новая, v2)), затем делится грань и в конец добавляется ребро разреза.
4. Деление грани по A → B: новая грань идёт по контуру от A до B; старая сохраняет свой номер и порядок хранения вершин без внутренней части этой дуги. Material ID, SG, выделение грани наследуются; UV интерполируются.
5. Выделяются только отрезки самого разреза. Вершины не выделяются.
6. Грань, параллельная взгляду, не режется: разрез останавливается перед ней (`c_opposite`: конечная точка не достигнута).

### Концы разреза

- Возвращаемое значение: номер последней вершины; 0, если разрез упёрся в открытую границу (`v_outside`, `m_gap`). Сделанная часть разреза остаётся.
- Точка внутри грани: создаётся вершина и соединяется с ближайшим концом того ребра, через которое прямая разреза вышла бы из грани. Этот отрезок не выделяется. Соседняя грань при этом не меняется.
- Начало и конец в одной грани: цепочка из двух внутренних вершин и двух отрезков до вершин контура; выделен только средний отрезок.
- Привязка к вершине: доля 1e-5 на ребре длины 2 привязывается, 0.001 уже нет.
- Соседняя вершина по существующему ребру: топология не меняется, ребро выделяется.
- Совпадающие начало и конец (`cutFaces`): геометрия не меняется, остаются мёртвая вершина и лишняя UV-вершина.

### Особенности Max (повторять не обязательно)

- Две точки на одном ребре: добавляются обе вершины, но вторая оказывается в доле (1 − t2) первой половины ребра, а не в доле t2 исходного.
- `cutFaces` с начальной точкой на ребре грани: точка отражается по ребру (просили (−1, 0.2), получилось (−1, −0.2)). Конечная точка на ребре обрабатывается правильно (2 случая на одном ребре).
- `cutVertices` с концом (0.995, 0.995) рядом с вершиной (1, 1): вершина создана в (−1, 0.995), разрез испорчен, результат 0.

### Не проверено

- Выбор из двух возможных путей в начале разреза (на кубе): в модели берётся грань с наибольшим продвижением к цели; подтверждено одним случаем `c_topFront`.
- Инструмент Cut мышью в UI (привязка курсора, взгляд в перспективе), непланарные грани с разрезом по касательной, разрез вдоль существующих рёбер длиной в несколько отрезков.
- Номера мёртвых граней и рёбер, которые Max оставляет при точке внутри грани (модель их не создаёт).

### Rust

```rust
pub type V3 = [f64; 3];
pub const EPS: f64 = 1e-4;
pub fn sub(a: V3, b: V3) -> V3 { [a[0]-b[0], a[1]-b[1], a[2]-b[2]] }
pub fn dot(a: V3, b: V3) -> f64 { a[0]*b[0] + a[1]*b[1] + a[2]*b[2] }
pub fn cross(a: V3, b: V3) -> V3 { [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]] }
pub fn lerp(a: V3, b: V3, t: f64) -> V3 { [a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t, a[2]+(b[2]-a[2])*t] }
fn len(a: V3) -> f64 { dot(a, a).sqrt() }

#[derive(Clone)]
pub struct Face { pub v: Vec<usize>, pub uv: Vec<usize>, pub mat: u32, pub sg: u32, pub sel: bool }
pub struct Mesh {
    pub p: Vec<V3>, pub uv: Vec<V3>, pub faces: Vec<Face>,
    pub edges: Vec<[usize; 2]>, pub esel: Vec<bool>,
}

fn normal(m: &Mesh, f: &Face) -> V3 {
    let k = f.v.len();
    (0..k).fold([0.0; 3], |s, i| {
        let c = cross(m.p[f.v[i]], m.p[f.v[(i+1) % k]]);
        [s[0]+c[0], s[1]+c[1], s[2]+c[2]]
    })
}
fn axes(n: V3) -> (usize, usize) {
    let d = (0..3).max_by(|&a, &b| n[a].abs().total_cmp(&n[b].abs())).unwrap();
    ((d+1) % 3, (d+2) % 3)
}
fn inside(m: &Mesh, f: &Face, q: V3) -> bool {
    let (x, y) = axes(normal(m, f));
    let k = f.v.len();
    let mut r = false;
    for i in 0..k {
        let (a, b) = (m.p[f.v[i]], m.p[f.v[(i+1) % k]]);
        if (a[y] > q[y]) != (b[y] > q[y]) && q[x] < a[x] + (q[y]-a[y]) / (b[y]-a[y]) * (b[x]-a[x]) { r = !r; }
    }
    r
}
pub fn find_edge(m: &Mesh, a: usize, b: usize) -> Option<usize> {
    m.edges.iter().position(|&e| e == [a, b] || e == [b, a])
}

/// Делит ребро e в доле t от первой вершины. Концы ближе EPS не делятся.
pub fn split_edge(m: &mut Mesh, e: usize, t: f64) -> usize {
    let [a, b] = m.edges[e];
    let l = len(sub(m.p[b], m.p[a]));
    if t * l <= EPS { return a; }
    if (1.0 - t) * l <= EPS { return b; }
    let v = m.p.len();
    m.p.push(lerp(m.p[a], m.p[b], t));
    let mut made: Vec<(usize, usize, usize)> = vec![];
    for f in m.faces.iter_mut() {
        let k = f.v.len();
        let Some(i) = (0..k).find(|&i| { let q = (f.v[i], f.v[(i+1) % k]); q == (a, b) || q == (b, a) }) else { continue };
        if !f.uv.is_empty() {
            let j = (i+1) % k;
            let (ua, ub) = if f.v[i] == a { (f.uv[i], f.uv[j]) } else { (f.uv[j], f.uv[i]) };
            let u = match made.iter().find(|x| x.0 == ua && x.1 == ub) {
                Some(x) => x.2,
                None => { m.uv.push(lerp(m.uv[ua], m.uv[ub], t)); made.push((ua, ub, m.uv.len()-1)); m.uv.len()-1 }
            };
            f.uv.insert(i+1, u);
        }
        f.v.insert(i+1, v);
    }
    m.edges[e] = [a, v];
    m.edges.push([v, b]);
    m.esel.push(m.esel[e]);
    v
}

/// UV внутренней точки: барицентрика по треугольнику веера.
fn uv_at(m: &Mesh, f: &Face, q: V3) -> V3 {
    let (x, y) = axes(normal(m, f));
    let c = |a: V3, b: V3, p: V3| (b[x]-a[x])*(p[y]-a[y]) - (b[y]-a[y])*(p[x]-a[x]);
    for i in 1..f.v.len()-1 {
        let (a, b, d) = (m.p[f.v[0]], m.p[f.v[i]], m.p[f.v[i+1]]);
        let s = c(a, b, d);
        if s.abs() < 1e-12 { continue; }
        let (w0, w1, w2) = (c(b, d, q)/s, c(d, a, q)/s, c(a, b, q)/s);
        if w0 >= -1e-9 && w1 >= -1e-9 && w2 >= -1e-9 {
            let (u0, u1, u2) = (m.uv[f.uv[0]], m.uv[f.uv[i]], m.uv[f.uv[i+1]]);
            return [0, 1, 2].map(|k| w0*u0[k] + w1*u1[k] + w2*u2[k]);
        }
    }
    m.uv[f.uv[0]]
}

/// Делит грань цепочкой [A, внутренние.., B]; `start`: первая вершина новой грани.
pub fn split_face(m: &mut Mesh, fi: usize, chain: &[usize], interior_uv: &[usize], start: usize) {
    let f = m.faces[fi].clone();
    let k = f.v.len();
    let (a, b) = (chain[0], *chain.last().unwrap());
    let ia = f.v.iter().position(|&v| v == a).unwrap();
    let ib = f.v.iter().position(|&v| v == b).unwrap();
    let arc: Vec<usize> = (0..).map(|s| (ia + s) % k).take((ib + k - ia) % k + 1).collect();
    let mid = &chain[1..chain.len()-1];
    let has_uv = !f.uv.is_empty();
    let mut nv: Vec<usize> = arc.iter().map(|&i| f.v[i]).collect();
    let mut nu: Vec<usize> = if has_uv { arc.iter().map(|&i| f.uv[i]).collect() } else { vec![] };
    nv.extend(mid.iter().rev());
    if has_uv { nu.extend(interior_uv.iter().rev()); }
    let r = nv.iter().position(|&v| v == start).unwrap();
    nv.rotate_left(r);
    if has_uv { nu.rotate_left(r); }
    let (mut ov, mut ou) = (vec![], vec![]);
    for i in 0..k {
        if arc[1..arc.len()-1].contains(&i) { continue; }
        ov.push(f.v[i]);
        if has_uv { ou.push(f.uv[i]); }
        if i == ia {
            ov.extend_from_slice(mid);
            if has_uv { ou.extend_from_slice(interior_uv); }
        }
    }
    m.faces[fi] = Face { v: ov, uv: ou, ..f };
    m.faces.push(Face { v: nv, uv: nu, ..f });
}

struct Exit { s: f64, vert: Option<usize>, a: usize, b: usize, t: f64, q: V3 }

fn exit_of(m: &Mesh, f: &Face, from: V3, cur: Option<usize>, o: V3, n: V3, dir: V3) -> Option<Exit> {
    let k = f.v.len();
    let d = |v: usize| dot(n, sub(m.p[v], o));
    let mut c: Vec<Exit> = vec![];
    for i in 0..k {
        let (a, b) = (f.v[i], f.v[(i+1) % k]);
        let (da, db) = (d(a), d(b));
        if da.abs() <= EPS && Some(a) != cur {
            c.push(Exit { s: dot(sub(m.p[a], from), dir), vert: Some(a), a, b, t: 0.0, q: m.p[a] });
        }
        if (da > EPS && db < -EPS) || (da < -EPS && db > EPS) {
            if Some(a) == cur || Some(b) == cur { continue; }
            let t = da / (da - db);
            let q = lerp(m.p[a], m.p[b], t);
            c.push(Exit { s: dot(sub(q, from), dir), vert: None, a, b, t, q });
        }
    }
    c.retain(|e| e.s > EPS);
    c.sort_by(|x, y| x.s.total_cmp(&y.s));
    let e = c.into_iter().next()?;
    let adjacent = match (cur, e.vert) {
        (Some(x), Some(y)) => (0..k).any(|i| { let q = (f.v[i], f.v[(i+1) % k]); q == (x, y) || q == (y, x) }),
        _ => false,
    };
    (adjacent || inside(m, f, lerp(from, e.q, 0.5))).then_some(e)
}

fn nearest_end(e: &Exit) -> usize { e.vert.unwrap_or(if e.t < 0.5 { e.a } else { e.b }) }

pub enum Start { Vert(usize), Inside(usize, V3) }

pub fn walk(m: &mut Mesh, start: Start, end: V3, view: V3) {
    let s = match start { Start::Vert(v) => m.p[v], Start::Inside(_, q) => q };
    let dir = sub(end, s);
    if len(dir) <= EPS { return; }
    let n = cross(dir, view);
    let n = n.map(|x| x / len(n));
    let dir = dir.map(|x| x / len(dir));

    let mut cur: usize;
    let mut pending: Option<(usize, usize, usize, usize)> = None; // грань, опорная вершина, точка, uv
    match start {
        Start::Vert(v) => cur = v,
        Start::Inside(fi, q) => {
            let back = dir.map(|x| -x);
            let e = exit_of(m, &m.faces[fi], q, None, s, n, back).unwrap();
            let anchor = nearest_end(&e);
            let u = if m.faces[fi].uv.is_empty() { 0 } else { m.uv.push(uv_at(m, &m.faces[fi], q)); m.uv.len()-1 };
            cur = m.p.len();
            m.p.push(q);
            pending = Some((fi, anchor, cur, u));
        }
    }

    for _ in 0..10_000 {
        let pc = m.p[cur];
        if len(sub(end, pc)) <= EPS { return; }
        let mut best: Option<(usize, Exit)> = None;
        for fi in 0..m.faces.len() {
            let f = &m.faces[fi];
            let from_cur = match pending { Some((pf, ..)) => fi == pf, None => f.v.contains(&cur) };
            if !from_cur { continue; }
            let nf = normal(m, f);
            if (dot(nf, view) / len(nf)).abs() < 1e-6 { continue; } // грань вдоль взгляда
            let c = if pending.is_some() { None } else { Some(cur) };
            if let Some(e) = exit_of(m, f, pc, c, s, n, dir) {
                if best.as_ref().map_or(true, |b| e.s > b.1.s) { best = Some((fi, e)); }
            }
        }
        let Some((fi, e)) = best else { return };

        if dot(sub(end, pc), dir) < e.s - EPS { // конец внутри грани
            let far = nearest_end(&e);
            let u = if m.faces[fi].uv.is_empty() { 0 } else { m.uv.push(uv_at(m, &m.faces[fi], end)); m.uv.len()-1 };
            let v = m.p.len();
            m.p.push(end);
            let (chain, uvs, first, sel) = match pending {
                Some((_, anchor, p, pu)) => (vec![anchor, p, v, far], vec![pu, u], p, [p, v]),
                None => (vec![cur, v, far], vec![u], cur, [cur, v]),
            };
            split_face(m, fi, &chain, &uvs, first);
            for w in chain.windows(2) {
                m.edges.push([w[0], w[1]]);
                m.esel.push([w[0], w[1]] == sel);
            }
            return;
        }

        let next = match e.vert {
            Some(v) => v,
            None => {
                let id = find_edge(m, e.a, e.b).unwrap();
                let t = if m.edges[id][0] == e.a { e.t } else { 1.0 - e.t };
                split_edge(m, id, t)
            }
        };
        if let Some((_, anchor, p, pu)) = pending.take() {
            split_face(m, fi, &[anchor, p, next], &[pu], p);
            m.edges.push([p, anchor]); m.esel.push(false);
            m.edges.push([p, next]); m.esel.push(true);
        } else if let Some(id) = find_edge(m, cur, next) {
            m.esel[id] = true;
        } else {
            split_face(m, fi, &[cur, next], &[], cur);
            m.edges.push([cur, next]); m.esel.push(true);
        }
        cur = next;
    }
}

/// EditablePoly.cutEdges
pub fn cut_edges(m: &mut Mesh, e1: usize, t1: f64, e2: usize, t2: f64, view: V3) {
    let end = lerp(m.p[m.edges[e2][0]], m.p[m.edges[e2][1]], t2);
    let a = split_edge(m, e1, t1);
    if e1 == e2 { // особенность Max: вторая точка в доле 1 - t2 первой половины
        let v = split_edge(m, e1, 1.0 - t2);
        if let Some(id) = find_edge(m, v, a) { m.esel[id] = true; }
        return;
    }
    walk(m, Start::Vert(a), end, view);
}
```

`cutVertices(v, end, view)` = `walk(m, Start::Vert(v), end, view)`; `cutFaces(f, p1, p2, view)` = `walk(m, Start::Inside(f, p1), p2, view)` для p1 строго внутри грани.

## Результаты Теста 36 (Hinge From Edge)

Проверен Hinge From Edge через модификатор Edit Poly (`hingeBase`, `hingeDirection`, `hingeAngle`, `hingeSegments`), 19 случаев, без ошибок. Модель на Rust совпала в 18: вершины (расхождение ≤1.6e-6), номера и направления рёбер, порядок вершин граней, Material ID и значения UV. Расхождение одно: `h_cubeTwo` (ничья в выборе знака, ниже). Smoothing Groups моделью не воспроизводятся.

### Поворот и знак угла

- Вращение жёсткое, вокруг прямой (base, dir), по правилу правой руки. Ось не обязана быть ребром выделения или лежать на меше.
- Выделение делится на группы граней, связных по рёбрам. Каждая группа обрабатывается отдельно.
- Для каждой группы Max выбирает знак так, чтобы положительный угол поднимал её в сторону нормали: s = dir · ((c − base) × n), где c — центр вершин группы, n — сумма векторных площадей граней. При s < 0 угол меняет знак. Поэтому обратное направление оси даёт тот же результат (`h_90rev`), а две группы по разные стороны оси вращаются в противоположные стороны (`h_apart`).
- Ничья (s = 0, ось проходит через центр группы): в `h_twoShared` и `h_diagAxis` знак не менялся, в `h_cubeTwo` сменился. Надёжного правила для ничьей нет; в клоне принять «не менять».
- Угол 0: меш не меняется даже при нескольких сегментах.
- 180° и 270° работают как обычный поворот.

### Топология

1. Граница группы: рёбра, у которых внутри группы только одна грань (открытые рёбра меша тоже).
2. Вершины границы, не лежащие на прямой оси, копируются по одному кольцу на сегмент; кольцо k повёрнуто на θ·k/s. Исходные вершины остаются на месте. Внутренние вершины группы поворачиваются на θ без копий.
3. Крышка (прежние грани) переходит на последнее кольцо и сохраняет номера, Material ID, SG и выделение.
4. Боковые грани \[a(k−1), b(k−1), b(k), a(k)\]. Ребро, оба конца которого на оси, боковой грани не даёт; один конец на оси — треугольник.
5. Порядок: сначала все боковые грани первого кольца, потом второго. Петля границы начинается с ребра с младшим номером; в этом же порядке нумеруются копии вершин.
6. Новые рёбра: сначала все «горизонтальные» по кольцам, затем все «вертикальные» по кольцам. Прежние рёбра границы остаются внизу и получают направление петли.

### Атрибуты

- Material ID боковой грани берётся у грани группы, которой принадлежит ребро.
- UV боковой полосы: u = доля длины петли границы (по длинам рёбер), v = k/s. Вершина на оси получает v = 0.5. Замыкающая вершина петли берёт u = 0 (отдельного шва нет).
- UV крышки не меняются.
- SG: боковые грани получают новые группы, чтобы не сглаживаться с крышкой и соседями; для одного ребра границы группа одна во всех кольцах. Точное правило выбора битов не установлено.
- Выделены остаются только грани крышки; выделения вершин и рёбер нет.

### Кнопка Editable Poly (Тест 37)

`o.hinge = номер ребра`, затем `o.EditablePoly.HingeFromEdge()` (без аргументов, `Commit` не нужен). 15 случаев, без ошибок: модель Rust совпала во всех, включая номера рёбер и UV (расхождение ≤4.4e-7).

- base = первая вершина ребра по `polyop.getEdgeVerts`, dir = направление на вторую. Правило выбора знака то же, что у Edit Poly.
- Ничьи (`t_shared`, `t_shared2`, `t_row`, `t_cube56`: ребро внутри выделения или центр группы в плоскости нормали): поворот по правилу правой руки вокруг v1→v2, знак не меняется.
- Параметры читаются обратно из `hinge`, `hingeAngle`, `hingeSegments`; после операции выделены грани крышки.

### Не проверено

- Ручное перетаскивание Hinge мышью и выбор ребра кнопкой Pick Hinge.
- Грани, касающиеся в одной вершине, и границы с дыркой внутри группы.

### Rust

```rust
pub type V3 = [f64; 3];
fn add(a: V3, b: V3) -> V3 { [a[0]+b[0], a[1]+b[1], a[2]+b[2]] }
fn sub(a: V3, b: V3) -> V3 { [a[0]-b[0], a[1]-b[1], a[2]-b[2]] }
fn mul(a: V3, s: f64) -> V3 { [a[0]*s, a[1]*s, a[2]*s] }
fn dot(a: V3, b: V3) -> f64 { a[0]*b[0] + a[1]*b[1] + a[2]*b[2] }
fn cross(a: V3, b: V3) -> V3 { [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]] }
fn len(a: V3) -> f64 { dot(a, a).sqrt() }

#[derive(Clone)]
pub struct Face { pub v: Vec<usize>, pub uv: Vec<usize>, pub mat: u32, pub sg: u32, pub sel: bool }
pub struct Mesh { pub p: Vec<V3>, pub uv: Vec<V3>, pub faces: Vec<Face>, pub edges: Vec<[usize; 2]> }

/// Поворот вокруг оси (base, единичный dir), правило правой руки.
fn rotate(p: V3, base: V3, d: V3, a: f64) -> V3 {
    let r = sub(p, base);
    let (s, c) = a.sin_cos();
    add(base, add(add(mul(r, c), mul(cross(d, r), s)), mul(d, dot(d, r) * (1.0 - c))))
}
fn directed(f: &Face) -> impl Iterator<Item = (usize, usize)> + '_ {
    (0..f.v.len()).map(|i| (f.v[i], f.v[(i+1) % f.v.len()]))
}
fn has_edge(f: &Face, a: usize, b: usize) -> bool { directed(f).any(|e| e == (a, b) || e == (b, a)) }

/// Связные по рёбрам группы выделенных граней, в порядке младшего номера.
fn clusters(m: &Mesh) -> Vec<Vec<usize>> {
    let mut left: Vec<usize> = (0..m.faces.len()).filter(|&i| m.faces[i].sel).collect();
    let mut out = vec![];
    while !left.is_empty() {
        let mut c = vec![left.remove(0)];
        let mut k = 0;
        while k < c.len() {
            let f = &m.faces[c[k]];
            let (near, far): (Vec<usize>, Vec<usize>) = left.iter().copied()
                .partition(|&j| directed(&m.faces[j]).any(|(a, b)| has_edge(f, a, b)));
            c.extend(near);
            left = far;
            k += 1;
        }
        out.push(c);
    }
    out
}

/// Hinge From Edge. angle в градусах, dir единичный.
pub fn hinge(m: &mut Mesh, base: V3, dir: V3, angle: f64, segs: usize) {
    if angle == 0.0 { return; }
    for cl in clusters(m) {
        let mut n = [0.0; 3];
        let mut verts: Vec<usize> = vec![];
        for &fi in &cl {
            for (a, b) in directed(&m.faces[fi]) {
                n = add(n, cross(m.p[a], m.p[b]));
                if !verts.contains(&a) { verts.push(a); }
            }
        }
        let c = mul(verts.iter().fold([0.0; 3], |s, &v| add(s, m.p[v])), 1.0 / verts.len() as f64);
        let sign = if dot(dir, cross(sub(c, base), n)) < -1e-6 { -1.0 } else { 1.0 };
        let total = sign * angle.to_radians();
        let on_axis = |p: V3| len(cross(sub(p, base), dir)) < 1e-4;

        // Граница группы: направленные рёбра без соседа внутри группы.
        let mut bnd: Vec<(usize, usize)> = vec![];
        for &fi in &cl {
            for (a, b) in directed(&m.faces[fi]) {
                if cl.iter().filter(|&&j| has_edge(&m.faces[j], a, b)).count() == 1 { bnd.push((a, b)); }
            }
        }
        // Петли: каждая начинается с ребра с младшим номером.
        let num = |a: usize, b: usize| m.edges.iter().position(|&e| e == [a, b] || e == [b, a]).unwrap();
        let mut loops: Vec<Vec<(usize, usize)>> = vec![];
        while !bnd.is_empty() {
            let i = (0..bnd.len()).min_by_key(|&i| num(bnd[i].0, bnd[i].1)).unwrap();
            let mut l = vec![bnd.remove(i)];
            while let Some(j) = bnd.iter().position(|e| e.0 == l.last().unwrap().1) { l.push(bnd.remove(j)); }
            loops.push(l);
        }
        let dup: Vec<usize> = loops.iter().flatten().map(|e| e.0).filter(|&v| !on_axis(m.p[v])).collect();

        // Кольца копий: ring[k][i] — копия dup[i] на угле total*k/segs.
        let old: Vec<V3> = m.p.clone();
        let mut ring: Vec<Vec<usize>> = vec![dup.clone()];
        for k in 1..=segs {
            let r = dup.iter().map(|&v| {
                m.p.push(rotate(old[v], base, dir, total * k as f64 / segs as f64));
                m.p.len() - 1
            }).collect();
            ring.push(r);
        }
        let at = |v: usize, k: usize| dup.iter().position(|&x| x == v).map_or(v, |i| ring[k][i]);

        // UV боковых граней: u по длине границы, v по номеру кольца (на оси 0.5).
        let has_uv = !m.faces[cl[0]].uv.is_empty();
        let mut side_uv: Vec<(usize, Vec<usize>)> = vec![];
        if has_uv {
            for l in &loops {
                let total_len: f64 = l.iter().map(|&(a, b)| len(sub(old[b], old[a]))).sum();
                let mut acc = 0.0;
                for &(a, b) in l {
                    let rows = if on_axis(old[a]) { 1 } else { segs + 1 };
                    let ids = (0..rows).map(|k| {
                        let v = if rows == 1 { 0.5 } else { k as f64 / segs as f64 };
                        m.uv.push([acc / total_len, v, 0.0]);
                        m.uv.len() - 1
                    }).collect();
                    side_uv.push((a, ids));
                    acc += len(sub(old[b], old[a]));
                }
            }
        }
        let uv_of = |v: usize, k: usize| {
            let ids = &side_uv.iter().find(|x| x.0 == v).unwrap().1;
            ids[if ids.len() == 1 { 0 } else { k }]
        };

        // Боковые грани: сначала всё первое кольцо, затем следующее.
        let mut sides: Vec<Face> = vec![];
        for k in 1..=segs {
            for &(a, b) in loops.iter().flatten() {
                if on_axis(old[a]) && on_axis(old[b]) { continue; }
                let owner = &m.faces[*cl.iter().find(|&&j| has_edge(&m.faces[j], a, b)).unwrap()];
                let mut q = vec![(a, k-1), (b, k-1), (b, k), (a, k)];
                if on_axis(old[a]) { q.remove(3); }
                if on_axis(old[b]) { q.remove(2); }
                sides.push(Face {
                    v: q.iter().map(|&(v, r)| at(v, r)).collect(),
                    uv: if has_uv { q.iter().map(|&(v, r)| uv_of(v, r)).collect() } else { vec![] },
                    mat: owner.mat, sg: 0, sel: false,
                });
            }
        }

        // Внутренние вершины поворачиваются на месте, крышка переходит на последнее кольцо.
        let bverts: Vec<usize> = loops.iter().flatten().map(|e| e.0).collect();
        for &v in &verts {
            if !bverts.contains(&v) { m.p[v] = rotate(old[v], base, dir, total); }
        }
        for e in 0..m.edges.len() {
            let [a, b] = m.edges[e];
            if let Some(&(x, y)) = loops.iter().flatten().find(|&&d| d == (a, b) || d == (b, a)) {
                m.edges[e] = [x, y];
            } else if cl.iter().any(|&j| has_edge(&m.faces[j], a, b)) {
                m.edges[e] = [at(a, segs), at(b, segs)];
            }
        }
        for k in 1..=segs {
            for &(a, b) in loops.iter().flatten() {
                if on_axis(old[a]) && on_axis(old[b]) { continue; }
                m.edges.push([at(a, k), at(b, k)]);
            }
        }
        for k in 1..=segs {
            for &v in &dup { m.edges.push([at(v, k-1), at(v, k)]); }
        }
        for &fi in &cl {
            let v = m.faces[fi].v.iter().map(|&v| at(v, segs)).collect();
            m.faces[fi].v = v;
        }
        m.faces.extend(sides);
    }
}
```

## Результаты Тестов 38–41 (Extrude along Spline)

Кнопка Editable Poly: `o.EditablePoly.ExtrudeAlongSpline()` без аргументов. Свойства: `extrudeAlongSplineNode`, `…Segments`, `…Align`, `…Rotation`, `…Taper`, `…TaperCurve`, `…Twist`. Проверено 90 случаев (32 в Тесте 38, 23 в Тесте 39, 25 в Тесте 40, 10 в Тесте 41), модель на Rust совпала в 88: позиции (расхождение ≤2e-5), рёбра, порядок вершин граней, Material ID, группы сглаживания, значения UV. Два расхождения описаны в конце списка.

- **Всё считается в object space:** точки сплайна переводятся обратной матрицей объекта. Это видно при повёрнутом объекте с Align и при неравномерном масштабе.
- **Выборка сплайна** идёт равномерно по параметру внутри сегментов, не по длине дуги. Для открытого сплайна кольцо k из S берётся в u = k/S, для замкнутого — в u = k/(S+1), то есть последнее кольцо не доходит до начала. Это относится и к положению, и к ориентации; Taper и Twist при этом берут обычное k/S. Используется только P(u) − P(0).
- **Касательная:** биссектриса двух единичных разностей (назад и вперёд) с шагом h = 0.01 / число узлов. На изломе получается средний угол.
- **Концы открытого сплайна:** роль недостающей соседней точки играет внешняя ручка крайнего узла: T(0) = norm(P(h) − in первого узла), T(1) = norm(out последнего узла − P(1−h)). У угловых узлов ручка совпадает с узлом, и остаётся одна разность.
- **Начальная касательная замкнутого сплайна** учитывает и приходящую, и уходящую сторону. Она задаёт и базис Align, и начало переноса рамки.
- **Перенос рамки:** сечение поворачивается от кольца к кольцу кратчайшим поворотом T(k−1) → T(k), повороты накапливаются. Для плоских сплайнов это совпадает с поворотом сразу от T0, для пространственных нет.
- **Align выключен:** смещения берутся в осях объекта.
- **Align включён:** базис начальной касательной (опорная ось Y: X = norm(Y × T)) переносится на нормаль группы вместе со смещениями.
- **Rotation** действует только при Align: весь путь (перенесённые рамки и смещения) поворачивается на −Rotation вокруг нормали группы. Начальное сечение не меняется. На прямом сплайне вдоль нормали эффекта поэтому нет. Метод, preview и popup дают одинаковый результат.
- **Taper:** масштаб 1 + taper·u + curve·u·(1 − u) от центра группы.
- **Twist:** линейно по u, крутит профиль до переноса рамки, а не вокруг текущей касательной. Без Align ось — Z объекта, на боковых гранях тоже.
- На изломе нет компенсации угла (miter).
- Несвязные группы граней обрабатываются независимо; кольцо граней с дырой работает.
- **Боковые грани:** SG — младший бит, свободный у всех граней с общей вершиной; все UV-точки (1,1,1); Material ID от грани-владельца. После операции выделены торцевые грани.
- **Расхождение 1 (вырожденный случай):** замкнутый квадрат при Segments = 1, касательные шага строго противоположны. Max выбирает другую ось поворота на 180°, кольцо получается зеркальным. В клоне достаточно любого детерминированного выбора.
- **Расхождение 2:** объект с масштабом (2,1,1), кривая Безье, Twist 45: одна вершина отличается на 1.5e-4. Причина не найдена; вероятно, особенность приближения касательной.

```rust
pub type V3 = [f64; 3];
fn add(a: V3, b: V3) -> V3 { [a[0]+b[0], a[1]+b[1], a[2]+b[2]] }
fn sub(a: V3, b: V3) -> V3 { [a[0]-b[0], a[1]-b[1], a[2]-b[2]] }
fn mul(a: V3, s: f64) -> V3 { [a[0]*s, a[1]*s, a[2]*s] }
fn dot(a: V3, b: V3) -> f64 { a[0]*b[0] + a[1]*b[1] + a[2]*b[2] }
fn cross(a: V3, b: V3) -> V3 { [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]] }
fn len(a: V3) -> f64 { dot(a, a).sqrt() }
fn norm(a: V3) -> V3 { mul(a, 1.0 / len(a)) }

#[derive(Clone)]
pub struct Face { pub v: Vec<usize>, pub uv: Vec<usize>, pub mat: u32, pub sg: u32, pub sel: bool }
pub struct Mesh { pub p: Vec<V3>, pub uv: Vec<V3>, pub faces: Vec<Face>, pub edges: Vec<[usize; 2]> }

/// Сегменты сплайна в object space: 4 контрольные точки Безье (для прямой — точки на 1/3 и 2/3).
/// pre — in-ручка первого узла, post — out-ручка последнего (нужны только открытому).
pub struct Spline { pub seg: Vec<[V3; 4]>, pub closed: bool, pub pre: V3, pub post: V3 }
impl Spline {
    fn knots(&self) -> usize { if self.closed { self.seg.len() } else { self.seg.len() + 1 } }
    /// u в [0,1] равномерно по сегментам (НЕ по длине дуги).
    pub fn at(&self, u: f64) -> V3 {
        let n = self.seg.len();
        let x = u.clamp(0.0, 1.0) * n as f64;
        let i = (x.floor() as usize).min(n - 1);
        let t = x - i as f64;
        let [a, b, c, d] = self.seg[i];
        let m = 1.0 - t;
        add(add(mul(a, m*m*m), mul(b, 3.0*m*m*t)), add(mul(c, 3.0*m*t*t), mul(d, t*t*t)))
    }
    /// Начальная касательная: у замкнутого сплайна учитывает и приходящую сторону.
    pub fn start_tangent(&self) -> V3 {
        if !self.closed { return self.tangent(0.0); }
        let h = 0.01 / self.knots() as f64;
        norm(add(norm(sub(self.at(h), self.at(0.0))), norm(sub(self.at(1.0), self.at(1.0 - h)))))
    }
    /// Биссектриса двух односторонних разностей с шагом 0.01 / число узлов.
    pub fn tangent(&self, u: f64) -> V3 {
        let h = 0.01 / self.knots() as f64;
        // На концах открытого сплайна соседней точкой служит внешняя ручка крайнего узла.
        if !self.closed && u >= 1.0 { return norm(sub(self.post, self.at(1.0 - h))); }
        if !self.closed && u <= 0.0 { return norm(sub(self.at(h), self.pre)); }
        let mut sum = [0.0; 3];
        let back = if u - h >= 0.0 { Some(u - h) } else { None };
        let fwd = if u + h <= 1.0 + 1e-12 { Some(u + h) }
                  else if self.closed { Some(u + h - 1.0) } else { None };
        if let Some(a) = back { sum = add(sum, norm(sub(self.at(u), self.at(a)))); }
        if let Some(b) = fwd {
            let from = if b < u { self.at(0.0) } else { self.at(u) };
            sum = add(sum, norm(sub(self.at(b), from)));
        }
        norm(sum)
    }
}

fn rot_axis(p: V3, d: V3, s: f64, c: f64) -> V3 {
    add(add(mul(p, c), mul(cross(d, p), s)), mul(d, dot(d, p) * (1.0 - c)))
}
/// Кратчайший поворот a -> b, применённый к p.
fn rot_between(p: V3, a: V3, b: V3) -> V3 {
    let x = cross(a, b);
    let s = len(x);
    let c = dot(a, b);
    if s < 1e-9 {
        if c > 0.0 { return p; }
        let h = if a[0].abs() < 0.9 { [1.0, 0.0, 0.0] } else { [0.0, 1.0, 0.0] };
        return rot_axis(p, norm(cross(a, h)), 0.0, -1.0);
    }
    rot_axis(p, mul(x, 1.0 / s), s, c)
}

pub struct Params { pub segs: usize, pub align: bool, pub rot_deg: f64, pub taper: f64, pub curve: f64, pub twist_deg: f64 }

fn directed(f: &Face) -> impl Iterator<Item = (usize, usize)> + '_ {
    (0..f.v.len()).map(move |i| (f.v[i], f.v[(i+1) % f.v.len()]))
}
fn has_edge(f: &Face, a: usize, b: usize) -> bool { directed(f).any(|e| e == (a, b) || e == (b, a)) }

/// Связные по рёбрам группы выделенных граней.
fn clusters(m: &Mesh) -> Vec<Vec<usize>> {
    let mut left: Vec<usize> = (0..m.faces.len()).filter(|&i| m.faces[i].sel).collect();
    let mut out = vec![];
    while !left.is_empty() {
        let mut c = vec![left.remove(0)];
        let mut k = 0;
        while k < c.len() {
            let f = &m.faces[c[k]];
            let (near, far): (Vec<usize>, Vec<usize>) = left.iter().copied()
                .partition(|&j| directed(&m.faces[j]).any(|(a, b)| has_edge(f, a, b)));
            c.extend(near);
            left = far;
            k += 1;
        }
        out.push(c);
    }
    out
}

pub fn extrude_along_spline(m: &mut Mesh, sp: &Spline, pr: &Params) {
    let segs = pr.segs;
    let sgs: Vec<u32> = m.faces.iter().map(|f| f.sg).collect();
    let topo: Vec<Vec<usize>> = m.faces.iter().map(|f| f.v.clone()).collect();
    for cl in clusters(m) {
        let mut n = [0.0; 3];
        let mut verts: Vec<usize> = vec![];
        for &fi in &cl {
            for (a, b) in directed(&m.faces[fi]) {
                n = add(n, cross(m.p[a], m.p[b]));
                if !verts.contains(&a) { verts.push(a); }
            }
        }
        let n = norm(n);
        let c = mul(verts.iter().fold([0.0; 3], |s, &v| add(s, m.p[v])), 1.0 / verts.len() as f64);

        // SG боковых граней: младший бит, не занятый гранями с общей вершиной.
        let mut used = 0u32;
        for (i, f) in topo.iter().enumerate() {
            if f.iter().any(|v| verts.contains(v)) { used |= sgs[i]; }
        }
        let side_sg = 1u32 << (!used).trailing_zeros();

        let mut bnd: Vec<(usize, usize)> = vec![];
        for &fi in &cl {
            for (a, b) in directed(&m.faces[fi]) {
                if cl.iter().filter(|&&j| has_edge(&m.faces[j], a, b)).count() == 1 { bnd.push((a, b)); }
            }
        }
        let num = |a: usize, b: usize| m.edges.iter().position(|&e| e == [a, b] || e == [b, a]).unwrap();
        let mut loops: Vec<Vec<(usize, usize)>> = vec![];
        while !bnd.is_empty() {
            let i = (0..bnd.len()).min_by_key(|&i| num(bnd[i].0, bnd[i].1)).unwrap();
            let mut l = vec![bnd.remove(i)];
            while let Some(j) = bnd.iter().position(|e| e.0 == l.last().unwrap().1) { l.push(bnd.remove(j)); }
            loops.push(l);
        }
        let dup: Vec<usize> = loops.iter().flatten().map(|e| e.0).collect();

        // Замкнутый сплайн: кольцо k берётся в u = k / (segs + 1).
        let par = |k: usize| k as f64 / (segs + sp.closed as usize) as f64;
        let (rs, rc) = (-pr.rot_deg.to_radians()).sin_cos();
        // Базис начальной касательной (опорная ось Y), кратчайший поворот Z -> нормаль, затем Rotation.
        let ta = sp.start_tangent();
        let h = cross([0.0, 1.0, 0.0], ta);
        let x = if len(h) < 1e-6 { [1.0, 0.0, 0.0] } else { norm(h) };
        let y = cross(ta, x);
        let z = [0.0, 0.0, 1.0];
        let align = |p: V3| if pr.align {
            rot_axis(rot_between([dot(x, p), dot(y, p), dot(ta, p)], z, n), n, rs, rc)
        } else { p };
        let unalign = |p: V3| if pr.align {
            let q = rot_between(rot_axis(p, n, -rs, rc), n, z);
            add(add(mul(x, q[0]), mul(y, q[1])), mul(ta, q[2]))
        } else { p };

        // Перенос рамки: кратчайший поворот от предыдущей касательной, повороты накапливаются.
        let mut frames: Vec<[V3; 3]> = vec![[[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]];
        let mut prev = ta;
        for k in 1..=segs {
            let t = sp.tangent(par(k));
            let f = frames[k-1].map(|a| rot_between(a, prev, t));
            frames.push(f);
            prev = t;
        }
        // Положение вершины p на кольце k.
        let place = |p: V3, k: usize| -> V3 {
            // Taper и Twist берут k/segs и на замкнутом сплайне тоже.
            let u = k as f64 / segs as f64;
            let scale = 1.0 + pr.taper * u + pr.curve * u * (1.0 - u);
            let mut q = unalign(mul(sub(p, c), scale));
            // Twist крутит профиль до переноса.
            let axis = if pr.align { ta } else { [0.0, 0.0, 1.0] };
            let (s, co) = (pr.twist_deg.to_radians() * u).sin_cos();
            q = rot_axis(q, axis, s, co);
            let f = frames[k];
            let r = align(add(add(mul(f[0], q[0]), mul(f[1], q[1])), mul(f[2], q[2])));
            add(add(c, r), align(sub(sp.at(par(k)), sp.at(0.0))))
        };

        let old: Vec<V3> = m.p.clone();
        let mut ring: Vec<Vec<usize>> = vec![dup.clone()];
        for k in 1..=segs {
            let r = dup.iter().map(|&v| { m.p.push(place(old[v], k)); m.p.len() - 1 }).collect();
            ring.push(r);
        }
        let at = |v: usize, k: usize| dup.iter().position(|&x| x == v).map_or(v, |i| ring[k][i]);

        // UV боковых граней Max не строит: все точки (1,1,1).
        let mut side_uv: Vec<Vec<usize>> = vec![];
        for _ in 0..=segs {
            side_uv.push(dup.iter().map(|_| { m.uv.push([1.0, 1.0, 1.0]); m.uv.len() - 1 }).collect());
        }
        let uv_of = |v: usize, k: usize| side_uv[k][dup.iter().position(|&x| x == v).unwrap()];

        let mut sides: Vec<Face> = vec![];
        for k in 1..=segs {
            for &(a, b) in loops.iter().flatten() {
                let owner = &m.faces[*cl.iter().find(|&&j| has_edge(&m.faces[j], a, b)).unwrap()];
                let q = [(a, k-1), (b, k-1), (b, k), (a, k)];
                sides.push(Face {
                    v: q.iter().map(|&(v, r)| at(v, r)).collect(),
                    uv: q.iter().map(|&(v, r)| uv_of(v, r)).collect(),
                    mat: owner.mat, sg: side_sg, sel: false,
                });
            }
        }

        for &v in &verts {
            if !dup.contains(&v) { m.p[v] = place(old[v], segs); }
        }
        for e in 0..m.edges.len() {
            let [a, b] = m.edges[e];
            if let Some(&(x, y)) = loops.iter().flatten().find(|&&d| d == (a, b) || d == (b, a)) {
                m.edges[e] = [x, y];
            } else if cl.iter().any(|&j| has_edge(&m.faces[j], a, b)) {
                m.edges[e] = [at(a, segs), at(b, segs)];
            }
        }
        for k in 1..=segs {
            for &(a, b) in loops.iter().flatten() { m.edges.push([at(a, k), at(b, k)]); }
        }
        for k in 1..=segs {
            for &v in &dup { m.edges.push([at(v, k-1), at(v, k)]); }
        }
        for &fi in &cl {
            let v = m.faces[fi].v.iter().map(|&v| at(v, segs)).collect();
            m.faces[fi].v = v;
        }
        m.faces.extend(sides);
    }
}
```

Функция закрыта. Pick Spline мышью не проверялся.

## Результаты Теста 42 (MSmooth)

Кнопка MSmooth, один прогон на 23 случая без ошибок. Модель ниже сходится с дампами Max 2024 во всех 23 (позиции с точностью 2e-5, номера вершин и рёбер, порядок вершин в гранях, Material ID, SG, UV, выделение).

**Какие вершины подразбиваются**

- Всё сводится к набору вершин S: вершины выделенных граней, выделенные вершины, концы выделенных рёбер; на уровне объекта берутся все.
- При Smoothness < 1 в S остаются только острые вершины. Вершина острая, если у неё есть ребро с двумя гранями, для которого Smoothness > (1 + cos θ) / 2. Здесь θ — угол между **нормалями углов** этих граней в самой вершине (векторное произведение двух рёбер грани при ней), а не между нормалями граней. Одно и то же ребро может быть острым с одного конца и гладким с другого.
- Ребро получает середину, если хотя бы один его конец в S. Грань разбивается вокруг центра, если у неё есть вершина из S.

**Позиции** (один шаг Catmull-Clark)

- Центр грани: среднее её вершин.
- Середина ребра: среднее двух концов и двух центров. На границе и на складке — середина отрезка.
- Вершина из S: (F + 2R + (n − 3)P) / n. Две складки: 0.75P + 0.125(A + B). Больше двух складок или всего два ребра: не двигается. Вершины вне S не двигаются.
- Складка: граничное ребро; при Separate by Smoothing — у граней нет общей группы; при Separate by Materials — разные ID.

**Топология и нумерация**

- Старые номера вершин сохраняются. Затем идут центры (по порядку граней), затем середины (по порядку рёбер).
- Нетронутые грани сдвигаются в начало, дочерние дописываются в конец по порядку родителей.
- Обход углов грани: вершина из S даёт четырёхугольник \[v, mid\_next, c, mid\_prev\]. Иначе сначала \[v, mid\_next, c\] (или \[v, v\_next, c\], если следующее ребро цело), затем, если разрезано предыдущее ребро, \[mid\_prev, v, c\].
- Рёбра нумеруются по первому появлению при обходе новых граней.
- UV: старые map-вершины остаются, затем центры, затем середины рёбер (линейно).
- Выделение: дети выделенных граней выделены; выделенное ребро даёт две половины; вершины остаются выделенными.

**Не проверено:** вогнутые углы при Smoothness < 1; вершина с одной складкой; SG = 0 при Separate by Smoothing; грани с разными развёртками по шву.

```rust
use std::collections::{BTreeSet, HashMap, HashSet};

type P = [f64; 3];
#[derive(Clone)]
pub struct Face { pub v: Vec<usize>, pub uv: Vec<usize>, pub mat: u16, pub sg: u32, pub selected: bool }
pub struct Mesh {
    pub v: Vec<P>,
    pub edges: Vec<[usize; 2]>, // в порядке номеров Max
    pub f: Vec<Face>,
    pub map: Vec<P>,            // пусто, если развёртки нет
}
pub struct Params { pub smoothness: f64, pub by_sg: bool, pub by_mat: bool }

fn add(a: P, b: P) -> P { [a[0] + b[0], a[1] + b[1], a[2] + b[2]] }
fn sub(a: P, b: P) -> P { [a[0] - b[0], a[1] - b[1], a[2] - b[2]] }
fn mul(a: P, s: f64) -> P { [a[0] * s, a[1] * s, a[2] * s] }
fn avg(i: impl Iterator<Item = P>) -> P {
    let (s, n) = i.fold(([0.0; 3], 0.0), |(s, n), p| (add(s, p), n + 1.0));
    mul(s, 1.0 / n)
}
fn key(a: usize, b: usize) -> (usize, usize) { (a.min(b), a.max(b)) }

/// Нормаль угла грани: по двум рёбрам при этой вершине.
fn corner_normal(m: &Mesh, f: &Face, vi: usize) -> P {
    let n = f.v.len();
    let i = f.v.iter().position(|&x| x == vi).unwrap();
    let a = sub(m.v[f.v[(i + 1) % n]], m.v[vi]);
    let b = sub(m.v[f.v[(i + n - 1) % n]], m.v[vi]);
    let c = [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
    let l = (c[0] * c[0] + c[1] * c[1] + c[2] * c[2]).sqrt().max(1e-12);
    mul(c, 1.0 / l)
}

/// `verts`: вершины выделения (или все, если выделения нет).
pub fn msmooth(m: &Mesh, verts: &BTreeSet<usize>, p: &Params) -> Option<Mesh> {
    let mut ef: HashMap<(usize, usize), Vec<usize>> = HashMap::new();
    let mut vf = vec![Vec::new(); m.v.len()];
    for (fi, f) in m.f.iter().enumerate() {
        for i in 0..f.v.len() {
            ef.entry(key(f.v[i], f.v[(i + 1) % f.v.len()])).or_default().push(fi);
            vf[f.v[i]].push(fi);
        }
    }
    let mut ve = vec![Vec::new(); m.v.len()];
    for e in &m.edges { ve[e[0]].push(key(e[0], e[1])); ve[e[1]].push(key(e[0], e[1])); }

    let mut s = verts.clone();
    if p.smoothness < 1.0 {
        s.retain(|&v| ve[v].iter().any(|k| {
            let fs = &ef[k];
            if fs.len() != 2 { return false; }
            let a = corner_normal(m, &m.f[fs[0]], v);
            let b = corner_normal(m, &m.f[fs[1]], v);
            let c = a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
            p.smoothness > (1.0 + c) / 2.0 + 1e-6
        }));
    }
    if s.is_empty() { return None; }

    let crease = |k: &(usize, usize)| {
        let fs = &ef[k];
        if fs.len() < 2 { return true; }
        let (a, b) = (&m.f[fs[0]], &m.f[fs[1]]);
        (p.by_sg && a.sg & b.sg == 0) || (p.by_mat && a.mat != b.mat)
    };
    let cen: Vec<P> = m.f.iter().map(|f| avg(f.v.iter().map(|&i| m.v[i]))).collect();
    let hit: Vec<bool> = m.f.iter().map(|f| f.v.iter().any(|v| s.contains(v))).collect();

    // новые вершины: центры граней, потом середины рёбер
    let mut v = m.v.clone();
    let mut cid = HashMap::new();
    for fi in 0..m.f.len() {
        if hit[fi] { cid.insert(fi, v.len()); v.push(cen[fi]); }
    }
    let mut mid = HashMap::new();
    for e in &m.edges {
        if !s.contains(&e[0]) && !s.contains(&e[1]) { continue; }
        let k = key(e[0], e[1]);
        mid.insert(k, v.len());
        let ends = [m.v[e[0]], m.v[e[1]]];
        v.push(if crease(&k) {
            avg(ends.into_iter())
        } else {
            avg(ends.into_iter().chain(ef[&k].iter().map(|&f| cen[f])))
        });
    }
    // старые вершины
    for &i in &s {
        let n = ve[i].len();
        if n <= 2 { continue; }
        let other = |k: &(usize, usize)| m.v[k.0 + k.1 - i];
        let cr: Vec<_> = ve[i].iter().filter(|k| crease(k)).collect();
        if cr.len() > 2 { continue; }
        if cr.len() == 2 {
            v[i] = add(mul(m.v[i], 0.75), mul(add(other(cr[0]), other(cr[1])), 0.125));
        } else {
            let f = avg(vf[i].iter().map(|&x| cen[x]));
            let r = avg(ve[i].iter().map(|k| mul(add(m.v[k.0], m.v[k.1]), 0.5)));
            v[i] = mul(add(add(f, mul(r, 2.0)), mul(m.v[i], n as f64 - 3.0)), 1.0 / n as f64);
        }
    }

    // карта: центры, потом середины
    let uv = !m.map.is_empty();
    let mut map = m.map.clone();
    let mut mc = HashMap::new();
    let mut mm = HashMap::new();
    if uv {
        for fi in 0..m.f.len() {
            if !hit[fi] { continue; }
            mc.insert(fi, map.len());
            let c = avg(m.f[fi].uv.iter().map(|&i| m.map[i]));
            map.push(c);
        }
        for e in &m.edges {
            let k = key(e[0], e[1]);
            if !mid.contains_key(&k) { continue; }
            for &fi in &ef[&k] {
                let f = &m.f[fi];
                let at = |x| f.uv[f.v.iter().position(|&y| y == x).unwrap()];
                let mk = key(at(e[0]), at(e[1]));
                mm.entry(mk).or_insert_with(|| {
                    map.push(mul(add(m.map[mk.0], m.map[mk.1]), 0.5));
                    map.len() - 1
                });
            }
        }
    }

    let mut faces: Vec<Face> = (0..m.f.len()).filter(|&i| !hit[i]).map(|i| m.f[i].clone()).collect();
    for (fi, f) in m.f.iter().enumerate() {
        if !hit[fi] { continue; }
        let n = f.v.len();
        let c = cid[&fi];
        for i in 0..n {
            let (j, h) = ((i + 1) % n, (i + n - 1) % n);
            let (a, b, z) = (f.v[i], f.v[j], f.v[h]);
            let next = mid.get(&key(a, b)).copied();
            let prev = mid.get(&key(z, a)).copied();
            let t = |x: usize| if uv { f.uv[x] } else { 0 };
            let tm = |x: usize, y: usize| if uv { mm.get(&key(f.uv[x], f.uv[y])).copied().unwrap_or(0) } else { 0 };
            let tc = if uv { mc[&fi] } else { 0 };
            let mut push = |vv: Vec<usize>, tt: Vec<usize>| faces.push(Face {
                v: vv, uv: if uv { tt } else { Vec::new() },
                mat: f.mat, sg: f.sg, selected: f.selected,
            });
            match (next, prev) {
                (Some(x), Some(y)) if s.contains(&a) =>
                    push(vec![a, x, c, y], vec![t(i), tm(i, j), tc, tm(h, i)]),
                _ => {
                    match next {
                        Some(x) => push(vec![a, x, c], vec![t(i), tm(i, j), tc]),
                        None => push(vec![a, b, c], vec![t(i), t(j), tc]),
                    }
                    if let Some(y) = prev { push(vec![y, a, c], vec![tm(h, i), t(i), tc]); }
                }
            }
        }
    }
    // рёбра: по первому появлению при обходе граней
    let mut seen = HashSet::new();
    let mut edges = Vec::new();
    for f in &faces {
        for i in 0..f.v.len() {
            let (a, b) = (f.v[i], f.v[(i + 1) % f.v.len()]);
            if seen.insert(key(a, b)) { edges.push([a, b]); }
        }
    }
    Some(Mesh { v, edges, f: faces, map })
}
```

Функция закрыта.

## Результаты Теста 43 (Remove Isolated Vertices, Remove Unused Map Verts, View/Grid Align)

26 случаев, ошибок нет, модель на Rust сходится с дампом во всех 26.

**Remove Isolated Vertices** (кнопка #RemoveIsoVerts и метод deleteIsoVerts() дают одно и то же)

- Удаляются все вершины, не входящие ни в одну грань, независимо от уровня и выделения.
- Оставшиеся вершины нумеруются подряд с сохранением порядка. Грани, порядок рёбер и map-вершины не меняются.
- Выделение граней сохраняется. Выделенная изолированная вершина исчезает вместе с выделением.

**Remove Unused Map Verts** (#RemoveIsoMapVerts и DeleteIsoMapVerts())

- Во всех каналах (проверены 1 и 2) удаляются map-вершины, на которые не ссылается ни одна грань; индексы в гранях переписываются.
- Геометрия, включая изолированные вершины, и выделение не меняются.
- polyop.deleteFaces сам убирает освободившиеся map-вершины даже при delIsoVerts:false.

**View Align** (#AlignView)

- Двигаются только выделенные вершины (концы рёбер, вершины граней). На уровне объекта двигаются все.
- Плоскость параллельна плоскости вида и проходит через **среднее** этих вершин, а не через центр габарита.
- Проекция ортогональна в **локальных** координатах объекта: мировая нормаль вида n переводится в локальную как n·R⁻¹. При повороте с неравномерным масштабом результат в мире не лежит в плоскости, параллельной экрану (если вид не совпадает с осью масштаба).

**Grid Align** (#AlignGrid)

- Те же правила выбора вершин. Плоскость — сетка активного вида через начало мира: Top — XY, Front — XZ, Left — YZ, User — XY. Топология и выделение не меняются.
- Уточнено Тестом 44 (объект растянут, затем повёрнут): View Align и Grid Align двигают вершины в мире вдоль нормали вида N, но на плоскость с нормалью m = (Aᵀ·A)⁻¹·N, где строки A — оси объекта. Это то же самое, что ортогональная проекция в локальных координатах. У Grid Align плоскость идёт через начало мира, у View Align через среднее выделенных. 6/6 случаев, расхождение до 8e-6. Тогда же проверено: при удалении изолированных вершин выделение переносится на новые номера, а неиспользуемая map-вершина в середине нумерации удаляется с перенумерацией следующих.

```rust
type P = [f64; 3];
fn sub(a: P, b: P) -> P { [a[0]-b[0], a[1]-b[1], a[2]-b[2]] }
fn dot(a: P, b: P) -> f64 { a[0]*b[0] + a[1]*b[1] + a[2]*b[2] }
fn cross(a: P, b: P) -> P { [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]] }

/// Матрица Max: строки r — оси объекта, t — позиция; world = local * r + t.
pub struct Tm { pub r: [P; 3], pub t: P }
impl Tm {
    /// Мировой вектор -> локальный (v * r^-1).
    pub fn dir_to_local(&self, v: P) -> P {
        let [a, b, c] = self.r;
        let det = dot(a, cross(b, c));
        [dot(v, cross(b, c)) / det, dot(v, cross(c, a)) / det, dot(v, cross(a, b)) / det]
    }
}

fn project(v: &mut [P], sel: &[usize], origin: P, n: P) {
    let nn = dot(n, n);
    for &i in sel {
        let d = dot(sub(v[i], origin), n) / nn;
        for k in 0..3 { v[i][k] -= d * n[k]; }
    }
}

/// v - локальные координаты; view_dir - мировая нормаль плоскости вида.
pub fn view_align(v: &mut [P], sel: &[usize], tm: &Tm, view_dir: P) {
    if sel.is_empty() { return; }
    let mut c = [0.0; 3];
    for &i in sel { for k in 0..3 { c[k] += v[i][k] / sel.len() as f64; } }
    project(v, sel, c, tm.dir_to_local(view_dir));
}

/// grid_n - мировая нормаль сетки; сетка проходит через начало мира.
pub fn grid_align(v: &mut [P], sel: &[usize], tm: &Tm, grid_n: P) {
    let origin = tm.dir_to_local([-tm.t[0], -tm.t[1], -tm.t[2]]);
    project(v, sel, origin, tm.dir_to_local(grid_n));
}

/// Remove Iso Verts / Unused Map Verts: возвращает old -> new.
pub fn compact<T: Clone>(items: &mut Vec<T>, faces: &[Vec<usize>]) -> Vec<Option<usize>> {
    let mut used = vec![false; items.len()];
    for f in faces { for &i in f { used[i] = true; } }
    let mut map = vec![None; items.len()];
    let mut out = Vec::new();
    for (i, x) in items.iter().enumerate() {
        if used[i] { map[i] = Some(out.len()); out.push(x.clone()); }
    }
    *items = out;
    map
}
```

## Результаты Тестов 45–46: Material ID и Smoothing Groups

Test45 проверял выбор, назначение и чтение ID и групп, Test46 — Auto Smooth с выделенными гранями. Модель Auto Smooth совпала с Max в 42 случаях из 42 (для цилиндров сравнивались первые 20 граней: дамп обрезал список).

**Операции**

- Material ID в методах считаются с 1. selectByMaterial 0 не выбирает ничего; setMaterialIndex 4 даёт ID 4.
- selectBySmoothGroup берёт грани с любым общим битом (маска 3 захватывает и группу 1, и группу 2). Маска 0 не выбирает ничего. По умолчанию выделение заменяется; с clearCurrentSelection:false — дополняется.
- setSmoothingGroups(bits, mask): new = (old & !mask) | (bits & mask), только выделенные грани. Очистка: bits = 0, mask = -1; кнопка #ClearSmoothingGroups даёт то же.
- На уровне объекта или без выделенных граней назначение ID, очистка и Auto Smooth ничего не меняют.
- Группа 32 читается как знаковое число -2147483648: в Rust хранить u32.
- getSmoothingGroups: any = OR, all = AND по выделенным; без выделения оба 0.
- getMaterialIndex: при разных ID det = false, возвращается ID первой выделенной грани; без выделения 1 и det = false.

**Auto Smooth**

1. Меняются только выделенные грани, их старые биты отбрасываются.
2. Выделенные грани объединяются обходом по общим рёбрам, если угол между нормалями соседей не больше порога. Равенство порогу сглаживается.
3. Группы обрабатываются по порядку граней.
4. Группе даётся младший бит, не занятый ни одной гранью, у которой есть с ней общая вершина, в том числе невыделенной. Ещё не обработанные выделенные грани считаются за 0.
5. Вырожденная грань нулевой площади (крышка у вершины конуса) ведёт себя так, будто её нормаль +Z.

Примеры: куб при 45° получает группы 1, 1, 2, 4, 2, 4; грань, касающаяся соседа с группой 1 только по диагонали, получает 2.

Не проверено: все 32 бита заняты (модель даёт 0 — это допущение); диалоги Select By ID и Select By SG в интерфейсе.

```rust
/// sg — биты групп граней, mat — Material ID (с 1), sel — выделение граней.
pub fn set_smoothing_groups(sg: &mut [u32], sel: &[bool], bits: u32, mask: u32) {
    for (g, _) in sg.iter_mut().zip(sel).filter(|(_, &s)| s) {
        *g = (*g & !mask) | (bits & mask);
    }
}

pub fn set_material_id(mat: &mut [u16], sel: &[bool], id: u16) {
    for (m, _) in mat.iter_mut().zip(sel).filter(|(_, &s)| s) { *m = id; }
}

/// Грани, у которых есть хотя бы один общий бит с `bits`.
pub fn select_by_sg(sg: &[u32], sel: &mut [bool], bits: u32, clear: bool) {
    for (s, g) in sel.iter_mut().zip(sg) { *s = (!clear && *s) || g & bits != 0; }
}

pub fn select_by_material(mat: &[u16], sel: &mut [bool], id: u16, clear: bool) {
    for (s, &m) in sel.iter_mut().zip(mat) { *s = (!clear && *s) || m == id; }
}

/// (биты хотя бы одной выделенной грани, общие биты всех); без выделения (0, 0).
pub fn query_sg(sg: &[u32], sel: &[bool]) -> (u32, u32) {
    let mut it = sg.iter().zip(sel).filter(|(_, &s)| s).map(|(&g, _)| g);
    match it.next() {
        None => (0, 0),
        Some(first) => it.fold((first, first), |(any, all), g| (any | g, all & g)),
    }
}

/// (ID первой выделенной грани, однозначен ли он); без выделения (1, false).
pub fn query_material(mat: &[u16], sel: &[bool]) -> (u16, bool) {
    let mut it = mat.iter().zip(sel).filter(|(_, &s)| s).map(|(&m, _)| m);
    match it.next() {
        None => (1, false),
        Some(first) => (first, it.all(|m| m == first)),
    }
}
```

```rust
use std::collections::HashSet;
type P = [f64; 3];

/// Нормаль Ньюэлла; у вырожденной грани (нулевая площадь) Max ведёт себя как при +Z.
pub fn face_normal(v: &[P], f: &[usize]) -> P {
    let mut n = [0.0; 3];
    for i in 0..f.len() {
        let (a, b) = (v[f[i]], v[f[(i + 1) % f.len()]]);
        n[0] += (a[1] - b[1]) * (a[2] + b[2]);
        n[1] += (a[2] - b[2]) * (a[0] + b[0]);
        n[2] += (a[0] - b[0]) * (a[1] + b[1]);
    }
    let l = (n[0] * n[0] + n[1] * n[1] + n[2] * n[2]).sqrt();
    if l < 1e-9 { [0.0, 0.0, 1.0] } else { [n[0] / l, n[1] / l, n[2] / l] }
}

/// Auto Smooth по выделенным граням. `sg` — биты групп всех граней.
pub fn auto_smooth(v: &[P], faces: &[Vec<usize>], sg: &mut [u32], sel: &[bool], threshold_deg: f64) {
    let normals: Vec<P> = faces.iter().map(|f| face_normal(v, f)).collect();
    let edges: Vec<HashSet<(usize, usize)>> = faces.iter().map(|f| {
        (0..f.len()).map(|i| {
            let (a, b) = (f[i], f[(i + 1) % f.len()]);
            (a.min(b), a.max(b))
        }).collect()
    }).collect();
    // равенство порогу сглаживается; запас на погрешность float
    let limit = threshold_deg.to_radians() + 1e-4;
    for f in 0..faces.len() { if sel[f] { sg[f] = 0; } }
    let mut done = vec![false; faces.len()];
    for seed in 0..faces.len() {
        if !sel[seed] || done[seed] { continue; }
        done[seed] = true;
        let mut group = vec![seed];
        let mut i = 0;
        while i < group.len() {
            let a = group[i];
            for b in 0..faces.len() {
                if !sel[b] || done[b] || edges[a].is_disjoint(&edges[b]) { continue; }
                let d: f64 = (0..3).map(|k| normals[a][k] * normals[b][k]).sum();
                if d.clamp(-1.0, 1.0).acos() <= limit { done[b] = true; group.push(b); }
            }
            i += 1;
        }
        // заняты биты всех граней, касающихся группы хотя бы вершиной
        let verts: HashSet<usize> = group.iter().flat_map(|&g| faces[g].iter().copied()).collect();
        let used = (0..faces.len())
            .filter(|&o| !group.contains(&o) && faces[o].iter().any(|x| verts.contains(x)))
            .fold(0u32, |m, o| m | sg[o]);
        let bit = if used == u32::MAX { 0 } else { 1u32 << used.trailing_ones() };
        for &g in &group { sg[g] = bit; }
    }
}
```

## Результаты Теста 47: Hide / Unhide

Плоскость 3×3, 30 случаев, ошибок нет. Модель флагов на Rust совпала с Max в 21 проверенном состоянии из 21; выделение и операции топологии разобраны по дампу.

**Флаги**

- Скрытие — это флаги вершин и граней, топология не меняется. У рёбер своего флага нет: Hide на уровне рёбер возвращает false и ничего не делает.
- Hide Selection на уровне полигонов скрывает грани и вершины, у которых скрыты все грани. Hide на уровне вершин ставит флаг только вершинам, грани остаются видимыми.
- Скрытое снимается с выделения. Hide при пустом выделении возвращает false.
- Hide Unselected при пустом выделении на уровне полигонов скрывает всё.
- Unhide All для полигонов открывает грани и их вершины, но вершину, скрытую вручную у видимой грани, не трогает. Unhide All для вершин открывает все вершины, даже у скрытых граней; грани остаются скрытыми.
- polyop.setHiddenFaces и setHiddenVerts добавляют к уже скрытому, а не заменяют.

**Выделение**

- Select All, Invert и Grow не берут скрытые грани; Select All на уровне вершин не берёт скрытую вершину.
- SetSelection из скрипта не выделяет скрытую грань.
- Конвертация выделения скрытое не отсеивает: вершина 6 → грани 1, 2, 4, 5, хотя грань 5 скрыта.
- Select All на уровне рёбер взял все 24 ребра, но у каждого есть видимая соседняя грань, поэтому случай ничего не доказывает.

**Операции топологии**

- Tessellate и MeshSmooth на уровне объекта (методы) обрабатывают и скрытые грани; дочерние грани наследуют флаг. Новые вершины внутри скрытой грани скрытыми не помечаются.
- Extrude соседней грани: новые боковые грани видимы. Extrude скрытой грани (polyop) работает, верхняя грань остаётся скрытой, боковые видимы.
- Remove вершины между скрытой и видимой гранью: объединённая грань видима (один случай).
- Select All + Delete сохраняет скрытую грань.

Не проверено: Attach и Detach со скрытым, выделение мышью, Select All рёбер вокруг изолированной скрытой области. Отдельно: после кнопок #Tessellate и #MeshSmooth на объекте со скрытыми элементами скрипт получал ошибку обращения к удалённому объекту; причина не выяснена.

```rust
#[derive(Clone)]
pub struct Visibility {
    pub hid_v: Vec<bool>,
    pub hid_f: Vec<bool>,
}

impl Visibility {
    pub fn new(nv: usize, nf: usize) -> Self {
        Self { hid_v: vec![false; nv], hid_f: vec![false; nf] }
    }

    /// Hide на уровне полигонов. Скрытое снимается с выделения; false, если нечего скрывать.
    pub fn hide_faces(&mut self, faces: &[Vec<usize>], sel: &mut [bool]) -> bool {
        if !sel.contains(&true) { return false; }
        for (h, s) in self.hid_f.iter_mut().zip(sel.iter_mut()) {
            *h |= *s;
            *s = false;
        }
        self.hide_covered_verts(faces);
        true
    }

    /// Вершина скрывается, если все её грани скрыты.
    fn hide_covered_verts(&mut self, faces: &[Vec<usize>]) {
        let nv = self.hid_v.len();
        let (mut used, mut visible) = (vec![false; nv], vec![false; nv]);
        for (f, face) in faces.iter().enumerate() {
            for &v in face {
                used[v] = true;
                visible[v] |= !self.hid_f[f];
            }
        }
        for v in 0..nv { self.hid_v[v] |= used[v] && !visible[v]; }
    }

    /// Hide на уровне вершин: грани не трогаются.
    pub fn hide_verts(&mut self, sel: &mut [bool]) -> bool {
        if !sel.contains(&true) { return false; }
        for (h, s) in self.hid_v.iter_mut().zip(sel.iter_mut()) {
            *h |= *s;
            *s = false;
        }
        true
    }

    /// Hide Unselected (грани). Пустое выделение скрывает всё.
    pub fn hide_unselected_faces(&mut self, faces: &[Vec<usize>], sel: &[bool]) {
        for (h, s) in self.hid_f.iter_mut().zip(sel) { *h |= !*s; }
        self.hide_covered_verts(faces);
    }

    pub fn hide_unselected_verts(&mut self, sel: &[bool]) {
        for (h, s) in self.hid_v.iter_mut().zip(sel) { *h |= !*s; }
    }

    /// Unhide All (полигоны): открывает и вершины скрытых граней.
    pub fn unhide_faces(&mut self, faces: &[Vec<usize>]) {
        for (f, face) in faces.iter().enumerate() {
            if self.hid_f[f] {
                for &v in face { self.hid_v[v] = false; }
                self.hid_f[f] = false;
            }
        }
    }

    pub fn unhide_verts(&mut self) {
        self.hid_v.fill(false);
    }
}

/// Select All / Invert / Grow / SetSelection не берут скрытое.
pub fn drop_hidden(sel: &mut [bool], hidden: &[bool]) {
    for (s, h) in sel.iter_mut().zip(hidden) { *s &= !*h; }
}
```

Пошаговые инструкции для строк 10–14 таблицы добавлю по мере разбора предыдущих.

| № | Что проверяем | Тестовая сцена | Что записать |
| --- | --- | --- | --- |
| 1 | Кривая Soft Selection | Plane 100×100 единиц с 100×100 сегментами, выбрать центральную вершину, Falloff 20, сдвиг по Z на 10 | Z вершин вдоль одного ряда для пар Pinch и Bubble: 0 и 0, 0 и 1, 1 и 0, –1 и 0, 0 и –1; вес равен Z, делённому на 10 |
| 2 | Единицы и пространство Falloff | Тот же Plane с Scale 2 и поворотом; затем Edge Distance с числом рёбер 3 и 5 | Радиус влияния в мировых и локальных единицах; граница при Edge Distance |
| 3 | Несколько выбранных вершин | Две вершины на расстоянии 30 | Вес средней вершины: расстояние до ближайшей, до центра или иное |
| 4 | Extrude: Group, Local Normal, By Polygon | Sphere с 8 сегментами, два соседних полигона, Height 10 | Позиции вершин, число и нормали новых полигонов, их ID и группы |
| 5 | Inset | Квад 10×10 и прямоугольник 10×20 при Amount 1; затем выпуклый и вогнутый полигон; Group и By Polygon | Позиции новых вершин; смещение углов по перпендикуляру или по биссектрисе |
| 6 | Outline и Bevel | Та же сцена, значения плюс и минус 1 | Размер контура, знак расширения |
| 7 | Chamfer | Box 20, ребро, Amount 2; Segments 1 и 3; Open; ребро на границе | Расстояние новых рёбер, число полигонов, ID и группы новых полигонов, повторяемость «случайного» ID за десять запусков |
| 8 | Connect | Plane, кольцо рёбер; Segments 3, Pinch плюс и минус 50, Slide плюс и минус 50 | Положение новых рёбер вдоль ряда |
| 9 | Weld и Target Weld | Две вершины на расстоянии 0.5; затем цепочка из трёх вершин с шагом 0.4 | Результат при порогах 0.3, 0.5, 0.9; положение вершины после склейки |
| 10 | Collapse | Асимметричный выбор вершин | Положение: среднее, центр габаритов или иное |
| 11 | Remove и Clean Remove | Ребро между двумя квадами; вершина с тремя рёбрами | Оставшиеся вершины, число полигонов, плоскостность |
| 12 | Retriangulate | Вогнутый полигон из восьми вершин при enableEnhancedRetriangulation равном true и false | Диагонали до и после |
| 13 | By Angle и конвертация уровней | Box со скошенными гранями при Angle 44, 45, 46, 90; Shift+клик по кнопке уровня | Строгость неравенства; третий способ конвертации |
| 14 | Material ID, группы сглаживания и UV | Каждая операция выше при заранее назначенных разных ID, группах и UV у соседних полигонов | Заполненная таблица из раздела про Material ID |

Результаты можно присылать в чат в виде выгрузки скрипта: по ним я восстановлю формулы и впишу их в соответствующие разделы вместо пометок «проверить».