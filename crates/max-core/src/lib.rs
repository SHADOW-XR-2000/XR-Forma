//! Ядро сцены: объекты, трансформации, параметры примитивов, выделение, история.
//!
//! Дальше сюда добавятся: иерархия (parent/child), стек модификаторов
//! (Bend, Twist, Turbosmooth...) и переход истории на Command-паттерн.

use glam::{Mat4, Quat, Vec3};
use max_geom::Mesh;
use std::collections::hash_map::DefaultHasher;
use std::collections::BTreeSet;
use std::hash::{Hash, Hasher};

/// Позиция + поворот + масштаб объекта (в локальных осях объекта).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Transform {
    pub position: Vec3,
    pub rotation: Quat,
    pub scale: Vec3,
}

impl Transform {
    pub const IDENTITY: Transform = Transform {
        position: Vec3::ZERO,
        rotation: Quat::IDENTITY,
        scale: Vec3::ONE,
    };

    pub fn from_position(position: Vec3) -> Self {
        Transform { position, ..Self::IDENTITY }
    }

    pub fn matrix(&self) -> Mat4 {
        Mat4::from_scale_rotation_translation(self.scale, self.rotation, self.position)
    }
}

/// Параметрический примитив (раздел Create → Standard Primitives).
#[derive(Clone, Debug, PartialEq)]
pub enum Primitive {
    Box { length: f32, width: f32, height: f32 },
    Sphere { radius: f32, segments: u32 },
    Cylinder { radius: f32, height: f32, sides: u32 },
}

impl Primitive {
    pub fn default_box() -> Self {
        Primitive::Box { length: 20.0, width: 20.0, height: 20.0 }
    }
    pub fn default_sphere() -> Self {
        Primitive::Sphere { radius: 10.0, segments: 16 }
    }
    pub fn default_cylinder() -> Self {
        Primitive::Cylinder { radius: 8.0, height: 25.0, sides: 16 }
    }

    pub fn class_name(&self) -> &'static str {
        match self {
            Primitive::Box { .. } => "Box",
            Primitive::Sphere { .. } => "Sphere",
            Primitive::Cylinder { .. } => "Cylinder",
        }
    }

    pub fn build_mesh(&self) -> Mesh {
        match *self {
            Primitive::Box { length, width, height } => Mesh::make_box(length, width, height),
            Primitive::Sphere { radius, segments } => Mesh::make_sphere(radius, segments),
            Primitive::Cylinder { radius, height, sides } => {
                Mesh::make_cylinder(radius, height, sides)
            }
        }
    }

    fn hash_into(&self, h: &mut impl Hasher) {
        match *self {
            Primitive::Box { length, width, height } => {
                (0u8, length.to_bits(), width.to_bits(), height.to_bits()).hash(h)
            }
            Primitive::Sphere { radius, segments } => (1u8, radius.to_bits(), segments).hash(h),
            Primitive::Cylinder { radius, height, sides } => {
                (2u8, radius.to_bits(), height.to_bits(), sides).hash(h)
            }
        }
    }
}

#[derive(Clone)]
pub struct Object {
    pub name: String,
    pub primitive: Primitive,
    pub transform: Transform,
    /// Цвет wireframe (R, G, B), как «Object Color» в Max.
    pub color: [u8; 3],
    pub mesh: Mesh,
    /// Преобразован в Editable Poly: меш правится напрямую, параметры
    /// примитива больше не влияют на геометрию.
    pub editable: bool,
}

impl Object {
    /// Пересобрать меш после изменения параметров (для Editable Poly — ничего).
    pub fn rebuild(&mut self) {
        if !self.editable {
            self.mesh = self.primitive.build_mesh();
        }
    }

    /// Convert To → Editable Poly. Меш остаётся как был, но становится правимым.
    pub fn convert_to_poly(&mut self) {
        self.editable = true;
    }

    /// Название класса объекта для стека модификаторов.
    pub fn class_name(&self) -> &'static str {
        if self.editable {
            "Editable Poly"
        } else {
            self.primitive.class_name()
        }
    }

    /// Ограничивающая сфера в мировых координатах: (центр, радиус).
    pub fn world_bounds(&self) -> (Vec3, f32) {
        let m = self.transform.matrix();
        let pts: Vec<Vec3> = self.mesh.positions.iter().map(|p| m.transform_point3(*p)).collect();
        if pts.is_empty() {
            return (self.transform.position, 1.0);
        }
        let (mut min, mut max) = (Vec3::splat(f32::MAX), Vec3::splat(f32::MIN));
        for p in &pts {
            min = min.min(*p);
            max = max.max(*p);
        }
        let c = (min + max) * 0.5;
        (c, ((max - min).length() * 0.5).max(0.001))
    }
}

