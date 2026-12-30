-- test66.ms : Edit Poly: часть номеров вне диапазона, Use Stack Selection, Commit при Animate
-- Scripting > Run Script, ничего не делать руками. Результат: C:\MaxDumps\test66.txt
-- Создаёт и удаляет только объекты T66_*.
try (close T66_out) catch ()
gc()
global T66_out
global T66_err = 0

fn T66_clear =
(
  try (max create mode) catch ()
  for x in (for n in objects where matchPattern n.name pattern:"T66_*" collect n) do delete x
)

-- коротко: счётчики, выделенные грани и центры граней, поднятых над плоскостью
fn T66_dump o tag =
(
  local c = snapshot o
  c.name = "T66_copy"
  convertToPoly c
  format "stage % nv=% nf=% time=% self=%\n" tag (polyop.getNumVerts c) (polyop.getNumFaces c) sliderTime ((polyop.getFaceSelection c) as string) to:T66_out
  for f = 1 to (polyop.getNumFaces c) do
  (
    local vs = polyop.getFaceVerts c f
    local p = [0,0,0]
    local up = true
    for v in vs do (local q = polyop.getVert c v; p += q; if q.z < 0.1 do up = false)
    if up do format "up % %\n" f (p / vs.count) to:T66_out
  )
  delete c
  flush T66_out
)

fn T66_sel m ids n =
(
  m.SetEPolySelLevel #Face
  local s = copy ids
  s.count = n
  m.SetSelection #Face &s
)

fn T66_new poly:false =
(
  T66_clear()
  sliderTime = 0
  local o = plane length:30 width:30 lengthsegs:3 widthsegs:3 name:"T66_a"
  if poly do
  (
    convertToPoly o
    polyop.setFaceSelection o #{5}
    select o
    max modify mode
    modPanel.setCurrentObject o.baseObject
    subobjectLevel = 4
  )
  local m = Edit_Poly()
  addModifier o m
  max modify mode
  select o
  modPanel.setCurrentObject m
  #(o, m)
)

fn T66_case nm =
(
  case nm of
  (
    "partial":
    (
      local r = T66_new()
      local o = r[1]
      local m = r[2]
      T66_sel m #{5,9} 9
      m.SetOperation #ExtrudeFace; m.extrudeFaceHeight = 5.0; m.Commit()
      T66_dump o "partial_3x3"
      o.widthsegs = 2
      T66_dump o "partial_2x3"
      o.widthsegs = 3
      T66_dump o "partial_back"
    )
    "stack":
    (
      local r = T66_new poly:true
      local o = r[1]
      local m = r[2]
      format "useStackSelection default=%\n" m.useStackSelection to:T66_out
      m.useStackSelection = true
      format "got=%\n" ((m.GetSelection #Face) as string) to:T66_out
      m.SetOperation #ExtrudeFace; m.extrudeFaceHeight = 5.0
      T66_dump o "stack_preview"
      m.Commit()
      T66_dump o "stack_commit"
      polyop.setFaceSelection o.baseObject #{1}
      notifyDependents o.baseObject
      T66_dump o "stack_baseSel1"
      m.useStackSelection = false
      T66_dump o "stack_off"
    )
    "animCommit":
    (
      local r = T66_new()
      local o = r[1]
      local m = r[2]
      T66_sel m #{5} 9
      m.animationMode = 1
      m.SetOperation #ExtrudeFace
      sliderTime = 10
      with animate on (m.extrudeFaceHeight = 10.0; m.Commit())
      for t in #(0, 5, 10) do (sliderTime = t; T66_dump o ("animCommit_t" + t as string))
    )
  )
)

(
  makeDir @"C:\MaxDumps" all:true
  T66_out = createFile @"C:\MaxDumps\test66.txt"
  if T66_out == undefined do T66_out = createFile @"C:\MaxDumps\test66_2.txt"
  for nm in #("partial", "stack", "animCommit") do
  (
    format "case %\n" nm to:T66_out
    try (T66_case nm)
    catch
    (
      T66_err += 1
      format "ОШИБКА в %: %\n" nm (getCurrentException())
      format "error % %\n" nm (getCurrentException()) to:T66_out
    )
  )
  T66_clear()
  sliderTime = 0
  format "END errors=%\n" T66_err to:T66_out
  close T66_out
  format "test66: готово, ошибок: %\n" T66_err
)
