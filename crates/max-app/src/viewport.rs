//! Вьюпорт в стиле 3ds Max: Perspective / Top / Front / Left.
//!
//! Саму сцену рисует wgpu (крейт max-render) в текстуру; здесь — камера,
//! ввод (навигация, выбор, гизмо) и оверлей поверх картинки средствами egui:
//! подпись вида, рамка активного вьюпорта, оси мира и гизмо.

use crate::gizmo::{self, DragState, GizmoFrame, Handle, Mode, ScreenMap, Shape2D};
use eframe::egui::{
    self, Align2, Color32, FontId, PointerButton, Pos2, Rect, Sense, Shape, Stroke, StrokeKind,
    TextureId, Ui,
};
use glam::{Mat4, Vec2, Vec3};
use max_core::{Object, Scene, SubItem, SubLevel, SubOp, SubSel, Transform};
use std::collections::HashMap;
use max_render::{GridPlane, ShadeMode, ViewParams};

const FOV_Y: f32 = 45.0 * std::f32::consts::PI / 180.0;
/// Размер гизмо на экране, не зависит от масштаба сцены.
const GIZMO_PX: f32 = 90.0;

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum ViewKind {
    Perspective,
    Top,
    Front,
    Left,
}

impl ViewKind {
    pub fn title(self) -> &'static str {
        match self {
            ViewKind::Perspective => "Perspective",
            ViewKind::Top => "Top",
            ViewKind::Front => "Front",
            ViewKind::Left => "Left",
        }
    }
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Tool {
    Select,
    Move,
    Rotate,
    Scale,
}

impl Tool {
    pub fn mode(self) -> Option<Mode> {
        match self {
            Tool::Select => None,
            Tool::Move => Some(Mode::Move),
            Tool::Rotate => Some(Mode::Rotate),
            Tool::Scale => Some(Mode::Scale),
        }
    }
}

pub struct Viewport {
    pub kind: ViewKind,
    pub yaw: f32,
    pub pitch: f32,
    pub dist: f32,
    pub target: Vec3,
    /// Половина высоты видимой области для ортографических видов.
    pub ortho_scale: f32,
    pub shade: ShadeMode,
    drag: Option<DragState>,
    hover: Option<Handle>,
    /// Высота области вьюпорта в пикселях на прошлом кадре (для пересчёта мыши в единицы мира).
    last_height: f32,
    /// Начало рамки выделения подобъектов (точка нажатия).
    marquee: Option<Vec2>,
    /// Cut: ломаная предпросмотра в мировых координатах (последняя точка цепочки и промежуточные).
    pub cut_path: Vec<Vec3>,
}

/// Как вьюпорт реагирует на ЛКМ в режиме подобъектов.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum ViewOp {
    /// Обычная работа: гизмо и выбор.
    Off,
    /// Активна команда Extrude/Inset/Bevel: перетаскивание мыши крутит её параметры.
    Interactive,
    /// Открыт caddy: перетаскивание отключено, но клики по полигонам по-прежнему меняют выделение
    /// (Ctrl — добавить, Alt — убрать), предпросмотр обновляется на лету.
    Locked,
    /// Активен инструмент Cut: клики ставят точки разреза, ПКМ завершает цепочку.
    Cut,
}

/// Что произошло во вьюпорте за кадр.
#[derive(Default)]
pub struct VpEvents {
    pub activated: bool,
    /// Some(None) — клик в пустоту (снять выделение), Some(Some(i)) — выбран объект.
    pub pick: Option<Option<usize>>,
    /// Новый Transform для объекта (перетаскивание гизмо).
    pub transform: Option<(usize, Transform)>,
    /// Клик в режиме подобъектов: что под курсором (None — пустота) и как менять выделение.
    pub sub_pick: Option<(Option<SubItem>, SubOp)>,
    /// Началось перетаскивание гизмо выделения подобъектов.
    pub sub_drag_began: bool,
    /// Новый «трансформ» выделения подобъектов (относительно начала перетаскивания).
    pub sub_transform: Option<Transform>,
    /// ПКМ → Convert To: → Convert to Editable Poly.
    pub convert_to_poly: bool,
    /// Началось перетаскивание в режиме команды (Interactive).
    pub op_drag_began: bool,
    /// Смещение мыши от точки нажатия в мировых единицах: (вправо, вверх).
    pub op_delta: Option<Vec2>,
    pub op_drag_end: bool,
    /// Рамкой выделены подобъекты (режим добавления определяется модификаторами).
    pub sub_rect: Option<(Vec<SubItem>, SubOp)>,
    /// Cut: ЛКМ — точка разреза (привязанная к вершине/ребру/грани).
    pub cut_click: Option<max_geom::CutPt>,
    /// Cut: ПКМ.
    pub cut_rmb: bool,
}

