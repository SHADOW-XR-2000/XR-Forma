//! Геометрия: полигональные меши и генераторы примитивов.
//!
//! Система координат как в 3ds Max: правая, ось Z направлена вверх,
//! примитивы стоят основанием на плоскости Z = 0.
//!
//! Меш — это набор полигонов (грани с 3+ вершинами, порядок вершин против
//! часовой стрелки, если смотреть снаружи). Рёбра выводятся из полигонов.
//! Следующий шаг: half-edge структура для Editable Poly.

use glam::Vec3;
use std::collections::{HashMap, HashSet};
use std::f32::consts::{PI, TAU};

#[derive(Clone, Debug, Default)]
pub struct Mesh {
    pub positions: Vec<Vec3>,
    /// Полигоны: индексы вершин, CCW снаружи.
    pub faces: Vec<Vec<u32>>,
    /// Уникальные рёбра полигонов (для wireframe / Edged Faces / выбора).
    pub edges: Vec<[u32; 2]>,
}

/// Вершина треугольника для рендера (позиция + сглаженная нормаль).
#[derive(Clone, Copy, Debug)]
pub struct RenderVertex {
    pub pos: Vec3,
    pub normal: Vec3,
}

/// Тип выдавливания / вставки (список Type в caddy Max).
#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
pub enum PolyMode {
    /// Связные области двигаются вместе вдоль общей нормали.
    #[default]
    Group,
    /// Выдавливание вдоль нормалей (вершины области двигаются по усреднённой нормали своих граней).
    LocalNormal,
    /// Каждая грань — отдельно, вдоль своей нормали.
    ByPolygon,
}

impl PolyMode {
    pub fn label(self) -> &'static str {
        match self {
            PolyMode::Group => "Group",
            PolyMode::LocalNormal => "Local Normal",
            PolyMode::ByPolygon => "By Polygon",
        }
    }
}

mod ops;
pub use ops::{BridgeParams, CutLast, CutPt};

impl Mesh {
    pub fn from_faces(positions: Vec<Vec3>, faces: Vec<Vec<u32>>) -> Mesh {
        let mut seen = HashSet::new();
        let mut edges = Vec::new();
        for f in &faces {
            for i in 0..f.len() {
                let (a, b) = (f[i], f[(i + 1) % f.len()]);
                if seen.insert((a.min(b), a.max(b))) {
                    edges.push([a, b]);
                }
            }
        }
        Mesh { positions, faces, edges }
    }

    /// Box: length по Y, width по X, height по Z (как в Max).
    pub fn make_box(length: f32, width: f32, height: f32) -> Mesh {
        let (hx, hy) = (width * 0.5, length * 0.5);
        let positions = vec![
            Vec3::new(-hx, -hy, 0.0),
            Vec3::new(hx, -hy, 0.0),
            Vec3::new(hx, hy, 0.0),
            Vec3::new(-hx, hy, 0.0),
            Vec3::new(-hx, -hy, height),
            Vec3::new(hx, -hy, height),
            Vec3::new(hx, hy, height),
            Vec3::new(-hx, hy, height),
        ];
        let mut faces = vec![vec![3, 2, 1, 0], vec![4, 5, 6, 7]];
        for i in 0..4u32 {
            let j = (i + 1) % 4;
            faces.push(vec![i, j, 4 + j, 4 + i]);
        }
        Mesh::from_faces(positions, faces)
    }

    /// Сфера: центр в (0, 0, radius), чтобы стояла на сетке.
    pub fn make_sphere(radius: f32, segments: u32) -> Mesh {
        let seg = segments.max(4);
        let rings = (seg / 2).max(2);
        let ring_count = rings - 1; // кольца без полюсов
        let mut positions = Vec::new();
        for r in 1..rings {
            let phi = PI * r as f32 / rings as f32;
            for s in 0..seg {
                let th = TAU * s as f32 / seg as f32;
                positions.push(Vec3::new(
                    radius * phi.sin() * th.cos(),
                    radius * phi.sin() * th.sin(),
                    radius + radius * phi.cos(),
                ));
            }
        }
        let top = positions.len() as u32;
        positions.push(Vec3::new(0.0, 0.0, 2.0 * radius));
        let bottom = positions.len() as u32;
        positions.push(Vec3::new(0.0, 0.0, 0.0));

        let mut faces = Vec::new();
        for s in 0..seg {
            let n = (s + 1) % seg;
            faces.push(vec![top, s, n]);
            let last = (ring_count - 1) * seg;
            faces.push(vec![bottom, last + n, last + s]);
        }
        for r in 0..ring_count - 1 {
            for s in 0..seg {
                let n = (s + 1) % seg;
                let a = r * seg + s;
                let b = r * seg + n;
                let c = (r + 1) * seg + n;
                let d = (r + 1) * seg + s;
                faces.push(vec![a, d, c, b]);
            }
        }
        Mesh::from_faces(positions, faces)
    }

    pub fn make_cylinder(radius: f32, height: f32, sides: u32) -> Mesh {
        let n = sides.max(3);
        let mut positions = Vec::new();
        for z in [0.0, height] {
            for s in 0..n {
                let th = TAU * s as f32 / n as f32;
                positions.push(Vec3::new(radius * th.cos(), radius * th.sin(), z));
            }
        }
        let mut faces = Vec::new();
        for s in 0..n {
            let t = (s + 1) % n;
            faces.push(vec![s, t, n + t, n + s]);
        }
        faces.push((n..2 * n).collect()); // верхняя крышка
        faces.push((0..n).rev().collect()); // нижняя крышка
        Mesh::from_faces(positions, faces)
    }

    pub fn bounds(&self) -> (Vec3, Vec3) {
        let mut min = Vec3::splat(f32::MAX);
        let mut max = Vec3::splat(f32::MIN);
        for p in &self.positions {
            min = min.min(*p);
            max = max.max(*p);
        }
        (min, max)
    }

    /// Нормаль полигона (метод Ньюэлла; работает для невыпуклых).
    pub fn face_normal(&self, f: &[u32]) -> Vec3 {
        self.face_area_normal(f).normalize_or_zero()
    }

    /// Нормаль полигона, умноженная на его удвоенную площадь (для взвешивания).
    pub fn face_area_normal(&self, f: &[u32]) -> Vec3 {
        let mut n = Vec3::ZERO;
        for i in 0..f.len() {
            let a = self.positions[f[i] as usize];
            let b = self.positions[f[(i + 1) % f.len()] as usize];
            n.x += (a.y - b.y) * (a.z + b.z);
            n.y += (a.z - b.z) * (a.x + b.x);
            n.z += (a.x - b.x) * (a.y + b.y);
        }
        n
    }

    /// Треугольники для рендера (3 вершины на треугольник).
    ///
    /// Нормали сглаживаются между соседними гранями, если угол между ними
    /// меньше `smooth_angle_deg` (как Auto Smooth в Max, по умолчанию 45°).
    pub fn triangulate(&self, smooth_angle_deg: f32) -> Vec<RenderVertex> {
        let cos_limit = smooth_angle_deg.to_radians().cos();
        let normals: Vec<Vec3> = self.faces.iter().map(|f| self.face_normal(f)).collect();
        let mut adjacent: Vec<Vec<usize>> = vec![Vec::new(); self.positions.len()];
        for (fi, f) in self.faces.iter().enumerate() {
            for &v in f {
                adjacent[v as usize].push(fi);
            }
        }
        let corner_normal = |fi: usize, v: u32| -> Vec3 {
            let mut sum = Vec3::ZERO;
            for &g in &adjacent[v as usize] {
                if normals[g].dot(normals[fi]) >= cos_limit {
                    sum += normals[g];
                }
            }
            sum.normalize_or_zero()
        };

        let mut out = Vec::new();
        for (fi, f) in self.faces.iter().enumerate() {
            if f.len() < 3 {
                continue;
            }
            let vert = |v: u32| RenderVertex {
                pos: self.positions[v as usize],
                normal: corner_normal(fi, v),
            };
            // Веер от первой вершины (полигоны выпуклые).
            for i in 1..f.len() - 1 {
                out.push(vert(f[0]));
                out.push(vert(f[i]));
                out.push(vert(f[i + 1]));
            }
        }
        out
    }

