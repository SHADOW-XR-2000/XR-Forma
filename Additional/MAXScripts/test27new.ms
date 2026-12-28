-- test27.ms : Break (Edit Vertices)
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test27.txt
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
    format "=== % V=% F=% E=% deadV=% selV=%\n" tag nv nf (polyop.getNumEdges o) deadV (polyop.getVertSelection o) to:outS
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

  fn removeMade existing =
  (
    try (subobjectLevel = 0) catch ()
    local made = for n in (objects as array) where (findItem existing n) == 0 collect n
    delete made
  )

  fn breakCase outS tag o verts existing =
  (
    for f = 1 to (polyop.getNumFaces o) do polyop.setFaceMatID o #{f} f
    max modify mode
    select o
    subobjectLevel = 1
    local vsel = if verts == #all then #{1..(polyop.getNumVerts o)} else (verts as bitarray)
    o.EditablePoly.SetSelection #Vertex vsel
    dumpPolyObj o outS (tag + " before")
    polyop.breakVerts o vsel
    if isValidNode o then dumpPolyObj o outS (tag + " after")
    else format "!!! % : object deleted\n" tag to:outS
    removeMade existing
  )

  fn newPlane =
  (
    convertToPoly (plane length:4 width:4 lengthsegs:4 widthsegs:4 mapcoords:true pos:[0,0,0])
  )

  fn emptyPoly =
  (
    local o = convertToPoly (plane length:1 width:1 lengthsegs:1 widthsegs:1 pos:[0,0,0])
    polyop.deleteFaces o #all delIsoVerts:true
    o
  )

  fn bowTie =
  (
    local o = emptyPoly()
    local ids = for p in #([0,0,0],[-2,-1,0],[-2,1,0],[2,1,0],[2,-1,0]) collect (polyop.createVert o p)
    polyop.createPolygon o #(ids[1], ids[3], ids[2])
    polyop.createPolygon o #(ids[1], ids[5], ids[4])
    o
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test27.txt"
  format "TEST27\n" to:outF

  fn fail outS tag =
  (
    format "!!! ERROR % : %\n" tag (getCurrentException()) to:outS
    format "ОШИБКА в %: %\n" tag (getCurrentException())
    try (subobjectLevel = 0) catch ()
  )

  local cases = #(
    #("P_inner", #(13)), #("P_edge", #(3)), #("P_corner", #(1)),
    #("P_two_adjacent", #(13,14)), #("P_two_diagonal", #(7,13)), #("P_far", #(7,19)),
    #("P_row", #(11,12,13,14,15)), #("P_quad", #(7,8,12,13)), #("P_all", #all))
  for c in cases do
  (
    local existing = objects as array
    try (breakCase outF c[1] (newPlane()) c[2] existing) catch (fail outF c[1]; errCount += 1; removeMade existing)
  )

  local existing = objects as array
  try (breakCase outF "Box_corner" (convertToPoly (box length:2 width:2 height:2 mapcoords:true pos:[0,0,0])) #(1) existing) catch (fail outF "Box_corner"; errCount += 1; removeMade existing)
  existing = objects as array
  try (breakCase outF "Box_all" (convertToPoly (box length:2 width:2 height:2 mapcoords:true pos:[0,0,0])) #all existing) catch (fail outF "Box_all"; errCount += 1; removeMade existing)
  existing = objects as array
  try (breakCase outF "Sphere_pole" (convertToPoly (sphere radius:3 segments:8 mapcoords:true pos:[0,0,0])) #(1) existing) catch (fail outF "Sphere_pole"; errCount += 1; removeMade existing)
  existing = objects as array
  try (breakCase outF "Bowtie" (bowTie()) #(1) existing) catch (fail outF "Bowtie"; errCount += 1; removeMade existing)

  format "END errors=%\n" errCount to:outF
  close outF
  messageBox ("Тест 27 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test27.txt") title:"Test 27"
)