const PALETTE: [[u8; 3]; 8] = [
    [86, 180, 233],
    [230, 159, 0],
    [0, 158, 115],
    [240, 228, 66],
    [213, 94, 0],
    [204, 121, 167],
    [140, 200, 90],
    [150, 150, 230],
];

#[derive(Clone, Default)]
pub struct Scene {
    pub objects: Vec<Object>,
    pub selected: Option<usize>,
    counter: usize,
}

impl Scene {
    pub fn add(&mut self, primitive: Primitive, position: Vec3) -> usize {
        self.counter += 1;
        let name = format!("{}{:03}", primitive.class_name(), self.counter);
        let mesh = primitive.build_mesh();
        self.objects.push(Object {
            name,
            primitive,
            transform: Transform::from_position(position),
            color: PALETTE[(self.counter - 1) % PALETTE.len()],
            mesh,
            editable: false,
        });
        let idx = self.objects.len() - 1;
        self.selected = Some(idx);
        idx
    }

    pub fn delete_selected(&mut self) {
        if let Some(i) = self.selected.take() {
            self.objects.remove(i);
        }
    }

    pub fn selected_mut(&mut self) -> Option<&mut Object> {
        self.selected.and_then(|i| self.objects.get_mut(i))
    }

    /// Ограничивающая сфера выделенного объекта или всей сцены.
    pub fn focus_bounds(&self) -> Option<(Vec3, f32)> {
        if let Some(o) = self.selected.and_then(|i| self.objects.get(i)) {
            return Some(o.world_bounds());
        }
        let bounds: Vec<(Vec3, f32)> = self.objects.iter().map(|o| o.world_bounds()).collect();
        if bounds.is_empty() {
            return None;
        }
        let center = bounds.iter().map(|b| b.0).sum::<Vec3>() / bounds.len() as f32;
        let radius = bounds.iter().map(|b| (b.0 - center).length() + b.1).fold(0.0, f32::max);
        Some((center, radius))
    }

    /// Дешёвый «отпечаток» содержимого сцены (без выделения): по нему история
    /// понимает, изменилось ли что-то.
    pub fn signature(&self) -> u64 {
        let mut h = DefaultHasher::new();
        self.objects.len().hash(&mut h);
        for o in &self.objects {
            o.name.hash(&mut h);
            o.color.hash(&mut h);
            o.primitive.hash_into(&mut h);
            let t = &o.transform;
            for f in t.position.to_array().iter().chain(t.scale.to_array().iter()) {
                f.to_bits().hash(&mut h);
            }
            for f in t.rotation.to_array() {
                f.to_bits().hash(&mut h);
            }
            o.editable.hash(&mut h);
            if o.editable {
                // Правимый меш — часть содержимого сцены: правки вершин попадают в историю.
                for p in &o.mesh.positions {
                    for f in p.to_array() {
                        f.to_bits().hash(&mut h);
                    }
                }
                for face in &o.mesh.faces {
                    face.hash(&mut h);
                }
            }
        }
        h.finish()
    }
}

/// История Undo/Redo на снимках сцены.
///
/// Принцип: `committed` — последнее «устойчивое» состояние. Когда пользователь
/// закончил действие (отпустил мышь и т.п.), приложение вызывает
/// `commit_if_changed`: если отпечаток сцены отличается от `committed`, старое
/// состояние уходит в стек undo. Одно перетаскивание = один шаг отмены.
///
/// Снимки целиком копируют сцену — для маленьких сцен нормально; позже
/// заменим на Command-паттерн (хранить только изменения).
pub struct History {
    undo: Vec<Scene>,
    redo: Vec<Scene>,
    committed: Scene,
    committed_sig: u64,
}

const HISTORY_LIMIT: usize = 100;

impl History {
    pub fn new(scene: &Scene) -> Self {
        History {
            undo: Vec::new(),
            redo: Vec::new(),
            committed: scene.clone(),
            committed_sig: scene.signature(),
        }
    }

    pub fn commit_if_changed(&mut self, scene: &Scene) -> bool {
        let sig = scene.signature();
        if sig == self.committed_sig {
            // Выделение не входит в отпечаток, но держим его актуальным.
            self.committed.selected = scene.selected;
            return false;
        }
        self.undo.push(std::mem::replace(&mut self.committed, scene.clone()));
        if self.undo.len() > HISTORY_LIMIT {
            self.undo.remove(0);
        }
        self.redo.clear();
        self.committed_sig = sig;
        true
    }