fn v2(p: Pos2) -> Vec2 {
    Vec2::new(p.x, p.y)
}
fn p2(v: Vec2) -> Pos2 {
    Pos2::new(v.x, v.y)
}

fn axis_color(i: usize) -> Color32 {
    [
        Color32::from_rgb(235, 55, 55),
        Color32::from_rgb(60, 205, 60),
        Color32::from_rgb(70, 110, 255),
    ][i]
}
const HIGHLIGHT: Color32 = Color32::from_rgb(255, 235, 0);
/// Цвет выделенных подобъектов (как в Max).
const SUB_RED: Color32 = Color32::from_rgb(255, 64, 64);
const SUB_VERTEX: Color32 = Color32::from_rgb(90, 140, 255);

/// Маркер «перетаскиваем выделение подобъектов, а не объект целиком».
pub const SUB_OBJ: usize = usize::MAX;

/// Режим подобъектов: выделен Editable Poly и включён уровень Vertex/Edge/Polygon.
pub fn in_sub_mode(scene: &Scene, sub: &SubSel) -> bool {
    scene
        .selected
        .and_then(|i| scene.objects.get(i))
        .is_some_and(|o| o.editable && sub.level != SubLevel::Object)
}

/// Вокруг чего рисуем гизмо: центр выделенных подобъектов или сам объект.
/// Возвращает (номер объекта или SUB_OBJ, Transform гизмо в мировых координатах).
fn gizmo_target(scene: &Scene, sub: &SubSel) -> Option<(usize, Transform)> {
    let idx = scene.selected?;
    let obj = scene.objects.get(idx)?;
    if obj.editable && sub.level != SubLevel::Object {
        let c = sub.center(&obj.mesh)?;
        return Some((SUB_OBJ, Transform::from_position(obj.transform.matrix().transform_point3(c))));
    }
    Some((idx, obj.transform))
}

impl Viewport {
    pub fn new(kind: ViewKind) -> Self {
        Viewport {
            kind,
            yaw: -std::f32::consts::FRAC_PI_4 * 1.5,
            pitch: 0.45,
            dist: 140.0,
            target: Vec3::new(0.0, 0.0, 10.0),
            ortho_scale: 60.0,
            last_height: 400.0,
            marquee: None,
            cut_path: Vec::new(),
            // Как в Max по умолчанию: Perspective закрашен, остальные — каркас.
            shade: if kind == ViewKind::Perspective { ShadeMode::Shaded } else { ShadeMode::Wireframe },
            drag: None,
            hover: None,
        }
    }

    pub fn reset(&mut self) {
        let shade = self.shade;
        *self = Viewport::new(self.kind);
        self.shade = shade;
    }

    /// Zoom Extents: показать сферу (центр, радиус).
    pub fn zoom_to(&mut self, center: Vec3, radius: f32) {
        self.target = center;
        let r = radius * 1.35;
        match self.kind {
            ViewKind::Perspective => self.dist = (r / (FOV_Y * 0.5).tan()).max(2.0),
            _ => self.ortho_scale = r.max(0.5),
        }
    }

    /// (eye, up)
    fn camera(&self) -> (Vec3, Vec3) {
        match self.kind {
            ViewKind::Perspective => {
                let dir = Vec3::new(
                    self.pitch.cos() * self.yaw.cos(),
                    self.pitch.cos() * self.yaw.sin(),
                    self.pitch.sin(),
                );
                (self.target + dir * self.dist, Vec3::Z)
            }
            ViewKind::Top => (self.target + Vec3::Z * 1000.0, Vec3::Y),
            ViewKind::Front => (self.target - Vec3::Y * 1000.0, Vec3::Z),
            ViewKind::Left => (self.target - Vec3::X * 1000.0, Vec3::Z),
        }
    }

    /// (right, up, forward) камеры в мировых осях.
    fn basis(&self) -> (Vec3, Vec3, Vec3) {
        let (eye, up_ref) = self.camera();
        let fwd = (self.target - eye).normalize();
        let right = fwd.cross(up_ref).normalize();
        (right, right.cross(fwd), fwd)
    }

    fn view_proj(&self, aspect: f32) -> Mat4 {
        let (eye, up) = self.camera();
        let view = Mat4::look_at_rh(eye, self.target, up);
        let proj = match self.kind {
            ViewKind::Perspective => Mat4::perspective_rh(FOV_Y, aspect, 0.5, 20_000.0),
            _ => {
                let s = self.ortho_scale;
                Mat4::orthographic_rh(-s * aspect, s * aspect, -s, s, 0.1, 5000.0)
            }
        };
        proj * view
    }

