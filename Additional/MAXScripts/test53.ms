-- test53.ms : проба, действуют ли Constraints и Preserve UVs на перемещение из скрипта
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test53.txt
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

  -- куб 2x2x2, верхняя центральная вершина поднята
  fn newScene =
  (
    local o = convertToPoly (box length:20 width:20 height:20 lengthsegs:2 widthsegs:2 heightsegs:2 mapcoords:true pos:[0,0,0])
    max modify mode
    select o
    subobjectLevel = 0
    local tv = 0
    for i = 1 to (polyop.getNumVerts o) do
      if distance (polyop.getVert o i) [0,0,20] < 0.01 do tv = i
    polyop.moveVert o #{tv} [0,0,6]
    update o
    #(o, tv)
  )

  fn dumpState outS o label =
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
      format "f % :" f to:outS
      for v in (polyop.getFaceVerts o f) do format " %" v to:outS
      local mf = polyop.getMapFace o 1 f
      format " uv" to:outS
      for t in mf do
      (
        local q = polyop.getMapVert o 1 t
        format " %,%" (num q.x) (num q.y) to:outS
      )
      format "\n" to:outS
    )
  )

  fn runCase outS tag cons keepUV api level =
  (
    local s = newScene()
    local o = s[1]
    local tv = s[2]
    local delta = [3,4,5]
    format "case % constraint=% preserveUV=% api=% level=% tv=%\n" tag cons keepUV api level tv to:outS
    try (o.constrainType = cons) catch (format "ERR constrainType %\n" (getCurrentException()) to:outS)
    try (o.preserveUVs = keepUV) catch (format "ERR preserveUVs %\n" (getCurrentException()) to:outS)
    subobjectLevel = level
    local ids = #{tv}
    if level == 2 do
    (
      local es = (polyop.getEdgesUsingVert o #{tv}) as array
      ids = #{es[1]}
      polyop.setEdgeSelection o ids
    )
    if level == 1 do polyop.setVertSelection o ids
    update o
    format "sel level=% ids=" level to:outS
    for i in ids do format " %" i to:outS
    format "\n" to:outS
    dumpState outS o "start"
    try
    (
      case api of
      (
        #sub: (if level == 1 then move o.selectedVerts delta else move o.selectedEdges delta)
        #node: (move selection delta)
        #polyop: (polyop.moveVert o #{tv} delta)
      )
    )
    catch (format "ERR move %\n" (getCurrentException()) to:outS)
    dumpState outS o "after"
    format "node_pos % % %\n" (num o.pos.x) (num o.pos.y) (num o.pos.z) to:outS
  )

  makeDir @"C:\MaxDumps" all:true
  outF = createFile @"C:\MaxDumps\test53.txt"

  local cases = #(
    #("c0_v_sub", 0, false, #sub, 1),
    #("c1_v_sub", 1, false, #sub, 1),
    #("c2_v_sub", 2, false, #sub, 1),
    #("c3_v_sub", 3, false, #sub, 1),
    #("c1_e_sub", 1, false, #sub, 2),
    #("c2_e_sub", 2, false, #sub, 2),
    #("c1_v_node", 1, false, #node, 1),
    #("c1_v_polyop", 1, false, #polyop, 1),
    #("uv_v_sub", 0, true, #sub, 1),
    #("uv_v_node", 0, true, #node, 1),
    #("uv_v_polyop", 0, true, #polyop, 1))

  for c in cases do
  (
    local existing = objects as array
    try (runCase outF c[1] c[2] c[3] c[4] c[5]) catch
    (
      errCount += 1
      format "ОШИБКА в %: %\n" c[1] (getCurrentException())
      format "ERR % %\n" c[1] (getCurrentException()) to:outF
    )
    removeMade existing
  )
  format "END errors=%\n" errCount to:outF
  close outF
  format "test53: готово, случаев: %, ошибок: %\n" cases.count errCount
)
