-- build_tris.ms: вспомогательные функции для теста Weld (Тест 10)
fn buildTris xs = (
  local vs = #(), fs = #()
  for i = 1 to xs.count do (
    local x = xs[i]
    local b = (i - 1) * 3
    append vs [x, 0, 0]
    append vs [x, 10, 0]
    append vs [x + 10, 10, 0]
    append fs [b + 1, b + 2, b + 3]
  )
  local o = mesh vertices:vs faces:fs
  convertToPoly o
  for i = 1 to xs.count do (
    polyop.setFaceMatID o i i
    polyop.setFaceSmoothGroup o i (bit.shift 1 (i - 1))
  )
  select o
  o
)
fn selVerts o ids = (
  max modify mode
  select o
  subObjectLevel = 1
  o.EditablePoly.SetSelection #Vertex (ids as bitarray)
)
print "build_tris.ms загружен: доступны buildTris и selVerts"
