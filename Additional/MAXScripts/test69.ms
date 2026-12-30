-- test69.ms : Paint Deformation (мышью)
-- Scripting > Run Script. Кисти: панель Modify > свиток Paint Deformation.
-- Результат: C:\MaxDumps\test69.txt . Создаёт и удаляет только объекты T69_*.
try (destroyDialog T69_roll) catch ()
try (close T69_out) catch ()
gc()

global T69_roll
global T69_obj
global T69_out
global T69_step = 1
global T69_warned = false
global T69_orig = #()

-- #(Value, Size, Strength, подготовка, задание)
global T69_steps = #(
  #(10.0, 20.0, 1.0, 0, "Push/Pull: ОДИН короткий щелчок в центр сетки, мышь не тянуть; ПКМ"),
  #(10.0, 20.0, 0.5, 0, "Push/Pull: один короткий щелчок в центр; ПКМ"),
  #(10.0, 20.0, 1.0, 0, "Push/Pull: ДВА щелчка в центр, не сдвигая мышь между ними; ПКМ"),
  #(10.0, 20.0, 1.0, 0, "Push/Pull: один штрих слева направо через центр, кнопку не отпускать; ПКМ"),
  #(10.0, 20.0, 1.0, 1, "Relax: один короткий щелчок в центр (там шип); ПКМ"),
  #(10.0, 20.0, 1.0, 0, "Push/Pull: щелчок в центр. Потом кнопка Revert и ОДИН щелчок туда же; ПКМ"),
  #(10.0, 20.0, 1.0, 2, "Выделение не менять. Push/Pull: щелчок в центр (на границу выделения); ПКМ")
)

fn T69_clear =
(
  try (max create mode) catch ()
  for x in (for n in objects where matchPattern n.name pattern:"T69_*" collect n) do delete x
)

fn T69_prop nm val =
(
  local ok = true
  try (setProperty T69_obj nm val) catch (ok = false)
  local rd = "?"
  try (rd = (getProperty T69_obj nm) as string) catch ()
  format "prop % set=% ok=% read=%\n" nm val ok rd to:T69_out
)

fn T69_setup =
(
  local s = T69_steps[T69_step]
  T69_warned = false
  T69_clear()
  T69_obj = convertToPoly (plane length:100 width:100 lengthsegs:40 widthsegs:40)
  T69_obj.name = "T69_plane"
  if s[4] == 1 do polyop.setVert T69_obj 841 [0,0,10]
  update T69_obj
  select T69_obj
  viewport.setType #view_top
  max zoomext sel
  max modify mode
  subObjectLevel = 0
  if s[4] == 2 do
  (
    subObjectLevel = 1
    local ids = for i = 1 to (polyop.getNumVerts T69_obj) where (polyop.getVert T69_obj i).x <= 0.01 collect i
    polyop.setVertSelection T69_obj ids
  )
  format "setup %\n" T69_step to:T69_out
  T69_prop #paintDeformValue s[1]
  T69_prop #paintDeformSize s[2]
  T69_prop #paintDeformStrength s[3]
  T69_prop #paintDeformAxis 1
  T69_orig = for i = 1 to (polyop.getNumVerts T69_obj) collect (polyop.getVert T69_obj i)
  completeRedraw()
  T69_roll.lblStep.text = "Шаг " + T69_step as string + " из " + T69_steps.count as string + ":  Value " + s[1] as string + ", Size " + s[2] as string + ", Strength " + s[3] as string
  T69_roll.lblTask.text = s[5]
)

fn T69_dump =
(
  local o = T69_obj
  local moved = #()
  for i = 1 to T69_orig.count do if distance (polyop.getVert o i) T69_orig[i] > 0.0001 do append moved i
  if moved.count == 0 and not T69_warned do
  (
    T69_warned = true
    T69_roll.lblTask.text = "Изменений нет. Повторите; если так и должно быть, нажмите ещё раз"
    return false
  )
  format "case % moved=% level=% selv=%\n" T69_step moved.count subObjectLevel (polyop.getVertSelection o).numberSet to:T69_out
  T69_prop #paintDeformValue (try (getProperty o #paintDeformValue) catch (0))
  T69_prop #paintDeformSize (try (getProperty o #paintDeformSize) catch (0))
  T69_prop #paintDeformStrength (try (getProperty o #paintDeformStrength) catch (0))
  for i in moved do
  (
    local a = T69_orig[i]
    local d = (polyop.getVert o i) - a
    format "m % % % % % %\n" i (formattedPrint a.x format:".2f") (formattedPrint a.y format:".2f") (formattedPrint d.x format:".4f") (formattedPrint d.y format:".4f") (formattedPrint d.z format:".4f") to:T69_out
  )
  flush T69_out
  true
)

fn T69_next =
(
  try
  (
    if T69_dump() do
    (
      if T69_step < T69_steps.count then
      (
        T69_step += 1
        T69_setup()
      )
      else
      (
        format "END\n" to:T69_out
        close T69_out
        T69_clear()
        destroyDialog T69_roll
        messageBox "Готово. Пришлите свежий файл test69*.txt из C:\\MaxDumps" title:"test69"
      )
    )
  )
  catch (format "ОШИБКА на шаге %: %\n" T69_step (getCurrentException()))
)

rollout T69_roll "test69 (окно можно перетаскивать)" width:420
(
  label lblStep "" align:#left
  label lblTask "" align:#left height:48 width:400
  button btnNext "Записать и дальше" width:200 height:32
  on btnNext pressed do T69_next()
  on T69_roll close do (try (close T69_out) catch ())
)

(
  makeDir @"C:\MaxDumps" all:true
  local path = @"C:\MaxDumps\test69.txt"
  T69_out = createFile path
  local n = 2
  while T69_out == undefined and n < 10 do
  (
    path = @"C:\MaxDumps\test69_" + n as string + ".txt"
    T69_out = createFile path
    n += 1
  )
  format "test69: дамп пишется в %\n" path
  T69_step = 1
  createDialog T69_roll pos:[sysInfo.desktopSize.x - 470, 40]
  try (T69_setup()) catch (format "ОШИБКА в подготовке: %\n" (getCurrentException()))
)