    /// Параметры для рендера этого вьюпорта.
    pub fn render_params(&self, aspect: f32, show_grid: bool) -> ViewParams {
        let (right, up, fwd) = self.basis();
        let grid = show_grid.then_some(match self.kind {
            ViewKind::Perspective | ViewKind::Top => GridPlane::XY,
            ViewKind::Front => GridPlane::XZ,
            ViewKind::Left => GridPlane::YZ,
        });
        ViewParams {
            view_proj: self.view_proj(aspect),
            // Свет от камеры, чуть сверху и слева — формы читаются лучше.
            light_dir: (-fwd + up * 0.4 - right * 0.3).normalize(),
            clear: [98.0 / 255.0; 3],
            mode: self.shade,
            grid,
        }
    }

    /// Мировых единиц в пикселе на глубине цели камеры.
    pub fn units_per_pixel(&self) -> f32 {
        self.units_per_pixel_at(self.target, self.last_height)
    }

    /// Мировых единиц в одном экранном пикселе на глубине точки `p`.
    fn units_per_pixel_at(&self, p: Vec3, height_px: f32) -> f32 {
        match self.kind {
            ViewKind::Perspective => {
                let (eye, _) = self.camera();
                let (_, _, fwd) = self.basis();
                let depth = (p - eye).dot(fwd).max(0.01);
                2.0 * depth * (FOV_Y * 0.5).tan() / height_px
            }
            _ => 2.0 * self.ortho_scale / height_px,
        }
    }

    fn gizmo_frame(&self, mode: Mode, t: &Transform, map: &ScreenMap) -> GizmoFrame {
        let len = GIZMO_PX * self.units_per_pixel_at(t.position, map.size.y);
        GizmoFrame::new(mode, t, len)
    }

    /// Плоскость свободного перемещения: плоскость вида (в перспективе — XY).
    fn free_normal(&self) -> Vec3 {
        match self.kind {
            ViewKind::Perspective => Vec3::Z,
            _ => -self.basis().2,
        }
    }

    fn pick(&self, map: &ScreenMap, pos: Vec2, scene: &Scene) -> Option<usize> {
        if self.shade != ShadeMode::Wireframe {
            let ray = map.ray(pos);
            let mut best: Option<(usize, f32)> = None;
            for (i, o) in scene.objects.iter().enumerate() {
                let inv = o.transform.matrix().inverse();
                let (lo, ld) = (inv.transform_point3(ray.origin), inv.transform_vector3(ray.dir));
                if let Some(t) = o.mesh.ray_intersect(lo, ld) {
                    if best.map_or(true, |(_, bt)| t < bt) {
                        best = Some((i, t));
                    }
                }
            }
            if let Some((i, _)) = best {
                return Some(i);
            }
        }
        // Каркас: выбираем по близости к ребру.
        let mut best: Option<(usize, f32)> = None;
        for (i, o) in scene.objects.iter().enumerate() {
            let m = o.transform.matrix();
            for e in &o.mesh.edges {
                let a = map.project(m.transform_point3(o.mesh.positions[e[0] as usize]));
                let b = map.project(m.transform_point3(o.mesh.positions[e[1] as usize]));
                if let (Some(a), Some(b)) = (a, b) {
                    let d = Shape2D::Seg(a, b).distance(pos);
                    if d < 6.0 && best.map_or(true, |(_, bd)| d < bd) {
                        best = Some((i, d));
                    }
                }
            }
        }
        best.map(|(i, _)| i)
    }

    /// Направление взгляда в точке `p` (от камеры к точке).
    fn view_dir_at(&self, p: Vec3) -> Vec3 {
        match self.kind {
            ViewKind::Perspective => (p - self.camera().0).normalize_or_zero(),
            _ => self.basis().2,
        }
    }

    /// Какие грани объекта повёрнуты к камере.
    fn front_faces(&self, obj: &Object) -> Vec<bool> {
        let m = obj.transform.matrix();
        let nm = glam::Mat3::from_mat4(m).inverse().transpose();
        (0..obj.mesh.faces.len())
            .map(|f| {
                let n = nm * obj.mesh.face_normal(&obj.mesh.faces[f]);
                let c = m.transform_point3(obj.mesh.face_centroid(f));
                n.dot(self.view_dir_at(c)) < 0.0
            })
            .collect()
    }

    /// Видимые вершины: в каркасе все, иначе только те, что касаются граней лицом к камере.
    fn visible_vertices(&self, obj: &Object, facing: &[bool]) -> Vec<bool> {
        if self.shade == ShadeMode::Wireframe {
            return vec![true; obj.mesh.positions.len()];
        }
        let mut vis = vec![false; obj.mesh.positions.len()];
        for (fi, f) in obj.mesh.faces.iter().enumerate() {
            if facing[fi] {
                for &v in f {
                    vis[v as usize] = true;
                }
            }
        }
        vis
    }

