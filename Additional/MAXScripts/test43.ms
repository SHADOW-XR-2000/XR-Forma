-- test43.ms : Remove Isolated Vertices, Remove Unused Map Verts, Grid Align, View Align
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test43.txt
-- Удаляет только те объекты, которые создал сам. Вид активного вьюпорта меняет и в конце возвращает.
(
  local outF
  local errCount = 0

  fn num v = formattedPrint v format:".6f"
  fn pstr p = (num p.x) + " " + (num p.y) + " " + (num p.z)

  fn dumpPolyObj o outS tag =
  (
    local nv = polyop.getNumVerts o
    local nf = polyop.getNumFaces o
    local dead = #{}
    try (dead = polyop.getDeadFaces o) catch ()
    local deadV = #{}
    try (deadV = polyop.getDeadVerts o) catch ()
    local ne = polyop.getNumEdges o
    local deadE = #{}
    try (deadE = polyop.getDeadEdges o) catch ()
    format "=== % V=% F=% E=% deadV=% deadE=% selV=% selE=% selF=%\n" tag nv nf ne deadV deadE (polyop.getVertSelection o) (polyop.getEdgeSelection o) (polyop.getFaceSelection o) to:outS
    for i = 1 to ne where not deadE[i] do
    (
      local ev = undefined, ef = undefined
      try (ev = polyop.getEdgeVerts o i) catch ()
      try (ef = polyop.getEdgeFaces o i) catch ()
      format "e % verts=% faces=%\n" i ev ef to:outS
    )
    for i = 1 to nv where not deadV[i] do format "v % %\n" i (pstr (polyop.getVert o i)) to:outS
    for f = 1 to nf where not dead[f] do
    (
      local vs = undefined, mid = "?", sg = "?", uvs = "?"
      try (vs = polyop.getFaceVerts o f) catch ()
      try (mid = polyop.getFaceMatID o f) catch ()
      try (sg = polyop.getFaceSmoothGroup o f) catch ()
      try (uvs = polyop.getMapFace o 1 f) catch ()
      format "f % mat=% sg=% verts=% uv=%\n" f mid sg vs uvs to:outS
    )
  )

  fn dumpMaps o outS =
  (
    for ch in #(0,1,2) do
    (
      local ok = false
      try (ok = polyop.getMapSupport o ch) catch ()
      if ok do
      (
        local n = polyop.getNumMapVerts o ch
        format "mapchan % n=%\n" ch n to:outS
        for i = 1 to n do format "m % % %\n" ch i (pstr (polyop.getMapVert o ch i)) to:outS
        for f = 1 to (polyop.getNumFaces o) do
        (
          local mf = undefined
          try (mf = polyop.getMapFace o ch f) catch ()
          if mf != undefined do format "mf % % %\n" ch f mf to:outS
        )
      )
    )
  )

  fn removeMade existing =
  (
    try (subobjectLevel = 0) catch ()
    local made = for n in (objects as array) where (findItem existing n) == 0 collect n
    delete made
  )

  fn newScene kind =
  (
    local o
    if kind == #cube then
      o = convertToPoly (box length:2 width:2 height:2 mapcoords:true pos:[0,0,0])
    else
    (
      o = convertToPoly (plane length:6 width:6 lengthsegs:3 widthsegs:3 mapcoords:true pos:[0,0,0])
      if kind == #bump do
      (
        polyop.setVert o 6 [-1,-1,1.0]
        polyop.setVert o 11 [1,1,-0.7]
      )
    )
    o
  )

  fn isoCase outS tag variant lvl sel via =
  (
    local o = newScene #flat
    -- второй канал карты
    polyop.setMapSupport o 2 true
    polyop.defaultMapFaces o 2
    if variant == #created or variant == #both do
    (
      polyop.createVert o [5,0,0]
      polyop.createVert o [6,1,2]
    )
    if variant == #deleted or variant == #both do
      polyop.deleteFaces o #{1,5} delIsoVerts:false
    if variant == #mapextra or variant == #both do
    (
      for ch in #(1,2) do
      (
        local n = polyop.getNumMapVerts o ch
        polyop.setNumMapVerts o ch (n + 2) keep:true
        polyop.setMapVert o ch (n + 1) [0.11, 0.22, 0]
        polyop.setMapVert o ch (n + 2) [0.33, 0.44, 0]
      )
    )
    update o
    format "case % variant=% level=% sel=% via=%\n" tag variant lvl sel via to:outS
    dumpPolyObj o outS (tag + " before")
    dumpMaps o outS
    max modify mode
    select o
    subobjectLevel = lvl
    case lvl of
    (
      1: polyop.setVertSelection o sel
      4: polyop.setFaceSelection o sel
      default: ()
    )
    case via of
    (
      #isoBtn: o.EditablePoly.ButtonOp #RemoveIsoVerts
      #isoFn: o.EditablePoly.deleteIsoVerts()
      #mapBtn: o.EditablePoly.ButtonOp #RemoveIsoMapVerts
      #mapFn: o.EditablePoly.DeleteIsoMapVerts()
    )
    update o
    format "res %\n" tag to:outS
    subobjectLevel = 0
    dumpPolyObj o outS (tag + " after")
    dumpMaps o outS
    delete o
  )

  fn alignCase outS tag kind view lvl sel xform btn =
  (
    local o = newScene kind
    if xform do
    (
      rotate o (eulerangles 20 30 40)
      scale o [1.5, 1.0, 0.5]
      move o [3, 4, 5]
    )
    case view of
    (
      #top: viewport.setType #view_top
      #front: viewport.setType #view_front
      #left: viewport.setType #view_left
      #user: (viewport.setType #view_iso_user; viewport.rotate (eulerangles 35 15 25))
    )
    max modify mode
    select o
    subobjectLevel = lvl
    case lvl of
    (
      1: polyop.setVertSelection o sel
      2: polyop.setEdgeSelection o sel
      4: polyop.setFaceSelection o sel
      default: ()
    )
    completeRedraw()
    format "case % scene=% view=% level=% sel=% xform=% btn=%\n" tag kind view lvl sel xform btn to:outS
    format "objtm %\n" o.transform to:outS
    format "viewtm %\n" (viewport.getTM()) to:outS
    format "viewtype %\n" (viewport.getType()) to:outS
    dumpPolyObj o outS (tag + " before")
    case btn of
    (
      #grid: o.EditablePoly.ButtonOp #AlignGrid
      #view: o.EditablePoly.ButtonOp #AlignView
    )
    update o
    format "res %\n" tag to:outS
    subobjectLevel = 0
    dumpPolyObj o outS (tag + " after")
    delete o
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test43.txt"

  local oldType = viewport.getType()
  local oldTM = viewport.getTM()

  -- tag, что сделать изолированным, уровень, выделение, вызов
  local iso = #(
    #("iv_created", #created, 0, #{}, #isoBtn),
    #("iv_deleted", #deleted, 0, #{}, #isoBtn),
    #("iv_both", #both, 1, #{}, #isoBtn),
    #("iv_sel", #both, 1, #{17}, #isoBtn),
    #("iv_face", #both, 4, #{2}, #isoBtn),
    #("iv_fn", #both, 0, #{}, #isoFn),
    #("mv_extra", #mapextra, 0, #{}, #mapBtn),
    #("mv_deleted", #deleted, 0, #{}, #mapBtn),
    #("mv_both", #both, 1, #{17}, #mapBtn),
    #("mv_fn", #both, 0, #{}, #mapFn))

  -- tag, сцена, вид, уровень, выделение, трансформ объекта, кнопка
  local align = #(
    #("g_top", #bump, #top, 1, #{6,7,11}, false, #grid),
    #("g_front", #bump, #front, 1, #{6,7,11}, false, #grid),
    #("g_left", #bump, #left, 1, #{6,7,11}, false, #grid),
    #("g_user", #bump, #user, 1, #{6,7,11}, false, #grid),
    #("g_xf", #cube, #top, 1, #{5,6,8}, true, #grid),
    #("g_xf_front", #cube, #front, 4, #{2}, true, #grid),
    #("g_edge", #cube, #top, 2, #{5}, true, #grid),
    #("g_obj", #cube, #top, 0, #{}, true, #grid),
    #("v_top", #bump, #top, 1, #{6,7,11}, false, #view),
    #("v_front", #bump, #front, 1, #{6,7,11}, false, #view),
    #("v_left", #bump, #left, 1, #{6,7,11}, false, #view),
    #("v_user", #bump, #user, 1, #{6,7,11}, false, #view),
    #("v_xf", #cube, #top, 1, #{5,6,8}, true, #view),
    #("v_xf_user", #cube, #user, 4, #{2}, true, #view),
    #("v_edge", #cube, #front, 2, #{5}, true, #view),
    #("v_obj", #cube, #user, 0, #{}, true, #view))

  for c in iso do
  (
    local existing = objects as array
    local tag = c[1]
    try (isoCase outF tag c[2] c[3] c[4] c[5])
    catch
    (
      format "!!! ERROR % : %\n" tag (getCurrentException()) to:outF
      format "ОШИБКА в %: %\n" tag (getCurrentException())
      errCount += 1
      removeMade existing
    )
  )

  for c in align do
  (
    local existing = objects as array
    local tag = c[1]
    try (alignCase outF tag c[2] c[3] c[4] c[5] c[6] c[7])
    catch
    (
      format "!!! ERROR % : %\n" tag (getCurrentException()) to:outF
      format "ОШИБКА в %: %\n" tag (getCurrentException())
      errCount += 1
      removeMade existing
    )
  )

  try (viewport.setType oldType; viewport.setTM oldTM) catch ()
  completeRedraw()

  format "END errors=%\n" errCount to:outF
  close outF
  messageBox ("Тест 43 готов. Ошибок: " + (errCount as string) + "\nФайл: C:\\MaxDumps\\test43.txt") title:"Test 43"
)
