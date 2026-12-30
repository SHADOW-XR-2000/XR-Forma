-- test59.ms : вершинные цвета (Color 0, Illumination -1, Alpha -2)
-- Запуск: Scripting > Run Script, ничего не делать руками. Результат: C:\MaxDumps\test59.txt
-- Создаёт и удаляет только объекты T59_*.
(
  local outS
  local errCount = 0
  local chans = #(0, -1, -2, 1)

  fn num v = formattedPrint v format:".6f"

  fn newGrid nm segs =
  (
    local o = convertToPoly (plane length:20 width:20 lengthsegs:segs widthsegs:segs mapcoords:true pos:[0,0,0])
    o.name = nm
    o
  )

  fn newQuad nm =
  (
    local o = newGrid nm 1
    polyop.setVert o 1 [0,0,0]
    polyop.setVert o 2 [12,0,0]
    polyop.setVert o 3 [1,11,0]
    polyop.setVert o 4 [10,9,0]
    update o
    o
  )

  fn colorize o ch cols =
  (
    polyop.setMapSupport o ch true
    polyop.setNumMapVerts o ch 4
    for i = 1 to 4 do polyop.setMapVert o ch i cols[i]
    polyop.setMapFace o ch 1 (polyop.getFaceVerts o 1)
  )

  fn newColored nm =
  (
    local o = newQuad nm
    colorize o 0 #([1,0,0], [0,1,0], [0,0,1], [1,1,1])
    colorize o -1 #([0.2,0.4,0.6], [0.8,0.1,0.3], [0.5,0.5,0], [0,0,0])
    colorize o -2 #([0.1,0.1,0.1], [0.4,0.4,0.4], [0.7,0.7,0.7], [1,1,1])
    update o
    o
  )

  -- у каждого полигона свои map-вершины и свой цвет (швы во всех внутренних вершинах)
  fn seamColors o =
  (
    local cols = #([1,0,0], [0,0,1], [1,1,0], [0,1,1])
    local nf = polyop.getNumFaces o
    polyop.setMapSupport o 0 true
    polyop.setNumMapVerts o 0 (nf * 4)
    local k = 0
    for f = 1 to nf do
    (
      local ids = #()
      for j = 1 to 4 do
      (
        k += 1
        polyop.setMapVert o 0 k cols[f]
        append ids k
      )
      polyop.setMapFace o 0 f ids
    )
    update o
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
    for x in (for n in objects where matchPattern n.name pattern:"T59_*" collect n) do delete x
  )

  fn byColor o tag col r g b ch outS =
  (
    local s = polyop.getVertsByColor o col r g b channel:ch
    format "sel % ch=% col=% thr=%,%,% :" tag ch col r g b to:outS
    for i in s do format " %" i to:outS
    format "\n" to:outS
  )

  fn runCase nm outS chans =
  (
    local o
    case nm of
    (
      "def": (o = newGrid "T59_a" 2; dumpIt o nm outS chans)
      "setV":
      (
        o = newGrid "T59_a" 2
        polyop.setVertColor o 0 #{5} (color 255 0 0)
        polyop.setVertColor o -1 #{5} (color 0 128 255)
        polyop.setVertColor o -2 #{5} (color 128 128 128)
        dumpIt o nm outS chans
      )
      "setF":
      (
        o = newGrid "T59_a" 2
        polyop.setFaceColor o 0 #{1} (color 255 0 0)
        dumpIt o "setF" outS chans
        polyop.setVertColor o 0 #{5} (color 0 255 0)
        dumpIt o "setF_setV" outS chans
      )
      "setF2":
      (
        o = newGrid "T59_a" 2
        polyop.setFaceColor o 0 #{1} (color 255 0 0)
        polyop.setFaceColor o 0 #{2} (color 0 0 255)
        polyop.setFaceColor o -2 #{1} (color 64 64 64)
        dumpIt o nm outS chans
      )
      "seam":
      (
        o = newGrid "T59_a" 2
        seamColors o
        dumpIt o "seam" outS chans
        byColor o "seam_red" (color 255 0 0) 0 0 0 0 outS
        byColor o "seam_cyan" (color 0 255 255) 0 0 0 0 outS
        polyop.setVertColor o 0 #{5} (color 0 255 0)
        dumpIt o "seam_setV" outS chans
        seamColors o
        polyop.setFaceColor o 0 #{1} (color 128 0 128)
        dumpIt o "seam_setF" outS chans
      )
      "byColor":
      (
        o = newGrid "T59_a" 2
        byColor o "fresh_white" (color 255 255 255) 0 0 0 0 outS
        local cols = #(color 100 100 100, color 110 100 100, color 111 100 100, color 90 90 90, color 110 110 110, color 89 100 100, color 100 100 111, color 200 0 0, color 100 100 100)
        for ch in #(0, -1, -2) do
          for i = 1 to 9 do polyop.setVertColor o ch #{i} cols[i]
        dumpIt o nm outS chans
        for ch in #(0, -1, -2) do
        (
          byColor o "t10" (color 100 100 100) 10 10 10 ch outS
          byColor o "t0" (color 100 100 100) 0 0 0 ch outS
          byColor o "tR" (color 100 100 100) 10 0 0 ch outS
          byColor o "t11" (color 100 100 100) 11 11 11 ch outS
          byColor o "t9" (color 100 100 100) 9.5 9.5 9.5 ch outS
        )
      )
      "divEdge": (o = newColored "T59_a"; polyop.divideEdge o (edgeBy o 1 2) 0.25; dumpIt o nm outS chans)
      "divFace": (o = newColored "T59_a"; polyop.divideFace o 1 [3,2,0]; dumpIt o nm outS chans)
      "slice": (o = newColored "T59_a"; polyop.slice o #{1} (ray [4,0,0] [1,0,0]); dumpIt o nm outS chans)
      "connect":
      (
        o = newColored "T59_a"
        selLevel o 2
        o.EditablePoly.SetSelection #Edge #{}
        polyop.setEdgeSelection o #{edgeBy o 1 2, edgeBy o 3 4}
        o.connectEdgeSegments = 2
        o.EditablePoly.ButtonOp #ConnectEdges
        dumpIt o nm outS chans
      )
      "tess": (o = newColored "T59_a"; selLevel o 0; o.EditablePoly.Tessellate #Object; dumpIt o nm outS chans)
      "msmooth": (o = newColored "T59_a"; selLevel o 0; o.EditablePoly.MeshSmooth #Object; dumpIt o nm outS chans)
      "inset":
      (
        o = newColored "T59_a"
        selLevel o 4
        polyop.setFaceSelection o #{1}
        o.insetAmount = 2.0
        o.EditablePoly.ButtonOp #Inset
        dumpIt o nm outS chans
      )
      "extrude": (o = newColored "T59_a"; polyop.extrudeFaces o #{1} 3.0; dumpIt o nm outS chans)
      "chamfer": (o = newColored "T59_a"; polyop.chamferVerts o #{1} 3.0; dumpIt o nm outS chans)
      "collapseV": (o = newColored "T59_a"; polyop.collapseVerts o #{1, 2}; dumpIt o nm outS chans)
      "collapseE": (o = newColored "T59_a"; polyop.collapseEdges o #{edgeBy o 1 2}; dumpIt o nm outS chans)
      "weld": (o = newColored "T59_a"; polyop.weldVerts o 1 2 [3,0,0]; dumpIt o nm outS chans)
      "collapseF": (o = newGrid "T59_a" 2; seamColors o; polyop.collapseFaces o #{1}; dumpIt o nm outS chans)
      "weldSeam": (o = newGrid "T59_a" 2; seamColors o; polyop.weldVerts o 1 2 [-5,-10,0]; dumpIt o nm outS chans)
      "sliceSeam": (o = newGrid "T59_a" 2; seamColors o; polyop.slice o #{1,2,3,4} (ray [-4,0,0] [1,0,0]); dumpIt o nm outS chans)
      "removeSeam": (o = newGrid "T59_a" 2; seamColors o; selLevel o 1; polyop.setVertSelection o #{5}; o.EditablePoly.ButtonOp #Remove; dumpIt o nm outS chans)
      "attach":
      (
        local a = newQuad "T59_a"
        local b = newColored "T59_b"
        move b [20,0,0]
        polyop.attach a b
        dumpIt a "attach_plain_colored" outS chans
        clearT()
        a = newColored "T59_a"
        b = newQuad "T59_b"
        move b [20,0,0]
        polyop.attach a b
        dumpIt a "attach_colored_plain" outS chans
      )
    )
  )

  makeDir @"C:\MaxDumps" all:true
  outS = createFile @"C:\MaxDumps\test59.txt"
  for nm in #("def", "setV", "setF", "setF2", "seam", "byColor", "divEdge", "divFace", "slice", "connect", "tess", "msmooth", "inset", "extrude", "chamfer", "collapseV", "collapseE", "weld", "collapseF", "weldSeam", "sliceSeam", "removeSeam", "attach") do
  (
    clearT()
    try (runCase nm outS chans)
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
  format "test59: готово, ошибок: %\n" errCount
)
