-- test46.ms : Auto Smooth с выделенными гранями (короткий дамп)
-- Запуск: Scripting > Run Script. Результат: C:\MaxDumps\test46.txt
-- Удаляет только те объекты, которые создал сам.
(
  local outF
  local errCount = 0

  fn num v = formattedPrint v format:".6f"
  fn pstr p = (num p.x) + " " + (num p.y) + " " + (num p.z)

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
      #diag: o = convertToPoly (plane length:6 width:6 lengthsegs:3 widthsegs:3 mapcoords:true pos:[0,0,0])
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

  fn sgList o =
  (
    for f = 1 to (polyop.getNumFaces o) collect (polyop.getFaceSmoothGroup o f)
  )

  -- sel = undefined значит "все грани"; preSG = -1 не трогать
  fn autoCase outS tag kind thr lvl sel preSG via =
  (
    local o = newScene kind
    local s = sel
    if s == undefined do s = #{1..(polyop.getNumFaces o)}
    if preSG >= 0 do polyop.setFaceSmoothGroup o #all preSG
    if kind == #diag do
    (
      polyop.setFaceSmoothGroup o #all 0
      polyop.setFaceSmoothGroup o #{1,3,7,9} 1
    )
    if kind == #two and tag == "b_far" do
    (
      polyop.setFaceSmoothGroup o #all 0
      polyop.setFaceSmoothGroup o #{7..12} 1
    )
    update o
    max modify mode
    select o
    subobjectLevel = lvl
    polyop.setFaceSelection o s
    o.autoSmoothThreshold = thr
    format "case % thr=% level=% sel=% via=%\n" tag (o.autoSmoothThreshold) lvl s via to:outS
    for i = 1 to (polyop.getNumVerts o) do format "v % %\n" i (pstr (polyop.getVert o i)) to:outS
    for f = 1 to (polyop.getNumFaces o) do format "f % % %\n" f (polyop.getFaceSmoothGroup o f) (polyop.getFaceVerts o f) to:outS
    case via of
    (
      #fn: o.EditablePoly.autosmooth()
      #btn: o.EditablePoly.ButtonOp #Autosmooth
    )
    update o
    format "res %\n" (sgList o) to:outS
    subobjectLevel = 0
    delete o
  )

  makeDir "C:\\MaxDumps"
  outF = createFile "C:\\MaxDumps\\test46.txt"

  local tests = #(
    #("b_strip45", #strip, 45.0, 4, undefined, 0, #fn),
    #("b_strip44", #strip, 44.0, 4, undefined, 0, #fn),
    #("b_strip_btn", #strip, 45.0, 4, undefined, 0, #btn),
    #("b_eq45", #strip45, 45.0, 4, undefined, 0, #fn),
    #("b_eq90", #strip45, 90.0, 4, undefined, 0, #fn),
    #("b_eq30", #strip45, 30.0, 4, undefined, 0, #fn),
    #("b_box45", #box, 45.0, 4, undefined, -1, #fn),
    #("b_box89", #box, 89.0, 4, undefined, 0, #fn),
    #("b_box91", #box, 91.0, 4, undefined, 0, #fn),
    #("b_cyl45", #cyl, 45.0, 4, undefined, -1, #fn),
    #("b_cyl15", #cyl, 15.0, 4, undefined, 0, #fn),
    #("b_cone45", #cone, 45.0, 4, undefined, 0, #fn),
    #("b_cone20", #cone, 20.0, 4, undefined, 0, #fn),
    #("b_two", #two, 45.0, 4, undefined, 0, #fn),
    #("b_bump20", #bump, 20.0, 4, undefined, 0, #fn),
    #("b_bump10", #bump, 10.0, 4, undefined, 0, #fn),
    #("b_flat0", #flat, 0.0, 4, undefined, -1, #fn),
    #("b_center", #flat, 45.0, 4, #{5}, -1, #fn),
    #("b_diag", #diag, 45.0, 4, #{5}, -1, #fn),
    #("b_far", #two, 91.0, 4, #{1..6}, -1, #fn))

  for c in tests do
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

  format "END errors=%\n" errCount to:outF
  close outF
  format "test46: ошибок %. Файл C:\\MaxDumps\\test46.txt\n" errCount
)
