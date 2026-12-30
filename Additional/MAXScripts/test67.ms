-- test67.ms : QuickSlice (мышью)
-- Запуск: Scripting > Run Script. Откроется окно с заданиями, выполняйте по шагам.
-- Кнопка QuickSlice: панель Modify > свиток Edit Geometry.
-- Результат: C:\MaxDumps\test67.txt . Создаёт и удаляет только объекты T62_*.

try (destroyDialog T62_roll) catch ()
try (close T62_out) catch ()
gc()

global T62_roll
global T62_obj
global T62_step = 1
global T62_out
global T62_warned = false
global T62_nv0 = 0

-- #(вид, объект, уровень, выделенные грани, задание)
global T62_steps = #(
  #("top",   "plane", 0, #{},          "QuickSlice: щёлкните СЛЕВА и СПРАВА вне объекта (линия наискосок), затем ПКМ"),
  #("top",   "plane", 0, #{},          "QuickSlice: ОБА щелчка ВНУТРИ объекта, близко друг к другу, наискосок; затем ПКМ"),
  #("top",   "plane", 4, #{6,7,10,11}, "Красные грани не снимайте. QuickSlice: слева и справа вне объекта; ПКМ"),
  #("top",   "plane", 4, #{},          "Ничего не выделяйте. QuickSlice: слева и справа вне объекта; ПКМ"),
  #("persp", "box",   0, #{},          "Вид не вращать. QuickSlice: слева и справа от коробки наискосок; ПКМ"),
  #("top",   "plane", 0, #{},          "Нажмите QuickSlice ОДИН раз, сделайте ДВА разреза (4 щелчка), затем ПКМ")
)

fn T62_clear =
(
  try (max create mode) catch ()
  for x in (for n in objects where matchPattern n.name pattern:"T62_*" collect n) do delete x
)

fn T62_make kind =
(
  local o
  if kind == "plane" then o = convertToPoly (plane length:40 width:40 lengthsegs:4 widthsegs:4)
  else o = convertToPoly (box length:30 width:30 height:30)
  o.name = "T62_" + kind
  update o
  o
)

fn T62_setup =
(
  local s = T62_steps[T62_step]
  T62_warned = false
  T62_clear()
  T62_obj = T62_make s[2]
  select T62_obj
  if s[1] == "top" then
  (
    viewport.setType #view_top
    local h1 = point pos:[-45,-45,0] name:"T62_h1"
    local h2 = point pos:[45,45,0] name:"T62_h2"
    select #(T62_obj, h1, h2)
    max zoomext sel
    delete h1
    delete h2
    select T62_obj
  )
  else
  (
    viewport.setType #view_persp_user
    local zc = [0, -0.866025, 0.5]
    local yc = [0, 0.5, 0.866025]
    viewport.setTM (inverse (matrix3 [1,0,0] yc zc ([0,0,15] + zc * 150)))
  )
  try (viewport.setGridVisibility viewport.activeViewport false) catch ()
  max modify mode
  subObjectLevel = s[3]
  if s[3] == 4 do polyop.setFaceSelection T62_obj s[4]
  T62_nv0 = polyop.getNumVerts T62_obj
  completeRedraw()
  T62_roll.lblStep.text = "Шаг " + T62_step as string + " из " + T62_steps.count as string
  T62_roll.lblTask.text = s[5]
)

fn T62_dump =
(
  local s = T62_steps[T62_step]
  local o = T62_obj
  if (polyop.getNumVerts o) == T62_nv0 and not T62_warned do
  (
    T62_warned = true
    T62_roll.lblTask.text = "Разреза нет. Повторите; если так и должно быть, нажмите ещё раз"
    return false
  )
  format "case % view=% obj=% level=% presel=%\n" T62_step s[1] s[2] s[3] (s[4] as string) to:T62_out
  format "check level=% persp=% type=% fov=% win=% %\n" subObjectLevel (viewport.isPerspView()) (viewport.getType()) (getViewFOV()) (gw.getWinSizeX()) (gw.getWinSizeY()) to:T62_out
  format "tm %\n" (viewport.getTM()) to:T62_out
  for i = 1 to (polyop.getNumVerts o) do
  (
    local p = polyop.getVert o i
    format "v % % % %\n" i (formattedPrint p.x format:".4f") (formattedPrint p.y format:".4f") (formattedPrint p.z format:".4f") to:T62_out
  )
  for f = 1 to (polyop.getNumFaces o) do
  (
    format "f % :" f to:T62_out
    for v in (polyop.getFaceVerts o f) do format " %" v to:T62_out
    format "\n" to:T62_out
  )
  format "selv :" to:T62_out
  for i in (polyop.getVertSelection o) do format " %" i to:T62_out
  format "\nself :" to:T62_out
  for i in (polyop.getFaceSelection o) do format " %" i to:T62_out
  format "\n" to:T62_out
  flush T62_out
  true
)

fn T62_next =
(
  try
  (
    if T62_dump() do
    (
      if T62_step < T62_steps.count then
      (
        T62_step += 1
        T62_setup()
      )
      else
      (
        format "END\n" to:T62_out
        close T62_out
        T62_clear()
        destroyDialog T62_roll
        messageBox "Готово. Пришлите свежий файл test67*.txt из C:\\MaxDumps" title:"test67"
      )
    )
  )
  catch (format "ОШИБКА на шаге %: %\n" T62_step (getCurrentException()))
)

rollout T62_roll "test67 (окно можно перетаскивать)" width:420
(
  label lblStep "" align:#left
  label lblTask "" align:#left height:48 width:400
  button btnNext "Записать и дальше" width:200 height:32
  on btnNext pressed do T62_next()
  on T62_roll close do (try (close T62_out) catch ())
)

(
  makeDir @"C:\MaxDumps" all:true
  local path = @"C:\MaxDumps\test67.txt"
  T62_out = createFile path
  local n = 2
  while T62_out == undefined and n < 10 do
  (
    path = @"C:\MaxDumps\test67_" + n as string + ".txt"
    T62_out = createFile path
    n += 1
  )
  format "test67: дамп пишется в %\n" path
  T62_step = 1
  createDialog T62_roll pos:[sysInfo.desktopSize.x - 470, 40]
  try (T62_setup()) catch (format "ОШИБКА в подготовке: %\n" (getCurrentException()))
)
