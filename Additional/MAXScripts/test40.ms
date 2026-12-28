-- test40.ms : Extrude along Spline (кнопка Editable Poly)
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test40.txt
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
      #alongY: #([0,0,0], [0,3,0])
      #againstY: #([0,0,0], [0,-3,0])
      #uturn: #([0,0,0], [0,0,3], [0.5,0,0])
      #square: #([0,0,0], [0,0,2], [2,0,2], [2,0,0])
      #tri: #([0,0,0], [0,0,3], [3,0,0])
      default: #([0,0,0], [3,0,3])
    )
    if kind == #arc then
    (
      local k = 0.5522847 * 3.0
      addKnot s 1 #bezierCorner #curve (shift + [0,0,0]) (shift + [0,0,0]) (shift + [0,0,k])
      addKnot s 1 #bezierCorner #curve (shift + [3,0,3]) (shift + [3-k,0,3]) (shift + [3,0,3])
    )
    else if kind == #wave then
    (
      -- пространственный Безье из двух сегментов (не в одной плоскости)
      addKnot s 1 #bezierCorner #curve (shift + [0,0,0]) (shift + [0,0,0]) (shift + [0,0,1.5])
      addKnot s 1 #bezierCorner #curve (shift + [2,1,2]) (shift + [0.5,1,2]) (shift + [3.5,1,2])
      addKnot s 1 #bezierCorner #curve (shift + [2,3,4]) (shift + [2,3,2.5]) (shift + [2,3,4])
    )
    else if kind == #bez1 then
    (
      addKnot s 1 #bezierCorner #curve (shift + [0,0,0]) (shift + [0,0,0]) (shift + [0,0,3])
      addKnot s 1 #bezierCorner #curve (shift + [3,2,3]) (shift + [1,3,3]) (shift + [3,2,3])
    )
    else if kind == #bez3 or kind == #cwave then
    (
      -- кривой Безье: 4 узла (3 сегмента, у #cwave после замыкания 4)
      addKnot s 1 #bezierCorner #curve (shift + [0,0,0]) (shift + [0,-1,0]) (shift + [0,0,2])
      addKnot s 1 #bezierCorner #curve (shift + [2,1,2]) (shift + [0.5,1,2]) (shift + [3.5,1,2])
      addKnot s 1 #bezierCorner #curve (shift + [2,3,4]) (shift + [2,3,2.5]) (shift + [2,3,5.5])
      addKnot s 1 #bezierCorner #curve (shift + [-1,3,4]) (shift + [0,4,5]) (shift + [-2,2,3])
    )
    else
      for p in pts do addKnot s 1 #corner #line (shift + p)
    if kind == #square or kind == #tri or kind == #cwave do close s 1
    updateShape s
    s
  )

  -- что сплайн отдаёт сам: точки и касательные по длине дуги и по параметру
  fn dumpSpline s segs outS =
  (
    format "spline knots=% length=%\n" (numKnots s 1) (curveLength s 1) to:outS
    for i = 1 to (numKnots s 1) do format "k % %\n" i (pstr (getKnotPoint s 1 i)) to:outS
    for i = 1 to (numKnots s 1) do format "h % % | %\n" i (pstr (getInVec s 1 i)) (pstr (getOutVec s 1 i)) to:outS
    format "closed=%\n" (isClosed s 1) to:outS
    for i = 0 to segs do
    (
      local u = i as float / segs
      format "L % % | %\n" (num u) (pstr (lengthInterp s 1 u)) (pstr (lengthTangent s 1 u)) to:outS
      format "P % % | %\n" (num u) (pstr (interpCurve3D s 1 u)) (pstr (tangentCurve3D s 1 u)) to:outS
    )
  )

  fn easCase outS tag kind faces spl shift segs aln rot tap crv twi xf via =
  (
    local o = newScene kind
    local s = makeSpline spl shift
    case xf of
    (
      #rotSpline: rotate s (angleaxis 90 [0,0,1])
      #tiltSpline: rotate s (angleaxis 30 [1,0,0])
      #sclSpline: s.scale = [2,1,1.5]
      #rotObj: rotate o (angleaxis 30 [1,0,0])
      #sclObj: o.scale = [2,1,1]
      default: ()
    )
    format "xf=% via=% objTM=% splineTM=%\n" xf via o.transform s.transform to:outS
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
    case via of
    (
      #preview:
      (
        how = "preview"
        o.EditablePoly.PreviewBegin #ExtrudeAlongSpline
        o.EditablePoly.PreviewAccept()
      )
      #popup:
      (
        how = "popup"
        o.EditablePoly.popupDialog #ExtrudeAlongSpline
        o.EditablePoly.PreviewAccept()
        try (o.EditablePoly.ClosePopupDialog()) catch ()
      )
      default: o.EditablePoly.ExtrudeAlongSpline()
    )
    update o
    if (polyop.getNumFaces o) == nf0 do how = "none"
    local ok = how != "none"
    format "res % ok=% how=% segs=% align=% rot=% taper=% curve=% twist=%\n" tag ok how o.extrudeAlongSplineSegments o.extrudeAlongSplineAlign o.extrudeAlongSplineRotation o.extrudeAlongSplineTaper o.extrudeAlongSplineTaperCurve o.extrudeAlongSplineTwist to:outS
    subobjectLevel = 0
    dumpPolyObj o outS (tag + " after")
    dumpMap o outS
    delete o
    delete s
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test40.txt"

  local z = [0,0,0]
  -- tag, сцена, грани, сплайн, сдвиг, segs, align, rotation, taper, taperCurve, twist, трансформ, вызов
  -- список методов интерфейса EditablePoly (нужен, чтобы знать, как применять Rotation)
  (
    local o = newScene #flat
    format "--- interfaces\n" to:outF
    try (showInterfaces o.EditablePoly to:outF) catch (format "showInterfaces: %\n" (getCurrentException()) to:outF)
    format "--- end interfaces\n" to:outF
    delete o
  )
  local cases = #(
    #("rot45_pre", #flat, #{5}, #up, z, 3, false, 45.0, 0.0, 0.0, 0.0, #none, #preview),
    #("rot45_on_pre", #flat, #{5}, #up, z, 3, true, 45.0, 0.0, 0.0, 0.0, #none, #preview),
    #("rot45_on_pop", #flat, #{5}, #up, z, 3, true, 45.0, 0.0, 0.0, 0.0, #none, #popup),
    #("rot30_cor_pre", #flat, #{5}, #corner, z, 4, true, 30.0, 0.0, 0.0, 0.0, #none, #preview),
    #("rot30_cor_pop", #flat, #{5}, #corner, z, 4, true, 30.0, 0.0, 0.0, 0.0, #none, #popup),
    #("rot30_cube_pre", #cube, #{3}, #up, z, 3, true, 30.0, 0.0, 0.0, 0.0, #none, #preview),
    #("rot45_on_met", #flat, #{5}, #corner, z, 4, true, 45.0, 0.0, 0.0, 0.0, #none, #method),
    #("sq3_off", #flat, #{5}, #square, z, 3, false, 0.0, 0.0, 0.0, 0.0, #none, #method),
    #("sq7_off", #flat, #{5}, #square, z, 7, false, 0.0, 0.0, 0.0, 0.0, #none, #method),
    #("sq7_on", #flat, #{5}, #square, z, 7, true, 0.0, 0.0, 0.0, 0.0, #none, #method),
    #("sq1_off", #flat, #{5}, #square, z, 1, false, 0.0, 0.0, 0.0, 0.0, #none, #method),
    #("tri6_off", #flat, #{5}, #tri, z, 6, false, 0.0, 0.0, 0.0, 0.0, #none, #method),
    #("tri5_on", #flat, #{5}, #tri, z, 5, true, 0.0, 0.0, 0.0, 0.0, #none, #method),
    #("cwave_off", #flat, #{5}, #cwave, z, 9, false, 0.0, 0.0, 0.0, 0.0, #none, #method),
    #("cwave_on", #flat, #{5}, #cwave, z, 6, true, 0.0, 0.0, 0.0, 0.0, #none, #method),
    #("bez1_off", #flat, #{5}, #bez1, z, 4, false, 0.0, 0.0, 0.0, 0.0, #none, #method),
    #("bez1_on", #flat, #{5}, #bez1, z, 5, true, 0.0, 0.0, 0.0, 0.0, #none, #method),
    #("bez3_off", #flat, #{5}, #bez3, z, 7, false, 0.0, 0.0, 0.0, 0.0, #none, #method),
    #("bez3_tw", #flat, #{5}, #bez3, z, 5, true, 0.0, -0.4, 0.3, 75.0, #none, #method),
    #("tw_side_off", #cube, #{3}, #up, z, 3, false, 0.0, 0.0, 0.0, 60.0, #none, #method),
    #("tw_side_bez", #cube, #{4}, #bez1, z, 4, false, 0.0, -0.3, 0.0, 50.0, #none, #method),
    #("tw_side_on", #cube, #{3}, #bez1, z, 4, true, 0.0, 0.0, 0.0, 60.0, #none, #method),
    #("tw_rotObj", #flat, #{5}, #up, z, 3, false, 0.0, 0.0, 0.0, 60.0, #rotObj, #method),
    #("sclObj_on", #flat, #{5}, #skew, z, 3, true, 0.0, 0.0, 0.0, 0.0, #sclObj, #method),
    #("sclObj_tw", #flat, #{5}, #bez1, z, 4, false, 0.0, 0.0, 0.0, 45.0, #sclObj, #method))

  for c in cases do
  (
    local existing = objects as array
    local tag = c[1]
    try (easCase outF tag c[2] c[3] c[4] c[5] c[6] c[7] c[8] c[9] c[10] c[11] c[12] c[13])
    catch
    (
      format "!!! ERROR % : %\n" tag (getCurrentException()) to:outF
      format "ОШИБКА в %: %\n" tag (getCurrentException())
      errCount += 1
      try (for n in (selection as array) where isKindOf n Editable_Poly do n.EditablePoly.ClosePopupDialog()) catch ()
      try (subobjectLevel = 0) catch ()
      removeMade existing
    )
  )

  format "END errors=%\n" errCount to:outF
  close outF
  messageBox ("Тест 40 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test40.txt") title:"Test 40"
)
