-- test23.ms: Тест 23 (Bridge, Relax, Subdivision Surface/NURMS). Запускать ЦЕЛИКОМ одним Run Script.
-- Нужны загруженные: dump_poly.ms, helpers2.ms (buildGrid), helpers4.ms (dumpTris), build_tris.ms, build_quad.ms (buildQuad), helpers5.ms (dumpSel).
-- Результат: poly_dump_BR_*.txt, poly_dump_RL_*.txt, tris_dump_NU*.txt в папке dumpDir (C:\MaxDumps).

fn runOp o nm lbl = (
	local ok = false
	try ( o.EditablePoly.ButtonOp nm ; ok = true ; format "[%] % выполнено\n" lbl nm )
	catch ( format "[%] ОШИБКА %: %\n" lbl nm (getCurrentException()) )
	ok
)
fn setP o pname val lbl = (
	try ( setProperty o pname val )
	catch ( format "[%] свойство % не установлено: %\n" lbl pname (getCurrentException()) )
)
fn selV o bits = ( max modify mode ; select o ; subObjectLevel = 1 ; o.EditablePoly.SetSelection #Vertex bits )
fn selE o bits = ( max modify mode ; select o ; subObjectLevel = 2 ; o.EditablePoly.SetSelection #Edge bits )
fn selF o bits = ( max modify mode ; select o ; subObjectLevel = 4 ; o.EditablePoly.SetSelection #Face bits )
fn edgeBy o a b = ( (polyop.getEdgesUsingVert o #{a}) * (polyop.getEdgesUsingVert o #{b}) )
fn allBits n = ( local b = #{} ; for i = 1 to n do b[i] = true ; b )

-- Два квадрата 4x4: Q1 в z=0 (вершины 1-4, нормаль +Z), Q2 в z=zoff (вершины 5-8, нормаль -Z, повёрнут к Q1)
fn mkTwoQuads zoff = (
	delete $*
	local a = buildQuad 4 4
	local b = buildQuad 4 4
	polyop.flipNormals b #{1}
	b.pos = [0, 0, zoff]
	polyop.attach a b
	select a
	a
)

fn bridgeDefaults o = (
	setP o #bridgeSegments 1 "def"
	setP o #bridgeTaper 0.0 "def"
	setP o #bridgeBias 0.0 "def"
	setP o #bridgeSmoothThreshold 45.0 "def"
	setP o #bridgeAdjacentAngle 45.0 "def"
	setP o #bridgeReverseTriangle 0 "def"
	setP o #bridgeTwist1 0 "def"
	setP o #bridgeTwist2 0 "def"
)

-- kind: 1 = Bridge Polygon, 2 = Bridge Border, 3 = Bridge Edge; props = #(#(имя, значение), ...)
fn bridgeCase lbl kind props = (
	local o = mkTwoQuads 6
	bridgeDefaults o
	for pr in props do setP o pr[1] pr[2] lbl
	if kind == 1 then ( selF o #{1,2} ; runOp o #BridgePolygon lbl )
	else if kind == 2 then ( selE o (allBits (polyop.getNumEdges o)) ; runOp o #BridgeBorder lbl )
	else ( selE o ((edgeBy o 1 2) + (edgeBy o 5 6)) ; runOp o #BridgeEdge lbl )
	dumpPoly o ("BR_" + lbl)
)

bridgeCase "BP1" 1 #()
bridgeCase "BP2" 1 #( #(#bridgeSegments, 3) )
bridgeCase "BP3" 1 #( #(#bridgeSegments, 4), #(#bridgeTaper, 50.0) )
bridgeCase "BP4" 1 #( #(#bridgeSegments, 4), #(#bridgeTaper, -50.0) )
bridgeCase "BP5" 1 #( #(#bridgeSegments, 4), #(#bridgeBias, 50.0) )
bridgeCase "BP6" 1 #( #(#bridgeSegments, 4), #(#bridgeBias, -50.0) )
bridgeCase "BP7" 1 #( #(#bridgeTwist1, 1) )
bridgeCase "BP8" 1 #( #(#bridgeTwist2, 1) )
bridgeCase "BP9" 1 #( #(#bridgeTwist1, 2) )
bridgeCase "BP10" 1 #( #(#bridgeSegments, 3), #(#bridgeSmoothThreshold, 5.0) )
bridgeCase "BB1" 2 #()
bridgeCase "BB2" 2 #( #(#bridgeSegments, 2) )
bridgeCase "BE1" 3 #()
bridgeCase "BE2" 3 #( #(#bridgeSegments, 3), #(#bridgeTaper, 30.0), #(#bridgeBias, 20.0) )

-- ===== Relax =====
fn mkPerturbedGrid = (
	delete $*
	local g = buildGrid()
	local offs = #( #(7,[0.3,0.2,0.5]), #(8,[-0.2,0.1,-0.4]), #(9,[0.1,-0.3,0.2]), #(12,[0.2,0.4,-0.3]), #(13,[0.4,-0.3,0.7]), #(14,[-0.3,0.2,0.1]), #(17,[0.1,0.1,0.6]), #(18,[-0.4,0.3,-0.2]), #(19,[0.2,-0.2,0.3]), #(3,[0.0,0.3,0.4]) )
	for pr in offs do polyop.setVert g pr[1] ((polyop.getVert g pr[1]) + pr[2])
	g
)
fn relaxCase lbl amt iters holdB holdO selBits = (
	local g = mkPerturbedGrid()
	setP g #relaxAmount amt lbl
	setP g #relaxIterations iters lbl
	setP g #relaxHoldBoundaryPoints holdB lbl
	setP g #relaxHoldOuterPoints holdO lbl
	if selBits == undefined then selBits = allBits 25
	selV g selBits
	runOp g #Relax lbl
	dumpPoly g ("RL_" + lbl)
)
g0 = mkPerturbedGrid()
dumpPoly g0 "RL_base"
relaxCase "RL1" 0.5 1 true false undefined
relaxCase "RL2" 1.0 1 true false undefined
relaxCase "RL3" 0.5 3 true false undefined
relaxCase "RL4" 0.5 1 false false undefined
relaxCase "RL5" -0.5 1 true false undefined
relaxCase "RL6" 0.5 1 true true undefined
relaxCase "RL7" 0.25 1 true false undefined
relaxCase "RL8" 0.5 1 true false #{13}

-- ===== Subdivision Surface (NURMS), геометрия через snapshotAsMesh =====
fn nurmsCase lbl isGrid iters smooth = (
	delete $*
	local o
	if isGrid then o = buildGrid() else ( o = box length:4 width:4 height:4 lengthsegs:1 widthsegs:1 heightsegs:1 ; convertToPoly o )
	setP o #surfSubdivide true lbl
	setP o #iterations iters lbl
	setP o #surfaceSmoothness smooth lbl
	dumpTris o lbl
)
nurmsCase "NU1" false 1 1.0
nurmsCase "NU2" false 2 1.0
nurmsCase "NU3" false 1 0.5
nurmsCase "NU4" false 1 0.0
nurmsCase "NU5" true 1 1.0
format "\n=== Тест 23 завершён. Отправьте архив папки dumpDir: poly_dump_BR_*, poly_dump_RL_*, tris_dump_NU* и вывод Listener ===\n"
