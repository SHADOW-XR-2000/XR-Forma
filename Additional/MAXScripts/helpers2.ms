-- helpers2.ms: функции для Теста 10в (Weld) и Теста 11 (Collapse).
-- Загружать после dump_poly.ms: Scripting -> Run Script.

-- Треугольники с первой вершиной в заданных точках: pts = #([x,y,z], ...)
-- Вершины треугольника i: p, p+[0,10,0], p+[10,10,0]; ID и SG = номер треугольника
fn buildPts pts = (
  local vs = #(), fs = #()
  for i = 1 to pts.count do (
    local p = pts[i]
    local b = (i - 1) * 3
    append vs p
    append vs (p + [0, 10, 0])
    append vs (p + [10, 10, 0])
    append fs [b + 1, b + 2, b + 3]
  )
  local o = mesh vertices:vs faces:fs
  convertToPoly o
  for i = 1 to pts.count do (
    polyop.setFaceMatID o i i
    polyop.setFaceSmoothGroup o i (bit.shift 1 (i - 1))
  )
  select o
  o
)

-- Сетка 4x4 сегмента, размер 4x4, вершины в целых координатах от -2 до 2
fn buildGrid = (
  local o = plane length:4 width:4 lengthsegs:4 widthsegs:4
  convertToPoly o
  select o
  o
)

fn nearestVert o p = (
  local best = 0, bd = 1e30
  for v = 1 to (polyop.getNumVerts o) do (
    local d = distance (polyop.getVert o v) p
    if d < bd then ( bd = d; best = v )
  )
  best
)

-- Выделить вершины, ближайшие к точкам pts
fn selNear o pts = (
  max modify mode
  select o
  subObjectLevel = 1
  local bs = #{}
  for p in pts do bs[nearestVert o p] = true
  o.EditablePoly.SetSelection #Vertex bs
  format "выделено вершин: %\n" bs.numberSet
)

-- Выделить рёбра между парами точек: pairs = #(#(p1,p2), #(p2,p3), ...)
fn selEdgesNear o pairs = (
  max modify mode
  select o
  subObjectLevel = 2
  local es = #{}
  for pr in pairs do (
    local a = nearestVert o pr[1]
    local b = nearestVert o pr[2]
    es = es + ((polyop.getEdgesUsingVert o a) * (polyop.getEdgesUsingVert o b))
  )
  o.EditablePoly.SetSelection #Edge es
  format "выделено рёбер: %\n" es.numberSet
)

-- Выделить полигоны, центры которых ближе всего к точкам pts
fn selFacesNear o pts = (
  max modify mode
  select o
  subObjectLevel = 4
  local fsel = #{}
  for p in pts do (
    local best = 0, bd = 1e30
    for f = 1 to (polyop.getNumFaces o) do (
      local d = distance (polyop.getFaceCenter o f) p
      if d < bd then ( bd = d; best = f )
    )
    fsel[best] = true
  )
  o.EditablePoly.SetSelection #Face fsel
  format "выделено полигонов: %\n" fsel.numberSet
)
print "helpers2.ms загружен: buildPts, buildGrid, selNear, selEdgesNear, selFacesNear"
