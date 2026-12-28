-- test30.ms : Flip (нормали полигонов)
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test30.txt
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

  fn dumpNormals o outS =
  (
    local dead = #{}
    try (dead = polyop.getDeadFaces o) catch ()
    for f = 1 to (polyop.getNumFaces o) where not dead[f] do
      try (format "n % %\n" f (pstr (polyop.getFaceNormal o f)) to:outS) catch (format "n % ?\n" f to:outS)
  )

  fn newScene kind =
  (
    local o
    if kind == #box then
      o = convertToPoly (box length:2 width:2 height:2 mapcoords:true pos:[0,0,0])
    else
      o = convertToPoly (plane length:4 width:4 lengthsegs:4 widthsegs:4 mapcoords:true pos:[0,0,0])
    if kind == #two do
    (
      local b = convertToPoly (box length:1 width:1 height:1 mapcoords:true pos:[5,0,0])
      polyop.attach o b
    )
    for f = 1 to (polyop.getNumFaces o) do polyop.setFaceMatID o #{f} f
    o
  )

  -- method: #op = polyop.flipNormals, #btnFace / #btnElem = кнопки интерфейса
  fn flipCase outS tag o sel method existing &errs =
  (
    max modify mode
    select o
    subobjectLevel = if method == #btnElem then 5 else 4
    local fs = if sel == #all then #{1..(polyop.getNumFaces o)} else sel as bitarray
    polyop.setFaceSelection o fs
    dumpPolyObj o outS (tag + " before")
    dumpNormals o outS
    try
    (
      case method of
      (
        #op: polyop.flipNormals o fs
        #btnFace: o.EditablePoly.ButtonOp #FlipFace
        #btnElem: o.EditablePoly.ButtonOp #FlipElement
      )
      update o
      format "selF %\n" (polyop.getFaceSelection o) to:outS
      dumpPolyObj o outS (tag + " after")
      dumpNormals o outS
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
  outF = createFile "C:\\MaxDumps\\test30.txt"
  format "TEST30\n" to:outF

  local cases = #(
    #("Box_all", #box, #all),
    #("Box_one", #box, #(2)),
    #("Plane_one", #plane, #(6)),
    #("Plane_two", #plane, #(6,7)),
    #("Plane_all", #plane, #all),
    #("Two_elem", #two, #(17,18,19,20,21,22)),
    #("Two_one", #two, #(18)))

  for c in cases do
    for m in #(#op, #btnFace, #btnElem) do
    (
      local existing = objects as array
      local tag = c[1] + "#" + (m as string)
      try (flipCase outF tag (newScene c[2]) c[3] m existing &errCount)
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
  messageBox ("Тест 30 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test30.txt") title:"Test 30"
)
