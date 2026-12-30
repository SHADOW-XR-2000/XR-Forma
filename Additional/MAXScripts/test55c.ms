-- test55c.ms : ручной замер Preserve UVs и Constraint = Normal в одном окне
-- Запуск: Scripting > Run Script. Дальше всё кнопками. Результат: C:\MaxDumps\test55.txt
-- Удаляет только объекты T55_*, созданные этими тестами.
(
  global t55c_roll, t55c_names, t55c_ids, t55c_start, t55c_num, t55c_find, t55c_skew, t55c_build, t55c_clear, t55c_pick, t55c_moved, t55c_dump
  t55c_names = #("T55_plane_uv", "T55_box_uv", "T55_box_normal")

  fn t55c_num v = formattedPrint v format:".6f"

  fn t55c_find o pt =
  (
    local res = 0
    for i = 1 to (polyop.getNumVerts o) while res == 0 do
      if distance (polyop.getVert o i) (pt + o.pos) < 0.01 do res = i
    res
  )

  fn t55c_skew nm x =
  (
    local o = convertToPoly (box length:20 width:20 height:20 lengthsegs:2 widthsegs:2 heightsegs:2 mapcoords:true pos:[x,0,0])
    o.name = nm
    local a = t55c_find o [0,0,20]
    polyop.moveVert o #{a} [2,1,6]
    update o
    o
  )

  fn t55c_clear =
  (
    try (max create mode) catch ()
    for nm in t55c_names do
    (
      local o = getNodeByName nm
      if o != undefined do delete o
    )
  )

  fn t55c_build =
  (
    t55c_clear()
    local p = convertToPoly (plane length:20 width:20 lengthsegs:2 widthsegs:2 mapcoords:true pos:[0,0,0])
    p.name = t55c_names[1]
    p.preserveUVs = true
    local b = t55c_skew t55c_names[2] 40
    b.preserveUVs = true
    local c = t55c_skew t55c_names[3] 80
    c.constrainType = 3
    t55c_ids = #(t55c_find p [0,0,0], t55c_find b [2,1,26], t55c_find c [2,1,26])
    t55c_start = for k = 1 to 3 collect (polyop.getVert (getNodeByName t55c_names[k]) t55c_ids[k])
    max tool zoomextents all
  )

  fn t55c_pick k =
  (
    local o = getNodeByName t55c_names[k]
    if o == undefined then messageBox "Объект не найден. Нажмите «Пересоздать сцену»."
    else
    (
      max modify mode
      select o
      subObjectLevel = 1
      polyop.setVertSelection o #{t55c_ids[k]}
      max move
      redrawViews()
    )
  )

  fn t55c_moved k =
  (
    local o = getNodeByName t55c_names[k]
    o != undefined and distance (polyop.getVert o t55c_ids[k]) t55c_start[k] > 0.5
  )

  fn t55c_dump =
  (
    local still = for k = 1 to 3 where not (t55c_moved k) collect k
    if still.count > 0 then
    (
      local msg = "Вершина не сдвинута у объектов:"
      for k in still do msg += " " + (k as string)
      msg += ".\nНажмите кнопку объекта и перетащите вершину за стрелки гизмо."
      messageBox msg title:"test55"
    )
    else
    (
      makeDir @"C:\MaxDumps" all:true
      local outF = createFile @"C:\MaxDumps\test55.txt"
      try (subObjectLevel = 0) catch ()
      for k = 1 to 3 do
      (
        local o = getNodeByName t55c_names[k]
        format "obj % preserveUV=% constraint=% moved=% from=%,%,%\n" o.name o.preserveUVs o.constrainType t55c_ids[k] (t55c_num t55c_start[k].x) (t55c_num t55c_start[k].y) (t55c_num t55c_start[k].z) to:outF
        for i = 1 to (polyop.getNumVerts o) do
        (
          local v = polyop.getVert o i
          format "v % % % %\n" i (t55c_num v.x) (t55c_num v.y) (t55c_num v.z) to:outF
        )
        for f = 1 to (polyop.getNumFaces o) do
        (
          format "f % :" f to:outF
          for v in (polyop.getFaceVerts o f) do format " %" v to:outF
          format " uv" to:outF
          for t in (polyop.getMapFace o 1 f) do
          (
            local q = polyop.getMapVert o 1 t
            format " %:%,%" t (t55c_num q.x) (t55c_num q.y) to:outF
          )
          format "\n" to:outF
        )
      )
      format "END errors=0\n" to:outF
      close outF
      t55c_clear()
      messageBox "Готово: C:\\MaxDumps\\test55.txt" title:"test55"
    )
  )

  rollout t55c_roll "test55: Preserve UVs" width:260
  (
    label l1 "Нажмите кнопку, перетащите вершину 1 раз."
    button b1 "1. Плоскость" width:220 height:28
    button b2 "2. Куб" width:220 height:28
    button b3 "3. Куб (Normal)" width:220 height:28
    button bDump "4. Записать дамп" width:220 height:32
    button bNew "Пересоздать сцену" width:220
    on b1 pressed do t55c_pick 1
    on b2 pressed do t55c_pick 2
    on b3 pressed do t55c_pick 3
    on bDump pressed do t55c_dump()
    on bNew pressed do t55c_build()
  )

  try (destroyDialog t55c_roll) catch ()
  t55c_build()
  createDialog t55c_roll
)