    pub fn undo(&mut self, scene: &mut Scene) -> bool {
        self.commit_if_changed(scene);
        let Some(prev) = self.undo.pop() else { return false };
        self.redo.push(std::mem::replace(&mut self.committed, prev.clone()));
        self.committed_sig = prev.signature();
        *scene = prev;
        true
    }

    pub fn redo(&mut self, scene: &mut Scene) -> bool {
        self.commit_if_changed(scene);
        let Some(next) = self.redo.pop() else { return false };
        self.undo.push(std::mem::replace(&mut self.committed, next.clone()));
        self.committed_sig = next.signature();
        *scene = next;
        true
    }

    pub fn can_undo(&self) -> bool {
        !self.undo.is_empty()
    }
    pub fn can_redo(&self) -> bool {
        !self.redo.is_empty()
    }
}


// ------------------------------------------------------------ подобъекты

pub use max_geom::{BridgeParams, PolyMode};

mod polyops;
pub use polyops::{FieldSpec, OpParams, PolyOp};

/// Уровень редактирования (клавиши 1 / 2 / 4 в Max).
#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
pub enum SubLevel {
    #[default]
    Object,
    Vertex,
    Edge,
    /// Граница (замкнутая цепочка граничных рёбер); хранится как `edges`.
    Border,
    Polygon,
    /// Элемент (связная компонента граней); хранится как `faces`.
    Element,
}

impl SubLevel {
    /// Выделение хранится рёбрами (Edge, Border).
    pub fn uses_edges(self) -> bool {
        matches!(self, SubLevel::Edge | SubLevel::Border)
    }
    /// Выделение хранится гранями (Polygon, Element).
    pub fn uses_faces(self) -> bool {
        matches!(self, SubLevel::Polygon | SubLevel::Element)
    }
}

/// Элемент меша под курсором.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum SubItem {
    Vertex(u32),
    Edge(u32, u32),
    Face(usize),
}

/// Как клик меняет выделение: обычный — заменяет, Ctrl — добавляет, Alt — убирает.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum SubOp {
    Replace,
    Add,
    Remove,
}

/// Выделение вершин / рёбер / граней текущего Editable Poly.
/// Индексы относятся к мешу выделенного объекта; после правки топологии
/// выделение сбрасывается (индексы поменялись).
#[derive(Clone, Default, Debug)]
pub struct SubSel {
    pub level: SubLevel,
    pub verts: BTreeSet<u32>,
    /// Рёбра хранятся как (min, max).
    pub edges: BTreeSet<(u32, u32)>,
    pub faces: BTreeSet<usize>,
}

impl SubSel {
    pub fn clear(&mut self) {
        self.verts.clear();
        self.edges.clear();
        self.faces.clear();
    }

    pub fn set_level(&mut self, level: SubLevel) {
        if self.level != level {
            self.clear();
            self.level = level;
        }
    }

    pub fn count(&self) -> usize {
        match self.level {
            SubLevel::Object => 0,
            SubLevel::Vertex => self.verts.len(),
            SubLevel::Edge | SubLevel::Border => self.edges.len(),
            SubLevel::Polygon | SubLevel::Element => self.faces.len(),
        }
    }

    /// Сколько выделено «единиц» на текущем уровне: для Border — границ, для Element — элементов
    /// (остальные уровни — как `count`). Нужен меш, чтобы сгруппировать рёбра/грани.
    pub fn count_in(&self, mesh: &Mesh) -> usize {
        match self.level {
            SubLevel::Border => {
                let mut left: BTreeSet<(u32, u32)> = self.edges.clone();
                let mut n = 0;
                while let Some(&e) = left.iter().next() {
                    for x in mesh.border_of_edge(e) {
                        left.remove(&x);
                    }
                    left.remove(&e);
                    n += 1;
                }
                n
            }
            SubLevel::Element => {
                let mut left: BTreeSet<usize> = self.faces.clone();
                let mut n = 0;
                while let Some(&f) = left.iter().next() {
                    for x in mesh.element_of_face(f) {
                        left.remove(&x);
                    }
                    left.remove(&f);
                    n += 1;
                }
                n
            }
            _ => self.count(),
        }
    }

    pub fn is_empty(&self) -> bool {
        self.count() == 0
    }

    /// Применить клик: `item = None` — клик в пустоту.
    pub fn apply(&mut self, item: Option<SubItem>, op: SubOp) {
        if op == SubOp::Replace {
            self.clear();
        }
        let Some(item) = item else { return };
        let add = op != SubOp::Remove;
        match (self.level, item) {
            (SubLevel::Vertex, SubItem::Vertex(v)) => toggle(&mut self.verts, v, add),
            (SubLevel::Edge | SubLevel::Border, SubItem::Edge(a, b)) => toggle(&mut self.edges, max_geom::edge_key(a, b), add),
            (SubLevel::Polygon | SubLevel::Element, SubItem::Face(f)) => toggle(&mut self.faces, f, add),
            _ => {}
        }
    }

