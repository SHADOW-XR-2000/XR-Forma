//! Операции над рёбрами и границами: Connect (segments / pinch / slide), Chamfer, Bridge.

use super::{edge_key, Mesh};
use glam::Vec3;
use std::collections::{HashMap, HashSet};

/// Параметры Bridge (значения полей caddy).
#[derive(Clone, Copy, Debug)]
pub struct BridgeParams {
    pub segments: u32,
    /// Сужение/расширение средних колец, % (0 — прямой пояс).
    pub taper: f32,
    /// Смещение средних колец к одной из границ, 0..100 (50 — по центру).
    pub bias: f32,
    /// Сдвиг соответствия вершин на первой / второй границе (в вершинах).
    pub twist1: i32,
    pub twist2: i32,
}

impl Default for BridgeParams {
    fn default() -> Self {
        Self { segments: 1, taper: 0.0, bias: 50.0, twist1: 0, twist2: 0 }
    }
}

impl Mesh {
    /// Connect: на каждом выбранном ребре появляется `segments` вершин; `pinch` (%) сдвигает их
    /// к центру ребра (положительное) или от него, `slide` (%) смещает все вдоль ребра. В грани
    /// с ровно двумя выбранными рёбрами вершины соединяются парами, грань делится на
    /// `segments + 1` частей. В остальных гранях вершины просто вставляются в контур.
    /// Возвращает новые рёбра-соединения.
    pub fn connect_edges_ex(&mut self, edges: &[(u32, u32)], segments: u32, pinch: f32, slide: f32) -> Vec<(u32, u32)> {
        let n = segments.clamp(1, 64) as usize;
        let existing: HashSet<(u32, u32)> = self.edges.iter().map(|e| edge_key(e[0], e[1])).collect();
        let mut sel: Vec<(u32, u32)> =
            edges.iter().map(|&(a, b)| edge_key(a, b)).filter(|e| existing.contains(e)).collect();
        sel.sort_unstable();
        sel.dedup();
        if sel.is_empty() {
            return Vec::new();
        }
        // Вершины на ребре (ключ (min, max)), по порядку от min к max.
        let mut pts: HashMap<(u32, u32), Vec<u32>> = HashMap::new();
        for e in &sel {
            let (p0, p1) = (self.positions[e.0 as usize], self.positions[e.1 as usize]);
            let mut ids = Vec::with_capacity(n);
            for i in 0..n {
                let t = (i + 1) as f32 / (n + 1) as f32;
                let t = 0.5 + (t - 0.5) * (1.0 - pinch / 100.0);
                let t = (t + slide / 100.0).clamp(0.01, 0.99);
                self.positions.push(p0.lerp(p1, t));
                ids.push((self.positions.len() - 1) as u32);
            }
            pts.insert(*e, ids);
        }
        let mut new_edges = Vec::new();
        let faces = std::mem::take(&mut self.faces);
        for f in faces {
            let mut ring: Vec<u32> = Vec::new();
            // Для каждой выбранной стороны грани — кольцевые индексы её вставленных вершин.
            let mut groups: Vec<Vec<usize>> = Vec::new();
            for k in 0..f.len() {
                let (a, b) = (f[k], f[(k + 1) % f.len()]);
                ring.push(a);
                if let Some(ids) = pts.get(&edge_key(a, b)) {
                    let mut g = Vec::new();
                    let ordered: Vec<u32> = if a < b { ids.clone() } else { ids.iter().rev().copied().collect() };
                    for id in ordered {
                        g.push(ring.len());
                        ring.push(id);
                    }
                    groups.push(g);
                }
            }
            if groups.len() == 2 {
                let (ga, gb) = (&groups[0], &groups[1]);
                // Соединение i: i-я вершина первой стороны с (n-1-i)-й второй.
                let ia: Vec<usize> = ga.clone();
                let ib: Vec<usize> = (0..n).map(|i| gb[n - 1 - i]).collect();
                for i in 0..n {
                    new_edges.push(edge_key(ring[ia[i]], ring[ib[i]]));
                }
                // Первая часть: от последней вершины второй стороны через начало контура.
                let mut first: Vec<u32> = ring[ib[0]..].to_vec();
                first.extend_from_slice(&ring[..=ia[0]]);
                self.faces.push(first);
                for i in 0..n - 1 {
                    let mut mid: Vec<u32> = ring[ia[i]..=ia[i + 1]].to_vec();
                    mid.extend_from_slice(&ring[ib[i + 1]..=ib[i]]);
                    self.faces.push(mid);
                }
                self.faces.push(ring[ia[n - 1]..=ib[n - 1]].to_vec());
            } else {
                self.faces.push(ring);
            }
        }
        self.rebuild_edges();
        new_edges.sort_unstable();
        new_edges.dedup();
        new_edges
    }