    /// Рёбра с признаком видимости (по тем же правилам).
    fn visible_edges(&self, obj: &Object, facing: &[bool]) -> HashMap<(u32, u32), bool> {
        let wire = self.shade == ShadeMode::Wireframe;
        let mut out: HashMap<(u32, u32), bool> = HashMap::new();
        for (fi, f) in obj.mesh.faces.iter().enumerate() {
            for k in 0..f.len() {
                let key = max_geom::edge_key(f[k], f[(k + 1) % f.len()]);
                *out.entry(key).or_insert(false) |= wire || facing[fi];
            }
        }
        out
    }

    /// Выбор подобъекта под курсором на текущем уровне.
    /// Подобъекты, попавшие в экранную рамку (режим Crossing: достаточно одной вершины внутри).
    fn items_in_rect(&self, map: &ScreenMap, r: Rect, scene: &Scene, sub: &SubSel) -> Vec<SubItem> {
        let Some(obj) = scene.selected.and_then(|i| scene.objects.get(i)) else { return Vec::new() };
        let m = obj.transform.matrix();
        let screen: Vec<Option<Vec2>> =
            obj.mesh.positions.iter().map(|p| map.project(m.transform_point3(*p))).collect();
        let inside = |v: u32| screen[v as usize].is_some_and(|p| r.contains(Pos2::new(p.x, p.y)));
        match sub.level {
            SubLevel::Object => Vec::new(),
            SubLevel::Vertex => (0..obj.mesh.positions.len() as u32).filter(|&v| inside(v)).map(SubItem::Vertex).collect(),
            SubLevel::Edge | SubLevel::Border => {
                let only: Option<std::collections::HashSet<(u32, u32)>> =
                    (sub.level == SubLevel::Border).then(|| obj.mesh.boundary_edges().into_iter().collect());
                obj.mesh
                    .edges
                    .iter()
                    .filter(|e| inside(e[0]) || inside(e[1]))
                    .map(|e| (e[0].min(e[1]), e[0].max(e[1])))
                    .filter(|k| only.as_ref().is_none_or(|o| o.contains(k)))
                    .map(|(a, b)| SubItem::Edge(a, b))
                    .collect()
            }
            SubLevel::Polygon | SubLevel::Element => (0..obj.mesh.faces.len())
                .filter(|&f| obj.mesh.faces[f].iter().any(|&v| inside(v)))
                .map(SubItem::Face)
                .collect(),
        }
    }

    fn pick_sub(&self, map: &ScreenMap, pos: Vec2, scene: &Scene, sub: &SubSel) -> Option<SubItem> {
        let obj = scene.objects.get(scene.selected?)?;
        let m = obj.transform.matrix();
        match sub.level {
            SubLevel::Object => None,
            SubLevel::Vertex => {
                let facing = self.front_faces(obj);
                let vis = self.visible_vertices(obj, &facing);
                let mut best: Option<(u32, f32)> = None;
                for (v, p) in obj.mesh.positions.iter().enumerate() {
                    if !vis[v] {
                        continue;
                    }
                    if let Some(s) = map.project(m.transform_point3(*p)) {
                        let d = s.distance(pos);
                        if d < 9.0 && best.map_or(true, |(_, bd)| d < bd) {
                            best = Some((v as u32, d));
                        }
                    }
                }
                best.map(|(v, _)| SubItem::Vertex(v))
            }
            SubLevel::Edge | SubLevel::Border => {
                let facing = self.front_faces(obj);
                // Border выбирает только граничные рёбра (края дыр).
                let only: Option<std::collections::HashSet<(u32, u32)>> =
                    (sub.level == SubLevel::Border).then(|| obj.mesh.boundary_edges().into_iter().collect());
                let mut best: Option<((u32, u32), f32)> = None;
                for (&(a, b), &visible) in &self.visible_edges(obj, &facing) {
                    if !visible || only.as_ref().is_some_and(|o| !o.contains(&(a.min(b), a.max(b)))) {
                        continue;
                    }
                    let pa = map.project(m.transform_point3(obj.mesh.positions[a as usize]));
                    let pb = map.project(m.transform_point3(obj.mesh.positions[b as usize]));
                    if let (Some(pa), Some(pb)) = (pa, pb) {
                        let d = Shape2D::Seg(pa, pb).distance(pos);
                        if d < 7.0 && best.map_or(true, |(_, bd)| d < bd) {
                            best = Some(((a, b), d));
                        }
                    }
                }
                best.map(|((a, b), _)| SubItem::Edge(a, b))
            }
            SubLevel::Polygon | SubLevel::Element => {
                let ray = map.ray(pos);
                let inv = m.inverse();
                let (lo, ld) = (inv.transform_point3(ray.origin), inv.transform_vector3(ray.dir));
                obj.mesh.ray_intersect_face(lo, ld).map(|(f, _)| SubItem::Face(f))
            }
        }
    }

