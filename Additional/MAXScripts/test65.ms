-- test65.ms (исправленный test64): модификатор Edit Poly: запись операций, изменение базы, предпросмотр, анимация
-- Запуск: Scripting > Run Script, ничего не делать руками. Результат: C:\MaxDumps\test65.txt
-- Создаёт и удаляет только объекты T64_*.
try (close T64_out) catch ()
gc()
global T64_out
global T64_err = 0

fn T64_clear =
(
  try (max create mode) catch ()
  for x in (for n in objects where matchPattern n.name pattern:"T64_*" collect n) do delete x
)

fn T64_dump o tag =
(
  local c = snapshot o
  c.name = "T64_copy"
  format "class % %\n" tag (classOf c.baseObject) to:T64_out
  convertToPoly c
  try (polyop.collapseDeadStructs c) catch ()
  format "stage % nv=% nf=% time=%\n" tag (polyop.getNumVerts c) (polyop.getNumFaces c) sliderTime to:T64_out
  for i = 1 to (polyop.getNumVerts c) do
  (
    local v = polyop.getVert c i
    format "v % % % %\n" i (formattedPrint v.x format:".4f") (formattedPrint v.y format:".4f") (formattedPrint v.z format:".4f") to:T64_out
  )
  for f = 1 to (polyop.getNumFaces c) do
  (
    format "f % :" f to:T64_out
    for v in (polyop.getFaceVerts c f) do format " %" v to:T64_out
    format "\n" to:T64_out
  )
  format "selv :" to:T64_out
  for i in (polyop.getVertSelection c) do format " %" i to:T64_out
  format "\nself :" to:T64_out
  for i in (polyop.getFaceSelection c) do format " %" i to:T64_out
  format "\n" to:T64_out
  delete c
  flush T64_out
)

fn T64_new =
(
  T64_clear()
  sliderTime = 0
  local o = plane length:30 width:30 lengthsegs:3 widthsegs:3 name:"T64_a"
  local m = Edit_Poly()
  addModifier o m
  max modify mode
  select o
  modPanel.setCurrentObject m
  #(o, m)
)

