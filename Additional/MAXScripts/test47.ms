-- test47.ms : Hide / Unhide в Editable Poly
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test47.txt
-- Удаляет только те объекты, которые создал сам.
(
  local outF
  local errCount = 0

  fn lst b =
  (
    local s = ""
    for i in b do s += (i as string) + " "
    s
  )

  fn removeMade existing =
  (
    try (subobjectLevel = 0) catch ()
    local made = for n in (objects as array) where (findItem existing n) == 0 collect n
    delete made
  )

  fn dumpState outS o label =
  (
    format "== % nv=% nf=%\n" label (polyop.getNumVerts o) (polyop.getNumFaces o) to:outS
    format "hidV %\n" (lst (polyop.getHiddenVerts o)) to:outS
    format "hidF %\n" (lst (polyop.getHiddenFaces o)) to:outS
    format "selV %\n" (lst (polyop.getVertSelection o)) to:outS
    format "selE %\n" (lst (polyop.getEdgeSelection o)) to:outS
    format "selF %\n" (lst (polyop.getFaceSelection o)) to:outS
    for f = 1 to (polyop.getNumFaces o) do
    (
      local vs = polyop.getFaceVerts o f
      if vs != undefined do
      (
        format "f %" f to:outS
        for v in vs do format " %" v to:outS
        format "\n" to:outS
      )
    )
  )

  fn lvlOf k = case k of (#Vertex: 1; #Edge: 2; #Face: 4)

  fn pick o k bits =
  (
    subobjectLevel = lvlOf k
    o.EditablePoly.SetSelection k bits
  )

  fn hideIt o k bits =
  (
    pick o k bits
    local r = o.EditablePoly.Hide k
    redrawViews()
    r
  )

  fn runCase outS tag existing =
  (
    local o = convertToPoly (plane length:30 width:30 lengthsegs:3 widthsegs:3 mapcoords:true pos:[0,0,0])
    max modify mode
    select o
    subobjectLevel = 4
    format "case %\n" tag to:outS
    if tag == "hideF5" do
    (
      format "ret %\n" (hideIt o #Face #{5}) to:outS
    )
    if tag == "hideF1" do (format "ret %\n" (hideIt o #Face #{1}) to:outS)
    if tag == "hideF_block" do (format "ret %\n" (hideIt o #Face #{1,2,4,5}) to:outS)
    if tag == "hideV6" do (format "ret %\n" (hideIt o #Vertex #{6}) to:outS)
    if tag == "hideV1" do (format "ret %\n" (hideIt o #Vertex #{1}) to:outS)
    if tag == "hideEdge" do (format "ret %\n" (hideIt o #Edge #{1,2}) to:outS)
    if tag == "hideNone" do (format "ret %\n" (hideIt o #Face #{}) to:outS)
    if tag == "unselF5" do
    (
      pick o #Face #{5}
      o.EditablePoly.ButtonOp #HideUnselected
    )
    if tag == "unselV6" do
    (
      pick o #Vertex #{6}
      o.EditablePoly.ButtonOp #HideUnselected
    )
    if tag == "unselNone" do
    (
      pick o #Face #{}
      o.EditablePoly.ButtonOp #HideUnselected
    )
    if tag == "btnHide" do
    (
      pick o #Face #{5}
      o.EditablePoly.ButtonOp #HideSelection
      dumpState outS o "hidden"
      o.EditablePoly.ButtonOp #UnhideAll
    )
    if tag == "unhide_VthenF" or tag == "unhide_FthenV" do
    (
      hideIt o #Face #{1}
      hideIt o #Vertex #{16}
      dumpState outS o "both"
      local first = if tag == "unhide_VthenF" then #Vertex else #Face
      local second = if tag == "unhide_VthenF" then #Face else #Vertex
      subobjectLevel = lvlOf first
      o.EditablePoly.unhideAll first
      dumpState outS o "after1"
      subobjectLevel = lvlOf second
      o.EditablePoly.unhideAll second
    )
    if tag == "setHidF" do
    (
      polyop.setHiddenFaces o #{5}
      dumpState outS o "first"
      polyop.setHiddenFaces o #{1}
    )
    if tag == "setHidV" do
    (
      polyop.setHiddenVerts o #{6}
      dumpState outS o "first"
      polyop.setHiddenVerts o #{11}
    )
    if tag == "allF" do
    (
      hideIt o #Face #{5}
      max select all
    )
    if tag == "allV" do
    (
      hideIt o #Vertex #{6}
      max select all
    )
    if tag == "allE" do
    (
      hideIt o #Face #{5}
      subobjectLevel = 2
      max select all
    )
    if tag == "invF" do
    (
      hideIt o #Face #{5}
      pick o #Face #{1}
      max select invert
    )
    if tag == "growF" do
    (
      hideIt o #Face #{5}
      pick o #Face #{4}
      o.EditablePoly.ButtonOp #GrowSelection
    )
    if tag == "convFV" do
    (
      hideIt o #Face #{5}
      pick o #Face #{4}
      o.EditablePoly.ConvertSelection #Face #Vertex
    )
    if tag == "convVF" do
    (
      hideIt o #Face #{5}
      pick o #Vertex #{6}
      o.EditablePoly.ConvertSelection #Vertex #Face
    )
    if tag == "selHidden" do
    (
      hideIt o #Face #{5}
      pick o #Face #{5}
    )
    if tag == "tess" do
    (
      hideIt o #Face #{5}
      pick o #Face #{}
      format "ret %\n" (o.EditablePoly.Tessellate #Object) to:outS
    )
    if tag == "msmooth" do
    (
      hideIt o #Face #{5}
      pick o #Face #{}
      format "ret %\n" (o.EditablePoly.MeshSmooth #Object) to:outS
    )
    if tag == "tessHidV" do
    (
      hideIt o #Vertex #{6}
      pick o #Vertex #{}
      subobjectLevel = 4
      format "ret %\n" (o.EditablePoly.Tessellate #Object) to:outS
    )
    if tag == "extrudeNear" do
    (
      hideIt o #Face #{5}
      polyop.extrudeFaces o #{4} 2.0
    )
    if tag == "extrudeHidden" do
    (
      hideIt o #Face #{5}
      polyop.extrudeFaces o #{5} 2.0
    )
    if tag == "removeV" do
    (
      hideIt o #Face #{2}
      pick o #Vertex #{3}
      o.EditablePoly.Remove()
    )
    if tag == "deleteAll" do
    (
      hideIt o #Face #{5}
      max select all
      o.EditablePoly.delete #Face
    )
    if o == undefined or not (isValidNode o) then
      format "node_lost objects=% sel=%\n" objects.count selection.count to:outS
    else
    (
      update o
      dumpState outS o "final"
    )
  )

  makeDir @"C:\MaxDumps" all:true
  outF = createFile @"C:\MaxDumps\test47.txt"
  local tags = #("hideF5", "hideF1", "hideF_block", "hideV6", "hideV1", "hideEdge", "hideNone",
    "unselF5", "unselV6", "unselNone", "btnHide", "unhide_VthenF", "unhide_FthenV", "setHidF", "setHidV",
    "allF", "allV", "allE", "invF", "growF", "convFV", "convVF", "selHidden",
    "tess", "msmooth", "tessHidV", "extrudeNear", "extrudeHidden", "removeV", "deleteAll")
  for t in tags do
  (
    local existing = objects as array
    try (runCase outF t existing) catch
    (
      errCount += 1
      format "ОШИБКА в %: %\n" t (getCurrentException())
      format "ERR % %\n" t (getCurrentException()) to:outF
    )
    removeMade existing
  )
  format "END errors=%\n" errCount to:outF
  close outF
  format "test47: готово, ошибок: %\n" errCount
)
