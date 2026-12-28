-- test37.ms : Hinge From Edge (кнопка Editable Poly)
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test37.txt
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
    format "=== % V=% F=% E=% deadV=% deadE=% selV=% selE=% selF=%\n" tag nv nf ne deadV deadE (polyop.getVertSelection o) (polyop.getEdgeSelection o) (polyop.getFaceSelection o) to:outS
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

  fn newScene kind =
  (
    local o
    if kind == #mix then
    (
      o = convertToPoly (plane length:1 width:1 lengthsegs:1 widthsegs:1 mapcoords:false pos:[0,0,0])
      polyop.deleteFaces o #{1} delIsoVerts:true
      polyop.collapseDeadStructs o
      local pts = #([0,0,0], [2,0,0], [2,2,0], [0,2,0], [3.5,0.7,0], [2.5,3.5,0], [1,4.2,0], [-0.5,3.2,0], [-2.5,2.3,0], [-0.8,1.2,0], [-2.8,0.2,0], [-1.5,-1,0])
      for p in pts do polyop.createVert o p
      polyop.createPolygon o #(1,2,3,4)
      polyop.createPolygon o #(2,5,3)
      polyop.createPolygon o #(4,3,6,7,8)
      polyop.createPolygon o #(1,4,9,10,11,12)
      update o
    )
    else if kind == #cube then
      o = convertToPoly (box length:2 width:2 height:2 mapcoords:true pos:[0,0,0])
    else
    (
      -- сетка 3x3: вершины на -3, -1, 1, 3; центральная грань 5
      o = convertToPoly (plane length:6 width:6 lengthsegs:3 widthsegs:3 mapcoords:true pos:[0,0,0])
      for f = 1 to 9 do
      (
        polyop.setFaceMatID o #{f} f
        polyop.setFaceSmoothGroup o #{f} (2^(f-1))
      )
      if kind == #bump do
      (
        polyop.setVert o 6 [-1,-1,1.0]
        polyop.setVert o 11 [1,1,-0.7]
      )
    )
    o
  )

  -- Hinge From Edge самого Editable Poly: o.hinge = номер ребра
  fn findEdge o a b =
  (
    for i = 1 to (polyop.getNumEdges o) do
    (
      local ev = polyop.getEdgeVerts o i
      if (ev[1] == a and ev[2] == b) or (ev[1] == b and ev[2] == a) do return i
    )
    0
  )

  fn hingeCase outS tag kind faces a b ang segs =
  (
    local o = newScene kind
    local e = findEdge o a b
    local ev = polyop.getEdgeVerts o e
    format "case % scene=% faces=% edge=% verts=% angle=% segs=%\n" tag kind faces e ev ang segs to:outS
    dumpPolyObj o outS (tag + " before")
    dumpMap o outS
    max modify mode
    select o
    subobjectLevel = 4
    polyop.setFaceSelection o faces
    o.hinge = e
    o.hingeAngle = ang
    o.hingeSegments = segs
    -- метод вызывается без аргументов; если топология не изменилась, пробуем диалог + Commit
    local nf0 = polyop.getNumFaces o
    local how = "method"
    local ok = o.EditablePoly.HingeFromEdge()
    update o
    if (polyop.getNumFaces o) == nf0 do
    (
      how = "popup"
      o.EditablePoly.popupDialog #HingeFromEdge
      o.EditablePoly.Commit()
      update o
      if (polyop.getNumFaces o) == nf0 do how = "none"
    )
    format "res % ok=% how=% hinge=% angle=% segs=%\n" tag ok how o.hinge o.hingeAngle o.hingeSegments to:outS
    subobjectLevel = 0
    dumpPolyObj o outS (tag + " after")
    dumpMap o outS
    delete o
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test37.txt"

  local cases = #(
    -- сетка, грань 5: все четыре её ребра
    #("e_bottom", #flat, #{5}, 6, 7, 60.0, 1),
    #("e_top", #flat, #{5}, 10, 11, 60.0, 1),
    #("e_left", #flat, #{5}, 6, 10, 60.0, 1),
    #("e_right", #flat, #{5}, 7, 11, 60.0, 1),
    #("e_neg", #flat, #{5}, 6, 7, -60.0, 2),
    #("e_outer", #flat, #{5}, 1, 2, 60.0, 2),
    -- ребро внутри выделения (ничья по знаку)
    #("t_shared", #flat, #{4,5}, 6, 10, 60.0, 1),
    #("t_shared2", #flat, #{5,6}, 7, 11, 60.0, 1),
    #("t_row", #flat, #{2,5}, 6, 7, 60.0, 1),
    #("e_apart", #flat, #{1,9}, 6, 7, 45.0, 2),
    -- куб: верх и перед, общее и внешние рёбра
    #("c_top56", #cube, #{2}, 5, 6, 90.0, 2),
    #("c_top87", #cube, #{2}, 8, 7, 90.0, 2),
    #("t_cube56", #cube, #{2,3}, 5, 6, 45.0, 1),
    #("c_cube87", #cube, #{2,3}, 8, 7, 45.0, 1),
    #("c_cube12", #cube, #{2,3}, 1, 2, 45.0, 1))

  for c in cases do
  (
    local existing = objects as array
    local tag = c[1]
    try (hingeCase outF tag c[2] c[3] c[4] c[5] c[6] c[7])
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
  messageBox ("Тест 37 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test37.txt") title:"Test 37"
)
