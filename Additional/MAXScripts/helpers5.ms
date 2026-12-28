-- helpers5.ms: Тест 14 (By Angle и преобразование уровней выделения).
-- Загружать после dump_poly.ms и helpers2.ms (нужны dumpDir, buildGrid, selNear, selEdgesNear, selFacesNear)
-- и helpers3.ms (tagFaces).

-- Полоса из квадратов 1x1, сложенная по рёбрам вдоль оси Y.
-- angles = #(a1, a2, ...): угол излома (в градусах) на общем ребре соседних квадратов; квадратов angles.count + 1.
-- Квадрат i занимает x от i-1 вдоль развёртки; нормали повёрнуты на накопленный угол вокруг оси Y.
fn buildFold angles = (
  local vs = #(), fs = #()
  local px = 0.0, pz = 0.0, a = 0.0
  append vs [px, 0, pz]
  append vs [px, 1, pz]
  for i = 1 to (angles.count + 1) do (
    px += cos a
    pz += -(sin a)
    append vs [px, 0, pz]
    append vs [px, 1, pz]
    local b = (i - 1) * 2
    -- вершины: A_i = b+1, B_i = b+2, A_{i+1} = b+3, B_{i+1} = b+4
    append fs [b + 1, b + 3, b + 4]
    append fs [b + 1, b + 4, b + 2]
    if i <= angles.count then a += angles[i]
  )
  local o = mesh vertices:vs faces:fs
  for i = 1 to (angles.count + 1) do (
    setEdgeVis o (2 * i - 1) 3 false
    setEdgeVis o (2 * i) 1 false
  )
  convertToPoly o
  select o
  format "вершин: %, полигонов: %  (ожидается %, %)\n" (polyop.getNumVerts o) (polyop.getNumFaces o) (2 * (angles.count + 2)) (angles.count + 1)
  o
)

-- Записывает текущее выделение вершин, рёбер и полигонов в файл sel_dump_<label>.txt (папка dumpDir)
fn dumpSel o label = (
  if dumpDir == undefined do dumpDir = "C:\\MaxDumps"
  makeDir dumpDir all:true
  local path = dumpDir + "\\sel_dump_" + label + ".txt"
  local f = createFile path
  format "label=%\nlevel=%\n" label subObjectLevel to:f
  local vs = polyop.getVertSelection o
  format "VSEL %\n" vs.numberSet to:f
  for v in vs do format "%\t%\n" v (polyop.getVert o v) to:f
  local es = polyop.getEdgeSelection o
  format "ESEL %\n" es.numberSet to:f
  for e in es do (
    local ev = polyop.getEdgeVerts o e
    format "%\t#(%, %)\n" e ev[1] ev[2] to:f
  )
  local fsel = polyop.getFaceSelection o
  format "FSEL %\n" fsel.numberSet to:f
  for p in fsel do format "%\n" p to:f
  close f
  format "записано: %\n" path
)
print "helpers5.ms загружен: buildFold, dumpSel"
