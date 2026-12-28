-- test35.ms : Cut (cutEdges / cutVertices / cutFaces)
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test35.txt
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

  -- номер ребра по паре вершин; t задаётся от первой вершины пары
  fn findEdge o a b =
  (
    for i = 1 to (polyop.getNumEdges o) do
    (
      local ev = polyop.getEdgeVerts o i
      if ev[1] == a and ev[2] == b do return #(i, false)
      if ev[1] == b and ev[2] == a do return #(i, true)
    )
    undefined
  )

  -- kind: #edges args = #(a1,b1,t1, a2,b2,t2); #vert args = #(v, endPos); #face args = #(f, p1, p2)
  fn cutCase outS tag o kind args viewDir =
  (
    max modify mode
    select o
    subobjectLevel = 0
    format "case % kind=% args=% view=%\n" tag kind args (pstr viewDir) to:outS
    dumpPolyObj o outS (tag + " before")
    dumpMap o outS
    local res = "?"
    case kind of
    (
      #edges:
      (
        local e1 = findEdge o args[1] args[2]
        local e2 = findEdge o args[4] args[5]
        local t1 = if e1[2] then 1.0 - args[3] else args[3]
        local t2 = if e2[2] then 1.0 - args[6] else args[6]
        format "edges % e1=% t1=% e2=% t2=%\n" tag e1[1] t1 e2[1] t2 to:outS
        res = o.EditablePoly.cutEdges e1[1] t1 e2[1] t2 viewDir
      )
      #vert: res = o.EditablePoly.cutVertices args[1] args[2] viewDir
      #face: res = o.EditablePoly.cutFaces args[1] args[2] args[3] viewDir
    )
    update o
    format "res % %\n" tag res to:outS
    dumpPolyObj o outS (tag + " after")
    dumpMap o outS
    delete o
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test35.txt"

  local dn = [0,0,-1]
  -- имя, сцена, вид разреза, аргументы, направление взгляда
  local cases = #(
    -- ребро - ребро
    #("e_opposite", #flat, #edges, #(6,10,0.5, 7,11,0.5), dn),
    #("e_slant", #flat, #edges, #(6,10,0.2, 7,11,0.7), dn),
    #("e_adjacent", #flat, #edges, #(6,10,0.5, 6,7,0.3), dn),
    #("e_sameEdge", #flat, #edges, #(6,10,0.2, 6,10,0.8), dn),
    #("e_row", #flat, #edges, #(5,9,0.5, 8,12,0.5), dn),
    #("e_long", #flat, #edges, #(1,5,0.3, 12,16,0.6), dn),
    #("e_boundary", #flat, #edges, #(1,2,0.25, 5,6,0.75), dn),
    #("e_atVerts", #flat, #edges, #(6,10,0.0, 7,11,1.0), dn),
    #("e_nearVert", #flat, #edges, #(6,10,0.001, 7,11,0.999), dn),
    #("e_veryNear", #flat, #edges, #(6,10,0.00001, 7,11,0.99999), dn),
    #("e_oblique", #bump, #edges, #(5,9,0.5, 8,12,0.5), (normalize [0.3,0.5,-1])),
    #("e_bump", #bump, #edges, #(5,9,0.5, 8,12,0.5), dn),
    -- вершина - точка
    #("v_diag", #flat, #vert, #(6, [1,1,0]), dn),
    #("v_far", #flat, #vert, #(1, [3,3,0]), dn),
    #("v_knight", #flat, #vert, #(1, [3,1,0]), dn),
    #("v_inside", #flat, #vert, #(6, [0.3,0.4,0]), dn),
    #("v_otherFace", #flat, #vert, #(6, [2.2,0.4,0]), dn),
    #("v_neighbor", #flat, #vert, #(6, [1,-1,0]), dn),
    #("v_onEdge", #flat, #vert, #(6, [1,0.4,0]), dn),
    #("v_outside", #flat, #vert, #(6, [5,0.4,0]), dn),
    #("v_nearVert", #flat, #vert, #(6, [0.995,0.995,0]), dn),
    -- грань: точка - точка
    #("f_inside", #flat, #face, #(5, [-0.4,-0.2,0], [0.5,0.3,0]), dn),
    #("f_same", #flat, #face, #(5, [-0.4,-0.2,0], [-0.4,-0.2,0]), dn),
    #("f_twoFaces", #flat, #face, #(5, [0.2,-0.2,0], [2.1,0.3,0]), dn),
    #("f_long", #flat, #face, #(1, [-2.2,-2.0,0], [2.0,1.8,0]), dn),
    #("f_edgeToInside", #flat, #face, #(5, [-1,0.2,0], [0.5,0.3,0]), dn),
    #("f_edgeToEdge", #flat, #face, #(5, [-1,0.2,0], [1,-0.4,0]), dn),
    -- куб: разрез через две стороны
    #("c_topFront", #cube, #edges, #(5,7,0.5, 1,2,0.5), (normalize [-1,1,-1])),
    #("c_around", #cube, #edges, #(5,7,0.25, 6,8,0.75), [0,0,-1]),
    #("c_opposite", #cube, #edges, #(5,1,0.5, 8,4,0.5), (normalize [0,1,-1])),
    -- вогнутая грань
    #("m_gap", #mix, #edges, #(4,9,0.4, 12,1,0.4), dn),
    #("m_across", #mix, #edges, #(9,10,0.5, 2,5,0.5), dn))

  for c in cases do
  (
    local existing = objects as array
    local tag = c[1]
    try (cutCase outF tag (newScene c[2]) c[3] c[4] c[5])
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
  messageBox ("Тест 35 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test35.txt") title:"Test 35"
)
