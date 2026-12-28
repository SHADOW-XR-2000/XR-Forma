//! Операции Editable Poly с caddy: описание полей, параметры и применение к выделению.

use crate::{SubLevel, SubSel};
use max_geom::{BridgeParams, Mesh, PolyMode};

/// Команда с кнопкой в свитке Edit … и окном параметров (caddy).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum PolyOp {
    Extrude,
    Inset,
    Bevel,
    Chamfer,
    Connect,
    Bridge,
    Weld,
}

/// Описание поля-«крутилки» в caddy.
#[derive(Clone, Copy, Debug)]
pub struct FieldSpec {
    pub name: &'static str,
    /// Номер ячейки в `OpParams::v`.
    pub slot: usize,
    /// Шаг на пиксель движения мыши; 0 — единицы мира на пиксель (длины).
    pub step: f32,
    pub min: f32,
    pub max: f32,
    pub int: bool,
    /// Поле видно только при этом значении типа (например, Bias у Bevel при Local Normal).
    pub only_mode: Option<usize>,
}

const fn f(name: &'static str, slot: usize, step: f32, min: f32, max: f32, int: bool) -> FieldSpec {
    FieldSpec { name, slot, step, min, max, int, only_mode: None }
}

const BIG: f32 = 1.0e6;

impl PolyOp {
    pub const ALL: [PolyOp; 7] =
        [PolyOp::Extrude, PolyOp::Inset, PolyOp::Bevel, PolyOp::Chamfer, PolyOp::Connect, PolyOp::Bridge, PolyOp::Weld];

    pub fn index(self) -> usize {
        Self::ALL.iter().position(|&o| o == self).unwrap()
    }