    /// Cut: что под курсором — привязанная точка (локальные координаты меша) и её положение в мире.
    fn cut_hit(&self, map: &ScreenMap, pos: Vec2, scene: &Scene, height_px: f32) -> Option<(max_geom::CutPt, Vec3)> {
        let obj = scene.objects.get(scene.selected?)?;
        if !obj.editable {
            return None;
        }
        let m = obj.transform.matrix();
        let inv = m.inverse();
        let ray = map.ray(pos);
        let (lo, ld) = (inv.transform_point3(ray.origin), inv.transform_vector3(ray.dir));
        let (f, t) = obj.mesh.ray_intersect_face(lo, ld)?;
        let p = lo + ld * t;
        let world = m.transform_point3(p);
        let tol = self.units_per_pixel_at(world, height_px) * 9.0 / m.x_axis.truncate().length().max(1e-4);
        let pt = obj.mesh.cut_snap(f, p, tol);
        Some((pt, m.transform_point3(obj.mesh.cut_pos(&pt))))
    }

    /// Начало перетаскивания: сначала ручки гизмо, потом (для Move) сам объект.
    fn begin_drag(
        &mut self,
        press: Vec2,
        tool: Tool,
        scene: &Scene,
        sub: &SubSel,
        map: &ScreenMap,
        ev: &mut VpEvents,
    ) {
        let Some(mode) = tool.mode() else { return };
        if let Some((obj, t)) = gizmo_target(scene, sub) {
            let frame = self.gizmo_frame(mode, &t, map);
            let shapes = frame.shapes(mode, map);
            if let Some(h) = gizmo::hit_test(&shapes, press) {
                self.drag = DragState::begin(obj, mode, h, t, frame, Vec3::Z, &map.ray(press), press);
                if self.drag.is_some() {
                    ev.sub_drag_began = obj == SUB_OBJ;
                    return;
                }
            }
        }
        if mode == Mode::Move && !in_sub_mode(scene, sub) {
            if let Some(idx) = self.pick(map, press, scene) {
                let t = scene.objects[idx].transform;
                let frame = self.gizmo_frame(mode, &t, map);
                ev.pick = Some(Some(idx));
                self.drag = DragState::begin(
                    idx, mode, Handle::Free, t, frame, self.free_normal(), &map.ray(press), press,
                );
            }
        }
    }

