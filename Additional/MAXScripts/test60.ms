-- test60.ms : UV-швы: что происходит с картой при операциях над геометрией
-- Запуск: Scripting > Run Script, ничего не делать руками. Результат: C:\MaxDumps\test60.txt
-- Создаёт и удаляет только объекты T60_*.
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
    for x in (for n in objects where matchPattern n.name pattern:"T60_*" collect n) do delete x
  )

  -- шов по вертикали x = -5: у граней правее него свои map-вершины, сдвинутые по u на 0.5
  fn newSeam seam =
  (
    local o = convertToPoly (plane length:30 width:30 lengthsegs:3 widthsegs:3 mapcoords:true pos:[0,0,0])
    o.name = "T60_a"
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

  fn runCase nm seam tag outS chans =
  (
    local o = newSeam seam
    local eSeam = eS o -5 -5 -5 5
    local eCont = eS o 5 -5 5 5
    case nm of
    (
      "base": ()
      "breakSeam": polyop.breakVerts o #{vertAt o -5 -5}
      "breakCont": polyop.breakVerts o #{vertAt o 5 5}
      "splitSeam": polyop.splitEdges o #{eS o -5 -15 -5 -5, eSeam, eS o -5 5 -5 15}
      "splitCont": polyop.splitEdges o #{eS o 5 -15 5 -5, eCont, eS o 5 5 5 15}
      "detach": polyop.detachFaces o #{faceAt o 0 0} delete:true asNode:false
      "cap":
      (
        polyop.deleteFaces o #{faceAt o 0 0} delIsoVerts:true
        selLevel o 3
        polyop.setEdgeSelection o #{eSeam, eS o 5 -5 5 5, eS o -5 -5 5 -5, eS o -5 5 5 5}
        o.EditablePoly.ButtonOp #Cap
      )
      "createPoly":
      (
        local vs = #(vertAt o -5 -5, vertAt o 5 -5, vertAt o 5 5, vertAt o -5 5)
        polyop.deleteFaces o #{faceAt o 0 0} delIsoVerts:true
        polyop.createPolygon o vs
      )
      "chamferSeamE": polyop.chamferEdges o #{eSeam} 2.0
      "chamferContE": polyop.chamferEdges o #{eCont} 2.0
      "chamferSeamLoop": polyop.chamferEdges o #{eS o -5 -15 -5 -5, eSeam, eS o -5 5 -5 15} 2.0
      "chamferSeamV": polyop.chamferVerts o #{vertAt o -5 -5} 2.0
      "connectCross":
      (
        selLevel o 2
        polyop.setEdgeSelection o #{eS o -15 -5 -5 -5, eS o -15 5 -5 5}
        o.connectEdgeSegments = 1
        o.EditablePoly.ButtonOp #ConnectEdges
      )
      "connectAlong":
      (
        selLevel o 2
        polyop.setEdgeSelection o #{eSeam, eCont}
        o.connectEdgeSegments = 1
        o.EditablePoly.ButtonOp #ConnectEdges
      )
      "extrude2": polyop.extrudeFaces o #{faceAt o -10 0, faceAt o 0 0} 3.0
      "bevel": polyop.bevelFaces o #{faceAt o 0 0} 3.0 -1.0
      "inset2":
      (
        selLevel o 4
        polyop.setFaceSelection o #{faceAt o -10 0, faceAt o 0 0}
        o.insetAmount = 2.0
        o.EditablePoly.ButtonOp #Inset
      )
      "removeSeamE":
      (
        selLevel o 2
        polyop.setEdgeSelection o #{eSeam}
        o.EditablePoly.ButtonOp #Remove
      )
      "collapseSeamE": polyop.collapseEdges o #{eSeam}
      "collapseCrossE": polyop.collapseEdges o #{eS o -5 -5 5 -5}
      "breakWeld":
      (
        local v = vertAt o -5 -5
        polyop.breakVerts o #{v}
        polyop.weldVertsByThreshold o #{1..(polyop.getNumVerts o)}
      )
      "splitWeld":
      (
        polyop.splitEdges o #{eS o 5 -15 5 -5, eCont, eS o 5 5 5 15}
        polyop.weldVertsByThreshold o #{1..(polyop.getNumVerts o)}
      )
      "weldTwoSeam": polyop.weldVerts o (vertAt o -5 -5) (vertAt o -5 5) [-5,0,0]
      "flip": polyop.flipNormals o #{1..(polyop.getNumFaces o)}
      "tess": (selLevel o 0; o.EditablePoly.Tessellate #Object)
      "msmooth": (selLevel o 0; o.EditablePoly.MeshSmooth #Object)
    )
    update o
    dumpIt o tag outS chans
  )

  makeDir @"C:\MaxDumps" all:true
  outS = createFile @"C:\MaxDumps\test60.txt"
  for nm in #("base", "breakSeam", "breakCont", "splitSeam", "splitCont", "detach", "cap", "createPoly", "chamferSeamE", "chamferContE", "chamferSeamLoop", "chamferSeamV", "connectCross", "connectAlong", "extrude2", "bevel", "inset2", "removeSeamE", "collapseSeamE", "collapseCrossE", "breakWeld", "splitWeld", "weldTwoSeam", "flip", "tess", "msmooth") do
  (
    clearT()
    try (runCase nm true nm outS chans)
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
  format "test60: готово, ошибок: %\n" errCount
)
