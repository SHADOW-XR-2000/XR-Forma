-- test38.ms : Extrude along Spline (кнопка Editable Poly)
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test38.txt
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

  -- сплайн: kind задаёт форму, off сдвигает все точки
  fn makeSpline kind shift =
  (
    local s = splineShape pos:shift
    addNewSpline s
    local pts = case kind of
    (
      #up: #([0,0,0], [0,0,3])
      #down: #([0,0,3], [0,0,0])
      #tilt: #([0,0,0], [2,0,2])
      #flatx: #([0,0,0], [3,0,0])
      #corner: #([0,0,0], [0,0,2], [2,0,2])
      #uneven: #([0,0,0], [0,0,1], [0,0,4])
      #skew: #([0,0,0], [1,2,2], [1,2,5])
      default: #([0,0,0], [3,0,3])
    )
    if kind == #arc then
    (
      local k = 0.5522847 * 3.0
      addKnot s 1 #bezierCorner #curve (shift + [0,0,0]) (shift + [0,0,0]) (shift + [0,0,k])
      addKnot s 1 #bezierCorner #curve (shift + [3,0,3]) (shift + [3-k,0,3]) (shift + [3,0,3])
    )
    else
      for p in pts do addKnot s 1 #corner #line (shift + p)
    updateShape s
    s
  )

  -- что сплайн отдаёт сам: точки и касательные по длине дуги и по параметру
  fn dumpSpline s segs outS =
  (
    format "spline knots=% length=%\n" (numKnots s 1) (curveLength s 1) to:outS
    for i = 1 to (numKnots s 1) do format "k % %\n" i (pstr (getKnotPoint s 1 i)) to:outS
    for i = 0 to segs do
    (
      local u = i as float / segs
      format "L % % | %\n" (num u) (pstr (lengthInterp s 1 u)) (pstr (lengthTangent s 1 u)) to:outS
      format "P % % | %\n" (num u) (pstr (interpCurve3D s 1 u)) (pstr (tangentCurve3D s 1 u)) to:outS
    )
  )

  fn easCase outS tag kind faces spl shift segs aln rot tap crv twi =
  (
    local o = newScene kind
    local s = makeSpline spl shift
    format "case % scene=% faces=% spline=% shift=% segs=% align=% rot=% taper=% curve=% twist=%\n" tag kind faces spl shift segs aln rot tap crv twi to:outS
    dumpSpline s segs outS
    dumpPolyObj o outS (tag + " before")
    dumpMap o outS
    max modify mode
    select o
    subobjectLevel = 4
    polyop.setFaceSelection o faces
    o.extrudeAlongSplineNode = s
    o.extrudeAlongSplineSegments = segs
    o.extrudeAlongSplineAlign = aln
    o.extrudeAlongSplineRotation = rot
    o.extrudeAlongSplineTaper = tap
    o.extrudeAlongSplineTaperCurve = crv
    o.extrudeAlongSplineTwist = twi
    local nf0 = polyop.getNumFaces o
    local how = "method"
    local ok = o.EditablePoly.ExtrudeAlongSpline()
    update o
    if (polyop.getNumFaces o) == nf0 do
    (
      how = "popup"
      o.EditablePoly.popupDialog #ExtrudeAlongSpline
      o.EditablePoly.Commit()
      update o
      if (polyop.getNumFaces o) == nf0 do how = "none"
    )
    format "res % ok=% how=% segs=% align=% rot=% taper=% curve=% twist=%\n" tag ok how o.extrudeAlongSplineSegments o.extrudeAlongSplineAlign o.extrudeAlongSplineRotation o.extrudeAlongSplineTaper o.extrudeAlongSplineTaperCurve o.extrudeAlongSplineTwist to:outS
    subobjectLevel = 0
    dumpPolyObj o outS (tag + " after")
    dumpMap o outS
    delete o
    delete s
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test38.txt"

  local z = [0,0,0]
  -- tag, сцена, грани, сплайн, сдвиг, segs, align, rotation, taper, taperCurve, twist
  local cases = #(
    #("up1", #flat, #{5}, #up, z, 1, false, 0.0, 0.0, 0.0, 0.0),
    #("up3", #flat, #{5}, #up, z, 3, false, 0.0, 0.0, 0.0, 0.0),
    #("down2", #flat, #{5}, #down, z, 2, false, 0.0, 0.0, 0.0, 0.0),
    #("tilt_off", #flat, #{5}, #tilt, z, 2, false, 0.0, 0.0, 0.0, 0.0),
    #("tilt_on", #flat, #{5}, #tilt, z, 2, true, 0.0, 0.0, 0.0, 0.0),
    #("tilt_far", #flat, #{5}, #tilt, [10,5,2], 2, false, 0.0, 0.0, 0.0, 0.0),
    #("flatx_off", #flat, #{5}, #flatx, z, 2, false, 0.0, 0.0, 0.0, 0.0),
    #("flatx_on", #flat, #{5}, #flatx, z, 2, true, 0.0, 0.0, 0.0, 0.0),
    #("corner_off", #flat, #{5}, #corner, z, 2, false, 0.0, 0.0, 0.0, 0.0),
    #("corner_on", #flat, #{5}, #corner, z, 4, true, 0.0, 0.0, 0.0, 0.0),
    #("arc_off", #flat, #{5}, #arc, z, 4, false, 0.0, 0.0, 0.0, 0.0),
    #("arc_on", #flat, #{5}, #arc, z, 4, true, 0.0, 0.0, 0.0, 0.0),
    #("uneven", #flat, #{5}, #uneven, z, 2, false, 0.0, 0.0, 0.0, 0.0),
    #("skew_off", #flat, #{5}, #skew, z, 3, false, 0.0, 0.0, 0.0, 0.0),
    #("skew_on", #flat, #{5}, #skew, z, 3, true, 0.0, 0.0, 0.0, 0.0),
    -- taper, curve, twist, rotation
    #("tap_neg", #flat, #{5}, #up, z, 4, false, 0.0, -0.5, 0.0, 0.0),
    #("tap_pos", #flat, #{5}, #up, z, 4, false, 0.0, 0.5, 0.0, 0.0),
    #("tap_crvp", #flat, #{5}, #up, z, 4, false, 0.0, -0.5, 1.0, 0.0),
    #("tap_crvn", #flat, #{5}, #up, z, 4, false, 0.0, -0.5, -1.0, 0.0),
    #("crv_only", #flat, #{5}, #up, z, 4, false, 0.0, 0.0, 1.0, 0.0),
    #("twist", #flat, #{5}, #up, z, 3, false, 0.0, 0.0, 0.0, 90.0),
    #("twist_on", #flat, #{5}, #arc, z, 3, true, 0.0, 0.0, 0.0, 90.0),
    #("rot_on", #flat, #{5}, #tilt, z, 2, true, 45.0, 0.0, 0.0, 0.0),
    #("rot_off", #flat, #{5}, #tilt, z, 2, false, 45.0, 0.0, 0.0, 0.0),
    -- несколько граней и другая ориентация грани
    #("two_adj", #flat, #{4,5}, #up, z, 2, false, 0.0, -0.5, 0.0, 0.0),
    #("two_apart", #flat, #{1,9}, #corner, z, 2, true, 0.0, 0.0, 0.0, 0.0),
    #("bump_up", #bump, #{5}, #up, z, 2, false, 0.0, 0.0, 0.0, 0.0),
    #("bump_on", #bump, #{5}, #up, z, 2, true, 0.0, -0.5, 0.0, 0.0),
    #("cube_up", #cube, #{3}, #up, z, 2, false, 0.0, 0.0, 0.0, 0.0),
    #("cube_on", #cube, #{3}, #up, z, 2, true, 0.0, 0.0, 0.0, 0.0),
    #("cube_corner", #cube, #{3}, #corner, z, 2, true, 0.0, 0.0, 0.0, 0.0),
    #("cube_two", #cube, #{2,3}, #tilt, z, 2, false, 0.0, 0.0, 0.0, 0.0))

  for c in cases do
  (
    local existing = objects as array
    local tag = c[1]
    try (easCase outF tag c[2] c[3] c[4] c[5] c[6] c[7] c[8] c[9] c[10] c[11])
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
  messageBox ("Тест 38 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test38.txt") title:"Test 38"
)