    /// Как `apply`, но для Border / Element клик по ребру / грани захватывает всю границу / весь элемент.
    pub fn apply_in(&mut self, mesh: &Mesh, item: Option<SubItem>, op: SubOp) {
        let expanded = match (self.level, item) {
            (SubLevel::Border, Some(SubItem::Edge(a, b))) => {
                let loop_edges = mesh.border_of_edge((a, b));
                if loop_edges.is_empty() {
                    None // клик по небраничному ребру — как в пустоту
                } else {
                    Some(loop_edges.into_iter().map(|e| SubItem::Edge(e.0, e.1)).collect::<Vec<_>>())
                }
            }
            (SubLevel::Element, Some(SubItem::Face(f))) => {
                Some(mesh.element_of_face(f).into_iter().map(SubItem::Face).collect::<Vec<_>>())
            }
            _ => {
                self.apply(item, op);
                return;
            }
        };
        if op == SubOp::Replace {
            self.clear();
        }
        for it in expanded.unwrap_or_default() {
            self.apply(Some(it), if op == SubOp::Remove { SubOp::Remove } else { SubOp::Add });
        }
    }

    /// Вершины, которые затрагивает текущее выделение (для перемещения/поворота/масштаба).
    pub fn vertex_indices(&self, mesh: &Mesh) -> Vec<u32> {
        let mut set = BTreeSet::new();
        match self.level {
            SubLevel::Object => {}
            SubLevel::Vertex => set.extend(self.verts.iter().copied()),
            SubLevel::Edge | SubLevel::Border => {
                for &(a, b) in &self.edges {
                    set.insert(a);
                    set.insert(b);
                }
            }
            SubLevel::Polygon | SubLevel::Element => {
                for &f in &self.faces {
                    if let Some(face) = mesh.faces.get(f) {
                        set.extend(face.iter().copied());
                    }
                }
            }
        }
        let n = mesh.positions.len() as u32;
        set.into_iter().filter(|&v| v < n).collect()
    }

    /// Центр выделения в локальных координатах меша (опорная точка гизмо).
    pub fn center(&self, mesh: &Mesh) -> Option<Vec3> {
        let verts = self.vertex_indices(mesh);
        if verts.is_empty() {
            return None;
        }
        let sum: Vec3 = verts.iter().map(|&v| mesh.positions[v as usize]).sum();
        Some(sum / verts.len() as f32)
    }

    /// Удалить выделенное вместе со связанными гранями и сбросить выделение.
    pub fn delete_from(&mut self, mesh: &mut Mesh) {
        match self.level {
            SubLevel::Object => return,
            SubLevel::Vertex => mesh.delete_vertices(&self.verts.iter().copied().collect::<Vec<_>>()),
            SubLevel::Edge | SubLevel::Border => mesh.delete_edges(&self.edges.iter().copied().collect::<Vec<_>>()),
            SubLevel::Polygon | SubLevel::Element => mesh.delete_faces(&self.faces.iter().copied().collect::<Vec<_>>()),
        }
        self.clear();
    }

    /// Extrude выделенных граней; выделение переходит на новые «крышки», как в Max.
    pub fn extrude(&mut self, mesh: &mut Mesh, amount: f32) {
        if !self.level.uses_faces() || self.faces.is_empty() {
            return;
        }
        let faces: Vec<usize> = self.faces.iter().copied().collect();
        let caps = mesh.extrude_faces(&faces, amount);
        self.faces = caps.into_iter().collect();
    }

    /// Grow: расширить выделение на одно «кольцо» (Vertex — соседи по рёбрам, Edge — рёбра,
    /// касающиеся выбранных вершин, Polygon — грани, имеющие общую вершину с выбранными).
    pub fn grow(&mut self, mesh: &Mesh) {
        self.resize(mesh, true);
    }

    /// Shrink: убрать крайние элементы выделения (те, что соприкасаются с невыбранными).
    pub fn shrink(&mut self, mesh: &Mesh) {
        self.resize(mesh, false);
    }

