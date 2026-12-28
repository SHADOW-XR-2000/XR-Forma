-- helpers4.ms: Тест 13 (Retriangulate). Загружать после dump_poly.ms.

-- Создаёт один многоугольник из точек pts (по порядку обхода, против часовой стрелки при виде сверху)
fn buildPoly pts = (
  local o = plane length:1 width:1 lengthsegs:1 widthsegs:1
  convertToPoly o
  polyop.deleteFaces o #{1} delIsoVerts:true
  local ids = for p in pts collect (polyop.createVert o p)
  polyop.createPolygon o ids
  select o
  format "вершин: %, полигонов: %  (ожидается %, 1)\n" (polyop.getNumVerts o) (polyop.getNumFaces o) pts.count
  o
)

-- Записывает треугольники, на которые Max разбивает объект, в файл tris_dump_<label>.txt (папка dumpDir, по умолчанию C:\MaxDumps)
fn dumpTris o label = (
  local m = snapshotAsMesh o
  if dumpDir == undefined do dumpDir = "C:\\MaxDumps"
  makeDir dumpDir all:true
  local fn_ = dumpDir + "\\tris_dump_" + label + ".txt"
  local f = createFile fn_
  format "label=%\n" label to:f
  format "VERTS %\n" m.numverts to:f
  for i = 1 to m.numverts do (
    local p = getVert m i
    format "%\t[%,%,%]\n" i p.x p.y p.z to:f
  )
  format "TRIS %\n" m.numfaces to:f
  for i = 1 to m.numfaces do (
    local fc = getFace m i
    format "%\t#(%, %, %)\n" i (fc.x as integer) (fc.y as integer) (fc.z as integer) to:f
  )
  close f
  format "записано: %\n" fn_
)
print "helpers4.ms загружен: buildPoly, dumpTris"
