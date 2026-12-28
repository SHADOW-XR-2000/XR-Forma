-- dump_poly.ms
-- Dumps an Editable Poly mesh to a text file (vertices, polygons, Material ID,
-- smoothing groups, map channels 0 and 1) for the 3ds Max clone documentation.
--
-- Usage:
--   1. Scripting > Run Script... and pick this file.
--   2. Select ONE Editable Poly object.
--   3. Open the Listener (F11) and run:  dumpPoly $ "label"
--      The label is a short name without spaces, for example: soft_base
--   4. The file is saved to the folder in the global variable dumpDir
--      (default C:\MaxDumps) as poly_dump_<label>.txt;
--      the full path is printed in the Listener.
--      To use another folder, change the dumpDir line below (or run:
--      dumpDir = "D:\\MyDumps"  in the Listener after loading this script).

global dumpDir
if dumpDir == undefined do dumpDir = "C:\\MaxDumps"
makeDir dumpDir all:true

fn dumpPoly obj label =
(
    if obj == undefined or classof obj != Editable_Poly then
    (
        messageBox "Select ONE object of type Editable Poly." title:"dumpPoly"
        return undefined
    )

    local path = dumpDir + "\\poly_dump_" + label + ".txt"
    local f = createFile path

    format "label=%\n" label to:f
    format "node_transform=%\n" obj.transform to:f

    local nv = polyop.getNumVerts obj
    format "VERTS %\n" nv to:f
    for v = 1 to nv do
    (
        format "%\t%\n" v (polyop.getVert obj v) to:f
    )

    local nf = polyop.getNumFaces obj
    format "FACES %\n" nf to:f
    for p = 1 to nf do
    (
        format "%\t%\tmat=%\tsg=%\n" p (polyop.getFaceVerts obj p) (polyop.getFaceMatID obj p) (polyop.getFaceSmoothGroup obj p) to:f
    )

    -- map channel 0 = vertex colors, 1 = default UV
    for ch = 0 to 1 do
    (
        if polyop.getMapSupport obj ch then
        (
            local nmv = polyop.getNumMapVerts obj ch
            format "MAP % VERTS %\n" ch nmv to:f
            for mv = 1 to nmv do
            (
                format "%\t%\n" mv (polyop.getMapVert obj ch mv) to:f
            )
            format "MAP % FACES\n" ch to:f
            for p = 1 to nf do
            (
                format "%\t%\n" p (polyop.getMapFace obj ch p) to:f
            )
        )
    )

    close f
    format "Saved: %\n" path
    path
)

format "dumpPoly loaded. Folder: %\nUsage: dumpPoly $ \"label\"\n" dumpDir