    fn resize(&mut self, mesh: &Mesh, grow: bool) {
        match self.level {
            SubLevel::Vertex => {
                let mut touch: BTreeSet<u32> = BTreeSet::new(); // вершины, у которых есть невыбранный сосед
                let mut grown = self.verts.clone();
                for e in &mesh.edges {
                    let (a, b) = (e[0], e[1]);
                    match (self.verts.contains(&a), self.verts.contains(&b)) {
                        (true, false) => {
                            touch.insert(a);
                            grown.insert(b);
                        }
                        (false, true) => {
                            touch.insert(b);
                            grown.insert(a);
                        }
                        _ => {}
                    }
                }
                self.verts = if grow { grown } else { self.verts.difference(&touch).copied().collect() };
            }
            SubLevel::Edge => {
                // Вершины выбранных рёбер; ребро «касается» выделения, если делит с ним вершину.
                let sel_v: BTreeSet<u32> = self.edges.iter().flat_map(|&(a, b)| [a, b]).collect();
                if grow {
                    for e in &mesh.edges {
                        if sel_v.contains(&e[0]) || sel_v.contains(&e[1]) {
                            self.edges.insert((e[0].min(e[1]), e[0].max(e[1])));
                        }
                    }
                } else {
                    let unsel_v: BTreeSet<u32> = mesh
                        .edges
                        .iter()
                        .map(|e| (e[0].min(e[1]), e[0].max(e[1])))
                        .filter(|e| !self.edges.contains(e))
                        .flat_map(|(a, b)| [a, b])
                        .collect();
                    self.edges.retain(|&(a, b)| !unsel_v.contains(&a) && !unsel_v.contains(&b));
                }
            }
            SubLevel::Polygon => {
                let sel_v: BTreeSet<u32> = self.faces.iter().flat_map(|&f| mesh.faces[f].iter().copied()).collect();
                if grow {
                    for (i, f) in mesh.faces.iter().enumerate() {
                        if f.iter().any(|v| sel_v.contains(v)) {
                            self.faces.insert(i);
                        }
                    }
                } else {
                    let unsel_v: BTreeSet<u32> = mesh
                        .faces
                        .iter()
                        .enumerate()
                        .filter(|(i, _)| !self.faces.contains(i))
                        .flat_map(|(_, f)| f.iter().copied())
                        .collect();
                    self.faces.retain(|&f| !mesh.faces[f].iter().any(|v| unsel_v.contains(v)));
                }
            }
            _ => {}
        }
    }

    /// Cap по выбранным границам (уровень Border); выделение сбрасывается — границ больше нет.
    pub fn cap(&mut self, mesh: &mut Mesh) {
        if self.level != SubLevel::Border || self.edges.is_empty() {
            return;
        }
        let edges: Vec<(u32, u32)> = self.edges.iter().copied().collect();
        if !mesh.cap_borders(&edges).is_empty() {
            self.edges.clear();
        }
    }

    /// Connect выбранных рёбер; выделение переходит на созданные рёбра.
    pub fn connect(&mut self, mesh: &mut Mesh) {
        if self.level != SubLevel::Edge || self.edges.len() < 2 {
            return;
        }
        let edges: Vec<(u32, u32)> = self.edges.iter().copied().collect();
        let created = mesh.connect_edges(&edges);
        if !created.is_empty() {
            self.edges = created.into_iter().collect();
        }
    }

    /// Remove (Backspace): рёбра — склеивает соседние грани; вершины — убирает вершины валентности 2.
    pub fn remove(&mut self, mesh: &mut Mesh) {
        match self.level {
            SubLevel::Edge => {
                let e: Vec<(u32, u32)> = self.edges.iter().copied().collect();
                mesh.remove_edges(&e);
                self.edges.clear();
            }
            SubLevel::Vertex => {
                let v: Vec<u32> = self.verts.iter().copied().collect();
                mesh.remove_vertices(&v);
                self.verts.clear();
            }
            _ => {}
        }
    }

    /// Flip выбранных граней (Polygon / Element).
    pub fn flip(&mut self, mesh: &mut Mesh) {
        if self.level.uses_faces() {
            let f: Vec<usize> = self.faces.iter().copied().collect();
            mesh.flip_faces(&f);
        }
    }

    /// Ring / Loop для выбранных рёбер (уровень Edge): выделение дополняется.
    pub fn ring(&mut self, mesh: &Mesh, loop_mode: bool) {
        if self.level != SubLevel::Edge {
            return;
        }
        let cur: Vec<(u32, u32)> = self.edges.iter().copied().collect();
        for e in cur {
            let add = if loop_mode { mesh.edge_loop(e) } else { mesh.edge_ring(e) };
            self.edges.extend(add);
        }
    }

    /// Bridge двух выбранных границ.
    pub fn bridge(&mut self, mesh: &mut Mesh) {
        if self.level != SubLevel::Border || self.edges.is_empty() {
            return;
        }
        let e: Vec<(u32, u32)> = self.edges.iter().copied().collect();
        if !mesh.bridge_borders(&e).is_empty() {
            self.edges.clear();
        }
    }

