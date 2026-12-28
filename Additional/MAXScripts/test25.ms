-- test25.ms : Bridge - все оставшиеся вопросы
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test25.txt
(
  local outF
  local errCount = 0

  fn num v = formattedPrint v format:".6f"
  fn pstr p = (num p.x) + " " + (num p.y) + " " + (num p.z)

  fn dumpPolyObj o outS tag withUV:false withTris:false =
  (
    local nv = polyop.getNumVerts o
    local nf = polyop.getNumFaces o
    local dead = #{}
    try (dead = polyop.getDeadFaces o) catch ()
    format "=== % V=% F=%\n" tag nv nf to:outS
    for i = 1 to nv do format "v % %\n" i (pstr (polyop.getVert o i)) to:outS
    for f = 1 to nf where not dead[f] do
    (
      local vs = undefined, mid = "?", sg = "?", nrm = "?"
      try (vs = polyop.getFaceVerts o f) catch ()
      try (mid = polyop.getFaceMatID o f) catch ()
      try (sg = polyop.getFaceSmoothGroup o f) catch ()
      try (nrm = pstr (polyop.getFaceNormal o f)) catch ()
      format "f % mat=% sg=% n=(%) verts=%\n" f mid sg nrm vs to:outS
      if withUV do try
      (
        local mf = polyop.getMapFace o 1 f
        local uvs = for i in mf collect (polyop.getMapVert o 1 i)
        format "uv % ids=% %\n" f mf uvs to:outS
      ) catch (format "uv % ?\n" f to:outS)
    )
    if withTris do
    (
      local m = snapshotAsMesh o
      for i = 1 to m.numfaces do format "mt % %\n" i (getFace m i) to:outS
      delete m
    )
  )

  fn emptyPoly =
  (
    local o = convertToPoly (plane length:1 width:1 lengthsegs:1 widthsegs:1 pos:[0,0,0])
    polyop.deleteFaces o #all delIsoVerts:true
    o
  )

  fn addFace o pts matId:1 =
  (
    local ids = for p in pts collect (polyop.createVert o p)
    local f = polyop.createPolygon o ids
    polyop.setFaceMatID o #{f} matId
    f
  )

  fn mkRing n r z rot ofs flip =
  (
    local pts = for i = 0 to (n-1) collect
    (
      local a = 225.0 + rot + i * 360.0 / n
      [r * (cos a), r * (sin a), z] + ofs
    )
    if flip do pts = for i = n to 1 by -1 collect pts[i]
    pts
  )

  fn activate o lvl =
  (
    max modify mode
    select o
    subobjectLevel = lvl
  )

  fn doBridge o kind segs:1 tw1:0 tw2:0 thr:45.0 rev:false adj:45.0 =
  (
    try (o.bridgeSelected = 1) catch ()
    o.bridgeSegments = segs
    o.bridgeTaper = 0.0
    o.bridgeBias = 0.0
    o.bridgeTwist1 = tw1
    o.bridgeTwist2 = tw2
    o.bridgeSmoothThreshold = thr
    o.bridgeReverseTriangle = rev
    o.bridgeAdjacentAngle = adj
    case kind of
    (
      #face: o.EditablePoly.ButtonOp #BridgePolygon
      #border: o.EditablePoly.ButtonOp #BridgeBorder
      #edge: o.EditablePoly.ButtonOp #BridgeEdge
    )
  )

  fn finish o outS tag withUV:false withTris:false =
  (
    dumpPolyObj o outS (tag + " after") withUV:withUV withTris:withTris
    subobjectLevel = 0
    delete o
  )

  -- два многоугольника друг напротив друга
  fn ringCase outS tag botN:4 topN:4 rot:0.0 topFirst:false segs:1 tw1:0 tw2:0 thr:45.0 rev:false border:false botMat:1 topMat:1 tris:false =
  (
    local o = emptyPoly()
    local r = 2.0 * sqrt 2.0
    local bot = mkRing botN r 0.0 0.0 [0,0,0] false
    local top = mkRing topN r 6.0 rot [0,0,0] true
    if topFirst then (addFace o top matId:topMat; addFace o bot matId:botMat)
    else (addFace o bot matId:botMat; addFace o top matId:topMat)
    dumpPolyObj o outS (tag + " before")
    activate o (if border then 3 else 4)
    if border then o.EditablePoly.SetSelection #Edge #{1..(polyop.getNumEdges o)}
    else o.EditablePoly.SetSelection #Face #{1..2}
    doBridge o (if border then #border else #face) segs:segs tw1:tw1 tw2:tw2 thr:thr rev:rev
    format "params botN=% topN=% rot=% topFirst=% segs=% tw1=% tw2=% thr=% rev=% border=%\n" botN topN rot topFirst segs tw1 tw2 thr rev border to:outS
    finish o outS tag withTris:tris
  )

  -- открытая коробка: 4 стенки с разными Material ID
  fn openBox o z0 z1 firstMat =
  (
    local c = #([-2,-2,0],[2,-2,0],[2,2,0],[-2,2,0])
    local lo = for p in c collect (polyop.createVert o (p + [0,0,z0]))
    local hi = for p in c collect (polyop.createVert o (p + [0,0,z1]))
    for i = 1 to 4 do
    (
      local j = (mod i 4) + 1
      local f = polyop.createPolygon o #(lo[i], lo[j], hi[j], hi[i])
      polyop.setFaceMatID o #{f} (firstMat + i - 1)
    )
  )

  fn boxesCase outS tag lowMat highMat highFirst =
  (
    local o = emptyPoly()
    if highFirst then (openBox o 6 8 highMat; openBox o -2 0 lowMat)
    else (openBox o -2 0 lowMat; openBox o 6 8 highMat)
    local es = #{}
    for e = 1 to (polyop.getNumEdges o) do
    (
      local ev = polyop.getEdgeVerts o e
      local za = (polyop.getVert o ev[1]).z
      local zb = (polyop.getVert o ev[2]).z
      if (abs (za - zb)) < 0.01 and ((abs za) < 0.01 or (abs (za - 6)) < 0.01) do es[e] = true
    )
    dumpPolyObj o outS (tag + " before")
    activate o 3
    o.EditablePoly.SetSelection #Edge es
    doBridge o #border segs:2
    format "params lowMat=% highMat=% highFirst=%\n" lowMat highMat highFirst to:outS
    finish o outS tag
  )

  -- четыре квадрата: кто с кем соединяется
  fn pairsCase outS tag order dx shiftX =
  (
    local o = emptyPoly()
    local r = 2.0 * sqrt 2.0
    local quads = #(mkRing 4 r 0.0 0.0 [0,0,0] false, mkRing 4 r 0.0 0.0 [dx,0,0] false,
                    mkRing 4 r 6.0 0.0 [shiftX,0,0] true, mkRing 4 r 6.0 0.0 [dx + shiftX,0,0] true)
    for k in order do addFace o quads[k] matId:k
    dumpPolyObj o outS (tag + " before")
    activate o 4
    o.EditablePoly.SetSelection #Face #{1..4}
    doBridge o #face
    format "params order=% dx=% shiftX=%\n" order dx shiftX to:outS
    finish o outS tag
  )

  -- туннель в коробке, с UV
  fn tunnelCase outS tag segs =
  (
    local o = convertToPoly (box length:6 width:6 height:4 lengthsegs:3 widthsegs:3 heightsegs:1 mapcoords:true pos:[0,0,0])
    for f = 1 to (polyop.getNumFaces o) do polyop.setFaceMatID o #{f} 7
    local sel = #{}
    for f = 1 to (polyop.getNumFaces o) do
    (
      local c = polyop.getFaceCenter o f
      if (abs c.x) < 0.1 and (abs c.y) < 0.1 do sel[f] = true
    )
    dumpPolyObj o outS (tag + " before") withUV:true
    activate o 4
    o.EditablePoly.SetSelection #Face sel
    doBridge o #face segs:segs
    format "params selected=% segs=%\n" sel segs to:outS
    finish o outS tag withUV:true
  )

  fn edgesWhere o kind =
  (
    local es = #{}
    for e = 1 to (polyop.getNumEdges o) do
    (
      local ev = polyop.getEdgeVerts o e
      local m = ((polyop.getVert o ev[1]) + (polyop.getVert o ev[2])) / 2.0
      local hole = (abs m.x) < 1.6 and (abs m.y) < 1.6 and ((abs ((abs m.x) - 1.5)) < 0.01 or (abs ((abs m.y) - 1.5)) < 0.01)
      local hit = false
      if kind == #all do hit = hole
      if kind == #opposite do hit = hole and (abs ((abs m.y) - 1.5)) < 0.01
      if kind == #corner do hit = hole and ((abs (m.x - 1.5)) < 0.01 or (abs (m.y - 1.5)) < 0.01)
      if kind == #cornerOne do hit = hole and (((abs (m.x - 1.5)) < 0.01 and (abs (m.y - 1.0)) < 0.01) or ((abs (m.y - 1.5)) < 0.01 and (abs (m.x - 1.0)) < 0.01))
      if hit do es[e] = true
    )
    es
  )

  -- сетка с квадратной дырой 3x3: рёбра одной дыры (Bridge Adjacent)
  fn holeCase outS tag kind adj segs =
  (
    local o = convertToPoly (plane length:5 width:5 lengthsegs:5 widthsegs:5 pos:[0,0,0])
    local del = #{}
    for f = 1 to (polyop.getNumFaces o) do
    (
      local c = polyop.getFaceCenter o f
      if (abs c.x) < 1.2 and (abs c.y) < 1.2 do del[f] = true
    )
    polyop.deleteFaces o del delIsoVerts:true
    local es = edgesWhere o kind
    dumpPolyObj o outS (tag + " before")
    activate o 2
    o.EditablePoly.SetSelection #Edge es
    for e in es do format "sel % %\n" e (polyop.getEdgeVerts o e) to:outS
    doBridge o #edge segs:segs adj:adj
    format "params kind=% adj=% segs=%\n" kind adj segs to:outS
    finish o outS tag
  )

  -- две полосы с разным числом рёбер
  fn stripCase outS tag nA nB rotB =
  (
    local o = emptyPoly()
    local a0 = for i = 0 to nA collect (polyop.createVert o [i * 4.0 / nA, 0, 0])
    local a1 = for i = 0 to nA collect (polyop.createVert o [i * 4.0 / nA, -1, 0])
    for i = 1 to nA do polyop.createPolygon o #(a1[i], a1[i+1], a0[i+1], a0[i])
    local b0 = for i = 0 to nB collect (polyop.createVert o [i * 4.0 / nB + rotB, 3, 1])
    local b1 = for i = 0 to nB collect (polyop.createVert o [i * 4.0 / nB + rotB, 4, 1])
    for i = 1 to nB do polyop.createPolygon o #(b0[i], b0[i+1], b1[i+1], b1[i])
    local es = #{}
    for e = 1 to (polyop.getNumEdges o) do
    (
      local ev = polyop.getEdgeVerts o e
      local ya = (polyop.getVert o ev[1]).y
      local yb = (polyop.getVert o ev[2]).y
      if (abs (ya - yb)) < 0.01 and ((abs ya) < 0.01 or (abs (ya - 3)) < 0.01) do es[e] = true
    )
    dumpPolyObj o outS (tag + " before")
    activate o 2
    o.EditablePoly.SetSelection #Edge es
    for e in es do format "sel % %\n" e (polyop.getEdgeVerts o e) to:outS
    doBridge o #edge segs:2
    format "params nA=% nB=% shiftB=%\n" nA nB rotB to:outS
    finish o outS tag
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test25.txt"
  format "TEST25 max=%\n" (maxVersion()) to:outF

  fn fail outS tag =
  (
    format "!!! ERROR % : %\n" tag (getCurrentException()) to:outS
    format "ОШИБКА в %: %\n" tag (getCurrentException())
    try (subobjectLevel = 0) catch ()
  )

  -- 1. ровно 45 градусов (ничья)
  for a in #(45.0, -45.0, 44.9, 45.1, 135.0, 225.0) do
    for tf in #(false, true) do
    (
      local tag = "T_" + (a as string) + "_" + (tf as string)
      try (ringCase outF tag rot:a topFirst:tf) catch (fail outF tag; errCount += 1)
    )

  -- 2. разное число вершин: выбор стартовой пары
  for n in #(3, 5, 6, 7) do
    for a in #(0.0, 13.0, 29.0, 57.0, 101.0, 163.0, 251.0) do
    (
      local tag = "U_top" + (n as string) + "_" + (a as string)
      try (ringCase outF tag topN:n rot:a) catch (fail outF tag; errCount += 1)
      tag = "U_bot" + (n as string) + "_" + (a as string)
      try (ringCase outF tag botN:n rot:a) catch (fail outF tag; errCount += 1)
    )

  -- 3. Twist с отрицательными и большими значениями
  for t in #(#(-1,0), #(-2,0), #(0,-1), #(5,0), #(2,-1)) do
  (
    local tag = "W_" + (t[1] as string) + "_" + (t[2] as string)
    try (ringCase outF tag tw1:t[1] tw2:t[2] segs:2) catch (fail outF tag; errCount += 1)
  )

  -- 4. Smooth Threshold (стороны восьмиугольника под 45 градусов)
  for s in #(0.0, 44.0, 45.0, 46.0, 90.0, 180.0) do
  (
    local tag = "S_" + (s as string)
    try (ringCase outF tag botN:8 topN:8 segs:2 thr:s) catch (fail outF tag; errCount += 1)
    tag = "S4_" + (s as string)
    try (ringCase outF tag segs:2 thr:(s + 45.0)) catch (fail outF tag; errCount += 1)
  )

  -- 5. Reverse Triangulation
  for rv in #(false, true) do
    for a in #(0.0, 30.0, -30.0) do
    (
      local tag = "R_" + (rv as string) + "_" + (a as string)
      try (ringCase outF tag rot:a segs:2 rev:rv tris:true) catch (fail outF tag; errCount += 1)
    )

  -- 6. Material ID
  for m in #(#(7,9), #(9,2), #(2,2), #(1,12)) do
  (
    local tag = "M_border_" + (m[1] as string) + "_" + (m[2] as string)
    try (ringCase outF tag border:true segs:2 botMat:m[1] topMat:m[2]) catch (fail outF tag; errCount += 1)
    tag = "M_borderTF_" + (m[1] as string) + "_" + (m[2] as string)
    try (ringCase outF tag border:true topFirst:true botMat:m[1] topMat:m[2]) catch (fail outF tag; errCount += 1)
  )
  try (boxesCase outF "M_boxes" 11 21 false) catch (fail outF "M_boxes"; errCount += 1)
  try (boxesCase outF "M_boxes_highFirst" 11 21 true) catch (fail outF "M_boxes_highFirst"; errCount += 1)
  try (tunnelCase outF "M_tunnel1" 1) catch (fail outF "M_tunnel1"; errCount += 1)
  try (tunnelCase outF "M_tunnel3" 3) catch (fail outF "M_tunnel3"; errCount += 1)

  -- 7. четыре полигона
  try (pairsCase outF "P_near" #(1,2,3,4) 10.0 0.0) catch (fail outF "P_near"; errCount += 1)
  try (pairsCase outF "P_order" #(1,3,2,4) 10.0 0.0) catch (fail outF "P_order"; errCount += 1)
  try (pairsCase outF "P_reverse" #(4,2,3,1) 10.0 0.0) catch (fail outF "P_reverse"; errCount += 1)
  try (pairsCase outF "P_shift" #(1,2,3,4) 10.0 8.0) catch (fail outF "P_shift"; errCount += 1)

  -- 8. Bridge Edge: разное число рёбер
  for c in #(#(4,4), #(4,2), #(2,4), #(3,1), #(1,3), #(5,3)) do
  (
    local tag = "E_" + (c[1] as string) + "_" + (c[2] as string)
    try (stripCase outF tag c[1] c[2] 0.0) catch (fail outF tag; errCount += 1)
  )
  try (stripCase outF "E_4_4_shift" 4 4 3.0) catch (fail outF "E_4_4_shift"; errCount += 1)

  -- 9. Bridge Edge по рёбрам одной дыры (Bridge Adjacent)
  for k in #(#all, #opposite, #corner, #cornerOne) do
    for a in #(0.0, 45.0, 89.0, 91.0, 180.0) do
    (
      local tag = "H_" + (k as string) + "_" + (a as string)
      try (holeCase outF tag k a 1) catch (fail outF tag; errCount += 1)
    )

  format "END errors=%\n" errCount to:outF
  close outF
  messageBox ("Тест 25 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test25.txt") title:"Test 25"
)