fn T64_sel m lvl ids =
(
  m.SetEPolySelLevel lvl
  -- SetSelection, судя по test64, требует bitArray размером с число элементов
  local n = case lvl of (#Vertex: 16; #Edge: 24; #Face: 9; default: 0)
  try (local cur = m.GetSelection lvl; if cur.count > 0 do n = cur.count) catch ()
  local s = copy ids
  s.count = n
  m.SetSelection lvl &s
  local got = "?"
  try (got = (m.GetSelection lvl) as string) catch ()
  format "sel % size=% want=% got=%\n" lvl n (ids as string) got to:T64_out
)

-- номера рёбер входной сетки по координатам концов
fn T64_edges o pts =
(
  local c = copy o
  c.name = "T64_tmp"
  c.modifiers[1].enabled = false
  convertToPoly c
  local res = #{}
  for q in pts do
    for e = 1 to (polyop.getNumEdges c) do
    (
      local ev = polyop.getEdgeVerts c e
      local a = polyop.getVert c ev[1]
      local b = polyop.getVert c ev[2]
      local p1 = [q[1], q[2], 0]
      local p2 = [q[3], q[4], 0]
      if (distance a p1 < 0.01 and distance b p2 < 0.01) or (distance a p2 < 0.01 and distance b p1 < 0.01) do res[e] = true
    )
  delete c
  res
)

fn T64_upstream o nm =
(
  T64_dump o (nm + "_done")
  o.widthsegs = 4
  T64_dump o (nm + "_seg4x3")
  o.widthsegs = 2
  o.lengthsegs = 2
  T64_dump o (nm + "_seg2x2")
  o.widthsegs = 3
  o.lengthsegs = 3
  T64_dump o (nm + "_back")
)

fn T64_case nm =
(
  local r = T64_new()
  local o = r[1]
  local m = r[2]
  case nm of
  (
    "sizes":
    (
      m.SetEPolySelLevel #Face
      local s1 = #{5}
      m.SetSelection #Face &s1
      try (format "short got=%\n" ((m.GetSelection #Face) as string) to:T64_out) catch (format "short: %\n" (getCurrentException()) to:T64_out)
      local s2 = #{5}
      s2.count = 9
      m.SetSelection #Face &s2
      try (format "full got=%\n" ((m.GetSelection #Face) as string) to:T64_out) catch (format "full: %\n" (getCurrentException()) to:T64_out)
      T64_dump o "sizes_done"
    )
    "extrude": (T64_sel m #Face #{5}; m.SetOperation #ExtrudeFace; m.extrudeFaceHeight = 5.0; m.Commit(); T64_upstream o nm)
    "move":
    (
      T64_sel m #Vertex #{6}
      local d = [1,2,5]
      m.MoveSelection &d
      m.Commit()
      T64_upstream o nm
    )
    "delete": (T64_sel m #Face #{5}; m.ButtonOp #DeleteFace; m.Commit(); T64_upstream o nm)
    "connect":
    (
      local es = T64_edges o #(#(-15,-5,-5,-5), #(-15,5,-5,5))
      format "edges %\n" (es as string) to:T64_out
      T64_sel m #Edge es
      m.connectEdgeSegments = 1
      m.SetOperation #ConnectEdges
      m.Commit()
      T64_upstream o nm
    )
    "chamferV": (T64_sel m #Vertex #{6}; m.SetOperation #ChamferVertex; m.chamferVertexAmount = 2.0; m.Commit(); T64_upstream o nm)
    "two":
    (
      T64_sel m #Face #{5}
      m.SetOperation #ExtrudeFace; m.extrudeFaceHeight = 5.0; m.Commit()
      T64_dump o "two_first"
      m.SetOperation #Inset; m.insetAmount = 2.0; m.Commit()
      T64_upstream o nm
    )
    "preview":
    (
      T64_sel m #Face #{5}
      m.SetOperation #ExtrudeFace; m.extrudeFaceHeight = 5.0
      T64_dump o "preview_h5"
      T64_sel m #Face #{1}
      T64_dump o "preview_selChanged"
      m.extrudeFaceHeight = 2.0
      T64_dump o "preview_h2"
      m.SetOperation #Inset; m.insetAmount = 1.0
      T64_dump o "preview_switchedToInset"
      m.Cancel()
      T64_dump o "preview_cancel"
    )
    "leave":
    (
      T64_sel m #Face #{5}
      m.SetOperation #ExtrudeFace; m.extrudeFaceHeight = 5.0
      max create mode
      T64_dump o "leave_noCommit"
      o.widthsegs = 4
      T64_dump o "leave_seg4x3"
    )
    "noSel":
    (
      T64_sel m #Face #{}
      m.SetOperation #ExtrudeFace; m.extrudeFaceHeight = 5.0; m.Commit()
      T64_dump o "noSel_done"
    )
    "disable":
    (
      T64_sel m #Face #{5}
      m.SetOperation #ExtrudeFace; m.extrudeFaceHeight = 5.0; m.Commit()
      m.enabled = false
      T64_dump o "disable_off"
      m.enabled = true
      T64_dump o "disable_on"
    )
    "anim":
    (
      T64_sel m #Face #{5}
      m.animationMode = 1
      m.SetOperation #ExtrudeFace
      sliderTime = 10
      with animate on m.extrudeFaceHeight = 10.0
      for t in #(0, 5, 10, 20) do (sliderTime = t; T64_dump o ("anim_t" + t as string))
      sliderTime = 10
      m.Commit()
      for t in #(0, 5, 10) do (sliderTime = t; T64_dump o ("anim_commit_t" + t as string))
    )
  )
)

(
  makeDir @"C:\MaxDumps" all:true
  T64_out = createFile @"C:\MaxDumps\test65.txt"
  if T64_out == undefined do T64_out = createFile @"C:\MaxDumps\test65_2.txt"
  for nm in #("sizes", "extrude", "move", "delete", "connect", "chamferV", "two", "preview", "leave", "noSel", "disable", "anim") do
  (
    format "case %\n" nm to:T64_out
    try (T64_case nm)
    catch
    (
      T64_err += 1
      format "ОШИБКА в %: %\n" nm (getCurrentException())
      format "error % %\n" nm (getCurrentException()) to:T64_out
    )
  )
  T64_clear()
  sliderTime = 0
  format "END errors=%\n" T64_err to:T64_out
  close T64_out
  format "test65: готово, ошибок: %\n" T64_err
)
