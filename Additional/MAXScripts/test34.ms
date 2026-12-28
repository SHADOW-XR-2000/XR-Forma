-- test34.ms : Slice Plane / Slice (разрез плоскостью)
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test34.txt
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
      local pts = #([0,0,0.5], [2,0,-0.3], [2,2,0.8], [0,2,0], [3.5,0.7,1.1], [2.5,3.5,-0.4], [1,4.2,0.6], [-0.5,3.2,0.2], [-2.5,2.3,0.9], [-0.8,1.2,-0.2], [-2.8,0.2,0.4], [-1.5,-1,0.1])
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
      -- сетка 2x2: вершины на -2, 0, 2
      o = convertToPoly (plane length:4 width:4 lengthsegs:2 widthsegs:2 mapcoords:true pos:[0,0,0])
      for f = 1 to 4 do
      (
        polyop.setFaceMatID o #{f} f
        polyop.setFaceSmoothGroup o #{f} (2^(f-1))
      )
      if kind != #flat do
      (
        polyop.setVert o 5 [0,0,1.0]
        polyop.setVert o 1 [-2,-2,0.5]
      )
      if kind == #bumpT do
      (
        rotate o (eulerAngles 25 40 15)
        scale o [2,1,0.5]
        move o [3,-2,1]
      )
    )
    o
  )

  -- level: 0 объект, 1 вершины, 4 полигоны
  -- method: #op = polyop.slice, #ifc = EditablePoly.slice, #btn = Slice Plane + кнопка Slice
  fn sliceCase outS tag o level sel nrm ctr split method =
  (
    max modify mode
    select o
    subobjectLevel = level
    if level == 1 do polyop.setVertSelection o (sel as bitarray)
    if level == 4 do polyop.setFaceSelection o (sel as bitarray)
    local n = normalize nrm
    try (o.split = split) catch (format "nosplit % : %\n" tag (getCurrentException()) to:outS)
    local sp = "?"
    try (sp = o.split) catch ()
    format "case % level=% sel=% n=% c=% split=%\n" tag level sel (pstr n) (pstr ctr) sp to:outS
    format "tm % %\n" tag o.transform to:outS
    dumpPolyObj o outS (tag + " before")
    dumpMap o outS
    local res = "?"
    case method of
    (
      #op:
      (
        local faces = if level == 4 then (sel as bitarray) else #{1..(polyop.getNumFaces o)}
        res = polyop.slice o faces (ray ctr n)
      )
      #ifc:
      (
        res = o.EditablePoly.slice n ctr flaggedFacesOnly:(level == 4)
      )
      #btn:
      (
        o.EditablePoly.toggleCommandMode #SlicePlane
        o.EditablePoly.setSlicePlane n ctr 10.0
        local gn = [0,0,0], gc = [0,0,0], gs = 0.0
        o.EditablePoly.getSlicePlane &gn &gc &gs
        format "plane % n=% c=% size=% mode=%\n" tag (pstr gn) (pstr gc) gs (o.EditablePoly.inSlicePlaneMode()) to:outS
        res = o.EditablePoly.ButtonOp #Slice
        o.EditablePoly.toggleCommandMode #SlicePlane
      )
    )
    update o
    format "res % %\n" tag res to:outS
    dumpPolyObj o outS (tag + " after")
    dumpMap o outS
    subobjectLevel = 0
    delete o
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test34.txt"

  -- какие свойства и методы есть на самом деле
  (
    local o = newScene #cube
    format "PROPS %\n" (getPropNames o) to:outF
    try (showInterfaces o.baseObject to:outF) catch (format "noifc\n" to:outF)
    max modify mode
    select o
    try
    (
      o.EditablePoly.resetSlicePlane()
      local gn = [0,0,0], gc = [0,0,0], gs = 0.0
      o.EditablePoly.getSlicePlane &gn &gc &gs
      format "defaultplane n=% c=% size=%\n" (pstr gn) (pstr gc) gs to:outF
    )
    catch (format "noplane %\n" (getCurrentException()) to:outF)
    delete o
  )

  local full = #(#op, #ifc, #btn)
  local two = #(#op, #btn)
  local one = #(#op)
  -- имя, сцена, уровень, выделение, нормаль, точка, split, способы
  local cases = #(
    #("half", #flat, 0, #(), [1,0,0], [0.5,0,0], false, full),
    #("diag", #flat, 0, #(), [1,0.6,0.2], [0.3,0.2,0], false, one),
    #("onEdges", #flat, 0, #(), [1,0,0], [0,0,0], false, two),
    #("onVerts", #flat, 0, #(), [1,-1,0], [0,0,0], false, one),
    #("eps1", #flat, 0, #(), [1,0,0], [0.1,0,0], false, one),
    #("eps2", #flat, 0, #(), [1,0,0], [0.01,0,0], false, one),
    #("eps3", #flat, 0, #(), [1,0,0], [0.001,0,0], false, one),
    #("eps4", #flat, 0, #(), [1,0,0], [0.0001,0,0], false, one),
    #("eps5", #flat, 0, #(), [1,0,0], [0.00001,0,0], false, one),
    #("bump", #bump, 0, #(), [1,0,0], [0.5,0,0], false, two),
    #("bumpDiag", #bump, 0, #(), [1,0.7,0.3], [0.2,0.1,0.2], false, one),
    #("bumpT", #bumpT, 0, #(), [1,0,0], [3.5,-2,1], false, two),
    #("face1", #flat, 4, #(1), [1,0,0], [-0.7,0,0], false, full),
    #("face14", #flat, 4, #(1,4), [1,0.3,0], [0.1,0,0], false, two),
    #("vert1", #flat, 1, #(1), [1,0,0], [0.5,0,0], false, two),
    #("splitHalf", #flat, 0, #(), [1,0,0], [0.5,0,0], true, two),
    #("splitOn", #flat, 0, #(), [1,0,0], [0,0,0], true, one),
    #("splitFace", #flat, 4, #(1), [1,0,0], [-0.7,0,0], true, two),
    #("cubeMid", #cube, 0, #(), [0,0,1], [0,0,1], false, one),
    #("cubeTilt", #cube, 0, #(), [0.3,0.5,1], [0,0,1], false, one),
    #("cubeTop", #cube, 0, #(), [0,0,1], [0,0,2], false, one),
    #("cubeMiss", #cube, 0, #(), [0,0,1], [0,0,3], false, two),
    #("cubeSplit", #cube, 0, #(), [0,0,1], [0,0,1], true, one),
    #("concave", #mix, 0, #(), [1,0,0], [-1.2,0,0], false, two),
    #("concaveSplit", #mix, 0, #(), [1,0,0], [-1.2,0,0], true, one))

  for c in cases do
    for m in c[8] do
    (
      local existing = objects as array
      local tag = c[1] + "#" + (m as string)
      try (sliceCase outF tag (newScene c[2]) c[3] c[4] c[5] c[6] c[7] m)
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
  messageBox ("Тест 34 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test34.txt") title:"Test 34"
)