    /// Weld выделенных вершин: сливает те, что ближе `threshold`; выделение — на результате.
    pub fn weld(&mut self, mesh: &mut Mesh, threshold: f32) {
        if self.level != SubLevel::Vertex || self.verts.len() < 2 {
            return;
        }
        let verts: Vec<u32> = self.verts.iter().copied().collect();
        self.verts = mesh.weld_vertices(&verts, threshold).into_iter().collect();
    }

    /// Inset выделенных граней; выделение переходит на внутренние грани.
    pub fn inset(&mut self, mesh: &mut Mesh, amount: f32) {
        if !self.level.uses_faces() || self.faces.is_empty() {
            return;
        }
        let faces: Vec<usize> = self.faces.iter().copied().collect();
        self.faces = mesh.inset_faces(&faces, amount).into_iter().collect();
    }

    /// Bevel выделенных граней (высота и контур), выделение — на новых верхних гранях.
    pub fn bevel(&mut self, mesh: &mut Mesh, height: f32, outline: f32) {
        if !self.level.uses_faces() || self.faces.is_empty() {
            return;
        }
        let faces: Vec<usize> = self.faces.iter().copied().collect();
        self.faces = mesh.bevel_faces(&faces, height, outline).into_iter().collect();
    }
}

fn toggle<T: Ord>(set: &mut BTreeSet<T>, v: T, add: bool) {
    if add {
        set.insert(v);
    } else {
        set.remove(&v);
    }
}

