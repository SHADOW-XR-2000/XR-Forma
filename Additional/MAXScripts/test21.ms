-- test21.ms: Тест 21 (Grow, Shrink, Loop, Ring). Запускать ЦЕЛИКОМ одним Run Script.
-- Нужны загруженные: dump_poly.ms, helpers2.ms (buildGrid, nearestVert), helpers5.ms (dumpSel).
-- Результат: файлы sel_dump_<метка>.txt в папке dumpDir (C:\MaxDumps).

fn runOp o nm lbl = (
	-- nm - значение типа name, например #GrowSelection. Без execute и глобальных переменных.
	local ok = false
	try ( o.EditablePoly.ButtonOp nm ; ok = true ; format "[%] % выполнено\n" lbl nm )
	catch ( format "[%] ОШИБКА %: %\n" lbl nm (getCurrentException()) )
	ok
)

fn selV o bits = ( max modify mode ; select o ; subObjectLevel = 1 ; o.EditablePoly.SetSelection #Vertex bits )
fn selE o bits = ( max modify mode ; select o ; subObjectLevel = 2 ; o.EditablePoly.SetSelection #Edge bits )
fn selF o bits = ( max modify mode ; select o ; subObjectLevel = 4 ; o.EditablePoly.SetSelection #Face bits )

fn edgeBy o a b = ( (polyop.getEdgesUsingVert o #{a}) * (polyop.getEdgesUsingVert o #{b}) )

fn edgesInside o vset = (
	local es = #{}
	for e = 1 to (polyop.getNumEdges o) do (
		local ev = polyop.getEdgeVerts o e
		if vset[ev[1]] and vset[ev[2]] do es[e] = true
	)
	es
)

fn doTest o lbl lvl nm = (
	runOp o nm lbl
	subObjectLevel = lvl
	dumpSel o lbl
)

-- ===== Сетка 4x4 (вершина = (y+2)*5 + (x+2) + 1; центр = 13) =====
delete $*
g = buildGrid()

-- Grow, вершины
selV g #{13}
doTest g "GV1" 1 #GrowSelection
doTest g "GV2" 1 #GrowSelection
doTest g "GV3" 1 #GrowSelection
selV g #{1}
doTest g "GV4" 1 #GrowSelection
selV g #{3}
doTest g "GV5" 1 #GrowSelection

-- Grow, рёбра (ребро 12-13)
selE g (edgeBy g 12 13)
doTest g "GE1" 2 #GrowSelection
doTest g "GE2" 2 #GrowSelection

-- Grow, полигоны
selF g #{6}
doTest g "GF1" 4 #GrowSelection
doTest g "GF2" 4 #GrowSelection
selF g #{1}
doTest g "GF3" 4 #GrowSelection

-- Shrink, вершины
selV g #{7,8,9,12,13,14,17,18,19}
doTest g "SV1" 1 #ShrinkSelection
doTest g "SV2" 1 #ShrinkSelection
selV g #{1,2,3,4,5,6,7,8,9,10,11,12,13,14,15}
doTest g "SV3" 1 #ShrinkSelection

-- Shrink, полигоны
selF g #{1,2,3,4,5,6,7,8}
doTest g "SF1" 4 #ShrinkSelection
selF g #{6,7,10,11}
doTest g "SF2" 4 #ShrinkSelection
selF g #{5,6,7,8,9,10,11,12}
doTest g "SF3" 4 #ShrinkSelection

-- Shrink, рёбра (все рёбра внутри блока 3x3 вершин)
selE g (edgesInside g #{7,8,9,12,13,14,17,18,19})
doTest g "SE1" 2 #ShrinkSelection

-- Loop / Ring на сетке
selE g (edgeBy g 12 13)
doTest g "LP1" 2 #SelectEdgeLoop
selE g (edgeBy g 12 13)
doTest g "RG1" 2 #SelectEdgeRing
selE g (edgeBy g 1 2)
doTest g "LP2" 2 #SelectEdgeLoop
selE g (edgeBy g 1 2)
doTest g "RG2" 2 #SelectEdgeRing
selE g (edgeBy g 7 8)
doTest g "LP3" 2 #SelectEdgeLoop

-- Box 1 сегмент (вершины 5..8 сверху)
delete $*
b = box length:4 width:4 height:4 lengthsegs:1 widthsegs:1 heightsegs:1
convertToPoly b
selE b (edgeBy b 5 6)
doTest b "LPB1" 2 #SelectEdgeLoop
selE b (edgeBy b 5 6)
doTest b "RGB1" 2 #SelectEdgeRing

-- Box 2x2x2 сегмента: ребро вдоль X на верхней грани по средней линии y=0, z=4: (-2,0,4)-(0,0,4)
delete $*
b2 = box length:4 width:4 height:4 lengthsegs:2 widthsegs:2 heightsegs:2
convertToPoly b2
va = nearestVert b2 [-2,0,4]
vb = nearestVert b2 [0,0,4]
selE b2 (edgeBy b2 va vb)
doTest b2 "LPB2" 2 #SelectEdgeLoop
selE b2 (edgeBy b2 va vb)
doTest b2 "RGB2" 2 #SelectEdgeRing
-- ребро по краю: (-2,-2,4)-(0,-2,4)
vc = nearestVert b2 [-2,-2,4]
vd = nearestVert b2 [0,-2,4]
selE b2 (edgeBy b2 vc vd)
doTest b2 "LPB3" 2 #SelectEdgeLoop

-- Цилиндр 6 граней, вертикальное ребро стороны
delete $*
c = cylinder radius:2 height:4 sides:6 heightsegs:2 capsegs:1
convertToPoly c
vE = nearestVert c [2,0,0]
vF = nearestVert c [2,0,2]
selE c (edgeBy c vE vF)
doTest c "LPC1" 2 #SelectEdgeLoop
selE c (edgeBy c vE vF)
doTest c "RGC1" 2 #SelectEdgeRing
format "\n=== Тест 21 завершён. Отправьте все sel_dump_*.txt из папки dumpDir (метки GV*, GE*, GF*, SV*, SF*, SE*, LP*, RG*) ===\n"