    /// Chamfer рёбер (тип Quad, один сегмент): каждое выбранное ребро заменяется узкой гранью,
    /// соседние грани отступают от него на `amount`. Рёбра, у которых конец — граничная
    /// или непарная вершина, пропускаются. Возвращает число обработанных рёбер.
    pub fn chamfer_edges(&mut self, edges: &[(u32, u32)], amount: f32) -> usize {
        self.chamfer_edges_ex(edges, amount, 1, 0.5, false)
    }

    /// Chamfer с `segments` полосами; `depth` 0..1 задаёт профиль (0 — плоский срез, 0.5 — дуга окружности,
    /// больше — выпуклее); `open` — не создавать полигоны фаски (остаётся отверстие).
    pub fn chamfer_edges_ex(&mut self, edges: &[(u32, u32)], amount: f32, segments: u32, depth: f32, open: bool) -> usize {
        let segments = segments.max(1) as usize;
        let depth = depth.clamp(0.0, 1.0);
        if amount <= 0.0 {
            return 0;
        }
        let nv = self.positions.len();
        // Грани у каждой вершины и «циклы» вокруг вершины.
        let mut at: Vec<Vec<usize>> = vec![Vec::new(); nv];
        for (i, f) in self.faces.iter().enumerate() {
            for &v in f {
                at[v as usize].push(i);
            }
        }
        let corner = |f: &[u32], v: u32| -> Option<(u32, u32)> {
            let k = f.iter().position(|&x| x == v)?;
            Some((f[(k + f.len() - 1) % f.len()], f[(k + 1) % f.len()]))
        };
        // Цикл вокруг вершины: грани в порядке обхода и соседи p_i (prev каждой грани).
        let cycle = |v: u32, mesh: &Mesh| -> Option<Vec<(usize, u32, u32)>> {
            let fs = &at[v as usize];
            if fs.is_empty() {
                return None;
            }
            let (p0, _) = corner(&mesh.faces[fs[0]], v)?;
            let mut out = Vec::new();
            let mut cur = fs[0];
            let mut guard = 0;
            loop {
                let (p, n) = corner(&mesh.faces[cur], v)?;
                out.push((cur, p, n));
                // Следующая грань: та, у которой prev == n.
                let next = fs.iter().copied().find(|&g| g != cur && corner(&mesh.faces[g], v).is_some_and(|(pp, _)| pp == n))?;
                cur = next;
                guard += 1;
                if cur == fs[0] {
                    if n == p0 || out.len() == fs.len() {
                        break;
                    }
                }
                if guard > fs.len() + 1 {
                    return None;
                }
            }
            (out.len() == fs.len()).then_some(out)
        };

        let mut sel: HashSet<(u32, u32)> = HashSet::new();
        let existing: HashSet<(u32, u32)> = self.edges.iter().map(|e| edge_key(e[0], e[1])).collect();
        for &(a, b) in edges {
            let k = edge_key(a, b);
            if existing.contains(&k) {
                sel.insert(k);
            }
        }
        // Вершины концов выбранных рёбер; все должны иметь замкнутый цикл граней.
        let mut cycles: HashMap<u32, Vec<(usize, u32, u32)>> = HashMap::new();
        let mut verts: Vec<u32> = sel.iter().flat_map(|&(a, b)| [a, b]).collect();
        verts.sort_unstable();
        verts.dedup();
        let mut bad: HashSet<u32> = HashSet::new();
        for &v in &verts {
            match cycle(v, self) {
                Some(c) if c.len() >= 3 => {
                    cycles.insert(v, c);
                }
                _ => {
                    bad.insert(v);
                }
            }
        }
        sel.retain(|&(a, b)| !bad.contains(&a) && !bad.contains(&b));
        if sel.is_empty() {
            return 0;
        }
        let is_sel = |a: u32, b: u32| sel.contains(&edge_key(a, b));
        let verts: Vec<u32> = verts.into_iter().filter(|v| !bad.contains(v) && sel.iter().any(|&(a, b)| a == *v || b == *v)).collect();

        let pos = self.positions.clone();
        let along = |v: u32, x: u32| -> Vec3 {
            let d = pos[x as usize] - pos[v as usize];
            let len = d.length();
            if len < 1e-9 { Vec3::ZERO } else { d / len * amount.min(len * 0.49) }
        };
        let mut new_pos: Vec<Vec3> = Vec::new();
        let base = nv as u32;
        let alloc = |p: Vec3, new_pos: &mut Vec<Vec3>| -> u32 {
            new_pos.push(p);
            base + (new_pos.len() - 1) as u32
        };

        // Замена угла (грань, вершина) -> последовательность вершин; крышки вершин.
        let mut repl: HashMap<(usize, u32), Vec<u32>> = HashMap::new();
        let mut corner_pt: HashMap<(usize, u32), u32> = HashMap::new(); // одиночная вершина угла (для полос)
        let mut caps: Vec<(u32, Vec<u32>)> = Vec::new();
        // Дуги профиля на концах выбранных рёбер: (ребро, вершина) -> (грань A, грань B, точки от A к B).
        let mut arcs: HashMap<((u32, u32), u32), (usize, usize, Vec<u32>)> = HashMap::new();
        for &v in &verts {
            let cyc = &cycles[&v];
            let m = cyc.len();
            // Точки на несвязанных (невыбранных) рёбрах: ключ — дальний конец ребра.
            let mut edge_pt: HashMap<u32, u32> = HashMap::new();
            for (i, &(_, p, _)) in cyc.iter().enumerate() {
                // ребро E[i] = (v, p_i); соседние грани: F[i-1] (другое ребро E[i-1]) и F[i] (другое E[i+1])
                if is_sel(v, p) {
                    continue;
                }
                let prev_other = cyc[(i + m - 1) % m].1;
                let next_other = cyc[i].2;
                if is_sel(v, prev_other) || is_sel(v, next_other) {
                    let id = alloc(pos[v as usize] + along(v, p), &mut new_pos);
                    edge_pt.insert(p, id);
                }
            }
            // v нужна, если у неё есть невыбранное ребро без точки.
            let keep_v = cyc.iter().any(|&(_, p, _)| !is_sel(v, p) && !edge_pt.contains_key(&p));
            let mut lists: Vec<Vec<u32>> = Vec::new();
            for &(f, p, n) in cyc.iter() {
                let (sa, sb) = (is_sel(v, p), is_sel(v, n));
                let list: Vec<u32> = if sa && sb {
                    // Грань идёт p -> v -> n: смещаем обе стороны внутрь грани на amount и берём их пересечение.
                    let norm = self.face_normal(&self.faces[f]);
                    let d_in = (pos[v as usize] - pos[p as usize]).normalize_or_zero();
                    let d_out = (pos[n as usize] - pos[v as usize]).normalize_or_zero();
                    let n_in = norm.cross(d_in).normalize_or_zero();
                    let n_out = norm.cross(d_out).normalize_or_zero();
                    let lim = along(v, p).length().min(along(v, n).length()).min(amount);
                    let off = (n_in + n_out) / (1.0 + n_in.dot(n_out)).max(0.2) * lim;
                    let id = alloc(pos[v as usize] + off, &mut new_pos);
                    corner_pt.insert((f, v), id);
                    vec![id]
                } else if sa {
                    let id = edge_pt[&n];
                    corner_pt.insert((f, v), id);
                    vec![id]
                } else if sb {
                    let id = edge_pt[&p];
                    corner_pt.insert((f, v), id);
                    vec![id]
                } else {
                    let mut l = Vec::new();
                    if let Some(&id) = edge_pt.get(&p) {
                        l.push(id);
                    }
                    if keep_v {
                        l.push(v);
                    }
                    if let Some(&id) = edge_pt.get(&n) {
                        l.push(id);
                    }
                    l
                };
                lists.push(list.clone());
                repl.insert((f, v), list);
            }
            // Последовательность крышки: между гранями, разделёнными выбранным ребром, — дуга профиля.
            let mut seq: Vec<u32> = Vec::new();
            for i in 0..m {
                let (_, p, _) = cyc[i];
                if segments > 1 && is_sel(v, p) {
                    let (fa, fb) = (cyc[(i + m - 1) % m].0, cyc[i].0);
                    let (ia, ib) = (corner_pt[&(fa, v)], corner_pt[&(fb, v)]);
                    let at_id = |id: u32, np: &Vec<Vec3>| if id < base { pos[id as usize] } else { np[(id - base) as usize] };
                    let (p0, p2, vv) = (at_id(ia, &new_pos), at_id(ib, &new_pos), pos[v as usize]);
                    let (u0, u2) = ((p0 - vv).normalize_or_zero(), (p2 - vv).normalize_or_zero());
                    let half = u0.dot(u2).clamp(-1.0, 1.0).acos() * 0.5;
                    let w = depth * 2.0 * half.sin();
                    let mut pts = Vec::new();
                    for k in 1..segments {
                        let t = k as f32 / segments as f32;
                        let (b0, b1, b2) = ((1.0 - t) * (1.0 - t), 2.0 * w * t * (1.0 - t), t * t);
                        let q = (p0 * b0 + vv * b1 + p2 * b2) / (b0 + b1 + b2);
                        pts.push(alloc(q, &mut new_pos));
                    }
                    seq.extend(pts.iter().copied());
                    arcs.insert((edge_key(v, p), v), (fa, fb, pts));
                }
                seq.extend(lists[i].iter().copied());
            }
            // Крышка вершины: циклическая последовательность без повторов подряд.
            seq.dedup();
            while seq.len() > 1 && seq.first() == seq.last() {
                seq.pop();
            }
            if seq.len() >= 3 {
                caps.push((v, seq));
            }
        }

        // Новые грани: подмена углов; полосы вдоль выбранных рёбер; крышки.
        let old_faces = std::mem::take(&mut self.faces);
        let mut faces_out: Vec<Vec<u32>> = Vec::with_capacity(old_faces.len());
        for (fi, f) in old_faces.iter().enumerate() {
            let mut nf = Vec::new();
            for &v in f {
                match repl.get(&(fi, v)) {
                    Some(l) => nf.extend(l.iter().copied()),
                    None => nf.push(v),
                }
            }
            nf.dedup();
            while nf.len() > 1 && nf.first() == nf.last() {
                nf.pop();
            }
            if nf.len() >= 3 {
                faces_out.push(nf);
            }
        }
        // Полосы.
        let mut owners: HashMap<(u32, u32), Vec<(usize, bool)>> = HashMap::new(); // ребро -> (грань, направление min->max)
        for (fi, f) in old_faces.iter().enumerate() {
            for k in 0..f.len() {
                let (a, b) = (f[k], f[(k + 1) % f.len()]);
                owners.entry(edge_key(a, b)).or_default().push((fi, a < b));
            }
        }
        let mut sel_sorted: Vec<_> = sel.iter().copied().collect();
        sel_sorted.sort_unstable();
        for e in sel_sorted {
            let o = &owners[&e];
            if o.len() != 2 {
                continue;
            }
            // F1 идёт v->w (v = e.0), F2 — w->v.
            let (f1, f2) = if o[0].1 { (o[0].0, o[1].0) } else { (o[1].0, o[0].0) };
            let (v, w) = e;
            let (Some(&c1v), Some(&c1w), Some(&c2v), Some(&c2w)) =
                (corner_pt.get(&(f1, v)), corner_pt.get(&(f1, w)), corner_pt.get(&(f2, v)), corner_pt.get(&(f2, w)))
            else {
                continue;
            };
            if open {
                continue;
            }
            // Ряды вдоль ребра: от стороны грани f1 к стороне f2, на обоих концах.
            let orient = |x: u32, arcs: &HashMap<((u32, u32), u32), (usize, usize, Vec<u32>)>| -> Vec<u32> {
                match arcs.get(&(e, x)) {
                    Some((fa, _, pts)) if *fa == f1 => pts.clone(),
                    Some((_, _, pts)) => pts.iter().rev().copied().collect(),
                    None => Vec::new(),
                }
            };
            let mut rv = vec![c1v];
            rv.extend(orient(v, &arcs));
            rv.push(c2v);
            let mut rw = vec![c1w];
            rw.extend(orient(w, &arcs));
            rw.push(c2w);
            if rv.len() != rw.len() {
                faces_out.push(vec![c1w, c1v, c2v, c2w]);
                continue;
            }
            for k in 0..rv.len() - 1 {
                faces_out.push(vec![rw[k], rv[k], rv[k + 1], rw[k + 1]]);
            }
        }
        // Крышки: ориентируем по сумме нормалей граней вокруг вершины.
        let mut all_pos = pos.clone();
        all_pos.extend(new_pos.iter().copied());
        for (v, mut seq) in caps {
            if open {
                continue;
            }
            let mut n_sum = Vec3::ZERO;
            for &(f, _, _) in &cycles[&v] {
                n_sum += self.face_area_normal(&old_faces[f]);
            }
            let mut c = Vec3::ZERO;
            for i in 0..seq.len() {
                let (a, b) = (all_pos[seq[i] as usize], all_pos[seq[(i + 1) % seq.len()] as usize]);
                c += a.cross(b);
            }
            if c.length() > 1e-3 * amount * amount {
                if c.dot(n_sum) < 0.0 {
                    seq.reverse();
                }
            } else {
                // Вырожденная (плоская) крышка: ориентируем по уже построенным рёбрам, чтобы сетка осталась замкнутой.
                let mut dir: HashSet<(u32, u32)> = HashSet::new();
                for f in faces_out.iter() {
                    for k in 0..f.len() {
                        dir.insert((f[k], f[(k + 1) % f.len()]));
                    }
                }
                let fwd = (0..seq.len()).filter(|&i| dir.contains(&(seq[i], seq[(i + 1) % seq.len()]))).count();
                let bwd = (0..seq.len()).filter(|&i| dir.contains(&(seq[(i + 1) % seq.len()], seq[i]))).count();
                if fwd > bwd {
                    seq.reverse();
                }
            }
            faces_out.push(seq);
        }
        self.positions = all_pos;
        self.faces = faces_out;
        self.compact_vertices();
        sel.len()
    }

