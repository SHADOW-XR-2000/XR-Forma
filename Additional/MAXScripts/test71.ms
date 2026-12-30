-- test71.ms : Paint Deformation (мышью)
-- Scripting > Run Script. Кисти: панель Modify > свиток Paint Deformation.
-- Результат: C:\MaxDumps\test71.txt . Создаёт и удаляет только объекты T69_*.
try (destroyDialog T69_roll) catch ()
try (close T69_out) catch ()
gc()

global T69_roll
global T69_obj
global T69_out
global T69_step = 1
global T69_warned = false
global T69_orig = #()

-- #(Value, Size, Strength, объект, задание); объект: 0 тот же, что на прошлом шаге,
-- 1 плоский, 2 бугристый, 3 со сгибом
global T69_steps = #(
  #(10.0, 20.0, 1.0, 1, "Нажмите кнопку Push/Pull. ОДИН щелчок в центр сетки. Затем ПКМ"),
  #(10.0, 20.0, 1.0, 0, "Ещё раз нажмите Push/Pull и сделайте ещё ОДИН щелчок в то же место (центр). Затем ПКМ"),
  #(10.0, 20.0, 0.5, 2, "Нажмите кнопку Relax. ОДИН щелчок в центр. Затем ПКМ"),
  #(10.0, 20.0, 1.0, 1, "Нажмите Push/Pull. ОДИН щелчок в центр. Затем ПКМ"),
  #(10.0, 20.0, 0.5, 0, "Нажмите кнопку REVERT (должна подсветиться). ОДИН щелчок в центр: холм должен стать НИЖЕ. Затем ПКМ")
)
global T69_prev = #()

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
  if s[4] != 0 do
  (
    T69_clear()
    T69_obj = convertToPoly (plane length:100 width:100 lengthsegs:40 widthsegs:40)
    T69_obj.name = "T69_plane"
    if s[4] >= 2 do
      for i = 1 to (polyop.getNumVerts T69_obj) do
      (
        local p = polyop.getVert T69_obj i
        local ix = mod (i - 1) 41
        local iy = (i - 1) / 41
        if s[4] == 2 and abs p.x <= 15.01 and abs p.y <= 15.01 do p.z = mod (ix * 7 + iy * 13) 5
        if s[4] == 3 and p.x > 0 do p.z = p.x
        polyop.setVert T69_obj i p
      )
    update T69_obj
  )
  -- на шагах с тем же объектом режим не меняем, чтобы не сделать Commit
  if s[4] != 0 do
  (
    select T69_obj
    viewport.setType #view_top
    max zoomext sel
    max modify mode
    subObjectLevel = 0
  )
  format "setup %\n" T69_step to:T69_out
  T69_prop #paintDeformValue s[1]
  T69_prop #paintDeformSize s[2]
  T69_prop #paintDeformStrength s[3]
  T69_prop #paintDeformAxis 1
  if s[4] != 0 do T69_orig = for i = 1 to (polyop.getNumVerts T69_obj) collect (polyop.getVert T69_obj i)
  T69_prev = for i = 1 to (polyop.getNumVerts T69_obj) collect (polyop.getVert T69_obj i)
  completeRedraw()
  T69_roll.lblStep.text = "Шаг " + T69_step as string + " из " + T69_steps.count as string + ":  Value " + s[1] as string + ", Size " + s[2] as string + ", Strength " + s[3] as string
  T69_roll.lblTask.text = s[5]
)

fn T69_dump =
(
  local o = T69_obj
  local moved = #()
  for i = 1 to T69_orig.count do if distance (polyop.getVert o i) T69_orig[i] > 0.0001 do append moved i
  local changed = 0
  for i = 1 to T69_prev.count do if distance (polyop.getVert o i) T69_prev[i] > 0.0001 do changed += 1
  if changed == 0 and not T69_warned do
  (
    T69_warned = true
    T69_roll.lblTask.text = "Изменений нет. Повторите; если так и должно быть, нажмите ещё раз"
    return false
  )
  format "case % changed=% moved=% level=% selv=%\n" T69_step changed moved.count subObjectLevel (polyop.getVertSelection o).numberSet to:T69_out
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
        messageBox "Готово. Пришлите свежий файл test71*.txt из C:\\MaxDumps" title:"test71"
      )
    )
  )
  catch (format "ОШИБКА на шаге %: %\n" T69_step (getCurrentException()))
)

rollout T69_roll "test71 (окно можно перетаскивать)" width:420
(
  label lblStep "" align:#left
  label lblTask "" align:#left height:48 width:400
  button btnNext "Записать и дальше" width:200 height:32
  on btnNext pressed do T69_next()
  on T69_roll close do (try (close T69_out) catch ())
)

(
  makeDir @"C:\MaxDumps" all:true
  local path = @"C:\MaxDumps\test71.txt"
  T69_out = createFile path
  local n = 2
  while T69_out == undefined and n < 10 do
  (
    path = @"C:\MaxDumps\test71_" + n as string + ".txt"
    T69_out = createFile path
    n += 1
  )
  format "test71: дамп пишется в %\n" path
  T69_step = 1
  createDialog T69_roll pos:[sysInfo.desktopSize.x - 470, 40]
  try (T69_setup()) catch (format "ОШИБКА в подготовке: %\n" (getCurrentException()))
)
