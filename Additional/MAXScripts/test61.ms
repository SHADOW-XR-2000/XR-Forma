-- test61.ms : UV-швы, часть 2: cap, createPolygon, remove, weld, collapse, flip
-- Запуск: Scripting > Run Script, ничего не делать руками. Результат: C:\MaxDumps\test61.txt
-- Создаёт и удаляет только объекты T61_*.
(
  local outS
  local errCount = 0
  local chans = #(1)

  fn vertAt o x y =
  (
    local res = 0
    for i = 1 to (polyop.getNumVerts o) while res == 0 do
      if distance (polyop.getVert o i) [x,y,0] < 0.01 do res = i
    res
  )

  fn faceAt o x y =
  (
    local res = 0
    for f = 1 to (polyop.getNumFaces o) while res == 0 do
    (
      local c = [0,0,0]
      local vs = polyop.getFaceVerts o f
      for v in vs do c += polyop.getVert o v
      if distance (c / vs.count) [x,y,0] < 0.01 do res = f
    )
    res
  )

  fn dumpIt o tag outS chans =
  (
    try (polyop.collapseDeadStructs o) catch ()
    format "case % nv=% nf=%\n" tag (polyop.getNumVerts o) (polyop.getNumFaces o) to:outS
    for i = 1 to (polyop.getNumVerts o) do
    (
      local v = polyop.getVert o i
      format "v % % % %\n" i (formattedPrint v.x format:".6f") (formattedPrint v.y format:".6f") (formattedPrint v.z format:".6f") to:outS
    )
    for f = 1 to (polyop.getNumFaces o) do
    (
      format "f % :" f to:outS
      for v in (polyop.getFaceVerts o f) do format " %" v to:outS
      format "\n" to:outS
    )
    for ch in chans do
    (
      try
      (
        local sup = polyop.getMapSupport o ch
        format "map % support=%\n" ch sup to:outS
        if sup do
        (
          local nm = polyop.getNumMapVerts o ch
          for i = 1 to nm do
          (
            local q = polyop.getMapVert o ch i
            format "m % % % % %\n" ch i (formattedPrint q.x format:".6f") (formattedPrint q.y format:".6f") (formattedPrint q.z format:".6f") to:outS
          )
          for f = 1 to (polyop.getNumFaces o) do
          (
            format "mf % % :" ch f to:outS
            for t in (polyop.getMapFace o ch f) do format " %" t to:outS
            format "\n" to:outS
          )
        )
      )
      catch (format "maperr % %\n" ch (getCurrentException()) to:outS)
    )
  )

  fn edgeBy o a b =
  (
    local res = 0
    for e = 1 to (polyop.getNumEdges o) while res == 0 do
    (
      local ev = polyop.getEdgeVerts o e
      if (ev[1] == a and ev[2] == b) or (ev[1] == b and ev[2] == a) do res = e
    )
    res
  )

  fn selLevel o lvl =
  (
    max modify mode
    select o
    subObjectLevel = lvl
  )

  fn clearT =
  (
    try (max create mode) catch ()
    for x in (for n in objects where matchPattern n.name pattern:"T61_*" collect n) do delete x
  )

  -- шов по вертикали x = -5: у граней правее него свои map-вершины, сдвинутые по u на 0.5
  fn newSeam seam =
  (
    local o = convertToPoly (plane length:30 width:30 lengthsegs:3 widthsegs:3 mapcoords:true pos:[0,0,0])
    o.name = "T61_a"
    if seam do
    (
      local nm = polyop.getNumMapVerts o 1
      local twin = #()
      local seamIds = for i = 1 to (polyop.getNumVerts o) where abs ((polyop.getVert o i).x + 5) < 0.01 collect i
      polyop.setNumMapVerts o 1 (nm + seamIds.count) keep:true
      for k = 1 to seamIds.count do
      (
        local q = polyop.getMapVert o 1 seamIds[k]
        polyop.setMapVert o 1 (nm + k) [q.x + 0.5, q.y, 0]
        twin[seamIds[k]] = nm + k
      )
      for f = 1 to (polyop.getNumFaces o) do
      (
        local vs = polyop.getFaceVerts o f
        local c = 0.0
        for v in vs do c += (polyop.getVert o v).x
        if c / vs.count > -5 do
        (
          local m = polyop.getMapFace o 1 f
          for j = 1 to vs.count where twin[vs[j]] != undefined do m[j] = twin[vs[j]]
          polyop.setMapFace o 1 f m
        )
      )
      update o
    )
    o
  )

  fn eS o x1 y1 x2 y2 = edgeBy o (vertAt o x1 y1) (vertAt o x2 y2)

  -- у каждой грани свои map-вершины: по номеру видно, из какой грани взят угол
  fn newSep =
  (
    local o = newSeam false
    o.name = "T61_a"
    local nf = polyop.getNumFaces o
    polyop.setNumMapVerts o 1 (nf * 4) keep:false
    for f = 1 to nf do
    (
      local vs = polyop.getFaceVerts o f
      local m = #()
      for j = 1 to vs.count do
      (
        local p = polyop.getVert o vs[j]
        local id = 4 * (f - 1) + j
        polyop.setMapVert o 1 id [p.x / 30.0 + 0.5 + 2.0 * (f - 1), p.y / 30.0 + 0.5, 0]
        m[j] = id
      )
      polyop.setMapFace o 1 f m
    )
    update o
    o
  )

  fn eS o x1 y1 x2 y2 = edgeBy o (vertAt o x1 y1) (vertAt o x2 y2)

  fn holeEdges o = #{eS o -5 -5 -5 5, eS o 5 -5 5 5, eS o -5 -5 5 -5, eS o -5 5 5 5}

  -- mode: "sep" своя карта у каждой грани, "seam" шов x=-5, "plain" без шва
  fn runCase nm mode op tag outS chans =
  (
    local o
    if mode == "sep" then o = newSep() else o = newSeam (mode == "seam")
    case op of
    (
      "base": ()
      "cap":
      (
        polyop.deleteFaces o #{faceAt o 0 0} delIsoVerts:true
        selLevel o 3
        polyop.setEdgeSelection o (holeEdges o)
        o.EditablePoly.ButtonOp #Cap
      )
      "createPolyA":
      (
        local vs = #(vertAt o -5 -5, vertAt o 5 -5, vertAt o 5 5, vertAt o -5 5)
        polyop.deleteFaces o #{faceAt o 0 0} delIsoVerts:true
        polyop.createPolygon o vs
      )
      "createPolyB":
      (
        local vs = #(vertAt o 5 5, vertAt o -5 5, vertAt o -5 -5, vertAt o 5 -5)
        polyop.deleteFaces o #{faceAt o 0 0} delIsoVerts:true
        polyop.createPolygon o vs
      )
      "removeLeftE":
      (
        local e = eS o -5 -5 -5 5
        selLevel o 2
        polyop.setEdgeSelection o #{e}
        o.EditablePoly.ButtonOp #Remove
      )
      "removeRightE":
      (
        local e = eS o 5 -5 5 5
        selLevel o 2
        polyop.setEdgeSelection o #{e}
        o.EditablePoly.ButtonOp #Remove
      )
      "removeV":
      (
        local v = vertAt o -5 -5
        selLevel o 1
        polyop.setVertSelection o #{v}
        o.EditablePoly.ButtonOp #Remove
      )
      "weldRev": polyop.weldVerts o (vertAt o -5 5) (vertAt o -5 -5) [-5,0,0]
      "weldCont": polyop.weldVerts o (vertAt o 5 -5) (vertAt o 5 5) [5,0,0]
      "collapseE": polyop.collapseEdges o #{eS o -5 -5 -5 5}
      "flip":
      (
        selLevel o 4
        polyop.setFaceSelection o #{1..(polyop.getNumFaces o)}
        o.EditablePoly.ButtonOp #FlipNormals
      )
    )
    update o
    dumpIt o tag outS chans
  )

  makeDir @"C:\MaxDumps" all:true
  outS = createFile @"C:\MaxDumps\test61.txt"
  local cases = #()
  for op in #("base", "cap", "createPolyA", "createPolyB", "removeLeftE", "removeRightE", "removeV", "weldRev", "weldCont", "collapseE", "flip") do append cases #("sep", op)
  for op in #("removeLeftE", "removeRightE", "removeV", "weldRev", "flip") do append cases #("seam", op)
  for op in #("removeLeftE", "removeV") do append cases #("plain", op)
  for c in cases do
  (
    local nm = c[1] + "_" + c[2]
    clearT()
    try (runCase nm c[1] c[2] nm outS chans)
    catch
    (
      errCount += 1
      format "ОШИБКА в %: %\n" nm (getCurrentException())
      format "error % %\n" nm (getCurrentException()) to:outS
    )
  )
  clearT()
  format "END errors=%\n" errCount to:outS
  close outS
  format "test61: готово, ошибок: %\n" errCount
)
