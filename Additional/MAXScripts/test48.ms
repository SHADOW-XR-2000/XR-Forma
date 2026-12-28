-- test48.ms : Turn / SetDiagonal (триангуляция полигонов Editable Poly)
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test48.txt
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

  fn shapePts kind =
  (
    case kind of
    (
      #quad: #([0,0,0], [10,0,0], [10,10,0], [0,10,0])
      #skew: #([0,0,0], [14,1,0], [9,8,0], [1,5,0])
      #dart: #([0,0,0], [10,0,0], [3,3,0], [0,10,0])
      #penta: #([0,0,0], [10,0,0], [13,7,0], [5,12,0], [-2,6,0])
      #hexa: #([10,0,0], [5,8.660254,0], [-5,8.660254,0], [-10,0,0], [-5,-8.660254,0], [5,-8.660254,0])
      #ell: #([0,0,0], [10,0,0], [10,4,0], [4,4,0], [4,10,0], [0,10,0])
      #hepta: #([0,0,0], [8,-2,0], [14,3,0], [13,10,0], [7,14,0], [0,11,0], [-3,5,0])
    )
  )

  fn makePoly pts dx =
  (
    local ss = splineShape pos:[0,0,0]
    addNewSpline ss
    for p in pts do addKnot ss 1 #corner #line (p + [dx,0,0])
    close ss 1
    updateShape ss
    convertToPoly ss
  )

  fn newScene kind =
  (
    local o
    if kind == #two then
    (
      o = makePoly (shapePts #hexa) 0
      local b = makePoly (shapePts #hexa) 30
      polyop.attach o b
    )
    else o = makePoly (shapePts kind) 0
    max modify mode
    select o
    subobjectLevel = 4
    o
  )

  fn dumpState outS o label =
  (
    if o == undefined or not (isValidNode o) then
      format "== % node_lost objects=%\n" label objects.count to:outS
    else
    (
      update o
      format "== % nv=% nf=%\n" label (polyop.getNumVerts o) (polyop.getNumFaces o) to:outS
      for i = 1 to (polyop.getNumVerts o) do
      (
        local p = polyop.getVert o i
        format "v % % % %\n" i (num p.x) (num p.y) (num p.z) to:outS
      )
      for f = 1 to (polyop.getNumFaces o) do
      (
        format "f %" f to:outS
        for v in (polyop.getFaceVerts o f) do format " %" v to:outS
        format "\n" to:outS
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

  -- ops: список #(имя, аргументы...)
  fn runCase outS tag kind ops =
  (
    local o = newScene kind
    format "case % shape=%\n" tag kind to:outS
    dumpState outS o "start"
    for k = 1 to ops.count do
    (
      local op = ops[k]
      format "op %\n" op to:outS
      try
      (
        case op[1] of
        (
          #turn: format "ret %\n" (o.EditablePoly.TurnDiagonal op[2] op[3]) to:outS
          #setd: o.EditablePoly.setDiagonal op[2] op[3] op[4]
          #pset: polyop.setDiagonal o op[2] op[3] op[4]
          #move: polyop.setVert o op[2] op[3]
          #retri: polyop.retriangulate o #{op[2]}
        )
      )
      catch (format "ERR %\n" (getCurrentException()) to:outS)
      dumpState outS o ("step" + k as string)
    )
  )

  makeDir @"C:\MaxDumps" all:true
  outF = createFile @"C:\MaxDumps\test48.txt"

  local cases = #()
  local kinds = #(#quad, #skew, #dart, #penta, #hexa, #ell, #hepta)
  for kind in kinds do
  (
    local n = (shapePts kind).count
    -- каждая диагональ: повернуть и повернуть ещё раз
    for d = 1 to (n - 3) do
      append cases #("turn_" + kind as string + "_" + d as string, kind, #(#(#turn, 1, d), #(#turn, 1, d)))
    -- каждая пара несоседних углов на свежем объекте
    for i = 1 to n do
      for j = (i + 2) to n where not (i == 1 and j == n) do
        append cases #("set_" + kind as string + "_" + i as string + "_" + j as string, kind, #(#(#setd, 1, i, j)))
  )
  append cases #("seq_hexa", #hexa, #(#(#setd, 1, 1, 3), #(#setd, 1, 1, 4), #(#setd, 1, 2, 4), #(#setd, 1, 4, 2), #(#turn, 1, 1), #(#turn, 1, 2), #(#turn, 1, 3), #(#retri, 1)))
  append cases #("seq_hepta", #hepta, #(#(#setd, 1, 2, 5), #(#setd, 1, 3, 7), #(#setd, 1, 1, 4), #(#turn, 1, 4), #(#turn, 1, 1)))
  append cases #("adjacent", #hexa, #(#(#setd, 1, 1, 2)))
  append cases #("same", #hexa, #(#(#setd, 1, 3, 3)))
  append cases #("two_pset", #two, #(#(#pset, 2, 1, 3), #(#pset, 2, 2, 6)))
  append cases #("two_setd", #two, #(#(#setd, 2, 2, 4), #(#turn, 2, 1)))
  append cases #("move_quad", #quad, #(#(#turn, 1, 1), #(#move, 3, [2,2,0]), #(#move, 3, [10,10,0])))
  append cases #("move_hexa", #hexa, #(#(#setd, 1, 1, 4), #(#move, 2, [0,-3,0]), #(#move, 2, [5,8.660254,0])))
  append cases #("bent_quad", #quad, #(#(#move, 3, [10,10,6]), #(#turn, 1, 1), #(#retri, 1)))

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
  format "test48: готово, случаев: %, ошибок: %\n" cases.count errCount
)
