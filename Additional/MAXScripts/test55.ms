-- test55.ms : подготовка сцены для ручного замера Preserve UVs и Constraint = Normal
-- Запуск: Scripting > Run Script, затем перетащить мышью по одной вершине у трёх объектов,
-- после этого запустить test55b.ms.
(
  fn findVert o pt =
  (
    local res = 0
    for i = 1 to (polyop.getNumVerts o) while res == 0 do
      if distance (polyop.getVert o i) (pt + o.pos) < 0.01 do res = i
    res
  )

  fn skewBox nm x =
  (
    local o = convertToPoly (box length:20 width:20 height:20 lengthsegs:2 widthsegs:2 heightsegs:2 mapcoords:true pos:[x,0,0])
    o.name = nm
    local a = findVert o [0,0,20]
    polyop.moveVert o #{a} [2,1,6]
    update o
    o
  )

  local p = convertToPoly (plane length:20 width:20 lengthsegs:2 widthsegs:2 mapcoords:true pos:[0,0,0])
  p.name = "T55_plane_uv"
  p.preserveUVs = true
  local b = skewBox "T55_box_uv" 40
  b.preserveUVs = true
  local c = skewBox "T55_box_normal" 80
  c.constrainType = 3
  max tool zoomextents all
  format "test55: сцена готова.\n"
)
