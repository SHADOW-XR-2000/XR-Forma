-- test63.ms : Ignore Backfacing: внутренние вершины и перспектива (выделение мышью)
-- Запуск: Scripting > Run Script. Откроется окно с заданиями, выполняйте по шагам.
-- Результат: C:\MaxDumps\test63.txt . Создаёт и удаляет только объекты T62_*.

-- закрыть окно и файл от прошлого запуска (иначе файл остаётся занят)
try (destroyDialog T62_roll) catch ()
try (close T62_out) catch ()
gc()

global T62_roll
global T62_obj
global T62_step = 1
global T62_out
global T62_warned = false

-- #(вид, объект, уровень, ignoreBackfacing, byVertex, пустое допустимо, задание)
global T62_steps = #(
  #("top",   "wide", 1, true, false, false, "Обведите рамкой ВЕСЬ объект"),
  #("top",   "wide", 2, true, false, false, "Обведите рамкой ВЕСЬ объект"),
  #("top",   "flip", 1, true, false, true,  "Обведите рамкой ВЕСЬ объект"),
  #("top",   "flip", 2, true, false, true,  "Обведите рамкой ВЕСЬ объект"),
  #("top",   "flip", 4, true, false, true,  "Обведите рамкой ВЕСЬ объект (если ничего не выделилось, это нормально)"),
  #("top",   "flip", 4, true, true,  true,  "Обведите рамкой ВЕСЬ объект"),
  #("persp", "side", 4, true, false, true,  "Обведите рамкой оба квадратика (вид не вращать)")
)

fn T62_clear =
(
  try (max create mode) catch ()
  for x in (for n in objects where matchPattern n.name pattern:"T62_*" collect n) do delete x
)

-- полоса шириной в два квада: есть внутренние вершины
fn T62_wide =
(
  local th = #(0.0, 80.0, 150.0, 180.0, 100.0, 60.0, 94.0, 89.0)
  local m = convertToPoly (plane length:1 width:1 lengthsegs:1 widthsegs:1)
  m.name = "T62_wide"
  polyop.deleteFaces m #{1} delIsoVerts:true
  try (polyop.collapseDeadStructs m) catch ()
  local x = 0.0
  local z = 0.0
  local r = #(#(), #(), #())
  for j = 1 to 3 do append r[j] (polyop.createVert m [0, 10.0*(j-1), 0])
  for a in th do
  (
    x += 20.0 * cos a
    z -= 20.0 * sin a
    for j = 1 to 3 do append r[j] (polyop.createVert m [x, 10.0*(j-1), z])
  )
  for j = 1 to 2 do
    for i = 1 to th.count do polyop.createPolygon m #(r[j][i], r[j][i+1], r[j+1][i+1], r[j+1][i])
  update m
  m
)

