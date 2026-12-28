-- test45.ms : Material ID / Smoothing Groups (Auto Smooth, Select By SG/ID, Set/Clear SG, Set ID)
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test45.txt
-- Удаляет только те объекты, которые создал сам.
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

  fn makeStrip angs =
  (
    local n = angs.count + 1
    local o = convertToPoly (plane length:1 width:n lengthsegs:1 widthsegs:n mapcoords:true pos:[0,0,0])
    local x = 0.0, z = 0.0, a = 0.0
    for i = 1 to (n + 1) do
    (
      polyop.setVert o i [x, -0.5, z]
      polyop.setVert o (i + n + 1) [x, 0.5, z]
      if i <= n do
      (
        if i > 1 do a += angs[i - 1]
        x += cos a
        z += sin a
      )
    )
    o
  )

  fn newScene kind =
  (
    local o
    case kind of
    (
      #strip: o = makeStrip #(10, 30, 44, 46, 80, 120)
      #strip45: o = makeStrip #(45, -45, 90, -90, 30)
      #box: o = convertToPoly (box length:2 width:2 height:2 mapcoords:true pos:[0,0,0])
      #cyl: o = convertToPoly (cylinder radius:1 height:1 sides:18 heightsegs:2 capsegs:1 smooth:false pos:[0,0,0])
      #cone: o = convertToPoly (cone radius1:1 radius2:0 height:0.4 sides:8 heightsegs:1 capsegs:1 smooth:false pos:[0,0,0])
      #two:
      (
        o = convertToPoly (box length:2 width:2 height:2 mapcoords:true pos:[0,0,0])
        local b2 = convertToPoly (box length:2 width:2 height:2 mapcoords:true pos:[5,0,0])
        polyop.attach o b2
      )
      #bump:
      (
        o = convertToPoly (plane length:6 width:6 lengthsegs:3 widthsegs:3 mapcoords:true pos:[0,0,0])
        polyop.setVert o 6 [-1,-1,1.0]
        polyop.setVert o 11 [1,1,-0.7]
      )
      #flat:
      (
        o = convertToPoly (plane length:6 width:6 lengthsegs:3 widthsegs:3 mapcoords:true pos:[0,0,0])
        local sgs = #(1, 2, 3, 4, 0, 6, 5, 8, 9)
        local ids = #(1, 2, 3, 1, 2, 3, 4, 4, 1)
        for f = 1 to 9 do
        (
          polyop.setFaceSmoothGroup o #{f} sgs[f]
          polyop.setFaceMatID o #{f} ids[f]
        )
      )
    )
    o
  )

  fn startCase o lvl sel =
  (
    max modify mode
    select o
    subobjectLevel = lvl
    if lvl == 4 or lvl == 5 then polyop.setFaceSelection o sel else polyop.setFaceSelection o #{}
  )

  -- Auto Smooth: сцена, порог, уровень, выделение, предварительные SG (-1 = не трогать), способ
  fn autoCase outS tag kind thr lvl sel preSG via =
  (
    local o = newScene kind
    if preSG >= 0 do polyop.setFaceSmoothGroup o #all preSG
    update o
    startCase o lvl sel
    o.autoSmoothThreshold = thr
    format "case % scene=% thr=% level=% sel=% preSG=% via=%\n" tag kind (o.autoSmoothThreshold) lvl sel preSG via to:outS
    dumpPolyObj o outS (tag + " before")
    case via of
    (
      #fn: o.EditablePoly.autosmooth()
      #btn: o.EditablePoly.ButtonOp #Autosmooth
    )
    update o
    format "res %\n" tag to:outS
    subobjectLevel = 0
    dumpPolyObj o outS (tag + " after")
    delete o
  )

  fn opCase outS tag lvl sel op =
  (
    local o = newScene #flat
    update o
    startCase o lvl sel
    format "case % level=% sel=% op=%\n" tag lvl sel op to:outS
    dumpPolyObj o outS (tag + " before")
    local ep = o.EditablePoly
    case op of
    (
      #sg1: ep.selectBySmoothGroup 1
      #sg3: ep.selectBySmoothGroup 3
      #sg3keep: ep.selectBySmoothGroup 3 clearCurrentSelection:false
      #sg0: ep.selectBySmoothGroup 0
      #id0: ep.selectByMaterial 0
      #id1keep: ep.selectByMaterial 1 clearCurrentSelection:false
      #id9: ep.selectByMaterial 9
      #add4: ep.setSmoothingGroups 4 4 1
      #rem1: ep.setSmoothingGroups 0 1 1
      #mask: ep.setSmoothingGroups 1 3 1
      #clrFn: ep.setSmoothingGroups 0 -1 1
      #clrBtn: ep.ButtonOp #ClearSmoothingGroups
      #mat4: ep.setMaterialIndex 4 1
      #bit32: ep.setSmoothingGroups -2147483648 -2147483648 1
      #query:
      (
        local anyB = 0, allB = 0, det = false
        ep.getSmoothingGroups 1 &anyB &allB
        local mi = ep.getMaterialIndex &det
        format "query any=% all=% mat=% det=%\n" anyB allB mi det to:outS
      )
    )
    update o
    format "res %\n" tag to:outS
    subobjectLevel = 0
    dumpPolyObj o outS (tag + " after")
    delete o
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test45.txt"

  local auto = #(
    #("a_strip45t", #strip, 45.0, 0, #{}, 0, #fn),
    #("a_strip45b", #strip, 45.0, 0, #{}, 0, #btn),
    #("a_strip44", #strip, 44.0, 0, #{}, 0, #fn),
    #("a_eq45", #strip45, 45.0, 0, #{}, 0, #fn),
    #("a_eq90", #strip45, 90.0, 0, #{}, 0, #fn),
    #("a_eq30", #strip45, 30.0, 0, #{}, 0, #fn),
    #("a_box45", #box, 45.0, 0, #{}, -1, #fn),
    #("a_box89", #box, 89.0, 0, #{}, 0, #fn),
    #("a_box91", #box, 91.0, 0, #{}, 0, #fn),
    #("a_cyl45", #cyl, 45.0, 0, #{}, -1, #fn),
    #("a_cyl15", #cyl, 15.0, 0, #{}, 0, #fn),
    #("a_cone45", #cone, 45.0, 0, #{}, 0, #fn),
    #("a_cone20", #cone, 20.0, 0, #{}, 0, #fn),
    #("a_two", #two, 45.0, 0, #{}, 0, #fn),
    #("a_bump20", #bump, 20.0, 0, #{}, 0, #fn),
    #("a_bump10", #bump, 10.0, 0, #{}, 0, #fn),
    #("a_pre1", #strip, 45.0, 0, #{}, 1, #fn),
    #("a_sel_box", #box, 91.0, 4, #{1,3}, -1, #fn),
    #("a_sel_strip", #strip, 45.0, 4, #{2,3,4}, 1, #fn),
    #("a_sel_strip2", #strip, 45.0, 4, #{2,3,4}, 2, #fn),
    #("a_lvl4none", #strip, 45.0, 4, #{}, 0, #fn),
    #("a_elem", #two, 91.0, 5, #{1..6}, -1, #fn))

  local ops = #(
    #("s_sg1", 4, #{5}, #sg1),
    #("s_sg3", 4, #{5}, #sg3),
    #("s_sg3keep", 4, #{5}, #sg3keep),
    #("s_sg0", 4, #{1}, #sg0),
    #("s_id0", 4, #{5}, #id0),
    #("s_id1keep", 4, #{5}, #id1keep),
    #("s_id9", 4, #{5}, #id9),
    #("w_add4", 4, #{1,5,8}, #add4),
    #("w_rem1", 4, #{1,3,7}, #rem1),
    #("w_mask", 4, #{2,4,6}, #mask),
    #("w_clrFn", 4, #{1,2,3}, #clrFn),
    #("w_clrBtn", 4, #{1,2,3}, #clrBtn),
    #("w_clrLvl0", 0, #{}, #clrBtn),
    #("w_bit32", 4, #{1,5}, #bit32),
    #("w_mat4", 4, #{2,5}, #mat4),
    #("w_mat4none", 4, #{}, #mat4),
    #("w_mat4lvl0", 0, #{}, #mat4),
    #("q_one", 4, #{3}, #query),
    #("q_mix", 4, #{3,6,7}, #query),
    #("q_same", 4, #{1,4}, #query),
    #("q_none", 4, #{}, #query))

  for c in auto do
  (
    local existing = objects as array
    local tag = c[1]
    try (autoCase outF tag c[2] c[3] c[4] c[5] c[6] c[7])
    catch
    (
      format "!!! ERROR % : %\n" tag (getCurrentException()) to:outF
      format "ОШИБКА в %: %\n" tag (getCurrentException())
      errCount += 1
      removeMade existing
    )
  )

  for c in ops do
  (
    local existing = objects as array
    local tag = c[1]
    try (opCase outF tag c[2] c[3] c[4])
    catch
    (
      format "!!! ERROR % : %\n" tag (getCurrentException()) to:outF
      format "ОШИБКА в %: %\n" tag (getCurrentException())
      errCount += 1
      removeMade existing
    )
  )

  format "END errors=%\n" errCount to:outF
  close outF
  format "test45: ошибок %. Файл C:\\MaxDumps\\test45.txt\n" errCount
)