    /// Ближайшее пересечение луча с мешем (в локальных координатах меша).
    /// Возвращает параметр `t`: точка = origin + dir * t. Двусторонний тест.
    pub fn ray_intersect(&self, origin: Vec3, dir: Vec3) -> Option<f32> {
        self.ray_intersect_face(origin, dir).map(|(_, t)| t)
    }

    /// То же, но ещё и номер грани, в которую попал луч.
    pub fn ray_intersect_face(&self, origin: Vec3, dir: Vec3) -> Option<(usize, f32)> {
        let mut best: Option<(usize, f32)> = None;
        for (fi, f) in self.faces.iter().enumerate() {
            for i in 1..f.len().saturating_sub(1) {
                let a = self.positions[f[0] as usize];
                let b = self.positions[f[i] as usize];
                let c = self.positions[f[i + 1] as usize];
                if let Some(t) = ray_triangle(origin, dir, a, b, c) {
                    if best.map_or(true, |(_, bt)| t < bt) {
                        best = Some((fi, t));
                    }
                }
            }
        }
        best
    }
}

/// Алгоритм Мёллера — Трумбора, без отсечения обратных граней.
fn ray_triangle(o: Vec3, d: Vec3, a: Vec3, b: Vec3, c: Vec3) -> Option<f32> {
    let e1 = b - a;
    let e2 = c - a;
    let p = d.cross(e2);
    let det = e1.dot(p);
    if det.abs() < 1e-9 {
        return None;
    }
    let inv = 1.0 / det;
    let s = o - a;
    let u = s.dot(p) * inv;
    if !(0.0..=1.0).contains(&u) {
        return None;
    }
    let q = s.cross(e1);
    let v = d.dot(q) * inv;
    if v < 0.0 || u + v > 1.0 {
        return None;
    }
    let t = e2.dot(q) * inv;
    (t > 1e-6).then_some(t)
}


// ------------------------------------------------------------ редактирование

fn find_root(parent: &mut [usize], x: usize) -> usize {
    let mut r = x;
    while parent[r] != r {
        r = parent[r];
    }
    let mut c = x;
    while parent[c] != r {
        let n = parent[c];
        parent[c] = r;
        c = n;
    }
    r
}

/// Ключ ребра без учёта направления.
pub fn edge_key(a: u32, b: u32) -> (u32, u32) {
    (a.min(b), a.max(b))
}

/// Операции Editable Poly. Меш — индексированный набор полигонов; топология
/// (соседство граней и рёбер) считается по требованию. Этого хватает для
/// Extrude/Delete/Inset; half-edge понадобится для петель, Connect, Turbosmooth.
impl Mesh {
    /// Пересобрать рёбра из полигонов.
    pub fn rebuild_edges(&mut self) {
        let m = Mesh::from_faces(std::mem::take(&mut self.positions), std::mem::take(&mut self.faces));
        *self = m;
    }

    /// Выбросить вершины, которые не использует ни одна грань, и перенумеровать остальные.
    pub fn compact_vertices(&mut self) {
        self.compact_vertices_map();
    }

    /// То же, но возвращает соответствие «старый номер → новый» (u32::MAX — вершина удалена).
    pub fn compact_vertices_map(&mut self) -> Vec<u32> {
        let mut used = vec![false; self.positions.len()];
        for f in &self.faces {
            for &v in f {
                used[v as usize] = true;
            }
        }
        let mut map = vec![u32::MAX; self.positions.len()];
        let mut positions = Vec::new();
        for (i, p) in self.positions.iter().enumerate() {
            if used[i] {
                map[i] = positions.len() as u32;
                positions.push(*p);
            }
        }
        for f in &mut self.faces {
            for v in f.iter_mut() {
                *v = map[*v as usize];
            }
        }
        self.positions = positions;
        self.rebuild_edges();
        map
    }

    /// Каждое направленное ребро встречается ровно один раз, и его обратное — тоже:
    /// меш замкнут (без дыр) и все грани ориентированы согласованно.
    pub fn is_closed_consistent(&self) -> bool {
        let mut dir: HashMap<(u32, u32), u32> = HashMap::new();
        for f in &self.faces {
            for k in 0..f.len() {
                *dir.entry((f[k], f[(k + 1) % f.len()])).or_default() += 1;
            }
        }
        dir.iter().all(|(&(a, b), &n)| n == 1 && dir.get(&(b, a)) == Some(&1))
    }

    /// Extrude граней (режим Group, как в Max по умолчанию): связные области
    /// выдавливаются вдоль средней нормали области на `amount`, по границе
    /// области достраиваются боковые стенки. Возвращает номера граней-«крышек».
    pub fn extrude_faces(&mut self, faces: &[usize], amount: f32) -> Vec<usize> {
        self.extrude_faces_mode(faces, amount, PolyMode::Group)
    }

    /// Extrude с выбором типа (Group / Local Normal / By Polygon).
    pub fn extrude_faces_mode(&mut self, faces: &[usize], amount: f32, mode: PolyMode) -> Vec<usize> {
        self.extrude_faces_bias(faces, amount, mode, 0.0)
    }

    /// Extrude с Bias (0..1) для Local Normal: 0 — смещение вдоль усреднённой нормали вершины,
    /// 1 — длина смещения увеличена так, чтобы толщина стенок под наклонными гранями
    /// не «проседала» (убирает искажение толщины у групп смежных граней под углом).
    pub fn extrude_faces_bias(&mut self, faces: &[usize], amount: f32, mode: PolyMode, bias: f32) -> Vec<usize> {
        self.extrude_impl(faces, amount, mode, bias, false)
    }

