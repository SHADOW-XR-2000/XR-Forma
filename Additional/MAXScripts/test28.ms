-- test28.ms : Split (Edit Edges)
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test28.txt
-- Удаляет только те объекты, которые создал сам.
(
  local outF
  local errCount = 0

  fn num v = formattedPrint v format:".6f"
  fn pstr p = (num p.x) + " " + (num p.y) + " " + (num p.z)

  fn dumpPolyObj o outS tag =
  (
    local nv = polyop.getNumVerts o
    local nf = polyop.getNumFaces o
    local dead = #{}
    try (dead = polyop.getDeadFaces o) catch ()
    local deadV = #{}
    try (deadV = polyop.getDeadVerts o) catch ()
    local ne = polyop.getNumEdges o
    local deadE = #{}
    try (deadE = polyop.getDeadEdges o) catch ()
    format "=== % V=% F=% E=% deadV=% deadE=% selV=% selE=%\n" tag nv nf ne deadV deadE (polyop.getVertSelection o) (polyop.getEdgeSelection o) to:outS
    for i = 1 to ne where not deadE[i] do
    (
      local ev = undefined, ef = undefined
      try (ev = polyop.getEdgeVerts o i) catch ()
      try (ef = polyop.getEdgeFaces o i) catch ()
      format "e % verts=% faces=%\n" i ev ef to:outS
    )
    for i = 1 to nv where not deadV[i] do format "v % %\n" i (pstr (polyop.getVert o i)) to:outS
    for f = 1 to nf where not dead[f] do
    (
      local vs = undefined, mid = "?", sg = "?", uvs = "?"
      try (vs = polyop.getFaceVerts o f) catch ()
      try (mid = polyop.getFaceMatID o f) catch ()
      try (sg = polyop.getFaceSmoothGroup o f) catch ()
      try (uvs = polyop.getMapFace o 1 f) catch ()
      format "f % mat=% sg=% verts=% uv=%\n" f mid sg vs uvs to:outS
    )
  )

  fn removeMade existing =
  (
    try (subobjectLevel = 0) catch ()
    local made = for n in (objects as array) where (findItem existing n) == 0 collect n
    delete made
  )

  -- номер ребра по паре вершин
  fn edgeByVerts o a b =
  (
    local res = 0
    for i = 1 to (polyop.getNumEdges o) while res == 0 do
    (
      local ev = polyop.getEdgeVerts o i
      if (ev[1] == a and ev[2] == b) or (ev[1] == b and ev[2] == a) do res = i
    )
    if res == 0 do throw ("нет ребра " + (a as string) + "-" + (b as string))
    res
  )

  -- mode: 1 = polyop.splitEdges, 2 = интерфейс splitEdges, 3 = кнопка
  fn splitCase outS tag o pairs mode existing =
  (
    for f = 1 to (polyop.getNumFaces o) do polyop.setFaceMatID o #{f} f
    max modify mode
    select o
    subobjectLevel = 2
    local esel = #{}
    if pairs == #all then esel = #{1..(polyop.getNumEdges o)}
    else for p in pairs do esel[edgeByVerts o p[1] p[2]] = true
    o.EditablePoly.SetSelection #Edge esel
    dumpPolyObj o outS (tag + " before")
    case mode of
    (
      1: polyop.splitEdges o esel
      2: o.EditablePoly.splitEdges edgeFlags:1
      3: o.EditablePoly.ButtonOp #Split
    )
    if isValidNode o then dumpPolyObj o outS (tag + " after")
    else format "!!! % : object deleted\n" tag to:outS
    removeMade existing
  )

  fn newScene kind =
  (
    if kind == #plane then
      convertToPoly (plane length:4 width:4 lengthsegs:4 widthsegs:4 mapcoords:true pos:[0,0,0])
    else
      convertToPoly (box length:2 width:2 height:2 mapcoords:true pos:[0,0,0])
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test28.txt"
  format "TEST28\n" to:outF

  local cases = #(
    #("E_one_inner", #plane, #(#(13,14))),
    #("E_two_line", #plane, #(#(12,13), #(13,14))),
    #("E_L", #plane, #(#(13,14), #(13,18))),
    #("E_to_border", #plane, #(#(3,8))),
    #("E_two_to_border", #plane, #(#(3,8), #(8,13))),
    #("E_full_row", #plane, #(#(11,12), #(12,13), #(13,14), #(14,15))),
    #("E_cross", #plane, #(#(8,13), #(12,13), #(13,14), #(13,18))),
    #("E_loop", #plane, #(#(7,8), #(8,13), #(13,12), #(12,7))),
    #("E_border", #plane, #(#(1,2))),
    #("E_all", #plane, #all),
    #("Box_one", #box, #(#(5,6))),
    #("Box_top", #box, #(#(5,6), #(6,8), #(8,7), #(7,5))),
    #("Box_all", #box, #all))

  for c in cases do
    for mode in #(1,2,3) do
    (
      local existing = objects as array
      local tag = c[1] + "#" + (mode as string)
      try (splitCase outF tag (newScene c[2]) c[3] mode existing)
      catch
      (
        format "!!! ERROR % : %\n" tag (getCurrentException()) to:outF
        format "ОШИБКА в %: %\n" tag (getCurrentException())
        errCount += 1
        try (subobjectLevel = 0) catch ()
        removeMade existing
      )
    )

  format "END errors=%\n" errCount to:outF
  close outF
  messageBox ("Тест 28 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test28.txt") title:"Test 28"
)
