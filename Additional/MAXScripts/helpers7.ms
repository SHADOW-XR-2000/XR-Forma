-- helpers7.ms: dumpAll label
-- Выгружает ВСЕ Editable Poly объекты сцены: poly_dump_<label>_<имя объекта>.txt
-- Требует предварительно загруженный dump_poly.ms (функция dumpPoly).
fn dumpAll label =
(
	local cnt = 0
	for n in objects do
	(
		if classof n == Editable_Poly then
		(
			dumpPoly n (label + "_" + n.name)
			cnt += 1
		)
	)
	format "dumpAll: выгружено объектов: %\n" cnt
)
format "helpers7.ms загружен\n"