    /// Упорядоченные петли границ (в направлении «крышки») из выбранных граничных рёбер.
    pub fn border_loops(&self, edges: &[(u32, u32)]) -> Vec<Vec<u32>> {
        let sel: HashSet<(u32, u32)> = edges.iter().map(|&(a, b)| edge_key(a, b)).collect();
        let mut directed: HashSet<(u32, u32)> = HashSet::new();
        for f in &self.faces {
            for k in 0..f.len() {
                directed.insert((f[k], f[(k + 1) % f.len()]));
            }
        }
        let mut next: HashMap<u32, u32> = HashMap::new();
        for &(a, b) in &directed {
            if !directed.contains(&(b, a)) && sel.contains(&edge_key(a, b)) {
                next.insert(b, a);
            }
        }
        let mut starts: Vec<u32> = next.keys().copied().collect();
        starts.sort_unstable();
        let mut loops = Vec::new();
        let mut visited: HashSet<u32> = HashSet::new();
        for st in starts {
            if visited.contains(&st) {
                continue;
            }
            let mut l = vec![st];
            visited.insert(st);
            let mut cur = st;
            let mut closed = false;
            while let Some(&n) = next.get(&cur) {
                if n == st {
                    closed = true;
                    break;
                }
                if !visited.insert(n) {
                    break;
                }
                l.push(n);
                cur = n;
            }
            if closed {
                loops.push(l);
            }
        }
        loops
    }

