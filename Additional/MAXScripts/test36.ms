-- test36.ms : Hinge From Edge (Edit Poly)
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test36.txt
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

  -- Hinge From Edge через модификатор Edit Poly.
  -- a, b: вершины оси (ось идёт от a к b); faces: выделенные грани
  fn hingeCase outS tag kind faces a b ang segs =
  (
    local o = newScene kind
    local pa = polyop.getVert o a
    local pb = polyop.getVert o b
    local dir = normalize (pb - pa)
    format "case % scene=% faces=% a=% b=% angle=% segs=%\n" tag kind faces a b ang segs to:outS
    format "axis % base=% dir=%\n" tag (pstr pa) (pstr dir) to:outS
    dumpPolyObj o outS (tag + " before")
    dumpMap o outS
    max modify mode
    select o
    polyop.setFaceSelection o faces
    subobjectLevel = 4
    local m = Edit_Poly()
    addModifier o m
    modPanel.setCurrentObject m
    subobjectLevel = 4
    try (m.SetSelection #Face #{}) catch (format "note % SetSelection: %\n" tag (getCurrentException()) to:outS)
    try (m.Select #Face faces) catch (format "note % Select: %\n" tag (getCurrentException()) to:outS)
    try (format "modsel % %\n" tag (m.GetSelection #Face) to:outS) catch ()
    m.hingeAngle = ang
    m.hingeSegments = segs
    m.hingeBase = pa
    m.hingeDirection = dir
    local ok = m.SetOperation #HingeFromEdge
    local ok2 = m.Commit()
    format "res % set=% commit=%\n" tag ok ok2 to:outS
    subobjectLevel = 0
    convertToPoly o
    update o
    dumpPolyObj o outS (tag + " after")
    dumpMap o outS
    delete o
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test36.txt"

  -- справка: есть ли параметры Hinge у самого Editable Poly
  (
    local o = newScene #cube
    format "=== showProperties Editable_Poly\n" to:outF
    showProperties o to:outF
    format "=== end\n" to:outF
    delete o
  )

  -- сетка: центральная грань 5 = вершины 10,6,7,11 (6=(-1,-1) 7=(1,-1) 10=(-1,1) 11=(1,1))
  -- куб: верхняя грань 2 = вершины 5,6,8,7
  local cases = #(
    #("h_90", #flat, #{5}, 6, 7, 90.0, 1),
    #("h_m90", #flat, #{5}, 6, 7, -90.0, 1),
    #("h_90rev", #flat, #{5}, 7, 6, 90.0, 1),
    #("h_30", #flat, #{5}, 6, 7, 30.0, 1),
    #("h_90s3", #flat, #{5}, 6, 7, 90.0, 3),
    #("h_180", #flat, #{5}, 6, 7, 180.0, 2),
    #("h_270", #flat, #{5}, 6, 7, 270.0, 3),
    #("h_0", #flat, #{5}, 6, 7, 0.0, 1),
    #("h_0s3", #flat, #{5}, 6, 7, 0.0, 3),
    #("h_outerAxis", #flat, #{5}, 1, 2, 60.0, 2),
    #("h_diagAxis", #flat, #{5}, 6, 11, 60.0, 1),
    #("h_two", #flat, #{4,5}, 6, 7, 60.0, 2),
    #("h_twoShared", #flat, #{4,5}, 6, 10, 60.0, 1),
    #("h_row", #flat, #{4,5,6}, 5, 6, 60.0, 2),
    #("h_apart", #flat, #{1,9}, 6, 7, 45.0, 2),
    #("h_all", #flat, #{1..9}, 1, 2, 30.0, 1),
    #("h_bump", #bump, #{5}, 6, 7, 60.0, 2),
    #("h_cube", #cube, #{2}, 5, 6, 90.0, 4),
    #("h_cubeTwo", #cube, #{2,3}, 5, 6, 45.0, 1))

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
  messageBox ("Тест 36 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test36.txt") title:"Test 36"
)