    /// `in_place` — не копировать вершины и не строить стенки, а просто сдвинуть вершины граней
    /// (нужно Bevel: кольцо стенок уже создано Inset, и верхний полигон смещается целиком).
    fn extrude_impl(&mut self, faces: &[usize], amount: f32, mode: PolyMode, bias: f32, in_place: bool) -> Vec<usize> {
        let bias = bias.clamp(0.0, 1.0);
        let by_poly = mode == PolyMode::ByPolygon;
        let mut sel: Vec<usize> = faces.iter().copied().filter(|&f| f < self.faces.len()).collect();
        sel.sort_unstable();
        sel.dedup();
        if sel.is_empty() {
            return sel;
        }

        // Связные области: грани, у которых есть общее ребро.
        let mut parent: Vec<usize> = (0..sel.len()).collect();
        let mut owners: HashMap<(u32, u32), Vec<usize>> = HashMap::new();
        for (i, &f) in sel.iter().enumerate() {
            let face = &self.faces[f];
            for k in 0..face.len() {
                let (a, b) = (face[k], face[(k + 1) % face.len()]);
                owners.entry(edge_key(a, b)).or_default().push(i);
            }
        }
        for o in owners.values().filter(|_| !by_poly) {
            for w in o.windows(2) {
                let (ra, rb) = (find_root(&mut parent, w[0]), find_root(&mut parent, w[1]));
                if ra != rb {
                    parent[ra] = rb;
                }
            }
        }

        // Нормаль области, взвешенная площадью граней.
        let mut region_normal: HashMap<usize, Vec3> = HashMap::new();
        for (i, &f) in sel.iter().enumerate() {
            let r = find_root(&mut parent, i);
            *region_normal.entry(r).or_insert(Vec3::ZERO) += self.face_area_normal(&self.faces[f]);
        }

        // Local Normal: нормаль вершины — усреднённая нормаль выбранных граней области при ней.
        let mut vertex_normal: HashMap<(usize, u32), (Vec3, u32)> = HashMap::new();
        if mode == PolyMode::LocalNormal {
            for (i, &f) in sel.iter().enumerate() {
                let r = find_root(&mut parent, i);
                let n = self.face_normal(&self.faces[f]);
                for &v in &self.faces[f] {
                    let e = vertex_normal.entry((r, v)).or_insert((Vec3::ZERO, 0));
                    e.0 += n;
                    e.1 += 1;
                }
            }
        }

        // Для каждой области — своя копия вершин, сдвинутая по нормали.
        let mut remap: HashMap<(usize, u32), u32> = HashMap::new();
        let mut sides: Vec<Vec<u32>> = Vec::new();
        for (i, &f) in sel.iter().enumerate() {
            let r = find_root(&mut parent, i);
            let offset = region_normal[&r].normalize_or_zero() * amount;
            let old = self.faces[f].clone();
            let mut new_face = Vec::with_capacity(old.len());
            for &v in &old {
                let nv = *remap.entry((r, v)).or_insert_with(|| {
                    let off = match vertex_normal.get(&(r, v)) {
                        Some((sum, k)) => {
                            // Средний косинус между осью смещения и нормалями граней = |sum| / k.
                            let cos = (sum.length() / *k as f32).max(0.25);
                            let scale = 1.0 + bias * (1.0 / cos - 1.0);
                            sum.normalize_or_zero() * amount * scale
                        }
                        None => offset,
                    };
                    if in_place {
                        self.positions[v as usize] += off;
                        return v;
                    }
                    let p = self.positions[v as usize] + off;
                    self.positions.push(p);
                    (self.positions.len() - 1) as u32
                });
                new_face.push(nv);
            }
            // Ребро на границе области (его использует одна выбранная грань) — нужна стенка.
            for k in 0..old.len() {
                let (a, b) = (old[k], old[(k + 1) % old.len()]);
                if !in_place && (by_poly || owners[&edge_key(a, b)].len() == 1) {
                    sides.push(vec![a, b, remap[&(r, b)], remap[&(r, a)]]);
                }
            }
            self.faces[f] = new_face;
        }
        self.faces.extend(sides);
        self.compact_vertices();
        sel
    }

    /// Inset граней (режим Group, как в Max по умолчанию): контур каждой связной области
    /// сдвигается внутрь в плоскости граней на `amount`, между старым и новым контуром
    /// строится кольцо четырёхугольников. Отрицательное `amount` — наружу (нужно для Bevel).
    /// Возвращает номера новых внутренних граней.
    pub fn inset_faces(&mut self, faces: &[usize], amount: f32) -> Vec<usize> {
        self.inset_faces_mode(faces, amount, PolyMode::Group)
    }

    /// Inset с выбором типа: Group или By Polygon (Local Normal ведёт себя как Group).
    pub fn inset_faces_mode(&mut self, faces: &[usize], amount: f32, mode: PolyMode) -> Vec<usize> {
        let by_poly = mode == PolyMode::ByPolygon;
        let mut sel: Vec<usize> = faces.iter().copied().filter(|&f| f < self.faces.len()).collect();
        sel.sort_unstable();
        sel.dedup();
        if sel.is_empty() {
            return sel;
        }

        // Связные области (общее ребро) и владельцы рёбер — как в extrude_faces.
        let mut parent: Vec<usize> = (0..sel.len()).collect();
        let mut owners: HashMap<(u32, u32), Vec<usize>> = HashMap::new();
        for (i, &f) in sel.iter().enumerate() {
            let face = &self.faces[f];
            for k in 0..face.len() {
                owners.entry(edge_key(face[k], face[(k + 1) % face.len()])).or_default().push(i);
            }
        }
        for o in owners.values().filter(|_| !by_poly) {
            for w in o.windows(2) {
                let (ra, rb) = (find_root(&mut parent, w[0]), find_root(&mut parent, w[1]));
                if ra != rb {
                    parent[ra] = rb;
                }
            }
        }

        // Для каждой пары (область, вершина) собираем направления «внутрь» от граничных рёбер.
        let mut inward: HashMap<(usize, u32), Vec<Vec3>> = HashMap::new();
        for (i, &f) in sel.iter().enumerate() {
            let r = find_root(&mut parent, i);
            let face = self.faces[f].clone();
            let n = self.face_normal(&face);
            for k in 0..face.len() {
                let (a, b) = (face[k], face[(k + 1) % face.len()]);
                if by_poly || owners[&edge_key(a, b)].len() == 1 {
                    let d = self.positions[b as usize] - self.positions[a as usize];
                    let dir = n.cross(d).normalize_or_zero();
                    inward.entry((r, a)).or_default().push(dir);
                    inward.entry((r, b)).or_default().push(dir);
                }
            }
        }
        // Смещение вершины: для двух рёбер — «уголок» (расстояние до обеих прямых = amount).
        let offset_of = |dirs: &[Vec3]| -> Vec3 {
            match dirs {
                [d] => *d * amount,
                [d1, d2] => (*d1 + *d2) / (1.0 + d1.dot(*d2)).max(0.2) * amount,
                _ => (dirs.iter().copied().sum::<Vec3>() / dirs.len() as f32) * amount,
            }
        };

        let mut remap: HashMap<(usize, u32), u32> = HashMap::new();
        let mut ring: Vec<Vec<u32>> = Vec::new();
        let mut inner = Vec::with_capacity(sel.len());
        for (i, &f) in sel.iter().enumerate() {
            let r = find_root(&mut parent, i);
            let old = self.faces[f].clone();
            let mut new_face = Vec::with_capacity(old.len());
            for &v in &old {
                let nv = *remap.entry((r, v)).or_insert_with(|| {
                    let off = inward.get(&(r, v)).map_or(Vec3::ZERO, |d| offset_of(d));
                    self.positions.push(self.positions[v as usize] + off);
                    (self.positions.len() - 1) as u32
                });
                new_face.push(nv);
            }
            for k in 0..old.len() {
                let (a, b) = (old[k], old[(k + 1) % old.len()]);
                if by_poly || owners[&edge_key(a, b)].len() == 1 {
                    ring.push(vec![a, b, remap[&(r, b)], remap[&(r, a)]]);
                }
            }
            self.faces[f] = new_face;
            inner.push(f);
        }
        self.faces.extend(ring);
        self.compact_vertices();
        inner
    }

    /// Bevel граней: выдавливание на `height`, затем смещение контура на `outline`
    /// (положительное — наружу, как в Max). Возвращает новые верхние грани.
    pub fn bevel_faces(&mut self, faces: &[usize], height: f32, outline: f32) -> Vec<usize> {
        self.bevel_faces_mode(faces, height, outline, PolyMode::Group)
    }

