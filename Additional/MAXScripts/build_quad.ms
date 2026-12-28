-- build_quad.ms: четырёхугольник w x h для теста Weld (Тест 10б). Загружать после dump_poly.ms и build_tris.ms
-- Вершины: 1 (0,0,0), 2 (w,0,0), 3 (w,h,0), 4 (0,h,0); один полигон (квад), ID=1, SG=1
fn buildQuad w h = (
  local o = mesh vertices:#([0,0,0],[w,0,0],[w,h,0],[0,h,0]) faces:#([1,2,3],[1,3,4])
  setEdgeVis o 1 3 false
  setEdgeVis o 2 1 false
  convertToPoly o
  polyop.setFaceMatID o 1 1
  polyop.setFaceSmoothGroup o 1 1
  select o
  format "вершин: %, полигонов: %  (ожидается 4 и 1)\n" (polyop.getNumVerts o) (polyop.getNumFaces o)
  o
)
print "build_quad.ms загружен: доступна buildQuad"
