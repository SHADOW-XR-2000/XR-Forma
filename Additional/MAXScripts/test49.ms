-- test49.ms : Create (вершины, полигоны, рёбра) в Editable Poly
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test49.txt
-- Удаляет только те объекты, которые создал сам.
(
  local outF
  local errCount = 0

  fn num v = formattedPrint v format:".6f"

  fn removeMade existing =
  (
    try (subobjectLevel = 0) catch ()
    local made = for n in (objects as array) where (findItem existing n) == 0 collect n
    delete made
  )

  -- #hole: плоскость 2x2 без грани 4; вершина 9 остаётся изолированной
  fn newScene kind =
  (
    local o = convertToPoly (plane length:20 width:20 lengthsegs:2 widthsegs:2 mapcoords:true pos:[0,0,0])
    for f = 1 to 4 do
    (
      polyop.setFaceMatID o #{f} (f + 1)
      polyop.setFaceSmoothGroup o #{f} #(1, 2, 4, 8)[f]
    )
    if kind == #hole do polyop.deleteFaces o #{4} delIsoVerts:false
    max modify mode
    select o
    subobjectLevel = 4
    update o
    o
  )

  fn dumpState outS o label =
  (
    if o == undefined or not (isValidNode o) then
      format "== % node_lost objects=%\n" label objects.count to:outS
    else
    (
      update o
      format "== % nv=% ne=% nf=%\n" label (polyop.getNumVerts o) (polyop.getNumEdges o) (polyop.getNumFaces o) to:outS
      for i = 1 to (polyop.getNumVerts o) do
      (
        local p = polyop.getVert o i
        if p != undefined do format "v % % % %\n" i (num p.x) (num p.y) (num p.z) to:outS
      )
      for e = 1 to (polyop.getNumEdges o) do
      (
        local ev = polyop.getEdgeVerts o e
        if ev != undefined do format "e % % %\n" e ev[1] ev[2] to:outS
      )
      for f = 1 to (polyop.getNumFaces o) do
      (
        local vs = polyop.getFaceVerts o f
        if vs != undefined do
        (
          format "f % mat=% sg=% :" f (polyop.getFaceMatID o f) (polyop.getFaceSmoothGroup o f) to:outS
          for v in vs do format " %" v to:outS
          format "\n" to:outS
        )
      )
      local tm = snapshotAsMesh o
      for i = 1 to tm.numfaces do
      (
        local t = getFace tm i
        format "t % % %\n" (t.x as integer) (t.y as integer) (t.z as integer) to:outS
      )
      delete tm
    )
  )

  -- три новые вершины в стороне (номера 10, 11, 12), затем операции extra
  fn triPlus extra =
  (
    local r = #(#(#vert, [20,0,0]), #(#vert, [30,0,0]), #(#vert, [25,8,0]))
    for x in extra do append r x
    r
  )

  fn runCase outS tag kind ops =
  (
    local o = newScene kind
    format "case % scene=%\n" tag kind to:outS
    dumpState outS o "start"
    for k = 1 to ops.count do
    (
      local op = ops[k]
      format "op %\n" op to:outS
      try
      (
        case op[1] of
        (
          #vert: format "ret %\n" (polyop.createVert o op[2]) to:outS
          #poly: format "ret %\n" (polyop.createPolygon o op[2]) to:outS
          #face: format "ret %\n" (o.EditablePoly.createFace op[2]) to:outS
          #edge: format "ret %\n" (polyop.createEdge o op[2] op[3]) to:outS
          #edgeM: format "ret %\n" (o.EditablePoly.createEdge op[2] op[3]) to:outS
          #delf: polyop.deleteFaces o op[2] delIsoVerts:false
        )
      )
      catch (format "ERR %\n" (getCurrentException()) to:outS)
      dumpState outS o ("step" + k as string)
    )
  )

  makeDir @"C:\MaxDumps" all:true
  outF = createFile @"C:\MaxDumps\test49.txt"

  local cases = #(
    #("vert_new", #full, #(#(#vert, [1,2,3]), #(#vert, [1,2,3]), #(#vert, [0,0,0]))),
    #("fill_ccw", #hole, #(#(#poly, #(5,6,9,8)))),
    #("fill_cw", #hole, #(#(#poly, #(5,8,9,6)))),
    #("fill_rot", #hole, #(#(#poly, #(9,8,5,6)))),
    #("fill_face", #hole, #(#(#face, #(5,6,9,8)))),
    #("fill_twice", #hole, #(#(#poly, #(5,6,9,8)), #(#poly, #(5,6,9,8)))),
    #("fill_tri", #hole, #(#(#poly, #(5,6,8)), #(#poly, #(6,9,8)))),
    #("fill_bow", #hole, #(#(#poly, #(5,6,8,9)))),
    #("over_face", #full, #(#(#poly, #(1,2,5,4)))),
    #("over_cw", #full, #(#(#poly, #(1,4,5,2)))),
    #("over_diag", #full, #(#(#poly, #(1,2,5)))),
    #("two_verts", #hole, #(#(#poly, #(5,9)))),
    #("repeat_vert", #hole, #(#(#poly, #(5,6,9,6)))),
    #("free_ccw", #full, (triPlus #(#(#poly, #(10,11,12))))),
    #("free_cw", #full, (triPlus #(#(#poly, #(10,12,11))))),
    #("free_twice", #full, (triPlus #(#(#poly, #(10,11,12)), #(#poly, #(10,12,11))))),
    #("flap_ok", #full, #(#(#vert, [20,0,0]), #(#poly, #(6,3,10)))),
    #("flap_ok2", #full, #(#(#vert, [20,0,0]), #(#poly, #(3,6,10)))),
    #("third_on_edge", #full, #(#(#vert, [0,0,8]), #(#poly, #(2,5,10)), #(#poly, #(5,2,10)))),
    #("corner_touch", #full, (triPlus #(#(#poly, #(9,10,11))))),
    #("collinear", #full, #(#(#vert, [20,0,0]), #(#vert, [30,0,0]), #(#vert, [40,0,0]), #(#poly, #(10,11,12)))),
    #("bridge_holes", #hole, #(#(#delf, #{1}), #(#poly, #(5,4,8)), #(#poly, #(5,6,9,8)))),
    #("edge_diag", #full, #(#(#edge, 1, 5))),
    #("edge_diag_rev", #full, #(#(#edge, 5, 1))),
    #("edge_other", #full, #(#(#edge, 2, 4))),
    #("edge_method", #full, #(#(#edgeM, 1, 5))),
    #("edge_exists", #full, #(#(#edge, 1, 2))),
    #("edge_faraway", #full, #(#(#edge, 1, 9))),
    #("edge_across", #full, #(#(#edge, 1, 6))),
    #("edge_same", #full, #(#(#edge, 1, 1))),
    #("edge_twice", #full, #(#(#edge, 1, 5), #(#edge, 2, 4))),
    #("edge_iso", #hole, #(#(#edge, 9, 5))))

  for c in cases do
  (
    local existing = objects as array
    try (runCase outF c[1] c[2] c[3]) catch
    (
      errCount += 1
      format "ОШИБКА в %: %\n" c[1] (getCurrentException())
      format "ERR % %\n" c[1] (getCurrentException()) to:outF
    )
    removeMade existing
  )
  format "END errors=%\n" errCount to:outF
  close outF
  format "test49: готово, случаев: %, ошибок: %\n" cases.count errCount
)
