-- test55b.ms : дамп после ручного перемещения. Результат: C:\MaxDumps\test55.txt
-- Удаляет только объекты T55_*, созданные test55.ms.
(
  fn num v = formattedPrint v format:".6f"
  makeDir @"C:\MaxDumps" all:true
  local outF = createFile @"C:\MaxDumps\test55.txt"
  local errCount = 0
  try (subobjectLevel = 0) catch ()
  for nm in #("T55_plane_uv", "T55_box_uv", "T55_box_normal") do
  (
    local o = getNodeByName nm
    if o == undefined then
    (
      errCount += 1
      format "ОШИБКА: нет объекта %\n" nm
    )
    else
    (
      format "obj % preserveUV=% constraint=% pos=%,%,%\n" nm o.preserveUVs o.constrainType (num o.pos.x) (num o.pos.y) (num o.pos.z) to:outF
      for i = 1 to (polyop.getNumVerts o) do
      (
        local v = polyop.getVert o i
        format "v % % % %\n" i (num v.x) (num v.y) (num v.z) to:outF
      )
      for f = 1 to (polyop.getNumFaces o) do
      (
        format "f % :" f to:outF
        for v in (polyop.getFaceVerts o f) do format " %" v to:outF
        format " uv" to:outF
        for t in (polyop.getMapFace o 1 f) do
        (
          local q = polyop.getMapVert o 1 t
          format " %:%,%" t (num q.x) (num q.y) to:outF
        )
        format "\n" to:outF
      )
      delete o
    )
  )
  format "END errors=%\n" errCount to:outF
  close outF
  format "test55b: готово, ошибок: %\n" errCount
)