    /// Нарисовать вьюпорт и обработать ввод.
    pub fn show(
        &mut self,
        ui: &mut Ui,
        rect: Rect,
        id: egui::Id,
        active: bool,
        tool: Tool,
        scene: &Scene,
        sub: &SubSel,
        tex: Option<TextureId>,
        view_op: ViewOp,
    ) -> VpEvents {
        let mut ev = VpEvents::default();
        let resp = ui.interact(rect, id, Sense::click_and_drag());
        let aspect = (rect.width() / rect.height().max(1.0)).max(0.01);
        let map = ScreenMap {
            view_proj: self.view_proj(aspect),
            min: v2(rect.min),
            size: Vec2::new(rect.width(), rect.height()),
        };

        // ---- ввод
        if resp.clicked() || resp.drag_started() || resp.clicked_by(PointerButton::Secondary) {
            ev.activated = true;
        }
        // ПКМ по объекту: выделяем его (если не в режиме подобъектов) и открываем меню,
        // как квад-меню Max: Convert To: → Convert to Editable Poly.
        if resp.secondary_clicked() && !in_sub_mode(scene, sub) {
            if let Some(pos) = resp.interact_pointer_pos() {
                ev.pick = Some(self.pick(&map, v2(pos), scene));
            }
        }
        let can_convert = scene.selected.and_then(|i| scene.objects.get(i)).is_some_and(|o| !o.editable);
        if view_op != ViewOp::Cut {
        resp.context_menu(|ui| {
            ui.menu_button("Convert To:", |ui| {
                if ui.add_enabled(can_convert, egui::Button::new("Convert to Editable Poly")).clicked() {
                    ev.convert_to_poly = true;
                    ui.close_menu();
                }
            });
        });
        }
        let (alt, scroll, pointer) =
            ui.input(|i| (i.modifiers.alt, i.raw_scroll_delta.y, i.pointer.latest_pos()));
        self.last_height = rect.height();
        let upp = self.units_per_pixel_at(self.target, rect.height());

        if resp.hovered() && scroll != 0.0 {
            let k = (-scroll * 0.0015).exp();
            match self.kind {
                ViewKind::Perspective => self.dist = (self.dist * k).clamp(1.0, 50_000.0),
                _ => self.ortho_scale = (self.ortho_scale * k).clamp(0.5, 50_000.0),
            }
        }
        // СКМ: панорама, Alt+СКМ: орбита (только Perspective).
        if resp.dragged_by(PointerButton::Middle) {
            let d = resp.drag_delta();
            if alt && self.kind == ViewKind::Perspective {
                self.yaw -= d.x * 0.01;
                self.pitch = (self.pitch + d.y * 0.01).clamp(-1.5, 1.5);
            } else {
                let (right, up, _) = self.basis();
                self.target += (-right * d.x + up * d.y) * upp;
            }
        }

        // Подсветка ручки под курсором.
        self.hover = None;
        if self.drag.is_none() && resp.hovered() && view_op == ViewOp::Off {
            if let (Some(mode), Some((_, t)), Some(pos)) = (tool.mode(), gizmo_target(scene, sub), pointer) {
                let shapes = self.gizmo_frame(mode, &t, &map).shapes(mode, &map);
                self.hover = gizmo::hit_test(&shapes, v2(pos));
            }
        }

        // Режим команды: курсор меняется, перетаскивание крутит параметры операции.
        if view_op == ViewOp::Interactive && in_sub_mode(scene, sub) {
            if resp.hovered() {
                ui.ctx().set_cursor_icon(egui::CursorIcon::ResizeVertical);
            }
            if resp.drag_started_by(PointerButton::Primary) && !alt {
                if let Some(press) = ui.input(|i| i.pointer.press_origin()) {
                    // Нажатие на невыделенную грань выделяет её (как в Max), затем начинается операция.
                    match self.pick_sub(&map, v2(press), scene, sub) {
                        Some(item @ SubItem::Face(f)) if !sub.faces.contains(&f) => ev.sub_pick = Some((Some(item), SubOp::Replace)),
                        Some(item @ SubItem::Edge(a, b)) if !sub.edges.contains(&(a.min(b), a.max(b))) => {
                            ev.sub_pick = Some((Some(item), SubOp::Replace))
                        }
                        _ => {}
                    }
                    ev.op_drag_began = true;
                }
            }
            if resp.dragged_by(PointerButton::Primary) {
                if let (Some(p), Some(press)) = (pointer, ui.input(|i| i.pointer.press_origin())) {
                    let d = p - press;
                    ev.op_delta = Some(Vec2::new(d.x * upp, -d.y * upp));
                }
            }
            if resp.drag_stopped_by(PointerButton::Primary) {
                ev.op_drag_end = true;
            }
        }
        // ЛКМ: перетаскивание гизмо / клик-выбор.
        if view_op == ViewOp::Off && resp.drag_started_by(PointerButton::Primary) && !alt {
            if let Some(press) = ui.input(|i| i.pointer.press_origin()) {
                self.begin_drag(v2(press), tool, scene, sub, &map, &mut ev);
            }
        }
        // Нажатие мимо гизмо в режиме подобъектов начинает рамку выделения.
        if view_op == ViewOp::Off && self.drag.is_none() && resp.drag_started_by(PointerButton::Primary) && !alt
            && in_sub_mode(scene, sub) && !ev.sub_drag_began
        {
            self.marquee = ui.input(|i| i.pointer.press_origin()).map(v2);
        }
        if let (Some(start), Some(cur)) = (self.marquee, pointer.map(v2)) {
            if resp.dragged_by(PointerButton::Primary) {
                let r = Rect::from_two_pos(Pos2::new(start.x, start.y), Pos2::new(cur.x, cur.y));
                let p = ui.painter_at(rect);
                p.rect_filled(r, 0.0, Color32::from_white_alpha(14));
                p.rect_stroke(r, 0.0, Stroke::new(1.0_f32, Color32::WHITE), StrokeKind::Inside);
            }
            if resp.drag_stopped_by(PointerButton::Primary) {
                let (ctrl, alt) = ui.input(|i| (i.modifiers.ctrl || i.modifiers.command, i.modifiers.alt));
                let op = if alt { SubOp::Remove } else if ctrl { SubOp::Add } else { SubOp::Replace };
                let r = Rect::from_two_pos(Pos2::new(start.x, start.y), Pos2::new(cur.x, cur.y));
                ev.sub_rect = Some((self.items_in_rect(&map, r, scene, sub), op));
                self.marquee = None;
            }
        } else {
            self.marquee = None;
        }
        if let (Some(d), true) = (&mut self.drag, resp.dragged_by(PointerButton::Primary)) {
            if let Some(pos) = pointer {
                let ray = map.ray(v2(pos));
                if let Some(t) = d.update(&ray, v2(pos)) {
                    if d.obj == SUB_OBJ {
                        ev.sub_transform = Some(t);
                    } else {
                        ev.transform = Some((d.obj, t));
                    }
                }
            }
        }
        if resp.drag_stopped() {
            self.drag = None;
        }
        let mut cut_hover: Option<Vec3> = None;
        if view_op == ViewOp::Cut {
            if resp.hovered() {
                ui.ctx().set_cursor_icon(egui::CursorIcon::Crosshair);
            }
            if let Some(p) = pointer.filter(|_| resp.hovered()) {
                let hit = self.cut_hit(&map, v2(p), scene, rect.height());
                cut_hover = hit.map(|h| h.1);
                if resp.clicked_by(PointerButton::Primary) && !alt {
                    ev.cut_click = hit.map(|h| h.0);
                }
            }
            if resp.secondary_clicked() {
                ev.cut_rmb = true;
            }
        }
        if view_op != ViewOp::Cut && resp.clicked_by(PointerButton::Primary) && self.hover.is_none() {
            if let Some(pos) = resp.interact_pointer_pos() {
                if in_sub_mode(scene, sub) {
                    // Как в Max: Ctrl добавляет к выделению, Alt убирает.
                    let (ctrl, alt) = ui.input(|i| (i.modifiers.ctrl || i.modifiers.command, i.modifiers.alt));
                    let op = if alt { SubOp::Remove } else if ctrl { SubOp::Add } else { SubOp::Replace };
                    ev.sub_pick = Some((self.pick_sub(&map, v2(pos), scene, sub), op));
                } else if !alt {
                    ev.pick = Some(self.pick(&map, v2(pos), scene));
                }
            }
        }

        // ---- отрисовка
        let painter = ui.painter_at(rect);
        match tex {
            Some(t) => {
                painter.image(t, rect, Rect::from_min_max(Pos2::ZERO, Pos2::new(1.0, 1.0)), Color32::WHITE);
            }
            None => {
                painter.rect_filled(rect, 0.0, Color32::from_gray(98));
            }
        }
        self.draw_sub_overlay(&painter, scene, sub, &map);
        if view_op == ViewOp::Cut {
            let line = Stroke::new(1.5_f32, Color32::from_rgb(255, 214, 0));
            let mut pts: Vec<Vec3> = self.cut_path.clone();
            if !pts.is_empty() {
                pts.extend(cut_hover);
            }
            let scr: Vec<Option<Vec2>> = pts.iter().map(|p| map.project(*p)).collect();
            for w in scr.windows(2) {
                if let [Some(a), Some(b)] = w {
                    painter.line_segment([p2(*a), p2(*b)], line);
                }
            }
            for s in scr.iter().flatten() {
                painter.circle_filled(p2(*s), 3.0, Color32::from_rgb(255, 214, 0));
            }
            if let Some(h) = cut_hover.and_then(|h| map.project(h)) {
                painter.circle_stroke(p2(h), 6.0, line);
            }
        }
        if view_op == ViewOp::Off {
            self.draw_gizmo(&painter, tool, scene, sub, &map);
        }
        self.draw_tripod(&painter, rect);

        let shading = match self.shade {
            ShadeMode::Wireframe => "Wireframe",
            ShadeMode::Shaded => "Realistic",
            ShadeMode::EdgedFaces => "Realistic + Edged Faces",
        };
        painter.text(
            rect.min + egui::vec2(6.0, 4.0),
            Align2::LEFT_TOP,
            format!("[+] [{}] [{}]", self.kind.title(), shading),
            FontId::proportional(12.0),
            Color32::from_gray(240),
        );
        let border = if active {
            Stroke::new(2.0_f32, Color32::from_rgb(255, 214, 0))
        } else {
            Stroke::new(1.0_f32, Color32::from_gray(40))
        };
        painter.rect_stroke(rect, 0.0, border, StrokeKind::Inside);
        ev
    }