    /// Bevel с типом: выдавливание в выбранном режиме, затем контур (Local Normal — как Group).
    pub fn bevel_faces_mode(&mut self, faces: &[usize], height: f32, outline: f32, mode: PolyMode) -> Vec<usize> {
        self.bevel_faces_bias(faces, height, outline, mode, 0.0)
    }

    /// Bevel с Bias для Local Normal (см. `extrude_faces_bias`).
    pub fn bevel_faces_bias(&mut self, faces: &[usize], height: f32, outline: f32, mode: PolyMode, bias: f32) -> Vec<usize> {
        // Как в Max: верхний полигон смещается сразу и по высоте, и по контуру, между ним и
        // исходной границей одно наклонное кольцо стенок (а не вертикальная стенка + расширение).
        if outline == 0.0 {
            return self.extrude_faces_bias(faces, height, mode, bias);
        }
        let caps = self.inset_faces_mode(faces, -outline, mode);
        self.extrude_impl(&caps, height, mode, bias, true)
    }

    /// Граничные рёбра (ключи (min, max)): ребро принадлежит ровно одной грани — край дыры.
    pub fn boundary_edges(&self) -> Vec<(u32, u32)> {
        let mut count: HashMap<(u32, u32), u32> = HashMap::new();
        for f in &self.faces {
            for k in 0..f.len() {
                *count.entry(edge_key(f[k], f[(k + 1) % f.len()])).or_default() += 1;
            }
        }
        let mut v: Vec<_> = count.into_iter().filter(|&(_, n)| n == 1).map(|(e, _)| e).collect();
        v.sort_unstable();
        v
    }

    /// Вся граница (Border), которой принадлежит ребро `e`: связная цепочка граничных рёбер.
    /// Пусто, если `e` не граничное.
    pub fn border_of_edge(&self, e: (u32, u32)) -> Vec<(u32, u32)> {
        let e = edge_key(e.0, e.1);
        let boundary = self.boundary_edges();
        if boundary.binary_search(&e).is_err() {
            return Vec::new();
        }
        let mut adj: HashMap<u32, Vec<(u32, u32)>> = HashMap::new();
        for &be in &boundary {
            adj.entry(be.0).or_default().push(be);
            adj.entry(be.1).or_default().push(be);
        }
        let mut seen: HashSet<(u32, u32)> = HashSet::from([e]);
        let mut stack = vec![e];
        while let Some((a, b)) = stack.pop() {
            for v in [a, b] {
                for &n in &adj[&v] {
                    if seen.insert(n) {
                        stack.push(n);
                    }
                }
            }
        }
        let mut out: Vec<_> = seen.into_iter().collect();
        out.sort_unstable();
        out
    }

    /// Все грани элемента (связной компоненты по общим рёбрам), которому принадлежит грань `f`.
    pub fn element_of_face(&self, f: usize) -> Vec<usize> {
        if f >= self.faces.len() {
            return Vec::new();
        }
        let mut by_edge: HashMap<(u32, u32), Vec<usize>> = HashMap::new();
        for (i, face) in self.faces.iter().enumerate() {
            for k in 0..face.len() {
                by_edge.entry(edge_key(face[k], face[(k + 1) % face.len()])).or_default().push(i);
            }
        }
        let mut seen: HashSet<usize> = HashSet::from([f]);
        let mut stack = vec![f];
        while let Some(i) = stack.pop() {
            let face = &self.faces[i];
            for k in 0..face.len() {
                for &n in &by_edge[&edge_key(face[k], face[(k + 1) % face.len()])] {
                    if seen.insert(n) {
                        stack.push(n);
                    }
                }
            }
        }
        let mut out: Vec<_> = seen.into_iter().collect();
        out.sort_unstable();
        out
    }

    /// Weld: выбранные вершины, лежащие ближе `threshold` друг к другу (цепочкой), сливаются
    /// в одну в центре группы. Вырожденные грани (меньше 3 разных вершин) удаляются.
    /// Возвращает номера получившихся вершин (в новой нумерации).
    pub fn weld_vertices(&mut self, verts: &[u32], threshold: f32) -> Vec<u32> {
        let n = self.positions.len() as u32;
        let mut sel: Vec<u32> = verts.iter().copied().filter(|&v| v < n).collect();
        sel.sort_unstable();
        sel.dedup();
        let mut parent: Vec<usize> = (0..sel.len()).collect();
        for i in 0..sel.len() {
            for j in i + 1..sel.len() {
                let d = self.positions[sel[i] as usize].distance(self.positions[sel[j] as usize]);
                if d <= threshold {
                    let (a, b) = (find_root(&mut parent, i), find_root(&mut parent, j));
                    if a != b {
                        parent[a] = b;
                    }
                }
            }
        }
        // Центр каждой группы и представитель (первая вершина группы).
        let mut groups: HashMap<usize, Vec<u32>> = HashMap::new();
        for i in 0..sel.len() {
            let r = find_root(&mut parent, i);
            groups.entry(r).or_default().push(sel[i]);
        }
        let mut rep: HashMap<u32, u32> = HashMap::new();
        for g in groups.values() {
            if g.len() < 2 {
                continue;
            }
            let c: Vec3 = g.iter().map(|&v| self.positions[v as usize]).sum::<Vec3>() / g.len() as f32;
            self.positions[g[0] as usize] = c;
            for &v in g {
                rep.insert(v, g[0]);
            }
        }
        let faces = std::mem::take(&mut self.faces);
        for f in faces {
            let mut nf: Vec<u32> = Vec::with_capacity(f.len());
            for v in f {
                let v = *rep.get(&v).unwrap_or(&v);
                if nf.last() != Some(&v) {
                    nf.push(v);
                }
            }
            while nf.len() > 1 && nf.first() == nf.last() {
                nf.pop();
            }
            if nf.len() >= 3 {
                self.faces.push(nf);
            }
        }
        let mut reps: Vec<u32> = groups.values().map(|g| g[0]).collect();
        let map = self.compact_vertices_map();
        reps.retain(|&v| map[v as usize] != u32::MAX);
        let mut out: Vec<u32> = reps.into_iter().map(|v| map[v as usize]).collect();
        out.sort_unstable();
        out
    }

    /// Cap: закрывает дыры по выбранным граничным рёбрам одной гранью на каждую замкнутую границу.
    /// Границы, выбранные не целиком, пропускаются. Возвращает номера новых граней.
    pub fn cap_borders(&mut self, edges: &[(u32, u32)]) -> Vec<usize> {
        let sel: HashSet<(u32, u32)> = edges.iter().map(|&(a, b)| edge_key(a, b)).collect();
        // Направленные рёбра граней; граничное — то, у которого нет обратного.
        let mut directed: HashSet<(u32, u32)> = HashSet::new();
        for f in &self.faces {
            for k in 0..f.len() {
                directed.insert((f[k], f[(k + 1) % f.len()]));
            }
        }
        // Грань-крышка идёт против направления граничного ребра: b -> a.
        let mut next: HashMap<u32, u32> = HashMap::new();
        for &(a, b) in &directed {
            if !directed.contains(&(b, a)) && sel.contains(&edge_key(a, b)) {
                next.insert(b, a);
            }
        }
        let mut added = Vec::new();
        let mut visited: HashSet<u32> = HashSet::new();
        let starts: Vec<u32> = {
            let mut v: Vec<u32> = next.keys().copied().collect();
            v.sort_unstable();
            v
        };
        for start in starts {
            if visited.contains(&start) {
                continue;
            }
            let mut face = vec![start];
            visited.insert(start);
            let mut cur = start;
            let mut closed = false;
            while let Some(&n) = next.get(&cur) {
                if n == start {
                    closed = true;
                    break;
                }
                if !visited.insert(n) {
                    break; // ветвление границы — не простая петля
                }
                face.push(n);
                cur = n;
            }
            if closed && face.len() >= 3 {
                self.faces.push(face);
                added.push(self.faces.len() - 1);
            }
        }
        self.rebuild_edges();
        added
    }

