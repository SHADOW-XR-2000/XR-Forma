-- test42.ms : MSmooth (кнопка Editable Poly и polyop.meshSmoothBy*)
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test42.txt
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

  fn msCase outS tag kind lvl sel smo bySg byMat grp via =
  (
    local o = newScene kind
    -- grp == #halves: левая половина сетки (x<0 и середина) SG 1 / mat 1, правый столбец SG 2 / mat 2
    if grp == #halves do
      for f = 1 to 9 do
      (
        local g = if (mod (f - 1) 3) < 2 then 1 else 2
        polyop.setFaceMatID o #{f} g
        polyop.setFaceSmoothGroup o #{f} g
      )
    -- grp == #share: соседи имеют общий бит 1 плюс личный бит
    if grp == #share do
      for f = 1 to 9 do polyop.setFaceSmoothGroup o #{f} (bit.or 1 (2^f))
    o.smoothness = smo
    o.separateBySmoothing = bySg
    o.separateByMaterial = byMat
    format "case % scene=% level=% sel=% smoothness=% bySG=% byMat=% grp=% via=%\n" tag kind lvl sel o.smoothness o.separateBySmoothing o.separateByMaterial grp via to:outS
    dumpPolyObj o outS (tag + " before")
    dumpMap o outS
    max modify mode
    select o
    subobjectLevel = lvl
    case lvl of
    (
      1: polyop.setVertSelection o sel
      2: polyop.setEdgeSelection o sel
      4: polyop.setFaceSelection o sel
      default: ()
    )
    case via of
    (
      #button: o.EditablePoly.ButtonOp #MeshSmooth
      #byFace: polyop.meshSmoothByFace o sel
      #byVert: polyop.meshSmoothByVert o sel
      #byEdge: polyop.meshSmoothByEdge o sel
    )
    update o
    format "res %\n" tag to:outS
    subobjectLevel = 0
    dumpPolyObj o outS (tag + " after")
    dumpMap o outS
    delete o
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test42.txt"

  -- tag, сцена, уровень, выделение, smoothness, по SG, по материалу, группы, вызов
  local cases = #(
    #("cube_obj", #cube, 0, #{}, 1.0, false, false, #none, #button),
    #("cube_all", #cube, 4, #{1..6}, 1.0, false, false, #none, #button),
    #("cube_all_op", #cube, 4, #{1..6}, 1.0, false, false, #none, #byFace),
    #("cube_top", #cube, 4, #{2}, 1.0, false, false, #none, #button),
    #("cube_two", #cube, 4, #{2,3}, 1.0, false, false, #none, #button),
    #("cube_s05", #cube, 4, #{1..6}, 0.5, false, false, #none, #button),
    #("flat_c", #flat, 4, #{5}, 1.0, false, false, #none, #button),
    #("flat_c99", #flat, 4, #{5}, 0.99, false, false, #none, #button),
    #("flat_L", #flat, 4, #{2,5,6}, 1.0, false, false, #none, #button),
    #("bump_all", #bump, 4, #{1..9}, 1.0, false, false, #none, #button),
    #("bump_part", #bump, 4, #{1,2,4,5}, 1.0, false, false, #none, #button),
    #("bump_t03", #bump, 4, #{1..9}, 0.1, false, false, #none, #button),
    #("bump_t09", #bump, 4, #{1..9}, 0.9, false, false, #none, #button),
    #("bump_sgall", #bump, 4, #{1..9}, 1.0, true, false, #none, #button),
    #("bump_sghalf", #bump, 4, #{1..9}, 1.0, true, false, #halves, #button),
    #("bump_sgshare", #bump, 4, #{1..9}, 1.0, true, false, #share, #button),
    #("bump_mat", #bump, 4, #{1..9}, 1.0, false, true, #halves, #button),
    #("mix_all", #mix, 4, #{1..4}, 1.0, false, false, #none, #button),
    #("mix_one", #mix, 4, #{4}, 1.0, false, false, #none, #button),
    #("cube_vert", #cube, 1, #{8}, 1.0, false, false, #none, #byVert),
    #("cube_edge", #cube, 2, #{5}, 1.0, false, false, #none, #byEdge),
    #("cube_vbtn", #cube, 1, #{8}, 1.0, false, false, #none, #button),
    #("cube_ebtn", #cube, 2, #{5}, 1.0, false, false, #none, #button))

  for c in cases do
  (
    local existing = objects as array
    local tag = c[1]
    try (msCase outF tag c[2] c[3] c[4] c[5] c[6] c[7] c[8] c[9])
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
  messageBox ("Тест 42 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test42.txt") title:"Test 42"
)