    pub fn label(self) -> &'static str {
        match self {
            PolyOp::Extrude => "Extrude",
            PolyOp::Inset => "Inset",
            PolyOp::Bevel => "Bevel",
            PolyOp::Chamfer => "Chamfer",
            PolyOp::Connect => "Connect",
            PolyOp::Bridge => "Bridge",
            PolyOp::Weld => "Weld",
        }
    }

    /// Заголовок caddy на данном уровне (у Bridge, например, «Bridge Borders» / «Bridge Edges»).
    pub fn title(self, level: SubLevel) -> String {
        match (self, level) {
            (PolyOp::Extrude, _) => "Extrude Polygons".into(),
            (PolyOp::Inset, _) => "Inset".into(),
            (PolyOp::Bevel, _) => "Bevel".into(),
            (PolyOp::Chamfer, _) => "Chamfer".into(),
            (PolyOp::Connect, _) => "Connect Edges".into(),
            (PolyOp::Bridge, SubLevel::Border) => "Bridge Borders".into(),
            (PolyOp::Bridge, _) => "Bridge Edges".into(),
            (PolyOp::Weld, SubLevel::Edge) => "Weld Edges".into(),
            (PolyOp::Weld, _) => "Weld Vertices".into(),
        }
    }

    /// На каких уровнях подобъектов команда доступна.
    pub fn available(self, level: SubLevel) -> bool {
        match self {
            PolyOp::Extrude | PolyOp::Inset | PolyOp::Bevel => level.uses_faces(),
            PolyOp::Chamfer | PolyOp::Connect => level == SubLevel::Edge,
            PolyOp::Bridge => matches!(level, SubLevel::Edge | SubLevel::Border),
            PolyOp::Weld => matches!(level, SubLevel::Vertex | SubLevel::Edge),
        }
    }

    /// Команды, у которых перетаскивание мыши по вьюпорту меняет параметр (режим кнопки).
    pub fn interactive(self) -> bool {
        matches!(self, PolyOp::Extrude | PolyOp::Inset | PolyOp::Bevel | PolyOp::Chamfer)
    }

    /// Список Type (первая кнопка-стрелка caddy).
    pub fn types(self) -> &'static [&'static str] {
        match self {
            PolyOp::Extrude | PolyOp::Bevel => &["Group", "Local Normal", "By Polygon"],
            PolyOp::Inset => &["Group", "By Polygon"],
            PolyOp::Chamfer => &["Quad", "Tri", "Uniform", "Radial", "Patch"],
            _ => &[],
        }
    }

    /// Второй список (Smooth Type у Chamfer, режим выбора границ у Bridge).
    pub fn types2(self, level: SubLevel) -> &'static [&'static str] {
        match (self, level) {
            (PolyOp::Chamfer, _) => &["Smooth Entire Object", "Smooth Chamfers Only"],
            (PolyOp::Bridge, SubLevel::Border) => &["Use Border Selection", "Use Specific Borders"],
            (PolyOp::Bridge, _) => &["Use Edge Selection", "Use Specific Edges"],
            _ => &[],
        }
    }

    /// Флажки-переключатели (Chamfer: Open Chamfer, Invert Chamfer, Smooth).
    pub fn flag_labels(self) -> &'static [&'static str] {
        match self {
            PolyOp::Chamfer => &["Open Chamfer", "Invert Chamfer", "Smooth"],
            PolyOp::Bridge => &["Reverse Triangulation"],
            _ => &[],
        }
    }

    pub fn fields(self, level: SubLevel) -> Vec<FieldSpec> {
        match (self, level) {
            (PolyOp::Extrude, _) => vec![f("Height", 0, 0.0, -BIG, BIG, false)],
            (PolyOp::Inset, _) => vec![f("Amount", 0, 0.0, -BIG, BIG, false)],
            (PolyOp::Bevel, _) => vec![
                f("Height", 0, 0.0, -BIG, BIG, false),
                f("Outline", 1, 0.0, -BIG, BIG, false),
                FieldSpec { only_mode: Some(1), ..f("Bias", 2, 0.01, 0.0, 1.0, false) },
            ],
            (PolyOp::Chamfer, _) => vec![
                f("Edge Chamfer Amount", 0, 0.0, 0.0, BIG, false),
                f("Connect Edge Segments", 1, 0.05, 1.0, 64.0, true),
                f("Edge Depth", 2, 0.01, 0.0, 1.0, false),
                f("Edge End Bias", 3, 0.01, 0.0, 1.0, false),
                f("Edge Radial Bias", 4, 0.01, 0.0, 1.0, false),
                f("Smooth Threshold", 5, 0.5, 0.0, 180.0, false),
            ],
            (PolyOp::Connect, _) => vec![
                f("Segments", 0, 0.05, 1.0, 64.0, true),
                f("Pinch", 1, 0.5, -100.0, 100.0, false),
                f("Slide", 2, 0.5, -100.0, 100.0, false),
            ],
            (PolyOp::Bridge, SubLevel::Border) => vec![
                f("Segments", 0, 0.05, 1.0, 64.0, true),
                f("Taper", 1, 0.2, -100.0, 100.0, false),
                f("Bias", 2, 0.5, 0.0, 100.0, false),
                f("Smooth", 3, 0.5, 0.0, 180.0, false),
                f("Twist 1", 4, 0.05, -64.0, 64.0, true),
                f("Twist 2", 5, 0.05, -64.0, 64.0, true),
            ],
            (PolyOp::Bridge, _) => vec![
                f("Segments", 0, 0.05, 1.0, 64.0, true),
                f("Smooth", 3, 0.5, 0.0, 180.0, false),
                f("Bridge Adjacent", 6, 0.5, 0.0, 180.0, false),
            ],
            (PolyOp::Weld, _) => vec![f("Weld Threshold", 0, 0.0, 0.0, BIG, false)],
        }
    }
}

/// Запоминаемые параметры операции (значения полей caddy).
#[derive(Clone, Copy, Debug)]
pub struct OpParams {
    pub mode: usize,
    pub mode2: usize,
    pub v: [f32; 8],
    pub flags: u8,
}

