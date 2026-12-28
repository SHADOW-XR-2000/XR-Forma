-- helpers3.ms: Тест 12 (Remove / Clean Remove). Загружать после helpers2.ms.
-- Присваивает каждому полигону свой Material ID и свою группу сглаживания (по номеру полигона).
fn tagFaces o = (
  for f = 1 to (polyop.getNumFaces o) do (
    polyop.setFaceMatID o f f
    polyop.setFaceSmoothGroup o f (bit.shift 1 (f - 1))
  )
  format "размечено полигонов: %\n" (polyop.getNumFaces o)
)
print "helpers3.ms загружен: доступна tagFaces"
