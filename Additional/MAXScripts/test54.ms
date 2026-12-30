-- test54.ms : Constraints (Edge / Face / Normal), много смещений на кривой сетке
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test54.txt
-- Удаляет только те объекты, которые создал сам.
(
  local outF
  local errCount = 0
  local caseCount = 0
  fn num v = formattedPrint v format:".6f"

  fn removeMade existing =
  (
    try (subobjectLevel = 0) catch ()
    local made = for n in (objects as array) where (findItem existing n) == 0 collect n
    delete made
  )

  fn findVert o pt =
  (
    local res = 0
    for i = 1 to (polyop.getNumVerts o) while res == 0 do
      if distance (polyop.getVert o i) pt < 0.01 do res = i
    res
  )

  -- куб 2x2x2 с несимметрично сдвинутыми вершинами
  fn newScene =
  (
    local o = convertToPoly (box length:20 width:20 height:20 lengthsegs:2 widthsegs:2 heightsegs:2 mapcoords:true pos:[0,0,0])
    max modify mode
    select o
    subobjectLevel = 0
    local a = findVert o [0,0,20]
    local b = findVert o [10,0,20]
    local c = findVert o [0,-10,10]
    polyop.moveVert o #{a} [2,1,6]
    polyop.moveVert o #{b} [3,0,-2]
    polyop.moveVert o #{c} [1,-4,2]
    update o
    o
  )

  fn dumpVerts outS o label =
  (
    format "== %\n" label to:outS
    for i = 1 to (polyop.getNumVerts o) do
    (
      local p = polyop.getVert o i
      format "v % % % %\n" i (num p.x) (num p.y) (num p.z) to:outS
    )
  )

  makeDir @"C:\MaxDumps" all:true
  outF = createFile @"C:\MaxDumps\test54.txt"
  local existing = objects as array

  try
  (
    local o = newScene()
    local top = findVert o [2,1,26]
    local rim = findVert o [13,0,18]
    local side = findVert o [1,-14,12]
    local corner = findVert o [-10,-10,20]
    local emid = findVert o [-10,-10,10]
    format "targets top=% rim=% side=% corner=% emid=%\n" top rim side corner emid to:outF
    dumpVerts outF o "base"
    for f = 1 to (polyop.getNumFaces o) do
    (
      local n = polyop.getFaceNormal o f
      format "f % n=%,%,% area=% :" f (num n.x) (num n.y) (num n.z) (num (polyop.getFaceArea o f)) to:outF
      for v in (polyop.getFaceVerts o f) do format " %" v to:outF
      format "\n" to:outF
    )
    delete o

    local deltas = #([3,4,5], [1,0,0], [-1,0,0], [0.5,0.2,0], [20,0,0], [3,4,-5], [0,0,5], [0,0,-5],
                     [7,-2,1], [-4,-6,3], [0.1,0.1,10], [30,30,0], [-3,8,-8], [5,1,2], [-0.2,-0.3,-0.1], [0,-12,0])
    local targets = #(top, rim, side, corner, emid)

    for cons = 1 to 3 do
    for t in targets do
    for d in deltas do
    (
      o = newScene()
      o.constrainType = cons
      subobjectLevel = 1
      polyop.setVertSelection o #{t}
      local p0 = polyop.getVert o t
      polyop.moveVert o #{t} d
      update o
      local p = polyop.getVert o t
      format "m c=% v=% d=%,%,% r=%,%,%\n" cons t (num d.x) (num d.y) (num d.z) (num p.x) (num p.y) (num p.z) to:outF
      caseCount += 1
      removeMade existing
    )

    -- две соседние вершины вместе: проверка независимости
    for cons = 1 to 3 do
    for d in #([3,4,5], [-4,-6,3]) do
    (
      o = newScene()
      o.constrainType = cons
      subobjectLevel = 1
      polyop.setVertSelection o #{top, rim}
      polyop.moveVert o #{top, rim} d
      update o
      local p = polyop.getVert o top
      local q = polyop.getVert o rim
      format "pair c=% d=%,%,% top=%,%,% rim=%,%,%\n" cons (num d.x) (num d.y) (num d.z) (num p.x) (num p.y) (num p.z) (num q.x) (num q.y) (num q.z) to:outF
      caseCount += 1
      removeMade existing
    )
  )
  catch
  (
    errCount += 1
    format "ОШИБКА: %\n" (getCurrentException())
    format "ERR %\n" (getCurrentException()) to:outF
  )
  removeMade existing
  format "END errors=%\n" errCount to:outF
  close outF
  format "test54: готово, случаев: %, ошибок: %\n" caseCount errCount
)