    /// Bridge двух границ с параметрами (segments / taper / bias / twist). Границы должны иметь
    /// одинаковое число рёбер. Возвращает новые грани.
    pub fn bridge_borders_ex(&mut self, edges: &[(u32, u32)], p: BridgeParams) -> Vec<usize> {
        let loops = self.border_loops(edges);
        if loops.len() != 2 || loops[0].len() != loops[1].len() {
            return Vec::new();
        }
        let (a, b) = (loops[0].clone(), loops[1].clone());
        self.bridge_rings(&a, &b, true, p)
    }

    /// Bridge двух одиночных граничных рёбер (режим Edge): одна грань (или пояс из `segments` граней).
    pub fn bridge_edges(&mut self, edges: &[(u32, u32)], p: BridgeParams) -> Vec<usize> {
        let mut directed: HashSet<(u32, u32)> = HashSet::new();
        for f in &self.faces {
            for k in 0..f.len() {
                directed.insert((f[k], f[(k + 1) % f.len()]));
            }
        }
        let mut ends: Vec<Vec<u32>> = Vec::new();
        for &(x, y) in edges {
            let k = edge_key(x, y);
            // Граничное ребро: направление «крышки» — против направления в грани.
            if directed.contains(&(k.0, k.1)) && !directed.contains(&(k.1, k.0)) {
                ends.push(vec![k.1, k.0]);
            } else if directed.contains(&(k.1, k.0)) && !directed.contains(&(k.0, k.1)) {
                ends.push(vec![k.0, k.1]);
            }
        }
        if ends.len() != 2 || ends[0].iter().any(|v| ends[1].contains(v)) {
            return Vec::new();
        }
        let (a, b) = (ends[0].clone(), ends[1].clone());
        self.bridge_rings(&a, &b, false, p)
    }