    /// Подсветка выделенных вершин/рёбер/граней Editable Poly поверх картинки.
    fn draw_sub_overlay(&self, painter: &egui::Painter, scene: &Scene, sub: &SubSel, map: &ScreenMap) {
        let Some(obj) = scene.selected.and_then(|i| scene.objects.get(i)) else { return };
        if !obj.editable || sub.level == SubLevel::Object {
            return;
        }
        let m = obj.transform.matrix();
        // Индексы выделения могут устареть на кадр после правки меша — не паникуем.
        let world = |v: u32| m.transform_point3(obj.mesh.positions.get(v as usize).copied().unwrap_or_default());
        let facing = self.front_faces(obj);
        match sub.level {
            SubLevel::Vertex => {
                let vis = self.visible_vertices(obj, &facing);
                for v in 0..obj.mesh.positions.len() as u32 {
                    if !vis[v as usize] {
                        continue;
                    }
                    let Some(s) = map.project(world(v)) else { continue };
                    let selected = sub.verts.contains(&v);
                    let (size, col) = if selected { (6.0, SUB_RED) } else { (3.5, SUB_VERTEX) };
                    painter.rect_filled(Rect::from_center_size(p2(s), egui::vec2(size, size)), 0.0, col);
                }
            }
            SubLevel::Edge | SubLevel::Border => {
                for &(a, b) in &sub.edges {
                    if let (Some(pa), Some(pb)) = (map.project(world(a)), map.project(world(b))) {
                        painter.line_segment([p2(pa), p2(pb)], Stroke::new(3.0_f32, SUB_RED));
                    }
                }
            }
            SubLevel::Polygon | SubLevel::Element => {
                let wire = self.shade == ShadeMode::Wireframe;
                for &f in &sub.faces {
                    let Some(face) = obj.mesh.faces.get(f) else { continue };
                    if !(wire || facing[f]) {
                        continue;
                    }
                    let pts: Vec<Pos2> =
                        face.iter().filter_map(|&v| map.project(world(v))).map(p2).collect();
                    if pts.len() == face.len() {
                        let fill = Color32::from_rgba_unmultiplied(255, 64, 64, 110);
                        painter.add(Shape::convex_polygon(pts, fill, Stroke::new(1.5_f32, SUB_RED)));
                    }
                }
            }
            SubLevel::Object => {}
        }
    }