    /// Connect: на каждом выбранном ребре появляется вершина в середине; в грани, где выбрано
    /// ровно два ребра, середины соединяются новым ребром (грань делится надвое). В гранях с
    /// другим числом выбранных рёбер вершина просто добавляется в контур (без разреза).
    /// Возвращает новые рёбра-соединения.
    pub fn connect_edges(&mut self, edges: &[(u32, u32)]) -> Vec<(u32, u32)> {
        self.connect_edges_ex(edges, 1, 0.0, 0.0)
    }

    /// Remove: убирает выбранные внутренние рёбра, склеивая две соседние грани в одну
    /// (вершины остаются). Рёбра, склейка которых даёт некорректную грань, пропускаются.
    pub fn remove_edges(&mut self, edges: &[(u32, u32)]) {
        for &(a, b) in edges {
            let key = edge_key(a, b);
            let users: Vec<usize> = (0..self.faces.len())
                .filter(|&i| {
                    let f = &self.faces[i];
                    (0..f.len()).any(|k| edge_key(f[k], f[(k + 1) % f.len()]) == key)
                })
                .collect();
            if users.len() != 2 {
                continue;
            }
            let (i1, i2) = (users[0], users[1]);
            let f1 = self.faces[i1].clone();
            let f2 = self.faces[i2].clone();
            // f1 содержит a->b или b->a; ориентируем так, чтобы f1 шла p->q, а f2 q->p.
            let pos = (0..f1.len()).find(|&k| edge_key(f1[k], f1[(k + 1) % f1.len()]) == key).unwrap();
            let (p, q) = (f1[pos], f1[(pos + 1) % f1.len()]);
            // f1 от q по кругу до p (включая q, исключая p).
            let mut merged: Vec<u32> = (1..=f1.len()).map(|k| f1[(pos + k) % f1.len()]).collect(); // q ... p
            merged.pop(); // убрали p: он вернётся из f2
            let Some(p2) = f2.iter().position(|&v| v == p) else { continue };
            // f2 идёт q->p, значит после p в f2 следует остаток до q.
            let tail: Vec<u32> = (0..f2.len()).map(|k| f2[(p2 + k) % f2.len()]).take_while(|&v| v != q).collect(); // p ... (до q, без q)
            merged.extend(tail);
            let mut seen = HashSet::new();
            if merged.len() < 3 || !merged.iter().all(|v| seen.insert(*v)) {
                continue;
            }
            self.faces[i1] = merged;
            self.faces.remove(i2);
        }
        self.rebuild_edges();
    }

    /// Remove вершин валентности 2: вершина выкидывается из контуров граней (если останется ≥3 вершин).
    /// Остальные вершины пропускаются, чтобы не менять форму граней.
    pub fn remove_vertices(&mut self, verts: &[u32]) {
        for &v in verts {
            let valence = self.edges.iter().filter(|e| e[0] == v || e[1] == v).count();
            if valence != 2 {
                continue;
            }
            for f in self.faces.iter_mut() {
                if f.len() > 3 {
                    f.retain(|&x| x != v);
                }
            }
        }
        self.compact_vertices();
    }

    /// Flip: меняет направление нормалей выбранных граней.
    pub fn flip_faces(&mut self, faces: &[usize]) {
        for &f in faces {
            if let Some(face) = self.faces.get_mut(f) {
                face.reverse();
            }
        }
    }

    /// Рёбра граней для быстрых запросов: ребро -> грани, вершина -> рёбра.
    fn edge_faces(&self) -> HashMap<(u32, u32), Vec<usize>> {
        let mut m: HashMap<(u32, u32), Vec<usize>> = HashMap::new();
        for (i, f) in self.faces.iter().enumerate() {
            for k in 0..f.len() {
                m.entry(edge_key(f[k], f[(k + 1) % f.len()])).or_default().push(i);
            }
        }
        m
    }

    /// Ring: рёбра, «параллельные» данному через четырёхугольники (противоположные рёбра граней).
    pub fn edge_ring(&self, e: (u32, u32)) -> Vec<(u32, u32)> {
        let e = edge_key(e.0, e.1);
        let ef = self.edge_faces();
        if !ef.contains_key(&e) {
            return Vec::new();
        }
        let mut seen: HashSet<(u32, u32)> = HashSet::from([e]);
        let mut stack = vec![e];
        while let Some(cur) = stack.pop() {
            for &fi in &ef[&cur] {
                let f = &self.faces[fi];
                if f.len() != 4 {
                    continue;
                }
                let k = (0..4).find(|&k| edge_key(f[k], f[(k + 1) % 4]) == cur).unwrap();
                let opp = edge_key(f[(k + 2) % 4], f[(k + 3) % 4]);
                if seen.insert(opp) {
                    stack.push(opp);
                }
            }
        }
        let mut v: Vec<_> = seen.into_iter().collect();
        v.sort_unstable();
        v
    }

    /// Loop: цепочка рёбер вдоль данного; на вершине валентности 4 продолжается ребром,
    /// не делящим с текущим общей грани.
    pub fn edge_loop(&self, e: (u32, u32)) -> Vec<(u32, u32)> {
        let e = edge_key(e.0, e.1);
        let ef = self.edge_faces();
        if !ef.contains_key(&e) {
            return Vec::new();
        }
        let mut at: HashMap<u32, Vec<(u32, u32)>> = HashMap::new();
        for &k in ef.keys() {
            at.entry(k.0).or_default().push(k);
            at.entry(k.1).or_default().push(k);
        }
        let mut seen: HashSet<(u32, u32)> = HashSet::from([e]);
        let mut stack = vec![e];
        while let Some(cur) = stack.pop() {
            for v in [cur.0, cur.1] {
                let inc = &at[&v];
                if inc.len() != 4 {
                    continue;
                }
                let cur_faces = &ef[&cur];
                if let Some(&next) = inc.iter().find(|&&n| n != cur && ef[&n].iter().all(|f| !cur_faces.contains(f))) {
                    if seen.insert(next) {
                        stack.push(next);
                    }
                }
            }
        }
        let mut v: Vec<_> = seen.into_iter().collect();
        v.sort_unstable();
        v
    }