    /// Пояс между двумя цепочками вершин (замкнутыми или открытыми), обе в направлении «крышки».
    fn bridge_rings(&mut self, a: &[u32], b: &[u32], closed: bool, p: BridgeParams) -> Vec<usize> {
        let n = a.len();
        let segs = p.segments.clamp(1, 64) as usize;
        let shift = if closed {
            let cost = |s: usize| -> f32 {
                (0..n).map(|i| self.positions[a[i] as usize].distance(self.positions[b[(s + n - i) % n] as usize])).sum()
            };
            (0..n).min_by(|&x, &y| cost(x).total_cmp(&cost(y))).unwrap_or(0)
        } else {
            0
        };
        let tw = (p.twist1 + p.twist2).rem_euclid(n.max(1) as i32) as usize;
        let shift = if closed { (shift + tw) % n } else { shift };
        // Соответствие: a[i] <-> b[idx(i)], вторая цепочка обходится навстречу.
        let idx = |i: usize| -> usize { if closed { (shift + n - i) % n } else { n - 1 - i } };
        // Кольца вершин: 0 — a, segs — b, между ними интерполяция.
        let mut rings: Vec<Vec<u32>> = vec![a.to_vec()];
        let ca: Vec3 = a.iter().map(|&v| self.positions[v as usize]).sum::<Vec3>() / n as f32;
        let cb: Vec3 = b.iter().map(|&v| self.positions[v as usize]).sum::<Vec3>() / n as f32;
        for s in 1..segs {
            let mut t = s as f32 / segs as f32;
            // Bias 50 — равномерно; меньше/больше сдвигает кольца к первой/второй границе.
            let g = (p.bias / 100.0).clamp(0.01, 0.99);
            t = t.powf((0.5f32).ln() / g.ln());
            let scale = 1.0 + p.taper / 100.0 * (std::f32::consts::PI * t).sin();
            let c = ca.lerp(cb, t);
            let mut ring = Vec::with_capacity(n);
            for i in 0..n {
                let pa = self.positions[a[i] as usize];
                let pb = self.positions[b[idx(i)] as usize];
                let q = pa.lerp(pb, t);
                self.positions.push(c + (q - c) * scale);
                ring.push((self.positions.len() - 1) as u32);
            }
            rings.push(ring);
        }
        rings.push((0..n).map(|i| b[idx(i)]).collect());
        let mut added = Vec::new();
        let count = if closed { n } else { n - 1 };
        for s in 0..segs {
            for i in 0..count {
                let j = (i + 1) % n;
                self.faces.push(vec![rings[s][i], rings[s][j], rings[s + 1][j], rings[s + 1][i]]);
                added.push(self.faces.len() - 1);
            }
        }
        self.rebuild_edges();
        added
    }
}