fn T62_make kind =
(
  local o
  case kind of
  (
    "wide": o = T62_wide()
    "flip":
    (
      o = convertToPoly (plane length:40 width:40 lengthsegs:4 widthsegs:4)
      o.name = "T62_flip"
      max modify mode
      select o
      subObjectLevel = 4
      polyop.setFaceSelection o #{1..(polyop.getNumFaces o)}
      o.EditablePoly.ButtonOp #FlipNormals
      subObjectLevel = 0
    )
    "side":
    (
      -- два квадратика по краям перспективы: луч из глаза и ось камеры дают разный ответ
      o = convertToPoly (plane length:1 width:1 lengthsegs:1 widthsegs:1)
      o.name = "T62_side"
      polyop.deleteFaces o #{1} delIsoVerts:true
      try (polyop.collapseDeadStructs o) catch ()
      for q in #(#(-45.0, 95.0), #(45.0, 85.0)) do
      (
        local dx = 5.0 * cos q[2]
        local dz = -5.0 * sin q[2]
        local a = polyop.createVert o [q[1]-dx, -5, -dz]
        local b = polyop.createVert o [q[1]+dx, -5, dz]
        local c = polyop.createVert o [q[1]+dx, 5, dz]
        local d = polyop.createVert o [q[1]-dx, 5, -dz]
        polyop.createPolygon o #(a, b, c, d)
      )
    )
  )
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
    -- отдалить вид: временная рамка вдвое больше объекта
    local c = (T62_obj.min + T62_obj.max) / 2
    local d = T62_obj.max - T62_obj.min
    local k = 1.0 * (amax #(d.x, d.y))
    local h1 = point pos:(c - [k,k,0]) name:"T62_h1"
    local h2 = point pos:(c + [k,k,0]) name:"T62_h2"
    select #(T62_obj, h1, h2)
    max zoomext sel
    delete h1
    delete h2
    select T62_obj
  )
  else
  (
    viewport.setType #view_persp_user
    viewport.setTM (inverse (matrix3 [1,0,0] [0,1,0] [0,0,1] [0,0,150]))
  )
  try (viewport.setGridVisibility viewport.activeViewport false) catch ()
  try (viewport.SetRenderLevel #wireframe) catch ()
  max modify mode
  subObjectLevel = s[3]
  T62_obj.ignoreBackfacing = s[4]
  T62_obj.selByVertex = s[5]
  polyop.setVertSelection T62_obj #{}
  polyop.setEdgeSelection T62_obj #{}
  polyop.setFaceSelection T62_obj #{}
  completeRedraw()
  T62_roll.lblStep.text = "Шаг " + T62_step as string + " из " + T62_steps.count as string
  T62_roll.lblTask.text = s[7]
)

fn T62_dump =
(
  local s = T62_steps[T62_step]
  local o = T62_obj
  local vs = polyop.getVertSelection o
  local es = polyop.getEdgeSelection o
  local fs = polyop.getFaceSelection o
  local lv = s[3]
  local sel = if lv == 1 then vs else if lv <= 3 then es else fs
  if sel.numberSet == 0 and not s[6] and not T62_warned do
  (
    T62_warned = true
    T62_roll.lblTask.text = "Ничего не выделено. Повторите; если так и должно быть, нажмите ещё раз"
    return false
  )
  format "case % view=% obj=% level=% ib=% byv=%\n" T62_step s[1] s[2] lv s[4] s[5] to:T62_out
  format "check level=% ib=% byv=% persp=% type=% fov=%\n" subObjectLevel o.ignoreBackfacing o.selByVertex (viewport.isPerspView()) (viewport.getType()) (getViewFOV()) to:T62_out
  format "tm %\n" (viewport.getTM()) to:T62_out
  for i = 1 to (polyop.getNumVerts o) do
  (
    local p = polyop.getVert o i
    format "v % % % %\n" i (formattedPrint p.x format:".4f") (formattedPrint p.y format:".4f") (formattedPrint p.z format:".4f") to:T62_out
  )
  for i = 1 to (polyop.getNumEdges o) do
  (
    local ev = polyop.getEdgeVerts o i
    format "e % % %\n" i ev[1] ev[2] to:T62_out
  )
  for f = 1 to (polyop.getNumFaces o) do
  (
    format "f % :" f to:T62_out
    for v in (polyop.getFaceVerts o f) do format " %" v to:T62_out
    format "\n" to:T62_out
  )
  format "selv :" to:T62_out
  for i in vs do format " %" i to:T62_out
  format "\nsele :" to:T62_out
  for i in es do format " %" i to:T62_out
  format "\nself :" to:T62_out
  for i in fs do format " %" i to:T62_out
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
        messageBox "Готово. Пришлите свежий файл test63*.txt из C:\\MaxDumps" title:"test63"
      )
    )
  )
  catch (format "ОШИБКА на шаге %: %\n" T62_step (getCurrentException()))
)

rollout T62_roll "test63 (окно можно перетаскивать)" width:420
(
  label lblStep "" align:#left
  label lblTask "" align:#left height:36 width:400
  button btnNext "Записать и дальше" width:200 height:32
  on btnNext pressed do T62_next()
  on T62_roll close do (try (close T62_out) catch ())
)

(
  makeDir @"C:\MaxDumps" all:true
  local path = @"C:\MaxDumps\test63.txt"
  T62_out = createFile path
  local n = 2
  while T62_out == undefined and n < 10 do
  (
    path = @"C:\MaxDumps\test63_" + n as string + ".txt"
    T62_out = createFile path
    n += 1
  )
  format "test63: дамп пишется в %\n" path
  T62_step = 1
  createDialog T62_roll pos:[sysInfo.desktopSize.x - 470, 40]
  try (T62_setup()) catch (format "ОШИБКА в подготовке: %\n" (getCurrentException()))
)
