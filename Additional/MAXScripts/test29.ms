-- test29.ms : Insert Vertex
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test29.txt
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

  fn dumpMap o outS =
  (
    try (
      for i = 1 to (polyop.getNumMapVerts o 1) do format "m % %\n" i (pstr (polyop.getMapVert o 1 i)) to:outS
    ) catch (format "m ?\n" to:outS)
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

  -- kind: #edge = polyop.divideEdge, #iface = insertVertexInEdge, #face = polyop.divideFace
  -- target: для ребра пара вершин, для грани номер; arg: доля или точка
  fn insCase outS tag o kind target arg existing =
  (
    for f = 1 to (polyop.getNumFaces o) do polyop.setFaceMatID o #{f} f
    max modify mode
    select o
    subobjectLevel = 1
    local e = 0
    if kind != #face do e = edgeByVerts o target[1] target[2]
    dumpPolyObj o outS (tag + " before")
    dumpMap o outS
    local res = case kind of
    (
      #edge: polyop.divideEdge o e arg
      #iface: o.EditablePoly.insertVertexInEdge e arg
      #face: polyop.divideFace o target arg
    )
    format "result % edge=% arg=%\n" res e arg to:outS
    dumpPolyObj o outS (tag + " after")
    dumpMap o outS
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
  outF = createFile "C:\\MaxDumps\\test29.txt"
  format "TEST29\n" to:outF

  -- полигон 7 плоскости: x 0..1, y -1..0
  local cases = #(
    #("E_mid", #plane, #edge, #(13,14), 0.5),
    #("E_03", #plane, #edge, #(13,14), 0.3),
    #("E_03_rev", #plane, #edge, #(14,13), 0.3),
    #("E_border", #plane, #edge, #(1,2), 0.25),
    #("E_zero", #plane, #edge, #(13,14), 0.0),
    #("E_one", #plane, #edge, #(13,14), 1.0),
    #("E_over", #plane, #edge, #(13,14), 1.5),
    #("I_03", #plane, #iface, #(13,14), 0.3),
    #("Box_edge", #box, #edge, #(5,6), 0.25),
    #("F_center", #plane, #face, 7, [0.5,-0.5,0]),
    #("F_off", #plane, #face, 7, [0.2,-0.8,0]),
    #("F_on_edge", #plane, #face, 7, [0.5,0,0]),
    #("F_outside", #plane, #face, 7, [1.5,-0.5,0]),
    #("F_above", #plane, #face, 7, [0.5,-0.5,0.7]),
    #("Box_face", #box, #face, 2, [0.25,0.5,2]))

  for c in cases do
  (
    local existing = objects as array
    try (insCase outF c[1] (newScene c[2]) c[3] c[4] c[5] existing)
    catch
    (
      format "!!! ERROR % : %\n" c[1] (getCurrentException()) to:outF
      format "ОШИБКА в %: %\n" c[1] (getCurrentException())
      errCount += 1
      try (subobjectLevel = 0) catch ()
      removeMade existing
    )
  )

  format "END errors=%\n" errCount to:outF
  close outF
  messageBox ("Тест 29 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test29.txt") title:"Test 29"
)