// ---------------------------------------------------------------------------------------------
// Cut: разрезание полигонов ломаной линией по клику.

/// Точка клика инструмента Cut после привязки к геометрии.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum CutPt {
    Vertex(u32),
    /// Точка на ребре: параметр t от a к b.
    Edge(u32, u32, f32),
    /// Точка внутри грани (локальные координаты меша).
    Face(usize, Vec3),
}

/// Где остановилась текущая цепочка разреза.
#[derive(Clone, Debug, PartialEq)]
pub enum CutLast {
    /// Последняя точка цепочки — вершина меша (в том числе созданная внутри грани).
    Vertex(u32),
    /// Цепочка начата внутри грани: вершина появится, когда будет второй клик.
    Pending { face: usize, p: Vec3 },
}

/// Куда ведёт отрезок разреза.
#[derive(Clone, Copy)]
enum CutDest {
    Vertex(u32),
    Interior(Vec3),
}

impl Mesh {
    /// Привязка точки луча (грань `face`, точка `p`) к вершине / ребру / внутренности грани.
    /// `tol` — расстояние привязки в единицах меша.
    pub fn cut_snap(&self, face: usize, p: Vec3, tol: f32) -> CutPt {
        let f = &self.faces[face];
        let mut best: Option<(f32, CutPt)> = None;
        for &v in f {
            let d = self.positions[v as usize].distance(p);
            if d <= tol && best.as_ref().is_none_or(|b| d < b.0) {
                best = Some((d, CutPt::Vertex(v)));
            }
        }
        if let Some((_, pt)) = best {
            return pt;
        }
        for k in 0..f.len() {
            let (a, b) = (f[k], f[(k + 1) % f.len()]);
            let (pa, pb) = (self.positions[a as usize], self.positions[b as usize]);
            let ab = pb - pa;
            let t = ((p - pa).dot(ab) / ab.length_squared().max(1e-12)).clamp(0.0, 1.0);
            let d = (pa + ab * t).distance(p);
            if d <= tol && best.as_ref().is_none_or(|b| d < b.0) {
                best = Some((d, CutPt::Edge(a, b, t)));
            }
        }
        best.map_or(CutPt::Face(face, p), |b| b.1)
    }

    /// Положение точки (для предпросмотра линии разреза).
    pub fn cut_pos(&self, pt: &CutPt) -> Vec3 {
        match *pt {
            CutPt::Vertex(v) => self.positions[v as usize],
            CutPt::Edge(a, b, t) => self.positions[a as usize].lerp(self.positions[b as usize], t),
            CutPt::Face(_, p) => p,
        }
    }

    /// Вставляет вершину в ребро (a,b) во всех смежных гранях.
    pub fn split_edge(&mut self, a: u32, b: u32, t: f32) -> u32 {
        let p = self.positions[a as usize].lerp(self.positions[b as usize], t);
        let v = self.positions.len() as u32;
        self.positions.push(p);
        for f in &mut self.faces {
            let n = f.len();
            for k in 0..n {
                let (x, y) = (f[k], f[(k + 1) % n]);
                if (x == a && y == b) || (x == b && y == a) {
                    f.insert(k + 1, v);
                    break;
                }
            }
        }
        v
    }

    /// Делит грань путём start → interior… → end (обе вершины на контуре грани).
    /// Возвращает false, если делить нечем (вершины совпадают или соседние без промежуточных точек).
    fn cut_face_path(&mut self, face: usize, start: u32, interior: &[Vec3], end: u32) -> bool {
        let f = self.faces[face].clone();
        let n = f.len();
        let (Some(i), Some(j)) = (f.iter().position(|&v| v == start), f.iter().position(|&v| v == end)) else {
            return false;
        };
        if i == j || (interior.is_empty() && ((i + 1) % n == j || (j + 1) % n == i)) {
            return false;
        }
        let base = self.positions.len() as u32;
        self.positions.extend_from_slice(interior);
        let ids: Vec<u32> = (0..interior.len() as u32).map(|k| base + k).collect();
        let mut a: Vec<u32> = Vec::new();
        let mut k = i;
        loop {
            a.push(f[k]);
            if k == j {
                break;
            }
            k = (k + 1) % n;
        }
        a.extend(ids.iter().rev());
        let mut b: Vec<u32> = Vec::new();
        let mut k = j;
        loop {
            b.push(f[k]);
            if k == i {
                break;
            }
            k = (k + 1) % n;
        }
        b.extend(ids.iter());
        self.faces[face] = a;
        self.faces.push(b);
        true
    }

    fn faces_with(&self, v: u32) -> Vec<usize> {
        (0..self.faces.len()).filter(|&f| self.faces[f].contains(&v)).collect()
    }

