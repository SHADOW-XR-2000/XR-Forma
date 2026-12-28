-- test50.ms : Crease и Weight (вершины и рёбра) при MSmooth и NURMS
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test50.txt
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

  -- #box: куб 20x20x20 (грань 2 - верх); #plane: плоскость 2x2
  fn newScene kind =
  (
    local o = if kind == #box then
      convertToPoly (box length:20 width:20 height:20 mapcoords:true pos:[0,0,0])
    else
      convertToPoly (plane length:20 width:20 lengthsegs:2 widthsegs:2 mapcoords:true pos:[0,0,0])
    max modify mode
    select o
    subobjectLevel = 0
    update o
    o
  )

  -- наборы рёбер и вершин
  fn getSet o sel =
  (
    local top = (polyop.getEdgesUsingFace o #{2}) as array
    local a = polyop.getEdgeVerts o top[1]
    local adj = undefined
    local opp = undefined
    for k = 2 to top.count do
    (
      local b = polyop.getEdgeVerts o top[k]
      if (findItem a b[1]) > 0 or (findItem a b[2]) > 0 then
        (if adj == undefined do adj = top[k])
      else opp = top[k]
    )
    local v = a[1]
    case sel of
    (
      #none: #()
      #e1: #(top[1])
      #e2: #(adj)
      #adj: #(top[1], adj)
      #opp: #(top[1], opp)
      #top: top
      #three: (polyop.getEdgesUsingVert o #{v}) as array
      #allE: for i = 1 to (polyop.getNumEdges o) collect i
      #v1: #(v)
      #vtop: (polyop.getVertsUsingFace o #{2}) as array
      #allV: for i = 1 to (polyop.getNumVerts o) collect i
      #mid: #(5)
      #inner: (polyop.getEdgesUsingVert o #{5}) as array
    )
  )

  fn eVal o ch i =
  (
    local r = "na"
    try (local x = polyop.getEDataValue o ch i; if x != undefined do r = num x) catch ()
    r
  )

  fn vVal o ch i =
  (
    local r = "na"
    try (local x = polyop.getVDataValue o ch i; if x != undefined do r = num x) catch ()
    r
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
        if p != undefined do
          format "v % % % % w=% cr=%\n" i (num p.x) (num p.y) (num p.z) (vVal o 2 i) (vVal o 4 i) to:outS
      )
      for e = 1 to (polyop.getNumEdges o) do
      (
        local ev = polyop.getEdgeVerts o e
        if ev != undefined do
          format "e % % % k=% cr=%\n" e ev[1] ev[2] (eVal o 1 e) (eVal o 2 e) to:outS
      )
      for f = 1 to (polyop.getNumFaces o) do
      (
        local vs = polyop.getFaceVerts o f
        if vs != undefined do
        (
          format "f % :" f to:outS
          for v in vs do format " %" v to:outS
          format "\n" to:outS
        )
      )
    )
  )

  fn dumpMesh outS o =
  (
    local tm = snapshotAsMesh o
    format "== mesh nv=% nt=%\n" tm.numverts tm.numfaces to:outS
    for i = 1 to tm.numverts do
    (
      local p = getVert tm i
      format "mv % % % %\n" i (num p.x) (num p.y) (num p.z) to:outS
    )
    for i = 1 to tm.numfaces do
    (
      local t = getFace tm i
      format "mt % % %\n" (t.x as integer) (t.y as integer) (t.z as integer) to:outS
    )
    delete tm
  )

  -- sets: #(#(#e или #v, канал, набор, значение), ...)
  fn runCase outS tag kind mode sets smo iter =
  (
    local o = newScene kind
    format "case % scene=% mode=% smoothness=% iter=%\n" tag kind mode (num smo) iter to:outS
    for s in sets do
    (
      local ids = getSet o s[3]
      format "set % ch=% val=% ids=" s[1] s[2] (num s[4]) to:outS
      for i in ids do format " %" i to:outS
      format "\n" to:outS
      try
      (
        if s[1] == #e then
        (
          polyop.setEDataChannelSupport o s[2] true
          polyop.setEDataValue o s[2] (ids as bitarray) s[4]
        )
        else
        (
          polyop.setVDataChannelSupport o s[2] true
          polyop.setVDataValue o s[2] (ids as bitarray) s[4]
        )
      )
      catch (format "ERR %\n" (getCurrentException()) to:outS)
    )
    update o
    dumpState outS o "start"
    if mode == #ms then
    (
      o.smoothness = smo
      o.separateBySmoothing = false
      o.separateByMaterial = false
      for k = 1 to iter do
      (
        o.EditablePoly.MeshSmooth #Object
        dumpState outS o ("step" + k as string)
      )
    )
    else
    (
      o.surfSubdivide = true
      o.iterations = iter
      try (o.useRenderIterations = false) catch ()
      try (o.surfaceSmoothness = smo) catch (format "nosmooth\n" to:outS)
      update o
      dumpMesh outS o
    )
  )

  makeDir @"C:\MaxDumps" all:true
  outF = createFile @"C:\MaxDumps\test50.txt"

  local cases = #(
    #("base", #box, #ms, #(), 1.0, 1),
    #("e1_100", #box, #ms, #(#(#e, 2, #e1, 1.0)), 1.0, 1),
    #("e1_50", #box, #ms, #(#(#e, 2, #e1, 0.5)), 1.0, 1),
    #("e1_25", #box, #ms, #(#(#e, 2, #e1, 0.25)), 1.0, 1),
    #("e1_200", #box, #ms, #(#(#e, 2, #e1, 2.0)), 1.0, 1),
    #("adj_100", #box, #ms, #(#(#e, 2, #adj, 1.0)), 1.0, 1),
    #("adj_50", #box, #ms, #(#(#e, 2, #adj, 0.5)), 1.0, 1),
    #("adj_mix", #box, #ms, #(#(#e, 2, #e1, 1.0), #(#e, 2, #e2, 0.5)), 1.0, 1),
    #("opp_100", #box, #ms, #(#(#e, 2, #opp, 1.0)), 1.0, 1),
    #("top_100", #box, #ms, #(#(#e, 2, #top, 1.0)), 1.0, 1),
    #("top_50", #box, #ms, #(#(#e, 2, #top, 0.5)), 1.0, 1),
    #("three_100", #box, #ms, #(#(#e, 2, #three, 1.0)), 1.0, 1),
    #("three_50", #box, #ms, #(#(#e, 2, #three, 0.5)), 1.0, 1),
    #("all_100", #box, #ms, #(#(#e, 2, #allE, 1.0)), 1.0, 1),
    #("all_50", #box, #ms, #(#(#e, 2, #allE, 0.5)), 1.0, 1),
    #("it2_e1_50", #box, #ms, #(#(#e, 2, #e1, 0.5)), 1.0, 2),
    #("it2_top_100", #box, #ms, #(#(#e, 2, #top, 1.0)), 1.0, 2),
    #("sm50_top_100", #box, #ms, #(#(#e, 2, #top, 1.0)), 0.5, 1),
    #("sm50_e1_50", #box, #ms, #(#(#e, 2, #e1, 0.5)), 0.5, 1),
    #("knot_e1_2", #box, #ms, #(#(#e, 1, #e1, 2.0)), 1.0, 1),
    #("vc_v1_100", #box, #ms, #(#(#v, 4, #v1, 1.0)), 1.0, 1),
    #("vc_v1_50", #box, #ms, #(#(#v, 4, #v1, 0.5)), 1.0, 1),
    #("vc_top_100", #box, #ms, #(#(#v, 4, #vtop, 1.0)), 1.0, 1),
    #("vc_top_50_it2", #box, #ms, #(#(#v, 4, #vtop, 0.5)), 1.0, 2),
    #("vw_v1_3", #box, #ms, #(#(#v, 2, #v1, 3.0)), 1.0, 1),
    #("pl_base", #plane, #ms, #(), 1.0, 1),
    #("pl_inner_100", #plane, #ms, #(#(#e, 2, #inner, 1.0)), 1.0, 1),
    #("pl_mid_vc", #plane, #ms, #(#(#v, 4, #mid, 1.0)), 1.0, 1),
    #("nu_base", #box, #nurms, #(), 1.0, 1),
    #("nu_e1_50", #box, #nurms, #(#(#e, 2, #e1, 0.5)), 1.0, 1),
    #("nu_top_100", #box, #nurms, #(#(#e, 2, #top, 1.0)), 1.0, 1),
    #("nu_top_100_it2", #box, #nurms, #(#(#e, 2, #top, 1.0)), 1.0, 2),
    #("nu_vc_v1", #box, #nurms, #(#(#v, 4, #v1, 1.0)), 1.0, 1),
    #("nu_vw_v1_3", #box, #nurms, #(#(#v, 2, #v1, 3.0)), 1.0, 1),
    #("nu_knot_e1_2", #box, #nurms, #(#(#e, 1, #e1, 2.0)), 1.0, 1))

  for c in cases do
  (
    local existing = objects as array
    try (runCase outF c[1] c[2] c[3] c[4] c[5] c[6]) catch
    (
      errCount += 1
      format "ОШИБКА в %: %\n" c[1] (getCurrentException())
      format "ERR % %\n" c[1] (getCurrentException()) to:outF
    )
    removeMade existing
  )
  format "END errors=%\n" errCount to:outF
  close outF
  format "test50: готово, случаев: %, ошибок: %\n" cases.count errCount
)
