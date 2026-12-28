-- test33.ms : Make Planar, часть 2 (разные грани, смежные рёбра, трансформ, вырожденные случаи)
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test33.txt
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

  fn edgesOfVerts o vs =
  (
    local res = #{}
    for i = 1 to (polyop.getNumEdges o) do
    (
      local ev = polyop.getEdgeVerts o i
      for p in vs do
        if (ev[1] == p[1] and ev[2] == p[2]) or (ev[1] == p[2] and ev[2] == p[1]) do res[i] = true
    )
    res
  )

  fn newScene kind =
  (
    local o
    if kind == #mix or kind == #mixT then
    (
      -- треугольник + четырёхугольник + пятиугольник + вогнутый шестиугольник
      o = convertToPoly (plane length:1 width:1 lengthsegs:1 widthsegs:1 mapcoords:false pos:[0,0,0])
      polyop.deleteFaces o #{1} delIsoVerts:true
      polyop.collapseDeadStructs o
      local pts = #([0,0,0.5], [2,0,-0.3], [2,2,0.8], [0,2,0], [3.5,0.7,1.1], [2.5,3.5,-0.4], [1,4.2,0.6], [-0.5,3.2,0.2], [-2.5,2.3,0.9], [-0.8,1.2,-0.2], [-2.8,0.2,0.4], [-1.5,-1,0.1])
      for p in pts do polyop.createVert o p
      polyop.createPolygon o #(1,2,3,4)
      polyop.createPolygon o #(2,5,3)
      polyop.createPolygon o #(4,3,6,7,8)
      polyop.createPolygon o #(1,4,9,10,11,12)
      update o
      if kind == #mixT do
      (
        rotate o (eulerAngles 25 40 15)
        scale o [2,1,0.5]
        move o [3,-2,1]
      )
    )
    else if kind == #cube then
      o = convertToPoly (box length:2 width:2 height:2 mapcoords:true pos:[0,0,0])
    else if kind == #box then
    (
      o = convertToPoly (box length:2 width:2 height:2 mapcoords:true pos:[0,0,0])
      polyop.setVert o 8 [1.7, 1.4, 2.9]
      polyop.setVert o 2 [1.3, -1.1, -0.4]
    )
    else
    (
      o = convertToPoly (plane length:4 width:4 lengthsegs:4 widthsegs:4 mapcoords:true pos:[0,0,0])
      -- несимметричные высоты, чтобы различить способы построения плоскости
      local zs = #(#(1,0.3), #(2,-0.2), #(7,0.4), #(8,-0.3), #(9,0.2), #(12,0.6), #(13,1.0), #(14,0.1), #(19,0.8), #(20,-0.5), #(25,1.2))
      for z in zs do
      (
        local p = polyop.getVert o z[1]
        p.z = z[2]
        polyop.setVert o z[1] p
      )
    )
    o
  )

  -- level: 1 вершины, 2 рёбра (sel - пары вершин), 4 полигоны
  -- method: #btn = кнопка Make Planar, #op = polyop.make*Planar, #x #y #z = кнопки X Y Z
  fn planarCase outS tag o level sel method existing &errs =
  (
    max modify mode
    select o
    subobjectLevel = level
    local bits = case level of
    (
      1: sel as bitarray
      2: edgesOfVerts o sel
      4: sel as bitarray
    )
    case level of
    (
      1: polyop.setVertSelection o bits
      2: polyop.setEdgeSelection o bits
      4: polyop.setFaceSelection o bits
    )
    format "sel % level=% %\n" tag level bits to:outS
    format "tm % %\n" tag o.transform to:outS
    format "otm % %\n" tag o.objectTransform to:outS
    dumpPolyObj o outS (tag + " before")
    dumpMap o outS
    try
    (
      case method of
      (
        #btn: o.EditablePoly.ButtonOp #MakePlanar
        #x: o.EditablePoly.ButtonOp #MakePlanarInX
        #y: o.EditablePoly.ButtonOp #MakePlanarInY
        #z: o.EditablePoly.ButtonOp #MakePlanarInZ
        #op: case level of
        (
          1: polyop.makeVertsPlanar o bits
          2: polyop.makeEdgesPlanar o bits
          4: polyop.makeFacesPlanar o bits
        )
      )
      update o
      dumpPolyObj o outS (tag + " after")
      dumpMap o outS
    )
    catch
    (
      format "!!! ERROR % : %\n" tag (getCurrentException()) to:outS
      format "ОШИБКА в %: %\n" tag (getCurrentException())
      errs += 1
    )
    removeMade existing
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test33.txt"
  format "TEST33\n" to:outF

  local one = #(#btn)
  local two = #(#btn, #op)
  local axes = #(#btn, #x, #y, #z)
  local cases = #(
    #("M_F_quadTri", #mix, 4, #(1,2), one),
    #("M_F_three", #mix, 4, #(1,2,3), one),
    #("M_F_concave", #mix, 4, #(4), one),
    #("M_F_all", #mix, 4, #(1,2,3,4), one),
    #("M_V_tri", #mix, 1, #(2,5,3), one),
    #("M_V_reflex", #mix, 1, #(9,10,11), one),
    #("M_V_all", #mix, 1, #(1,2,3,4,5,6,7,8,9,10,11,12), one),
    #("M_E_single", #mix, 2, #(#(3,4)), one),
    #("M_E_chain", #mix, 2, #(#(1,2), #(2,3)), one),
    #("M_E_chain3", #mix, 2, #(#(1,4), #(4,3), #(3,2)), one),
    #("M_E_loop", #mix, 2, #(#(1,2), #(2,3), #(3,4), #(4,1)), one),
    #("M_E_border", #mix, 2, #(#(2,5), #(6,7)), one),
    #("T_F", #mixT, 4, #(1,2), axes),
    #("T_V", #mixT, 1, #(1,3,7,10), one),
    #("T_E", #mixT, 2, #(#(1,2), #(2,3)), one),
    #("P_uv", #plane, 1, #(1,8,13,19,25), one),
    #("C_F_all", #cube, 4, #(1,2,3,4,5,6), two),
    #("C_F_opp", #cube, 4, #(1,2), two),
    #("C_V_all", #cube, 1, #(1,2,3,4,5,6,7,8), two),
    #("C_E_all", #cube, 2, #(#(1,3), #(3,4), #(4,2), #(2,1), #(5,6), #(6,8), #(8,7), #(7,5), #(2,6), #(5,1), #(4,8), #(3,7)), two))

  for c in cases do
    for m in c[5] do
    (
      local existing = objects as array
      local tag = c[1] + "#" + (m as string)
      try (planarCase outF tag (newScene c[2]) c[3] c[4] m existing &errCount)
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
  messageBox ("Тест 33 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test33.txt") title:"Test 33"
)
