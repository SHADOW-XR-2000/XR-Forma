-- test52.ms : crease, когда сумма значений на вершине больше 3
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test52.txt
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

  -- #box: куб 20x20x20; #bent: куб 2x2x2 с поднятой верхней центральной вершиной (валентность 4)
  -- #bipyr: пятиугольная бипирамида из треугольников (валентность 5 в полюсах)
  fn findVert o pt =
  (
    local res = 0
    for i = 1 to (polyop.getNumVerts o) while res == 0 do
      if distance (polyop.getVert o i) pt < 0.01 do res = i
    res
  )

  fn newScene kind =
  (
    local o = undefined
    case kind of
    (
      #box: o = convertToPoly (box length:20 width:20 height:20 mapcoords:true pos:[0,0,0])
      #bent:
      (
        o = convertToPoly (box length:20 width:20 height:20 lengthsegs:2 widthsegs:2 heightsegs:2 mapcoords:true pos:[0,0,0])
        local tv = findVert o [0,0,20]
        polyop.moveVert o #{tv} [0,0,10]
      )
      #bipyr:
      (
        local pts = for i = 0 to 4 collect [10 * cos (i * 72.0), 10 * sin (i * 72.0), 0]
        append pts [0,0,15]
        append pts [0,0,-15]
        local fcs = #()
        for i = 1 to 5 do
        (
          local j = (mod i 5) as integer + 1
          append fcs [i, j, 6]
          append fcs [j, i, 7]
        )
        local m = mesh vertices:pts faces:fcs
        for f = 1 to 10 do for k = 1 to 3 do setEdgeVis m f k true
        update m
        o = convertToPoly m
      )
    )
    max modify mode
    select o
    subobjectLevel = 0
    update o
    o
  )

  -- целевая вершина для наборов
  fn targetVert o kind =
  (
    case kind of
    (
      #box: (polyop.getEdgeVerts o ((polyop.getEdgesUsingFace o #{2}) as array)[1])[1]
      #bent: findVert o [0,0,30]
      #bipyr: findVert o [0,0,15]
    )
  )

  -- набор: имя или номер k (k-е ребро при целевой вершине)
  fn getSet o sel kind =
  (
    local v = targetVert o kind
    local around = (polyop.getEdgesUsingVert o #{v}) as array
    if classOf sel == Integer then #(around[sel])
    else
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
      case sel of
      (
        #e1: #(top[1])
        #adj: #(top[1], adj)
        #opp: #(top[1], opp)
        #top: top
        #around: around
        #v1: #(v)
        #vtop: (polyop.getVertsUsingFace o #{2}) as array
      )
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
          format "v % % % % w=% cr=%\n" i (num p.x) (num p.y) (num p.z) (vVal o 2 i) (vVal o 5 i) to:outS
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
      local ids = getSet o s[3] kind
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
  outF = createFile @"C:\MaxDumps\test52.txt"

  local cases = #(
    #("b4_100", #bent, #ms, #(#(#e, 2, 1, 1.0), #(#e, 2, 2, 1.0), #(#e, 2, 3, 1.0), #(#e, 2, 4, 1.0)), 1.0, 1),
    #("b4_90", #bent, #ms, #(#(#e, 2, 1, 0.9), #(#e, 2, 2, 0.9), #(#e, 2, 3, 0.9), #(#e, 2, 4, 0.9)), 1.0, 1),
    #("b4_mix", #bent, #ms, #(#(#e, 2, 1, 1.0), #(#e, 2, 2, 1.0), #(#e, 2, 3, 1.0), #(#e, 2, 4, 0.5)), 1.0, 1),
    #("p4_100", #bipyr, #ms, #(#(#e, 2, 1, 1.0), #(#e, 2, 2, 1.0), #(#e, 2, 3, 1.0), #(#e, 2, 4, 1.0)), 1.0, 1),
    #("p5_100", #bipyr, #ms, #(#(#e, 2, 1, 1.0), #(#e, 2, 2, 1.0), #(#e, 2, 3, 1.0), #(#e, 2, 4, 1.0), #(#e, 2, 5, 1.0)), 1.0, 1),
    #("p5_70", #bipyr, #ms, #(#(#e, 2, 1, 0.7), #(#e, 2, 2, 0.7), #(#e, 2, 3, 0.7), #(#e, 2, 4, 0.7), #(#e, 2, 5, 0.7)), 1.0, 1),
    #("p5_mix", #bipyr, #ms, #(#(#e, 2, 1, 1.0), #(#e, 2, 2, 1.0), #(#e, 2, 3, 1.0), #(#e, 2, 4, 1.0), #(#e, 2, 5, 0.2)), 1.0, 1))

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
  format "test52: готово, случаев: %, ошибок: %\n" cases.count errCount
)