    fn draw_gizmo(&self, painter: &egui::Painter, tool: Tool, scene: &Scene, sub: &SubSel, map: &ScreenMap) {
        let Some(mode) = tool.mode() else { return };
        let Some((_, gizmo_t)) = gizmo_target(scene, sub) else { return };
        let frame = self.gizmo_frame(mode, &gizmo_t, map);
        let active_handle = self.drag.as_ref().map(|d| d.handle);
        let lit = |h: Handle| active_handle == Some(h) || (active_handle.is_none() && self.hover == Some(h));

        for (h, shape) in frame.shapes(mode, map) {
            let base = match h {
                Handle::X => axis_color(0),
                Handle::Y => axis_color(1),
                Handle::Z => axis_color(2),
                Handle::YZ => axis_color(0),
                Handle::ZX => axis_color(1),
                Handle::XY => axis_color(2),
                _ => Color32::from_gray(220),
            };
            let col = if lit(h) { HIGHLIGHT } else { base };
            match shape {
                Shape2D::Seg(a, b) => {
                    painter.line_segment([p2(a), p2(b)], Stroke::new(2.5_f32, col));
                    let dir = (b - a).normalize_or_zero();
                    let side = dir.perp();
                    match mode {
                        Mode::Move => {
                            let tri = vec![p2(b + dir * 14.0), p2(b + side * 5.0), p2(b - side * 5.0)];
                            painter.add(Shape::convex_polygon(tri, col, Stroke::NONE));
                        }
                        Mode::Scale => {
                            painter.rect_filled(Rect::from_center_size(p2(b), egui::vec2(9.0, 9.0)), 0.0, col);
                        }
                        Mode::Rotate => {}
                    }
                }
                Shape2D::Quad(q) => {
                    let fill = Color32::from_rgba_unmultiplied(col.r(), col.g(), col.b(), if lit(h) { 140 } else { 70 });
                    painter.add(Shape::convex_polygon(
                        q.iter().map(|p| p2(*p)).collect(),
                        fill,
                        Stroke::new(1.0_f32, col),
                    ));
                }
                Shape2D::Poly(pts) => {
                    let w = if lit(h) { 3.0_f32 } else { 2.0_f32 };
                    painter.add(Shape::line(pts.iter().map(|p| p2(*p)).collect(), Stroke::new(w, col)));
                }
                Shape2D::Dot(c, r) => {
                    painter.circle_filled(p2(c), r * 0.6, col);
                }
            }
        }

        // Угол поворота рядом с гизмо во время вращения.
        if let (Some(d), Some(o)) = (&self.drag, map.project(frame.origin)) {
            if d.mode == Mode::Rotate {
                painter.text(
                    p2(o) + egui::vec2(14.0, -(GIZMO_PX + 6.0)),
                    Align2::LEFT_BOTTOM,
                    format!("{:.1}°", d.angle().to_degrees()),
                    FontId::proportional(13.0),
                    HIGHLIGHT,
                );
            }
        }
    }

    /// Оси мира в левом нижнем углу (как «World Axis Tripod» в Max).
    fn draw_tripod(&self, painter: &egui::Painter, rect: Rect) {
        let (right, up, _) = self.basis();
        let o = Pos2::new(rect.min.x + 38.0, rect.max.y - 38.0);
        for (i, (axis, name)) in [(Vec3::X, "X"), (Vec3::Y, "Y"), (Vec3::Z, "Z")].into_iter().enumerate() {
            let d = egui::vec2(axis.dot(right), -axis.dot(up)) * 24.0;
            if d.length() < 3.0 {
                continue;
            }
            painter.line_segment([o, o + d], Stroke::new(2.0_f32, axis_color(i)));
            painter.text(o + d * 1.25, Align2::CENTER_CENTER, name, FontId::proportional(11.0), axis_color(i));
        }
    }
}