    /// Общее ребро двух граней (если есть).
    fn shared_edge(&self, g: usize, h: usize) -> Option<(u32, u32)> {
        let fg = &self.faces[g];
        let fh = &self.faces[h];
        (0..fg.len()).map(|k| (fg[k], fg[(k + 1) % fg.len()])).find(|&(a, b)| {
            (0..fh.len()).any(|k| {
                let (x, y) = (fh[k], fh[(k + 1) % fh.len()]);
                (x == a && y == b) || (x == b && y == a)
            })
        })
    }

    /// Хорда между двумя вершинами внутри любой грани, где она возможна.
    fn chord(&mut self, u: u32, v: u32) -> bool {
        for k in 0..self.faces.len() {
            if self.faces[k].contains(&u) && self.faces[k].contains(&v) && self.cut_face_path(k, u, &[], v) {
                return true;
            }
        }
        false
    }

    /// Ведёт разрез от вершины `u` к цели, при необходимости пересекая смежные грани
    /// (на общем ребре появляется новая вершина). Возвращает последнюю вершину цепочки.
    fn cut_connect(&mut self, u: u32, targets: &[usize], dest: CutDest) -> Option<u32> {
        let mut cur = u;
        for _ in 0..6 {
            if let Some(g) = self.faces_with(cur).into_iter().find(|g| targets.contains(g)) {
                return match dest {
                    CutDest::Vertex(v) => {
                        if cur != v {
                            self.chord(cur, v);
                        }
                        Some(v)
                    }
                    CutDest::Interior(p) => {
                        let pv = self.positions.len() as u32;
                        self.positions.push(p);
                        let k = self.faces[g].iter().position(|&x| x == cur).unwrap();
                        self.faces[g].splice(k..=k, [cur, pv, cur]);
                        Some(pv)
                    }
                };
            }
            let mut found = None;
            'o: for g in self.faces_with(cur) {
                for &h in targets {
                    if let Some(e) = self.shared_edge(g, h) {
                        found = Some(e);
                        break 'o;
                    }
                }
            }
            let (a, b) = found?;
            let to = match dest {
                CutDest::Vertex(v) => self.positions[v as usize],
                CutDest::Interior(p) => p,
            };
            let (pa, pb, p0) = (self.positions[a as usize], self.positions[b as usize], self.positions[cur as usize]);
            // Ближайшая к прямой cur→to точка на ребре (a,b).
            let (d1, e, w0) = (to - p0, pb - pa, p0 - pa);
            let (qa, qb, qc, qd, qe) = (d1.dot(d1), d1.dot(e), e.dot(e), d1.dot(w0), e.dot(w0));
            let den = qa * qc - qb * qb;
            let t = if den.abs() < 1e-9 { 0.5 } else { ((qa * qe - qb * qd) / den).clamp(0.02, 0.98) };
            let c = self.split_edge(a, b, t);
            self.chord(cur, c);
            cur = c;
        }
        None
    }

    /// Один клик инструмента Cut. Возвращает true, если меш изменился.
    pub fn cut_step(&mut self, last: &mut Option<CutLast>, pt: CutPt) -> bool {
        let before = (self.positions.len(), self.faces.len(), self.faces.iter().map(|f| f.len()).sum::<usize>());
        let pt = match pt {
            CutPt::Edge(a, b, t) => CutPt::Vertex(self.split_edge(a, b, t)),
            other => other,
        };
        *last = match (last.take(), pt) {
            (None, CutPt::Vertex(v)) => Some(CutLast::Vertex(v)),
            (None, CutPt::Face(face, p)) => Some(CutLast::Pending { face, p }),
            (Some(CutLast::Pending { face, p }), CutPt::Vertex(v)) => {
                if self.faces[face].contains(&v) {
                    // Начало внутри грани: от вершины v к точке p — отрезок внутри грани.
                    let pv = self.positions.len() as u32;
                    self.positions.push(p);
                    let k = self.faces[face].iter().position(|&x| x == v).unwrap();
                    self.faces[face].splice(k..=k, [v, pv, v]);
                }
                Some(CutLast::Vertex(v))
            }
            (Some(CutLast::Pending { .. }), CutPt::Face(face, p)) => Some(CutLast::Pending { face, p }),
            (Some(CutLast::Vertex(u)), CutPt::Vertex(v)) => {
                let targets = self.faces_with(v);
                Some(CutLast::Vertex(self.cut_connect(u, &targets, CutDest::Vertex(v)).unwrap_or(v)))
            }
            (Some(CutLast::Vertex(u)), CutPt::Face(f, p)) => match self.cut_connect(u, &[f], CutDest::Interior(p)) {
                Some(pv) => Some(CutLast::Vertex(pv)),
                None => Some(CutLast::Vertex(u)),
            },
            (l, CutPt::Edge(..)) => l,
        };
        let after = (self.positions.len(), self.faces.len(), self.faces.iter().map(|f| f.len()).sum::<usize>());
        let changed = before != after;
        if changed {
            self.rebuild_edges();
        }
        changed
    }
}

#[cfg(test)]
mod cut_tests {
    use super::*;

