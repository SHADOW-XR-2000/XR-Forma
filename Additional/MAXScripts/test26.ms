-- test26.ms : Bridge Adjacent и Material ID
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test26.txt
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
    format "=== % V=% F=%\n" tag nv nf to:outS
    for i = 1 to nv do format "v % %\n" i (pstr (polyop.getVert o i)) to:outS
    for f = 1 to nf where not dead[f] do
    (
      local vs = undefined, mid = "?"
      try (vs = polyop.getFaceVerts o f) catch ()
      try (mid = polyop.getFaceMatID o f) catch ()
      format "f % mat=% verts=%\n" f mid vs to:outS
    )
  )

  fn activate o lvl =
  (
    max modify mode
    select o
    subobjectLevel = lvl
  )

  fn report outS o existing step =
  (
    local made = for n in (objects as array) where (findItem existing n) == 0 collect n
    format "state % valid=% level=% made=%\n" step (isValidNode o) (try (subobjectLevel) catch ("?")) made.count to:outS
    for n in made do
    (
      format "node % class=% selected=%\n" n.name (classOf n) n.isSelected to:outS
      try (dumpPolyObj n outS (step + " node")) catch (format "dump failed: %\n" (getCurrentException()) to:outS)
    )
  )

  fn removeMade existing =
  (
    try (subobjectLevel = 0) catch ()
    local made = for n in (objects as array) where (findItem existing n) == 0 collect n
    delete made
  )

  fn holeCase outS tag kind adj =
  (
    local existing = objects as array
    local o = convertToPoly (plane length:5 width:5 lengthsegs:5 widthsegs:5 pos:[0,0,0])
    local del = #{}
    for f = 1 to (polyop.getNumFaces o) do
    (
      local c = polyop.getFaceCenter o f
      if (abs c.x) < 1.2 and (abs c.y) < 1.2 do del[f] = true
    )
    polyop.deleteFaces o del delIsoVerts:true
    local es = #{}
    for e = 1 to (polyop.getNumEdges o) do
    (
      local ev = polyop.getEdgeVerts o e
      local m = ((polyop.getVert o ev[1]) + (polyop.getVert o ev[2])) / 2.0
      local hit = false
      if kind == #two do hit = (((abs (m.x - 1.5)) < 0.01 and (abs (m.y - 1.0)) < 0.01) or ((abs (m.y - 1.5)) < 0.01 and (abs (m.x - 1.0)) < 0.01))
      if kind == #all do hit = (abs m.x) < 1.6 and (abs m.y) < 1.6 and ((abs ((abs m.x) - 1.5)) < 0.01 or (abs ((abs m.y) - 1.5)) < 0.01)
      if hit do es[e] = true
    )
    activate o 2
    o.EditablePoly.SetSelection #Edge es
    format "CASE % sel=%\n" tag es to:outS
    try (o.bridgeSelected = 1) catch ()
    o.bridgeSegments = 1
    o.bridgeTaper = 0.0
    o.bridgeBias = 0.0
    o.bridgeAdjacentAngle = adj
    try (o.EditablePoly.ButtonOp #BridgeEdge) catch (format "bridge error: %\n" (getCurrentException()) to:outS)
    report outS o existing "after"
    removeMade existing
  )

  -- туннель в коробке: ID крышек и окружения
  fn tunnelCase outS tag around topId botId =
  (
    local existing = objects as array
    local o = convertToPoly (box length:6 width:6 height:4 lengthsegs:3 widthsegs:3 heightsegs:1 pos:[0,0,0])
    local sel = #{}
    for f = 1 to (polyop.getNumFaces o) do
    (
      local c = polyop.getFaceCenter o f
      polyop.setFaceMatID o #{f} around
      if (abs c.x) < 0.1 and (abs c.y) < 0.1 do
      (
        sel[f] = true
        polyop.setFaceMatID o #{f} (if c.z > 2 then topId else botId)
      )
    )
    format "CASE % around=% top=% bottom=% sel=%\n" tag around topId botId sel to:outS
    dumpPolyObj o outS (tag + " before")
    activate o 4
    o.EditablePoly.SetSelection #Face sel
    try (o.bridgeSelected = 1) catch ()
    o.bridgeSegments = 1
    o.bridgeTaper = 0.0
    o.bridgeBias = 0.0
    o.EditablePoly.ButtonOp #BridgePolygon
    dumpPolyObj o outS (tag + " after")
    removeMade existing
  )

  -- две открытые коробки, стенки со своими ID
  fn openBox o z0 z1 ids =
  (
    local c = #([-2,-2,0],[2,-2,0],[2,2,0],[-2,2,0])
    local lo = for p in c collect (polyop.createVert o (p + [0,0,z0]))
    local hi = for p in c collect (polyop.createVert o (p + [0,0,z1]))
    for i = 1 to 4 do
    (
      local j = (mod i 4) + 1
      local f = polyop.createPolygon o #(lo[i], lo[j], hi[j], hi[i])
      polyop.setFaceMatID o #{f} ids[i]
    )
  )

  fn boxesCase outS tag firstZ firstIds secondZ secondIds =
  (
    local existing = objects as array
    local o = convertToPoly (plane length:1 width:1 lengthsegs:1 widthsegs:1 pos:[0,0,0])
    polyop.deleteFaces o #all delIsoVerts:true
    openBox o firstZ[1] firstZ[2] firstIds
    openBox o secondZ[1] secondZ[2] secondIds
    local es = #{}
    for e = 1 to (polyop.getNumEdges o) do
    (
      local ev = polyop.getEdgeVerts o e
      local za = (polyop.getVert o ev[1]).z
      local zb = (polyop.getVert o ev[2]).z
      if (abs (za - zb)) < 0.01 and ((abs za) < 0.01 or (abs (za - 6)) < 0.01) do es[e] = true
    )
    format "CASE % first=% % second=% % sel=%\n" tag firstZ firstIds secondZ secondIds es to:outS
    dumpPolyObj o outS (tag + " before")
    activate o 3
    o.EditablePoly.SetSelection #Edge es
    try (o.bridgeSelected = 1) catch ()
    o.bridgeSegments = 1
    o.bridgeTaper = 0.0
    o.bridgeBias = 0.0
    o.EditablePoly.ButtonOp #BridgeBorder
    dumpPolyObj o outS (tag + " after")
    removeMade existing
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test26.txt"
  format "TEST26\n" to:outF

  fn fail outS tag =
  (
    format "!!! ERROR % : %\n" tag (getCurrentException()) to:outS
    format "ОШИБКА в %: %\n" tag (getCurrentException())
  )

  for k in #(#two, #all) do
    for a in #(0.0, 45.0, 89.0, 91.0) do
    (
      local tag = "H_" + (k as string) + "_" + (a as string)
      try (holeCase outF tag k a) catch (fail outF tag; errCount += 1)
    )

  for c in #(#(7,3,3), #(7,3,5), #(7,5,3), #(3,7,7), #(1,4,4), #(7,7,3)) do
  (
    local tag = "N_" + (c[1] as string) + "_" + (c[2] as string) + "_" + (c[3] as string)
    try (tunnelCase outF tag c[1] c[2] c[3]) catch (fail outF tag; errCount += 1)
  )

  try (boxesCase outF "B_low_first" #(-2,0) #(11,11,11,11) #(6,8) #(21,21,21,21)) catch (fail outF "B1"; errCount += 1)
  try (boxesCase outF "B_high_first" #(6,8) #(21,21,21,21) #(-2,0) #(11,11,11,11)) catch (fail outF "B2"; errCount += 1)
  try (boxesCase outF "B_low_mixed" #(-2,0) #(14,13,12,11) #(6,8) #(5,5,5,5)) catch (fail outF "B3"; errCount += 1)
  try (boxesCase outF "B_high_mixed" #(-2,0) #(5,5,5,5) #(6,8) #(24,23,22,21)) catch (fail outF "B4"; errCount += 1)

  format "END errors=%\n" errCount to:outF
  close outF
  messageBox ("Тест 26 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test26.txt") title:"Test 26"
)
