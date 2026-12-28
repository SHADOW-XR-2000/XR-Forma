-- test22.ms: Тест 22 (дополнение к Тесту 21: Shrink для разных уровней, Loop/Ring через полюс и треугольники).
-- Нужны загруженные: dump_poly.ms, helpers2.ms, helpers5.ms. Запускать ЦЕЛИКОМ одним Run Script.

fn runOp o nm lbl = (
	local ok = false
	try ( o.EditablePoly.ButtonOp nm ; ok = true ; format "[%] % выполнено\n" lbl nm )
	catch ( format "[%] ОШИБКА %: %\n" lbl nm (getCurrentException()) )
	ok
)
fn selV o bits = ( max modify mode ; select o ; subObjectLevel = 1 ; o.EditablePoly.SetSelection #Vertex bits )
fn selE o bits = ( max modify mode ; select o ; subObjectLevel = 2 ; o.EditablePoly.SetSelection #Edge bits )
fn selF o bits = ( max modify mode ; select o ; subObjectLevel = 4 ; o.EditablePoly.SetSelection #Face bits )
fn edgeBy o a b = ( (polyop.getEdgesUsingVert o #{a}) * (polyop.getEdgesUsingVert o #{b}) )
fn allBits n = ( local b = #{} ; for i = 1 to n do b[i] = true ; b )
fn doTest o lbl lvl nm = ( runOp o nm lbl ; subObjectLevel = lvl ; dumpSel o lbl )

-- ===== Сетка 4x4 =====
delete $*
g = buildGrid()

-- SV4: все вершины, кроме центральной 13
selV g ((allBits 25) - #{13})
doTest g "SV4" 1 #ShrinkSelection
-- SF4: все полигоны, кроме угловых 16
selF g (allBits 15)
doTest g "SF4" 4 #ShrinkSelection
-- SE2: все рёбра, кроме 12-13
selE g ((allBits (polyop.getNumEdges g)) - (edgeBy g 12 13))
doTest g "SE2" 2 #ShrinkSelection

-- ===== Полюс: Tessellate (Face) полигона 6 даёт у его угловых вершин валентность 5 =====
delete $*
g2 = buildGrid()
selF g2 #{6}
try ( g2.tessellateBy = 1 ; format "tessellateBy = %\n" g2.tessellateBy ) catch ( format "tessellateBy: ОШИБКА %\n" (getCurrentException()) )
runOp g2 #Tessellate "TES"
dumpPoly g2 "T22_tess"
selE g2 (edgeBy g2 6 7)
doTest g2 "LP4" 2 #SelectEdgeLoop
selE g2 (edgeBy g2 7 8)
doTest g2 "RG3" 2 #SelectEdgeRing
selE g2 (edgeBy g2 7 8)
doTest g2 "LP5" 2 #SelectEdgeLoop
format "\n=== Тест 22 завершён. Отправьте sel_dump_SV4/SF4/SE2/LP4/RG3/LP5 и poly_dump_T22_tess и вывод Listener ===\n"