    #[test]
    fn cut_edge_to_edge_splits_face() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        let top = (0..m.faces.len()).max_by(|&a, &b| {
            let ca = m.face_centroid(a).z;
            let cb = m.face_centroid(b).z;
            ca.partial_cmp(&cb).unwrap()
        });
        let f = top.unwrap();
        let vs = m.faces[f].clone();
        let mut last = None;
        // Середины двух противоположных рёбер верхней грани.
        assert!(m.cut_step(&mut last, CutPt::Edge(vs[0], vs[1], 0.5)));
        let vs2 = m.faces[f].clone();
        assert_eq!(vs2.len(), 5);
        // Противоположное ребро: ищем по оставшимся вершинам грани.
        let (a, b) = (vs[2], vs[3]);
        assert!(m.cut_step(&mut last, CutPt::Edge(a, b, 0.5)));
        assert_eq!(m.faces.len(), 7);
        assert!(m.is_closed_consistent());
    }

    #[test]
    fn cut_interior_path() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        let f = (0..m.faces.len()).max_by(|&a, &b| m.face_centroid(a).z.partial_cmp(&m.face_centroid(b).z).unwrap()).unwrap();
        let vs = m.faces[f].clone();
        let c = m.face_centroid(f);
        let mut last = None;
        m.cut_step(&mut last, CutPt::Vertex(vs[0]));
        m.cut_step(&mut last, CutPt::Face(f, c));
        assert!(m.cut_step(&mut last, CutPt::Vertex(vs[2]))); // диагональ через центр
        assert_eq!(m.faces.len(), 7);
        assert!(m.is_closed_consistent());
    }
}

#[cfg(test)]
mod cut_across_tests {
    use super::*;

    #[test]
    fn cut_across_two_faces_and_from_middle() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        let top = (0..m.faces.len()).max_by(|&a, &b| m.face_centroid(a).z.partial_cmp(&m.face_centroid(b).z).unwrap()).unwrap();
        let side = (0..m.faces.len()).min_by(|&a, &b| m.face_centroid(a).y.partial_cmp(&m.face_centroid(b).y).unwrap()).unwrap();
        let (ct, cs) = (m.face_centroid(top), m.face_centroid(side));
        let mut last = None;
        // Старт в середине грани — вершина ещё не создана.
        assert!(!m.cut_step(&mut last, CutPt::Face(top, ct)));
        assert!(matches!(last, Some(CutLast::Pending { .. })));
        // Цепочка от вершины верхней грани (не лежащей в боковой) через ребро на боковую грань.
        let u = *m.faces[top].iter().find(|v| !m.faces[side].contains(v)).unwrap();
        last = Some(CutLast::Vertex(u));
        let v0 = m.positions.len();
        assert!(m.cut_step(&mut last, CutPt::Face(side, cs)));
        assert!(m.positions.len() >= v0 + 2); // вершина на ребре и вершина внутри боковой грани
        assert!(m.is_closed_consistent());
        assert!(matches!(last, Some(CutLast::Vertex(_))));
    }
}

#[cfg(test)]
mod chamfer_seg_tests {
    use super::*;

    #[test]
    fn chamfer_segments_depth_open() {
        let edge = |m: &Mesh| -> (u32, u32) {
            // Ребро верхней грани вдоль X у передней стороны.
            let e = m.edges.iter().find(|e| m.positions[e[0] as usize].z > 0.0 && m.positions[e[1] as usize].z > 0.0).unwrap();
            (e[0], e[1])
        };
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        let e = edge(&m);
        assert_eq!(m.chamfer_edges_ex(&[e], 1.0, 4, 0.5, false), 1);
        assert!(m.is_closed_consistent());
        // 4 полосы вместо одной: на 3 грани больше, чем при одном сегменте (7 граней).
        assert_eq!(m.faces.len(), 12); // 6 + 4 полосы + 2 торцевые крышки профиля
        let mut m2 = Mesh::make_box(10.0, 10.0, 10.0);
        let e = edge(&m2);
        m2.chamfer_edges_ex(&[e], 1.0, 3, 0.0, false);
        assert!(m2.is_closed_consistent());
        let mut m3 = Mesh::make_box(10.0, 10.0, 10.0);
        let e = edge(&m3);
        m3.chamfer_edges_ex(&[e], 1.0, 2, 0.5, true);
        assert!(!m3.is_closed_consistent()); // отверстие
    }
}

#[cfg(test)]
mod chamfer_all_tests {
    use super::*;

    #[test]
    fn chamfer_all_edges_with_segments_is_closed() {
        for seg in [2u32, 3, 5] {
            for depth in [0.0f32, 0.5, 1.0] {
                let mut m = Mesh::make_box(10.0, 10.0, 10.0);
                let all: Vec<(u32, u32)> = m.edges.iter().map(|e| (e[0], e[1])).collect();
                assert!(m.chamfer_edges_ex(&all, 1.0, seg, depth, false) > 0);
                assert!(m.is_closed_consistent(), "seg {seg} depth {depth}");
            }
        }
    }
}
