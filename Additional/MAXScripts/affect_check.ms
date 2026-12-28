local_path = (getDir #temp) + "\\affect_check.txt"
f = createFile local_path
for pb in #([0,0],[0,1],[1,0],[-1,0],[0,-1]) do
(
    format "pinch=% bubble=%\n" pb.x pb.y to:f
    for d in #(0,1,2,4,6,8,10,12,14,16,18,19,19.9,20) do
        format "d=%\tw=%\n" d (affectRegionVal d 20.0 pb.x pb.y) to:f
)
close f
format "Saved: %\n" local_path