impl Scene {
    /// Преобразовать выделенный объект в Editable Poly.
    pub fn convert_selected_to_poly(&mut self) {
        if let Some(o) = self.selected_mut() {
            o.convert_to_poly();
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn add_select_delete() {
        let mut s = Scene::default();
        let i = s.add(Primitive::default_box(), Vec3::ZERO);
        assert_eq!(s.selected, Some(i));
        assert_eq!(s.objects[i].name, "Box001");
        s.delete_selected();
        assert!(s.objects.is_empty());
        assert_eq!(s.selected, None);
    }

    #[test]
    fn transform_matrix_applies_scale_rotation_translation() {
        let t = Transform {
            position: Vec3::new(10.0, 0.0, 0.0),
            rotation: Quat::from_rotation_z(std::f32::consts::FRAC_PI_2),
            scale: Vec3::new(2.0, 1.0, 1.0),
        };
        let p = t.matrix().transform_point3(Vec3::new(1.0, 0.0, 0.0));
        // (1,0,0) -> масштаб (2,0,0) -> поворот на 90° вокруг Z (0,2,0) -> сдвиг (10,2,0)
        assert!((p - Vec3::new(10.0, 2.0, 0.0)).length() < 1e-5);
    }

    #[test]
    fn history_undo_redo() {
        let mut s = Scene::default();
        let mut h = History::new(&s);
        s.add(Primitive::default_box(), Vec3::ZERO);
        assert!(h.commit_if_changed(&s));
        s.objects[0].transform.position = Vec3::new(5.0, 0.0, 0.0);
        assert!(h.commit_if_changed(&s));
        assert!(!h.commit_if_changed(&s), "без изменений шага не создаём");

        assert!(h.undo(&mut s));
        assert_eq!(s.objects[0].transform.position, Vec3::ZERO);
        assert!(h.undo(&mut s));
        assert!(s.objects.is_empty());
        assert!(!h.undo(&mut s));

        assert!(h.redo(&mut s));
        assert!(h.redo(&mut s));
        assert_eq!(s.objects[0].transform.position, Vec3::new(5.0, 0.0, 0.0));
        assert!(!h.can_redo());
    }

    #[test]
    fn new_edit_clears_redo() {
        let mut s = Scene::default();
        let mut h = History::new(&s);
        s.add(Primitive::default_box(), Vec3::ZERO);
        h.commit_if_changed(&s);
        h.undo(&mut s);
        assert!(h.can_redo());
        s.add(Primitive::default_sphere(), Vec3::ZERO);
        h.commit_if_changed(&s);
        assert!(!h.can_redo());
    }

    #[test]
    fn convert_freezes_primitive_params() {
        let mut s = Scene::default();
        s.add(Primitive::default_box(), Vec3::ZERO);
        s.convert_selected_to_poly();
        let o = &mut s.objects[0];
        assert_eq!(o.class_name(), "Editable Poly");
        o.primitive = Primitive::Box { length: 99.0, width: 99.0, height: 99.0 };
        o.rebuild();
        assert_eq!(o.mesh.bounds().1.z, 20.0, "параметры уже не влияют на геометрию");
    }

    #[test]
    fn mesh_edits_are_part_of_history() {
        let mut s = Scene::default();
        s.add(Primitive::default_box(), Vec3::ZERO);
        s.convert_selected_to_poly();
        let mut h = History::new(&s);
        s.objects[0].mesh.positions[0].x += 5.0;
        assert!(h.commit_if_changed(&s), "сдвиг вершины должен быть шагом истории");
        assert!(h.undo(&mut s));
        assert_eq!(s.objects[0].mesh.positions[0].x, -10.0);
    }

    fn poly_box() -> (Mesh, SubSel) {
        (Mesh::make_box(20.0, 20.0, 20.0), SubSel::default())
    }

    #[test]
    fn sub_select_replace_add_remove() {
        let (_, mut sel) = poly_box();
        sel.set_level(SubLevel::Vertex);
        sel.apply(Some(SubItem::Vertex(1)), SubOp::Replace);
        sel.apply(Some(SubItem::Vertex(2)), SubOp::Add);
        assert_eq!(sel.count(), 2);
        sel.apply(Some(SubItem::Vertex(1)), SubOp::Remove);
        assert_eq!(sel.verts.iter().copied().collect::<Vec<_>>(), vec![2]);
        // Элемент чужого уровня игнорируется.
        sel.apply(Some(SubItem::Face(0)), SubOp::Add);
        assert_eq!(sel.count(), 1);
        // Клик в пустоту (Replace) снимает выделение, с Ctrl — нет.
        sel.apply(None, SubOp::Add);
        assert_eq!(sel.count(), 1);
        sel.apply(None, SubOp::Replace);
        assert!(sel.is_empty());
    }

    #[test]
    fn changing_level_clears_selection() {
        let mut sel = SubSel::default();
        sel.set_level(SubLevel::Polygon);
        sel.apply(Some(SubItem::Face(3)), SubOp::Replace);
        sel.set_level(SubLevel::Polygon);
        assert_eq!(sel.count(), 1, "тот же уровень выделение не трогает");
        sel.set_level(SubLevel::Vertex);
        assert!(sel.is_empty());
    }

    #[test]
    fn selection_center_and_vertices_per_level() {
        let (mesh, mut sel) = poly_box();
        sel.set_level(SubLevel::Polygon);
        sel.apply(Some(SubItem::Face(1)), SubOp::Replace); // верх
        assert_eq!(sel.vertex_indices(&mesh), vec![4, 5, 6, 7]);
        assert!((sel.center(&mesh).unwrap() - Vec3::new(0.0, 0.0, 20.0)).length() < 1e-5);

        sel.set_level(SubLevel::Edge);
        sel.apply(Some(SubItem::Edge(5, 4)), SubOp::Replace); // порядок не важен
        assert_eq!(sel.edges.iter().next(), Some(&(4, 5)));
        assert_eq!(sel.vertex_indices(&mesh), vec![4, 5]);
    }

    #[test]
    fn extrude_selection_reselects_caps() {
        let (mut mesh, mut sel) = poly_box();
        sel.set_level(SubLevel::Polygon);
        sel.apply(Some(SubItem::Face(1)), SubOp::Replace);
        sel.extrude(&mut mesh, 10.0);
        assert_eq!(mesh.faces.len(), 10);
        assert_eq!(sel.faces.iter().copied().collect::<Vec<_>>(), vec![1]);
        assert!((sel.center(&mesh).unwrap().z - 30.0).abs() < 1e-5);
        assert!(mesh.is_closed_consistent());
    }

    #[test]
    fn inset_and_bevel_selection_reselect_inner_faces() {
        let (mut mesh, mut sel) = poly_box();
        sel.set_level(SubLevel::Polygon);
        sel.apply(Some(SubItem::Face(1)), SubOp::Replace);
        sel.inset(&mut mesh, 2.0);
        assert_eq!(mesh.faces.len(), 10);
        assert_eq!(sel.count(), 1);
        assert!(mesh.is_closed_consistent());
        sel.bevel(&mut mesh, 5.0, 1.0);
        assert_eq!(mesh.faces.len(), 14);
        assert!(mesh.is_closed_consistent());
        // Object-уровень ничего не меняет.
        let (mut mesh2, mut s2) = poly_box();
        s2.inset(&mut mesh2, 1.0);
        s2.bevel(&mut mesh2, 1.0, 1.0);
        assert_eq!(mesh2.faces.len(), 6);
    }

    #[test]
    fn border_and_element_clicks_expand() {
        let (mut mesh, mut sel) = poly_box();
        sel.set_level(SubLevel::Element);
        sel.apply_in(&mesh, Some(SubItem::Face(2)), SubOp::Replace);
        assert_eq!(sel.faces.len(), 6);
        assert_eq!(sel.count_in(&mesh), 1);
        sel.apply_in(&mesh, Some(SubItem::Face(2)), SubOp::Remove);
        assert!(sel.is_empty());

        // Дыра сверху: клик по любому ребру выбирает всю границу из 4 рёбер.
        mesh.delete_faces(&[1]);
        let b = mesh.boundary_edges();
        sel.set_level(SubLevel::Border);
        sel.apply_in(&mesh, Some(SubItem::Edge(b[0].0, b[0].1)), SubOp::Replace);
        assert_eq!(sel.edges.len(), 4);
        assert_eq!(sel.count_in(&mesh), 1);
        assert_eq!(sel.vertex_indices(&mesh).len(), 4);
        // Небраничное ребро игнорируется.
        sel.apply_in(&mesh, Some(SubItem::Edge(0, 1)), SubOp::Replace);
        assert!(sel.is_empty() || sel.edges.len() == 4);
    }

    #[test]
    fn weld_selection_merges_vertices() {
        let (mut mesh, mut sel) = poly_box();
        sel.set_level(SubLevel::Vertex);
        for v in 0..8 {
            sel.apply(Some(SubItem::Vertex(v)), SubOp::Add);
        }
        sel.weld(&mut mesh, 1000.0); // всё схлопывается в точку, граней не остаётся
        assert!(mesh.faces.is_empty());
        let (mut mesh, mut sel) = poly_box();
        sel.set_level(SubLevel::Vertex);
        sel.weld(&mut mesh, 1.0);
        assert_eq!(mesh.positions.len(), 8);
    }

    #[test]
    fn apply_params_modes_and_levels() {
        let (mut mesh, mut sel) = poly_box();
        sel.set_level(SubLevel::Polygon);
        sel.apply(Some(SubItem::Face(1)), SubOp::Replace);
        sel.apply(Some(SubItem::Face(2)), SubOp::Add);
        let base = mesh.clone();
        let mut p = OpParams::defaults(PolyOp::Extrude);
        p.mode = 2; // By Polygon
        p.v[0] = 3.0;
        sel.apply_params(&mut mesh, PolyOp::Extrude, &p);
        assert_eq!(mesh.faces.len(), 14);
        assert_eq!(sel.faces.len(), 2);
        assert!(mesh.is_closed_consistent());
        // Повторное применение с базы даёт тот же результат (основа живого предпросмотра).
        let (mut m2, mut s2) = (base, SubSel::default());
        s2.set_level(SubLevel::Polygon);
        s2.apply(Some(SubItem::Face(1)), SubOp::Replace);
        s2.apply(Some(SubItem::Face(2)), SubOp::Add);
        s2.apply_params(&mut m2, PolyOp::Extrude, &p);
        assert_eq!(m2.positions, mesh.positions);
        assert_eq!(PolyOp::Inset.types().len(), 2);
        // Команда на чужом уровне ничего не делает.
        let (mut m3, mut s3) = poly_box();
        s3.set_level(SubLevel::Vertex);
        s3.apply_params(&mut m3, PolyOp::Extrude, &p);
        assert_eq!(m3.faces.len(), 6);
    }

    #[test]
    fn edge_ops_via_params() {
        let (mut mesh, mut sel) = poly_box();
        sel.set_level(SubLevel::Edge);
        sel.apply(Some(SubItem::Edge(4, 5)), SubOp::Replace);
        let mut p = OpParams::defaults(PolyOp::Chamfer);
        p.v[0] = 1.0;
        sel.apply_params(&mut mesh, PolyOp::Chamfer, &p);
        assert_eq!(mesh.faces.len(), 7);
        assert!(mesh.is_closed_consistent());

        let (mut mesh, mut sel) = poly_box();
        sel.set_level(SubLevel::Edge);
        sel.apply(Some(SubItem::Edge(4, 5)), SubOp::Replace);
        sel.apply(Some(SubItem::Edge(6, 7)), SubOp::Add);
        let mut p = OpParams::defaults(PolyOp::Connect);
        p.v[0] = 2.0;
        sel.apply_params(&mut mesh, PolyOp::Connect, &p);
        assert_eq!(mesh.faces.len(), 6 + 2);
        assert_eq!(sel.edges.len(), 2);
    }

    #[test]
    fn delete_selection_edits_mesh_and_clears() {
        let (mut mesh, mut sel) = poly_box();
        sel.set_level(SubLevel::Polygon);
        sel.apply(Some(SubItem::Face(1)), SubOp::Replace);
        sel.delete_from(&mut mesh);
        assert_eq!(mesh.faces.len(), 5);
        assert!(sel.is_empty());
        // Object-уровень ничего не удаляет.
        let (mut mesh, mut sel) = poly_box();
        sel.delete_from(&mut mesh);
        assert_eq!(mesh.faces.len(), 6);
    }
}