    /// Bridge: соединяет две выбранные границы-дыры поясом четырёхугольников. Границы должны
    /// иметь одинаковое число рёбер; смещение подбирается по минимальной суммарной длине.
    /// Возвращает номера новых граней.
    pub fn bridge_borders(&mut self, edges: &[(u32, u32)]) -> Vec<usize> {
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
                next.insert(b, a); // направление «крышки», как в cap_borders
            }
        }
        let mut starts: Vec<u32> = next.keys().copied().collect();
        starts.sort_unstable();
        let mut loops: Vec<Vec<u32>> = Vec::new();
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
        if loops.len() != 2 || loops[0].len() != loops[1].len() {
            return Vec::new();
        }
        let (a, b) = (&loops[0], &loops[1]);
        let n = a.len();
        // Обе петли идут в направлении «крышки»; для пояса вторую обходим навстречу.
        let cost = |shift: usize| -> f32 {
            (0..n).map(|i| self.positions[a[i] as usize].distance(self.positions[b[(shift + n - i) % n] as usize])).sum()
        };
        let best = (0..n).min_by(|&x, &y| cost(x).total_cmp(&cost(y))).unwrap_or(0);
        let mut added = Vec::new();
        for i in 0..n {
            let j = (i + 1) % n;
            let bi = b[(best + n - i) % n];
            let bj = b[(best + n - j) % n];
            self.faces.push(vec![a[i], a[j], bj, bi]);
            added.push(self.faces.len() - 1);
        }
        self.rebuild_edges();
        added
    }

    fn retain_faces(&mut self, keep: impl Fn(usize, &[u32]) -> bool) {
        let faces = std::mem::take(&mut self.faces);
        self.faces = faces.into_iter().enumerate().filter(|(i, f)| keep(*i, f)).map(|(_, f)| f).collect();
        self.compact_vertices();
    }

    /// Удалить грани (остальные грани остаются, неиспользуемые вершины пропадают).
    pub fn delete_faces(&mut self, faces: &[usize]) {
        let set: HashSet<usize> = faces.iter().copied().collect();
        self.retain_faces(|i, _| !set.contains(&i));
    }

    /// Удалить вершины вместе с гранями, которые их используют.
    pub fn delete_vertices(&mut self, verts: &[u32]) {
        let set: HashSet<u32> = verts.iter().copied().collect();
        self.retain_faces(|_, f| !f.iter().any(|v| set.contains(v)));
    }

    /// Удалить рёбра вместе с гранями, которые их используют.
    pub fn delete_edges(&mut self, edges: &[(u32, u32)]) {
        let set: HashSet<(u32, u32)> = edges.iter().map(|&(a, b)| edge_key(a, b)).collect();
        self.retain_faces(|_, f| {
            !(0..f.len()).any(|k| set.contains(&edge_key(f[k], f[(k + 1) % f.len()])))
        });
    }

    /// Центр грани (среднее вершин).
    pub fn face_centroid(&self, f: usize) -> Vec3 {
        let face = &self.faces[f];
        face.iter().map(|&v| self.positions[v as usize]).sum::<Vec3>() / face.len().max(1) as f32
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn all_meshes() -> Vec<Mesh> {
        vec![
            Mesh::make_box(10.0, 20.0, 30.0),
            Mesh::make_sphere(10.0, 16),
            Mesh::make_sphere(10.0, 4),
            Mesh::make_cylinder(5.0, 20.0, 12),
        ]
    }

    #[test]
    fn box_topology() {
        let m = Mesh::make_box(10.0, 20.0, 30.0);
        assert_eq!(m.positions.len(), 8);
        assert_eq!(m.faces.len(), 6);
        assert_eq!(m.edges.len(), 12);
        let (min, max) = m.bounds();
        assert_eq!(min, Vec3::new(-10.0, -5.0, 0.0));
        assert_eq!(max, Vec3::new(10.0, 5.0, 30.0));
    }

    #[test]
    fn edges_in_range_and_unique() {
        for m in all_meshes() {
            let n = m.positions.len() as u32;
            assert!(m.edges.iter().all(|e| e[0] < n && e[1] < n));
            let set: HashSet<_> = m.edges.iter().map(|e| (e[0].min(e[1]), e[0].max(e[1]))).collect();
            assert_eq!(set.len(), m.edges.len());
        }
    }

    #[test]
    fn normals_point_outwards() {
        // Все примитивы выпуклые: нормаль грани смотрит от центра фигуры.
        for m in all_meshes() {
            let (min, max) = m.bounds();
            let center = (min + max) * 0.5;
            for f in &m.faces {
                let c: Vec3 = f.iter().map(|&i| m.positions[i as usize]).sum::<Vec3>() / f.len() as f32;
                let n = m.face_normal(f);
                assert!(n.dot(c - center) > 0.0, "грань {f:?} вывернута");
            }
        }
    }

    #[test]
    fn triangulation_counts() {
        let b = Mesh::make_box(1.0, 1.0, 1.0);
        assert_eq!(b.triangulate(45.0).len(), 12 * 3);
        // Куб: нормали не сглаживаются (угол 90° > 45°).
        for v in b.triangulate(45.0) {
            assert!((v.normal.length() - 1.0).abs() < 1e-5);
            assert!(v.normal.abs().max_element() > 0.999);
        }
    }

    #[test]
    fn sphere_normals_are_smooth() {
        let m = Mesh::make_sphere(10.0, 16);
        let center = Vec3::new(0.0, 0.0, 10.0);
        for v in m.triangulate(45.0) {
            let radial = (v.pos - center).normalize();
            assert!(v.normal.dot(radial) > 0.95, "нормаль сферы не радиальна");
        }
    }

    #[test]
    fn ray_hits_box_top() {
        let m = Mesh::make_box(10.0, 10.0, 10.0);
        let t = m.ray_intersect(Vec3::new(0.0, 0.0, 100.0), Vec3::new(0.0, 0.0, -1.0));
        assert!((t.unwrap() - 90.0).abs() < 1e-3);
        assert!(m.ray_intersect(Vec3::new(50.0, 0.0, 100.0), Vec3::new(0.0, 0.0, -1.0)).is_none());
    }

    #[test]
    fn primitives_are_closed_and_consistent() {
        for m in all_meshes() {
            assert!(m.is_closed_consistent());
        }
    }

    #[test]
    fn extrude_top_of_box() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        let caps = m.extrude_faces(&[1], 5.0);
        assert_eq!(caps, vec![1]);
        assert_eq!(m.positions.len(), 12);
        assert_eq!(m.faces.len(), 6 + 4);
        assert!(m.is_closed_consistent());
        assert!((m.bounds().1.z - 15.0).abs() < 1e-5);
        // Крышка действительно смотрит вверх и поднялась.
        assert!(m.face_normal(&m.faces[1]).z > 0.99);
        assert!((m.face_centroid(1).z - 15.0).abs() < 1e-5);
    }

    #[test]
    fn extrude_inward_stays_consistent() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        m.extrude_faces(&[1], -4.0);
        assert!(m.is_closed_consistent());
        assert!((m.face_centroid(1).z - 6.0).abs() < 1e-5);
    }

    #[test]
    fn extrude_two_adjacent_faces_as_one_group() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        // Верх (1) и передняя грань (2) делят ребро: одна область, одна нормаль.
        m.extrude_faces(&[1, 2], 3.0);
        assert!(m.is_closed_consistent());
        // Область выдавилась вдоль общей нормали, а не развалилась на две.
        let n = m.face_normal(&m.faces[1]);
        assert!(n.z > 0.99, "{n:?}");
    }

    #[test]
    fn extrude_separate_regions_independently() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        // Верх (1) и низ (0) не соприкасаются рёбрами: две области.
        m.extrude_faces(&[0, 1], 2.0);
        assert!(m.is_closed_consistent());
        let b = m.bounds();
        assert!((b.1.z - 12.0).abs() < 1e-5 && (b.0.z + 2.0).abs() < 1e-5, "{b:?}");
    }

    #[test]
    fn extrude_whole_closed_mesh_keeps_topology() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        m.extrude_faces(&[0, 1, 2, 3, 4, 5], 5.0);
        assert_eq!((m.positions.len(), m.faces.len()), (8, 6));
        assert!(m.is_closed_consistent());
    }

    #[test]
    fn inset_top_face_shrinks_cap_and_keeps_topology() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        let inner = m.inset_faces(&[1], 2.0);
        assert_eq!(inner.len(), 1);
        assert_eq!(m.faces.len(), 6 + 4);
        assert!(m.is_closed_consistent());
        // Было 10×10, после inset 2 с каждой стороны — 6×6, остаётся на высоте 10 и смотрит вверх.
        let area = m.face_area_normal(&m.faces[inner[0]]).length() * 0.5;
        assert!((area - 36.0).abs() < 1e-3, "{area}");
        assert!((m.face_centroid(inner[0]).z - 10.0).abs() < 1e-5);
        assert!(m.face_normal(&m.faces[inner[0]]).z > 0.99);
    }

    #[test]
    fn inset_negative_grows_outward() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        let inner = m.inset_faces(&[1], -1.0);
        assert!(m.is_closed_consistent());
        let area = m.face_area_normal(&m.faces[inner[0]]).length() * 0.5;
        assert!((area - 144.0).abs() < 1e-3, "{area}");
    }

    #[test]
    fn inset_group_of_two_faces_moves_only_outer_border() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        // Верх (1) и перед (2) — одна область: общее ребро не получает кольца.
        m.inset_faces(&[1, 2], 1.0);
        assert!(m.is_closed_consistent());
        // 2 исходные + 4 остальные + кольцо по периметру области (6 рёбер).
        assert_eq!(m.faces.len(), 6 + 6);
    }

    #[test]
    fn bevel_lifts_and_shrinks() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        let caps = m.bevel_faces(&[1], 3.0, -2.0);
        assert!(m.is_closed_consistent());
        // Одно кольцо стенок: 6 исходных граней + 4 наклонных.
        assert_eq!(m.faces.len(), 10);
        let c = caps[0];
        assert!((m.face_centroid(c).z - 13.0).abs() < 1e-5);
        let area = m.face_area_normal(&m.faces[c]).length() * 0.5;
        assert!((area - 36.0).abs() < 1e-3, "{area}");
    }

    #[test]
    fn inset_ignores_bad_indices() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        assert!(m.inset_faces(&[99], 1.0).is_empty());
        assert_eq!(m.faces.len(), 6);
    }

    #[test]
    fn border_and_element_queries() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        assert!(m.boundary_edges().is_empty());
        m.delete_faces(&[1]); // верх убран — открытая дыра
        let b = m.boundary_edges();
        assert_eq!(b.len(), 4);
        assert_eq!(m.border_of_edge(b[0]).len(), 4);
        // Не граничное ребро — пусто.
        let inner = m.edges.iter().map(|e| edge_key(e[0], e[1])).find(|e| !b.contains(e)).unwrap();
        assert!(m.border_of_edge(inner).is_empty());
        // Коробка — один элемент; два разнесённых куба — два.
        assert_eq!(m.element_of_face(0).len(), 5);
    }

    #[test]
    fn weld_merges_close_vertices_and_drops_degenerate_faces() {
        // Два квада рядом, их общий край — две пары почти совпадающих вершин.
        let p = |x: f32, y: f32| Vec3::new(x, y, 0.0);
        let pos = vec![p(0., 0.), p(1., 0.), p(1., 1.), p(0., 1.), p(1.001, 0.), p(2., 0.), p(2., 1.), p(1.001, 1.)];
        let mut m = Mesh::from_faces(pos, vec![vec![0, 1, 2, 3], vec![4, 5, 6, 7]]);
        let out = m.weld_vertices(&[1, 2, 4, 7], 0.01);
        assert_eq!(out.len(), 2);
        assert_eq!(m.positions.len(), 6);
        assert_eq!(m.faces.len(), 2);
        // Общее ребро теперь одно: рёбер 7 вместо 8.
        assert_eq!(m.edges.len(), 7);
    }

    #[test]
    fn weld_collapsing_a_face_removes_it() {
        let p = |x: f32, y: f32| Vec3::new(x, y, 0.0);
        let mut m = Mesh::from_faces(vec![p(0., 0.), p(0.001, 0.), p(0., 1.), p(5., 5.), p(6., 5.), p(5., 6.)],
            vec![vec![0, 1, 2], vec![3, 4, 5]]);
        m.weld_vertices(&[0, 1, 2], 10.0);
        assert_eq!(m.faces.len(), 1);
    }

    #[test]
    fn by_polygon_extrudes_each_face_with_own_walls() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        // Верх (1) и перед (2): каждая грань отдельно, по своей нормали, со своими 4 стенками.
        let caps = m.extrude_faces_mode(&[1, 2], 3.0, PolyMode::ByPolygon);
        assert_eq!(caps.len(), 2);
        assert_eq!(m.faces.len(), 6 + 8);
        assert!(m.is_closed_consistent());
        assert!(m.face_normal(&m.faces[1]).z > 0.99);
        assert!(m.face_normal(&m.faces[2]).z.abs() < 1e-4); // передняя грань смотрит вдоль Y, не вверх
    }

    #[test]
    fn local_normal_keeps_group_connected_and_consistent() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        m.extrude_faces_mode(&[1, 2], 2.0, PolyMode::LocalNormal);
        assert!(m.is_closed_consistent());
        // Группа осталась связной: стенки только по внешней границе области (6 рёбер).
        assert_eq!(m.faces.len(), 6 + 6);
    }

    #[test]
    fn inset_by_polygon_and_bevel_modes() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        m.inset_faces_mode(&[1, 2], 1.0, PolyMode::ByPolygon);
        assert!(m.is_closed_consistent());
        assert_eq!(m.faces.len(), 6 + 8);
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        m.bevel_faces_mode(&[1, 2], 2.0, -1.0, PolyMode::ByPolygon);
        assert!(m.is_closed_consistent());
    }

    #[test]
    fn bias_restores_thickness_on_angled_group() {
        // Две соседние грани под 90°: при Bias 0 толщина под ними меньше заданной, при 1 — равна.
        let thickness = |bias: f32| {
            let mut m = Mesh::make_box(10.0, 10.0, 10.0);
            let caps = m.extrude_faces_bias(&[1, 2], 4.0, PolyMode::LocalNormal, bias);
            let n = m.face_normal(&m.faces[caps[0]]);
            let c = m.face_centroid(caps[0]);
            let base = Mesh::make_box(10.0, 10.0, 10.0).face_centroid(caps[0]);
            (c - base).dot(n)
        };
        assert!(thickness(0.0) < 3.9, "{}", thickness(0.0));
        assert!((thickness(1.0) - 4.0).abs() < 0.2, "{}", thickness(1.0));
    }

    #[test]
    fn cap_closes_open_box() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        m.delete_faces(&[1]);
        let b = m.boundary_edges();
        let added = m.cap_borders(&b);
        assert_eq!(added.len(), 1);
        assert_eq!(m.faces.len(), 6);
        assert!(m.is_closed_consistent());
        // Частично выбранная граница не закрывается.
        let mut m2 = Mesh::make_box(10.0, 10.0, 10.0);
        m2.delete_faces(&[1]);
        let b2 = m2.boundary_edges();
        assert!(m2.cap_borders(&b2[..2]).is_empty());
    }

    #[test]
    fn connect_splits_faces_and_stays_closed() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        // Два противоположных ребра грани 1 (верх): берём рёбра грани и выбираем 0-е и 2-е.
        let f = m.faces[1].clone();
        let e0 = edge_key(f[0], f[1]);
        let e2 = edge_key(f[2], f[3]);
        let created = m.connect_edges(&[e0, e2]);
        assert_eq!(created.len(), 1);
        // Верх разделился на два, соседние грани получили вершину в контур.
        assert_eq!(m.faces.len(), 7);
        assert!(m.is_closed_consistent());
        let (a, b) = created[0];
        let len = m.positions[a as usize].distance(m.positions[b as usize]);
        assert!((len - 10.0).abs() < 1e-4, "{len}");
    }

    #[test]
    fn remove_edge_merges_faces() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        let f = m.faces[1].clone();
        // Ребро между верхом (1) и соседней гранью: берём ребро верха.
        m.remove_edges(&[(f[0].min(f[1]), f[0].max(f[1]))]);
        assert_eq!(m.faces.len(), 5);
        assert!(m.is_closed_consistent());
        assert!(m.faces.iter().any(|f| f.len() == 6));
    }

    #[test]
    fn flip_reverses_normals() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        let n0 = m.face_normal(&m.faces[1]);
        m.flip_faces(&[1]);
        assert!(m.face_normal(&m.faces[1]).dot(n0) < -0.99);
    }

    #[test]
    fn ring_and_loop_on_box() {
        let m = Mesh::make_box(10.0, 10.0, 10.0);
        let f = m.faces[1].clone();
        let e = (f[0].min(f[1]), f[0].max(f[1]));
        // Ring коробки: 4 параллельных ребра.
        assert_eq!(m.edge_ring(e).len(), 4);
        // Loop: сетка 3x3 вершины (4 квада), центр имеет валентность 4: от ребра (1,4) цепочка (1,4),(4,7).
        let p = |x: f32, y: f32| Vec3::new(x, y, 0.0);
        let mut pos = Vec::new();
        for y in 0..3 {
            for x in 0..3 {
                pos.push(p(x as f32, y as f32));
            }
        }
        let faces = vec![vec![0, 1, 4, 3], vec![1, 2, 5, 4], vec![3, 4, 7, 6], vec![4, 5, 8, 7]];
        let g = Mesh::from_faces(pos, faces);
        assert_eq!(g.edge_loop((1, 4)), vec![(1, 4), (4, 7)]);
    }

    #[test]
    fn bridge_connects_two_holes() {
        // Две коробки друг над другом без обращённых граней, соединяем дырами.
        let mut a = Mesh::make_box(10.0, 10.0, 10.0);
        let mut b = Mesh::make_box(10.0, 10.0, 10.0);
        for p in b.positions.iter_mut() {
            p.z += 30.0;
        }
        a.delete_faces(&[1]);
        let off = a.positions.len() as u32;
        b.delete_faces(&[0]);
        a.positions.extend(b.positions.iter().copied());
        a.faces.extend(b.faces.iter().map(|f| f.iter().map(|v| v + off).collect()));
        a.rebuild_edges();
        let borders = a.boundary_edges();
        assert_eq!(borders.len(), 8);
        let added = a.bridge_borders(&borders);
        assert_eq!(added.len(), 4);
        assert!(a.is_closed_consistent());
    }

    fn box_edge(m: &Mesh, a: u32, b: u32) -> (u32, u32) {
        assert!(m.edges.iter().any(|e| edge_key(e[0], e[1]) == edge_key(a, b)));
        edge_key(a, b)
    }

    #[test]
    fn chamfer_single_box_edge() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        let e = box_edge(&m, 4, 5); // верхнее ребро
        assert_eq!(m.chamfer_edges(&[e], 1.0), 1);
        assert!(m.is_closed_consistent());
        // 6 исходных граней + полоса (+ крышки в концах при валентности > 3 нет): 7 граней.
        assert_eq!(m.faces.len(), 7);
    }

    #[test]
    fn chamfer_top_loop_and_all_edges() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        let top: Vec<_> = [(4, 5), (5, 6), (6, 7), (7, 4)].iter().map(|&(a, b)| box_edge(&m, a, b)).collect();
        assert_eq!(m.chamfer_edges(&top, 1.0), 4);
        assert!(m.is_closed_consistent());
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        let all: Vec<_> = m.edges.iter().map(|e| edge_key(e[0], e[1])).collect();
        assert_eq!(m.chamfer_edges(&all, 1.0), 12);
        assert!(m.is_closed_consistent());
        // 6 граней + 12 полос + 8 угловых треугольников.
        assert_eq!(m.faces.len(), 26);
    }

    #[test]
    fn connect_segments_pinch_slide() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        let f = m.faces[1].clone();
        let e0 = edge_key(f[0], f[1]);
        let e2 = edge_key(f[2], f[3]);
        let created = m.connect_edges_ex(&[e0, e2], 3, 0.0, 0.0);
        assert_eq!(created.len(), 3);
        assert_eq!(m.faces.len(), 6 + 3);
        assert!(m.is_closed_consistent());
        // Pinch 100 стягивает все точки в центр ребра, длины связей остаются 10.
        let mut m2 = Mesh::make_box(10.0, 10.0, 10.0);
        let c2 = m2.connect_edges_ex(&[e0, e2], 2, 50.0, 10.0);
        assert_eq!(c2.len(), 2);
        assert!(m2.is_closed_consistent());
    }

    #[test]
    fn bridge_segments_and_edges() {
        let make = || {
            let mut a = Mesh::make_box(10.0, 10.0, 10.0);
            let mut b = Mesh::make_box(10.0, 10.0, 10.0);
            for p in b.positions.iter_mut() {
                p.z += 30.0;
            }
            a.delete_faces(&[1]);
            let off = a.positions.len() as u32;
            b.delete_faces(&[0]);
            a.positions.extend(b.positions.iter().copied());
            a.faces.extend(b.faces.iter().map(|f| f.iter().map(|v| v + off).collect()));
            a.rebuild_edges();
            a
        };
        let mut a = make();
        let borders = a.boundary_edges();
        let p = BridgeParams { segments: 3, taper: -10.0, ..Default::default() };
        let added = a.bridge_borders_ex(&borders, p);
        assert_eq!(added.len(), 12);
        assert!(a.is_closed_consistent());
        // Bridge двух рёбер (режим Edge): одна грань.
        let mut a = make();
        let borders = a.boundary_edges();
        let first = borders[0];
        let second = *borders.iter().find(|e| e.0 >= 8 && e.1 >= 8).unwrap();
        let added = a.bridge_edges(&[first, second], BridgeParams::default());
        assert_eq!(added.len(), 1);
    }

    #[test]
    fn extrude_ignores_bad_indices() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        assert!(m.extrude_faces(&[99], 5.0).is_empty());
        assert_eq!(m.faces.len(), 6);
    }

    #[test]
    fn delete_face_leaves_open_mesh() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        m.delete_faces(&[1]);
        assert_eq!(m.faces.len(), 5);
        assert_eq!(m.positions.len(), 8, "вершины верха ещё нужны боковым граням");
        assert!(!m.is_closed_consistent());
    }

    #[test]
    fn delete_vertex_removes_its_faces_and_compacts() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        m.delete_vertices(&[0]);
        assert_eq!(m.faces.len(), 3);
        assert_eq!(m.positions.len(), 7);
        let n = m.positions.len() as u32;
        assert!(m.faces.iter().flatten().all(|&v| v < n));
    }

    #[test]
    fn delete_edge_removes_both_adjacent_faces() {
        let mut m = Mesh::make_box(10.0, 10.0, 10.0);
        m.delete_edges(&[(0, 1)]);
        assert_eq!(m.faces.len(), 4);
    }

    #[test]
    fn ray_reports_face_index() {
        let m = Mesh::make_box(10.0, 10.0, 10.0);
        let (f, t) = m.ray_intersect_face(Vec3::new(0.0, 0.0, 100.0), Vec3::new(0.0, 0.0, -1.0)).unwrap();
        assert_eq!(f, 1, "верхняя грань");
        assert!((t - 90.0).abs() < 1e-3);
    }
}