impl OpParams {
    pub fn defaults(op: PolyOp) -> Self {
        let mut v = [0.0; 8];
        match op {
            PolyOp::Extrude => v[0] = 10.0,
            PolyOp::Inset => v[0] = 2.0,
            PolyOp::Bevel => {
                v[0] = 5.0;
                v[1] = -1.0;
            }
            PolyOp::Chamfer => {
                v[0] = 1.0;
                v[1] = 1.0;
                v[2] = 0.5;
                v[3] = 0.5;
                v[5] = 30.0;
            }
            PolyOp::Connect => {
                v[0] = 1.0;
            }
            PolyOp::Bridge => {
                v[0] = 1.0;
                v[2] = 50.0;
            }
            PolyOp::Weld => v[0] = 0.1,
        }
        Self { mode: 0, mode2: 0, v, flags: 0 }
    }

    pub fn flag(&self, i: usize) -> bool {
        self.flags & (1 << i) != 0
    }
}

fn poly_mode(op: PolyOp, idx: usize) -> PolyMode {
    match (op, idx) {
        (PolyOp::Inset, 1) => PolyMode::ByPolygon,
        (_, 1) => PolyMode::LocalNormal,
        (_, 2) => PolyMode::ByPolygon,
        _ => PolyMode::Group,
    }
}

impl SubSel {
    /// Применить операцию с параметрами к выделению. Меш и выделение приходят «до» операции.
    pub fn apply_params(&mut self, mesh: &mut Mesh, op: PolyOp, p: &OpParams) {
        if !op.available(self.level) {
            return;
        }
        match op {
            PolyOp::Extrude | PolyOp::Inset | PolyOp::Bevel => {
                if self.faces.is_empty() {
                    return;
                }
                let faces: Vec<usize> = self.faces.iter().copied().collect();
                let mode = poly_mode(op, p.mode);
                let new = match op {
                    PolyOp::Extrude => mesh.extrude_faces_bias(&faces, p.v[0], mode, 0.0),
                    PolyOp::Inset => mesh.inset_faces_mode(&faces, p.v[0], mode),
                    _ => mesh.bevel_faces_bias(&faces, p.v[0], p.v[1], mode, p.v[2]),
                };
                self.faces = new.into_iter().collect();
            }
            PolyOp::Chamfer => {
                if self.edges.is_empty() {
                    return;
                }
                let e: Vec<(u32, u32)> = self.edges.iter().copied().collect();
                if mesh.chamfer_edges_ex(&e, p.v[0], p.v[1].round().max(1.0) as u32, p.v[2], p.flag(0)) > 0 {
                    self.edges.clear();
                }
            }
            PolyOp::Connect => {
                if self.edges.len() < 2 {
                    return;
                }
                let e: Vec<(u32, u32)> = self.edges.iter().copied().collect();
                let created = mesh.connect_edges_ex(&e, p.v[0].round() as u32, p.v[1], p.v[2]);
                if !created.is_empty() {
                    self.edges = created.into_iter().collect();
                }
            }
            PolyOp::Bridge => {
                if self.edges.is_empty() {
                    return;
                }
                let e: Vec<(u32, u32)> = self.edges.iter().copied().collect();
                let bp = BridgeParams {
                    segments: p.v[0].round().max(1.0) as u32,
                    taper: p.v[1],
                    bias: p.v[2],
                    twist1: p.v[4].round() as i32,
                    twist2: p.v[5].round() as i32,
                };
                let added = if self.level == SubLevel::Border { mesh.bridge_borders_ex(&e, bp) } else { mesh.bridge_edges(&e, bp) };
                if !added.is_empty() {
                    self.edges.clear();
                }
            }
            PolyOp::Weld => {
                if self.level == SubLevel::Edge {
                    // Weld рёбер: концы выбранных рёбер, лежащие ближе порога, сливаются.
                    let mut v: Vec<u32> = self.edges.iter().flat_map(|&(a, b)| [a, b]).collect();
                    v.sort_unstable();
                    v.dedup();
                    if v.len() >= 2 {
                        mesh.weld_vertices(&v, p.v[0]);
                        self.edges.clear();
                    }
                } else if self.verts.len() >= 2 {
                    let v: Vec<u32> = self.verts.iter().copied().collect();
                    self.verts = mesh.weld_vertices(&v, p.v[0]).into_iter().collect();
                }
            }
        }
    }
}
