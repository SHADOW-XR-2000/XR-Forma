-- test24.ms : Bridge (встречные нормали, MatID, Bias+Taper), NURMS Smoothness, Relax Hold Outer Points
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test24.txt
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
    )
  )

  fn emptyPoly =
  (
    local o = convertToPoly (plane length:1 width:1 lengthsegs:1 widthsegs:1 pos:[0,0,0])
    polyop.deleteFaces o #all delIsoVerts:true
    o
  )

  fn addFace o pts =
  (
    local ids = for p in pts collect (polyop.createVert o p)
    polyop.createPolygon o ids
  )

  fn mkRing n r z rot ofs flip shift =
  (
    local pts = for i = 0 to (n-1) collect
    (
      local a = 225.0 + rot + i * 360.0 / n
      [r * (cos a), r * (sin a), z] + ofs
    )
    if flip do pts = for i = n to 1 by -1 collect pts[i]
    for k = 1 to shift do (local first = pts[1]; deleteItem pts 1; append pts first)
    pts
  )

  fn activate o lvl =
  (
    max modify mode
    select o
    subobjectLevel = lvl
  )

  -- Bridge --------------------------------------------------------------
  fn bridgeCase outS tag topN:4 rot:0.0 ofs:[0,0,0] shift:0 segs:1 taper:0.0 bias:0.0 height:6.0 botMat:3 topMat:5 topFirst:false border:false =
  (
    local o = emptyPoly()
    local r = 2.0 * sqrt 2.0
    local bot = mkRing 4 r 0.0 0.0 [0,0,0] false 0
    local top = mkRing topN r height rot ofs true shift
    local fb, ft
    if topFirst then (ft = addFace o top; fb = addFace o bot)
    else (fb = addFace o bot; ft = addFace o top)
    polyop.setFaceMatID o #{fb} botMat
    polyop.setFaceMatID o #{ft} topMat
    try (polyop.setFaceSmoothGroup o #{fb} 1; polyop.setFaceSmoothGroup o #{ft} 2) catch ()
    dumpPolyObj o outS (tag + " before")
    activate o (if border then 3 else 4)
    if border then o.EditablePoly.SetSelection #Edge #{1..(polyop.getNumEdges o)}
    else o.EditablePoly.SetSelection #Face #{1..2}
    try (o.bridgeSelected = 1) catch ()
    o.bridgeSegments = segs
    o.bridgeTaper = taper
    o.bridgeBias = bias
    o.bridgeTwist1 = 0
    o.bridgeTwist2 = 0
    if border then o.EditablePoly.ButtonOp #BridgeBorder
    else o.EditablePoly.ButtonOp #BridgePolygon
    format "params topN=% rot=% ofs=% shift=% segs=% taper=% bias=% h=% botMat=% topMat=% topFirst=% border=%\n" topN rot ofs shift segs taper bias height botMat topMat topFirst border to:outS
    dumpPolyObj o outS (tag + " after")
    subobjectLevel = 0
    delete o
  )

  -- Relax ---------------------------------------------------------------
  fn noisyGrid variant =
  (
    local o = convertToPoly (plane length:6 width:6 lengthsegs:6 widthsegs:6 pos:[0,0,0])
    seed 2400
    for i = 1 to (polyop.getNumVerts o) do
    (
      local p = polyop.getVert o i
      p += [random -0.3 0.3, random -0.3 0.3, random -1.5 1.5]
      if variant == 2 do p += [20, 7, 3]
      if variant == 3 and i == 49 do p += [15, 15, 8]
      polyop.setVert o i p
    )
    o
  )

  fn noisySphere =
  (
    local o = convertToPoly (geosphere radius:5 segments:3 pos:[0,0,0])
    seed 2401
    for i = 1 to (polyop.getNumVerts o) do
    (
      local p = polyop.getVert o i
      p *= random 0.7 1.3
      p.x *= 2.0
      polyop.setVert o i (p + [3, 0, 0])
    )
    o
  )

  fn relaxCase outS tag o outer bound iters =
  (
    dumpPolyObj o outS (tag + " before")
    activate o 1
    o.EditablePoly.SetSelection #Vertex #{1..(polyop.getNumVerts o)}
    o.relaxAmount = 1.0
    o.relaxIterations = iters
    o.relaxHoldBoundaryPoints = bound
    o.relaxHoldOuterPoints = outer
    o.EditablePoly.ButtonOp #Relax
    format "params outer=% bound=% iters=%\n" outer bound iters to:outS
    dumpPolyObj o outS (tag + " after")
    subobjectLevel = 0
    delete o
  )

  -- NURMS ---------------------------------------------------------------
  fn nurmsSweep outS tag o =
  (
    dumpPolyObj o outS (tag + " cage")
    o.surfSubdivide = true
    o.iterations = 1
    local vals = for i = 0 to 100 collect (i / 100.0)
    local lastKey = ""
    for s in vals do
    (
      o.surfaceSmoothness = s
      local m = snapshotAsMesh o
      local key = (m.numverts as string) + "/" + (m.numfaces as string)
      if key != lastKey then
      (
        format "--- % smooth=% V/T=%\n" tag (num s) key to:outS
        for i = 1 to m.numverts do format "mv % %\n" i (pstr (getVert m i)) to:outS
        for i = 1 to m.numfaces do format "mt % %\n" i (getFace m i) to:outS
        lastKey = key
      )
      delete m
    )
    delete o
  )

  fn bipyramid h =
  (
    local o = emptyPoly()
    local ids = for p in #([1,0,0],[0,1,0],[-1,0,0],[0,-1,0],[0,0,h],[0,0,-h]) collect (polyop.createVert o p)
    for i = 1 to 4 do
    (
      local j = (mod i 4) + 1
      polyop.createPolygon o #(ids[i], ids[j], ids[5])
      polyop.createPolygon o #(ids[j], ids[i], ids[6])
    )
    o
  )

  fn foldStrip ang =
  (
    local o = emptyPoly()
    local c = 2.0 * (cos ang), s = 2.0 * (sin ang)
    local ids = for p in #([-2,-1,0],[0,-1,0],[0,1,0],[-2,1,0],[c,-1,s],[c,1,s]) collect (polyop.createVert o p)
    polyop.createPolygon o #(ids[1], ids[2], ids[3], ids[4])
    polyop.createPolygon o #(ids[2], ids[5], ids[6], ids[3])
    o
  )

  -- Запуск --------------------------------------------------------------
  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test24.txt"
  format "TEST24 max=%\n" (maxVersion()) to:outF

  fn fail outS tag =
  (
    format "!!! ERROR % : %\n" tag (getCurrentException()) to:outS
    format "ОШИБКА в %: %\n" tag (getCurrentException())
    try (subobjectLevel = 0) catch ()
  )

  -- A. Bridge, встречные нормали
  try (bridgeCase outF "BN_default") catch (fail outF "BN_default"; errCount += 1)
  try (bridgeCase outF "BN_mat35" segs:4) catch (fail outF "BN_mat35"; errCount += 1)
  try (bridgeCase outF "BN_mat53" segs:4 botMat:5 topMat:3) catch (fail outF "BN_mat53"; errCount += 1)
  try (bridgeCase outF "BN_topFirst" segs:4 topFirst:true) catch (fail outF "BN_topFirst"; errCount += 1)
  for a in #(10.0, 40.0, 50.0, 100.0, 180.0) do
    try (bridgeCase outF ("BR_rot" + (a as string)) rot:a) catch (fail outF "BR_rot"; errCount += 1)
  for k in #(1, 2) do
    try (bridgeCase outF ("BR_shift" + (k as string)) shift:k) catch (fail outF "BR_shift"; errCount += 1)
  try (bridgeCase outF "BR_offset" ofs:[7,3,0] segs:3) catch (fail outF "BR_offset"; errCount += 1)
  for n in #(3, 5, 6, 8) do
    try (bridgeCase outF ("BU_top" + (n as string)) topN:n segs:2) catch (fail outF "BU_top"; errCount += 1)
  try (bridgeCase outF "BB_border" segs:3 border:true) catch (fail outF "BB_border"; errCount += 1)
  try (bridgeCase outF "BB_border_swap" segs:3 border:true botMat:5 topMat:3) catch (fail outF "BB_border_swap"; errCount += 1)

  -- B. Bias вместе с Taper
  for tp in #(50.0, -50.0, 2.0) do
    for bs in #(-99.0, -50.0, -25.0, 0.0, 25.0, 50.0, 99.0) do
    (
      local tag = "BT_t" + (tp as string) + "_b" + (bs as string)
      try (bridgeCase outF tag segs:10 taper:tp bias:bs height:10.0) catch (fail outF tag; errCount += 1)
    )

  -- C. Relax Hold Outer Points
  for v = 1 to 3 do
    for cfg in #(#(true,false,1), #(true,true,1), #(false,false,1), #(true,false,3)) do
    (
      local tag = "RG" + (v as string) + "_o" + (cfg[1] as string) + "_b" + (cfg[2] as string) + "_i" + (cfg[3] as string)
      try (relaxCase outF tag (noisyGrid v) cfg[1] cfg[2] cfg[3]) catch (fail outF tag; errCount += 1)
    )
  for cfg in #(#(true,1), #(false,1), #(true,3)) do
  (
    local tag = "RS_o" + (cfg[1] as string) + "_i" + (cfg[2] as string)
    try (relaxCase outF tag (noisySphere()) cfg[1] false cfg[2]) catch (fail outF tag; errCount += 1)
  )

  -- D. NURMS Smoothness
  try (nurmsSweep outF "NU_cube" (convertToPoly (box length:2 width:2 height:2 pos:[0,0,0]))) catch (fail outF "NU_cube"; errCount += 1)
  for h in #(0.1, 0.25, 0.5, 1.0, 2.0, 4.0) do
    try (nurmsSweep outF ("NU_bipyr" + (h as string)) (bipyramid h)) catch (fail outF "NU_bipyr"; errCount += 1)
  for ang in #(0.0, 5.0, 15.0, 30.0, 45.0, 60.0, 90.0, 120.0, 150.0) do
    try (nurmsSweep outF ("NU_fold" + (ang as string)) (foldStrip ang)) catch (fail outF "NU_fold"; errCount += 1)

  format "END errors=%\n" errCount to:outF
  close outF
  messageBox ("Тест 24 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test24.txt") title:"Test 24"
)
