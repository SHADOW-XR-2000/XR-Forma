// В релизной сборке под Windows консоль не нужна (вывода нет).
#![cfg_attr(all(not(debug_assertions), target_os = "windows"), windows_subsystem = "windows")]

mod actions;
mod caddy;
mod gizmo;
mod icon;
mod icons;
mod theme;
mod viewport;

use actions::Action;
use eframe::egui::{self, Color32, RichText, Ui};
use glam::{EulerRot, Quat, Vec3};
use max_core::{History, Object, OpParams, PolyOp, Primitive, Scene, SubLevel, SubSel, Transform};
use max_render::{build_frame_geometry, Renderer, ShadeMode, ViewParams};
use caddy::CaddyResult;
use icons::{Icons, UiTheme};
use viewport::{Tool, ViewKind, ViewOp, Viewport};

/// Открытое окно параметров: предпросмотр всегда считается от сохранённой базы.
struct Caddy {
    op: PolyOp,
    obj: usize,
    base: max_geom::Mesh,
    base_sub: SubSel,
    field: usize,
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum PanelTab {
    Create,
    Modify,
    Hierarchy,
    Motion,
    Display,
    Utilities,
}

impl PanelTab {
    const ALL: [(PanelTab, &'static str); 6] = [
        (PanelTab::Create, "Create"),
        (PanelTab::Modify, "Modify"),
        (PanelTab::Hierarchy, "Hier."),
        (PanelTab::Motion, "Motion"),
        (PanelTab::Display, "Display"),
        (PanelTab::Utilities, "Util."),
    ];
}

/// GPU-рендер вьюпортов и привязка их текстур к egui.
struct GpuState {
    rs: eframe::egui_wgpu::RenderState,
    renderer: Renderer,
    /// Для каждого вьюпорта: id текстуры в egui и «поколение» текстуры.
    tex: [Option<(egui::TextureId, u64)>; 4],
}

impl GpuState {
    fn new(rs: &eframe::egui_wgpu::RenderState) -> Self {
        GpuState {
            rs: rs.clone(),
            renderer: Renderer::new(rs.device.clone(), rs.queue.clone()),
            tex: [None; 4],
        }
    }

    fn render(&mut self, slot: usize, size: (u32, u32), params: &ViewParams) -> egui::TextureId {
        let generation = self.renderer.render_view(slot, size, params);
        let view = self.renderer.target_view(slot).expect("текстура вьюпорта создана");
        let mut egui_renderer = self.rs.renderer.write();
        let filter = eframe::wgpu::FilterMode::Linear;
        match self.tex[slot] {
            Some((id, g)) if g == generation => id,
            Some((id, _)) => {
                egui_renderer.update_egui_texture_from_wgpu_texture(&self.rs.device, view, filter, id);
                self.tex[slot] = Some((id, generation));
                id
            }
            None => {
                let id = egui_renderer.register_native_texture(&self.rs.device, view, filter);
                self.tex[slot] = Some((id, generation));
                id
            }
        }
    }
}

/// Перетаскивание гизмо выделения подобъектов: исходные позиции вершин и центр.
struct SubDrag {
    /// (индекс вершины, позиция в локальных координатах меша на старте)
    orig: Vec<(u32, Vec3)>,
    /// Центр выделения в мировых координатах на старте.
    center: Vec3,
}

/// Применить Transform гизмо к вершинам выделения: вращение/масштаб вокруг центра, затем сдвиг.
fn apply_sub_transform(obj: &mut Object, drag: &SubDrag, t: &Transform) {
    let m = obj.transform.matrix();
    let inv = m.inverse();
    for &(v, local0) in &drag.orig {
        let p = m.transform_point3(local0);
        let q = drag.center + t.rotation * (t.scale * (p - drag.center)) + (t.position - drag.center);
        if let Some(dst) = obj.mesh.positions.get_mut(v as usize) {
            *dst = inv.transform_point3(q);
        }
    }
}

struct MaxApp {
    scene: Scene,
    /// Выделение вершин/рёбер/граней выделенного Editable Poly.
    sub: SubSel,
    /// Для какого объекта выделение подобъектов актуально.
    sub_owner: Option<usize>,
    sub_drag: Option<SubDrag>,
    /// Активная команда (Extrude/Inset/Bevel): мышь во вьюпорте крутит её параметры.
    active_op: Option<PolyOp>,
    /// Параметры операций (Extrude, Inset, Bevel), запоминаются между вызовами.
    op_params: [OpParams; 7],
    caddy: Option<Caddy>,
    /// Запрос из панели на открытие caddy (обрабатывается в начале кадра).
    caddy_request: Option<PolyOp>,
    /// Инструмент Cut включён; цепочка текущего разреза.
    cut_on: bool,
    cut_last: Option<max_geom::CutLast>,
    /// База (меш и выделение) перетаскивания мышью — пересчёт идёт всегда от неё.
    op_drag: Option<(max_geom::Mesh, SubSel)>,
    active_rect: Option<egui::Rect>,
    /// Сколько кадров ещё повторять запрос на максимизацию окна (Windows иногда игнорирует первый).
    maximize_frames: u8,
    weld_threshold: f32,
    history: History,
    gpu: Option<GpuState>,
    viewports: [Viewport; 4],
    active: usize,
    maximized: bool,
    show_grid: bool,
    tool: Tool,
    tab: PanelTab,
    auto_key: bool,
    frame: u32,
    icons: Icons,
    ui_theme: UiTheme,
}

impl MaxApp {
    fn new(cc: &eframe::CreationContext<'_>) -> Self {
        let light0 = std::env::args().any(|a| a == "--light");
        theme::apply(&cc.egui_ctx, light0);
        let mut scene = Scene::default();
        scene.add(Primitive::default_box(), Vec3::new(-25.0, 0.0, 0.0));
        scene.add(Primitive::default_sphere(), Vec3::new(25.0, 0.0, 0.0));
        scene.selected = None;

        // Необязательные флаги запуска (удобно для отладки и скриншотов):
        //   --tool=select|move|rotate|scale   --select=<номер объекта>   --edged
        //   --light (светлая тема)   --poly (преобразовать выделенный в Editable Poly)   --sub=vertex|edge|polygon
        let mut tool = Tool::Select;
        let mut shade = None;
        let mut convert = false;
        let mut light = false;
        let mut sub_level = SubLevel::Object;
        for arg in std::env::args().skip(1) {
            match arg.as_str() {
                "--tool=move" => tool = Tool::Move,
                "--tool=rotate" => tool = Tool::Rotate,
                "--tool=scale" => tool = Tool::Scale,
                "--light" => light = true,
                "--edged" => shade = Some(ShadeMode::EdgedFaces),
                "--poly" => convert = true,
                "--sub=vertex" => sub_level = SubLevel::Vertex,
                "--sub=edge" => sub_level = SubLevel::Edge,
                "--sub=polygon" => sub_level = SubLevel::Polygon,
                a => {
                    if let Some(n) = a.strip_prefix("--select=").and_then(|n| n.parse::<usize>().ok()) {
                        scene.selected = Some(n).filter(|&i| i < scene.objects.len());
                    }
                }
            }
        }
        if convert {
            scene.convert_selected_to_poly();
        }
        let sub_owner = scene.selected;
        let mut sub = SubSel::default();
        if scene.selected.and_then(|i| scene.objects.get(i)).is_some_and(|o| o.editable) {
            sub.set_level(sub_level);
        }
        let history = History::new(&scene);
        let mut viewports = [
            Viewport::new(ViewKind::Top),
            Viewport::new(ViewKind::Front),
            Viewport::new(ViewKind::Left),
            Viewport::new(ViewKind::Perspective),
        ];
        if let Some(sh) = shade {
            viewports[3].shade = sh;
        }
        MaxApp {
            scene,
            sub,
            sub_owner,
            sub_drag: None,
            active_op: None,
            op_params: PolyOp::ALL.map(OpParams::defaults),
            caddy: None,
            caddy_request: None,
            cut_on: false,
            cut_last: None,
            op_drag: None,
            active_rect: None,
            maximize_frames: 3,
            weld_threshold: 0.1,
            history,
            gpu: cc.wgpu_render_state.as_ref().map(GpuState::new),
            viewports,
            active: 3,
            maximized: false,
            show_grid: true,
            tool,
            // С выделенным объектом сразу открываем Modify (удобно при запуске с флагами).
            tab: if sub_owner.is_some() { PanelTab::Modify } else { PanelTab::Create },
            auto_key: false,
            frame: 0,
            icons: Icons::default(),
            ui_theme: if light { UiTheme::Light } else { UiTheme::Dark },
        }
    }

    fn run(&mut self, ctx: &egui::Context, action: Action) {
        if !matches!(
            action,
            Action::ToolSelect | Action::ToolMove | Action::ToolRotate | Action::ToolScale | Action::ToggleGrid
                | Action::ToggleWireframe | Action::ToggleEdgedFaces | Action::MaximizeViewport | Action::ZoomExtents
        ) {
            self.cancel_caddy();
        }
        match action {
            Action::ToolSelect => self.tool = Tool::Select,
            Action::ToolMove => self.tool = Tool::Move,
            Action::ToolRotate => self.tool = Tool::Rotate,
            Action::ToolScale => self.tool = Tool::Scale,
            Action::MaximizeViewport => self.maximized = !self.maximized,
            Action::ToggleWireframe => {
                let vp = &mut self.viewports[self.active];
                vp.shade = if vp.shade == ShadeMode::Wireframe { ShadeMode::Shaded } else { ShadeMode::Wireframe };
            }
            Action::ToggleEdgedFaces => {
                let vp = &mut self.viewports[self.active];
                vp.shade = match vp.shade {
                    ShadeMode::Shaded => ShadeMode::EdgedFaces,
                    ShadeMode::EdgedFaces => ShadeMode::Shaded,
                    ShadeMode::Wireframe => ShadeMode::Wireframe,
                };
            }
            Action::ToggleGrid => self.show_grid = !self.show_grid,
            Action::ZoomExtents => {
                let vp = &mut self.viewports[self.active];
                match self.scene.focus_bounds() {
                    Some((c, r)) => vp.zoom_to(c, r),
                    None => vp.reset(),
                }
            }
            Action::RemoveSelected => {
                if let Some(o) = self.scene.selected.and_then(|i| self.scene.objects.get_mut(i)) {
                    if o.editable {
                        self.sub.remove(&mut o.mesh);
                    }
                }
            }
            Action::DeleteSelected => {
                if self.sub.level == SubLevel::Object {
                    self.scene.delete_selected();
                } else if let Some(o) = self.scene.selected.and_then(|i| self.scene.objects.get_mut(i)) {
                    // В режиме подобъектов Delete удаляет выделенные вершины/рёбра/грани.
                    self.sub.delete_from(&mut o.mesh);
                }
            }
            Action::Undo => {
                self.history.undo(&mut self.scene);
                self.sub.clear(); // индексы подобъектов после отката недействительны
            }
            Action::Redo => {
                self.history.redo(&mut self.scene);
                self.sub.clear();
            }
            Action::ConvertToPoly => self.scene.convert_selected_to_poly(),
            Action::SubObject(level) => {
                let editable = self.scene.selected.and_then(|i| self.scene.objects.get(i)).is_some_and(|o| o.editable);
                if editable {
                    self.sub.set_level(if self.sub.level == level { SubLevel::Object } else { level });
                }
            }
            Action::Exit => ctx.send_viewport_cmd(egui::ViewportCommand::Close),
        }
    }

    fn menu_bar(&mut self, ctx: &egui::Context, ui: &mut Ui) {
        let stub = |ui: &mut Ui, name: &str| {
            ui.menu_button(name, |ui| {
                ui.add_enabled(false, egui::Button::new("(not implemented)"));
            });
        };
        let mut clicked: Option<Action> = None;
        egui::menu::bar(ui, |ui| {
            ui.menu_button("File", |ui| {
                if ui.button("Exit").clicked() {
                    clicked = Some(Action::Exit);
                    ui.close_menu();
                }
            });
            ui.menu_button("Edit", |ui| {
                if ui.add_enabled(self.history.can_undo(), egui::Button::new("Undo        Ctrl+Z")).clicked() {
                    clicked = Some(Action::Undo);
                    ui.close_menu();
                }
                if ui.add_enabled(self.history.can_redo(), egui::Button::new("Redo        Ctrl+Y")).clicked() {
                    clicked = Some(Action::Redo);
                    ui.close_menu();
                }
                ui.separator();
                let can_convert =
                    self.scene.selected.and_then(|i| self.scene.objects.get(i)).is_some_and(|o| !o.editable);
                if ui.add_enabled(can_convert, egui::Button::new("Convert To: Editable Poly")).clicked() {
                    clicked = Some(Action::ConvertToPoly);
                    ui.close_menu();
                }
                if ui.button("Delete        Del").clicked() {
                    clicked = Some(Action::DeleteSelected);
                    ui.close_menu();
                }
            });
            for name in ["Tools", "Group"] {
                stub(ui, name);
            }
            ui.menu_button("Views", |ui| {
                for (label, action) in [
                    ("Maximize Viewport    Alt+W", Action::MaximizeViewport),
                    ("Wireframe    F3", Action::ToggleWireframe),
                    ("Edged Faces    F4", Action::ToggleEdgedFaces),
                    ("Show Grid    G", Action::ToggleGrid),
                    ("Zoom Extents    Z", Action::ZoomExtents),
                ] {
                    if ui.button(label).clicked() {
                        clicked = Some(action);
                        ui.close_menu();
                    }
                }
            });
            for name in [
                "Create", "Modifiers", "Animation", "Graph Editors", "Rendering",
            ] {
                stub(ui, name);
            }
            ui.menu_button("Customize", |ui| {
                // Как в Max: Customize → Custom UI and Defaults Switcher (тёмная / светлая тема).
                for (label, t) in [("Dark UI", UiTheme::Dark), ("Light UI", UiTheme::Light)] {
                    if ui.radio(self.ui_theme == t, label).clicked() {
                        self.ui_theme = t;
                        theme::apply(ctx, t == UiTheme::Light);
                        ui.close_menu();
                    }
                }
            });
            for name in ["Scripting", "Help"] {
                stub(ui, name);
            }
        });
        if let Some(a) = clicked {
            self.run(ctx, a);
        }
    }

    fn main_toolbar(&mut self, ctx: &egui::Context, ui: &mut Ui) {
        let th = self.ui_theme;
        ui.horizontal(|ui| {
            ui.spacing_mut().item_spacing.x = 2.0;
            let can_undo = self.history.can_undo();
            let can_redo = self.history.can_redo();
            if self.icons.button(ui, th, "MainUI/Undo", "Undo", 24.0, false, can_undo, "Undo (Ctrl+Z)").clicked() {
                self.run(ctx, Action::Undo);
            }
            if self.icons.button(ui, th, "MainUI/Redo", "Redo", 24.0, false, can_redo, "Redo (Ctrl+Y)").clicked() {
                self.run(ctx, Action::Redo);
            }
            ui.separator();
            for (key, name) in [("MainUI/SelectAndLink", "Link"), ("MainUI/Unlink", "Unlink"), ("MainUI/BindToSpaceWarp", "Bind")] {
                self.icons.button(ui, th, key, name, 24.0, false, false, name);
            }
            ui.separator();
            for (tool, key, label, action, tip) in [
                (Tool::Select, "MainUI/SelectObject", "Select", Action::ToolSelect, "Select Object (Q)"),
                (Tool::Move, "MainUI/Move", "Move", Action::ToolMove, "Select and Move (W)"),
                (Tool::Rotate, "MainUI/SelectAndRotate", "Rotate", Action::ToolRotate, "Select and Rotate (E)"),
                (Tool::Scale, "MainUI/UniformScale", "Scale", Action::ToolScale, "Select and Uniform Scale (R)"),
            ] {
                if self.icons.button(ui, th, key, label, 24.0, self.tool == tool, true, tip).clicked() {
                    self.run(ctx, action);
                }
            }
            ui.separator();
            for (key, name) in [("MainUI/Mirror", "Mirror"), ("MainUI/Align", "Align"), ("MainUI/ManageLayers", "Layers")] {
                self.icons.button(ui, th, key, name, 24.0, false, false, name);
            }
            ui.separator();
            for (key, name) in [
                ("MainUI/CurveEditorOpen", "Curve Editor"),
                ("MainUI/SchematicViewOpen", "Schematic View"),
                ("MainUI/MaterialEditor", "Material Editor"),
                ("MainUI/RenderSetup", "Render Setup"),
                ("MainUI/RenderedFrameWindow", "Rendered Frame"),
                ("MainUI/RenderProduction", "Render"),
            ] {
                self.icons.button(ui, th, key, name, 24.0, false, false, name);
            }
        });
    }

    fn command_panel(&mut self, ui: &mut Ui) {
        ui.horizontal_wrapped(|ui| {
            let th = self.ui_theme;
            for (tab, label) in PanelTab::ALL {
                let key = match tab {
                    PanelTab::Create => "CommandPanel/Create",
                    PanelTab::Modify => "CommandPanel/Modify",
                    PanelTab::Hierarchy => "CommandPanel/Hierarchy",
                    PanelTab::Motion => "CommandPanel/Motion",
                    PanelTab::Display => "CommandPanel/Display",
                    PanelTab::Utilities => "CommandPanel/Utilities",
                };
                if self.icons.button(ui, th, key, label, 20.0, self.tab == tab, true, label).clicked() {
                    self.tab = tab;
                }
            }
        });
        ui.separator();
        match self.tab {
            PanelTab::Create => self.create_tab(ui),
            PanelTab::Modify => self.modify_tab(ui),
            _ => {
                ui.add_space(8.0);
                ui.label(RichText::new("(not implemented)").color(Color32::from_gray(160)));
            }
        }
    }

    fn create_tab(&mut self, ui: &mut Ui) {
        let th = self.ui_theme;
        ui.horizontal(|ui| {
            for (key, name, on) in [
                ("CommandPanel/CreateTypes/Geometry", "Geometry", true),
                ("CommandPanel/CreateTypes/Shapes", "Shapes", false),
                ("CommandPanel/CreateTypes/Lights", "Lights", false),
                ("CommandPanel/CreateTypes/Cameras", "Cameras", false),
                ("CommandPanel/CreateTypes/Helpers", "Helpers", false),
                ("CommandPanel/CreateTypes/SpaceWarps", "Space Warps", false),
                ("CommandPanel/CreateTypes/Systems", "Systems", false),
            ] {
                self.icons.button(ui, th, key, name, 20.0, on, on, name);
            }
        });
        ui.add_space(4.0);
        ui.label(RichText::new("Standard Primitives").strong());
        ui.add_space(4.0);
        egui::CollapsingHeader::new("Object Type").default_open(true).show(ui, |ui| {
            ui.horizontal_wrapped(|ui| {
                let n = self.scene.objects.len() as f32;
                let pos = Vec3::new((n % 5.0) * 30.0 - 60.0, (n / 5.0).floor() * 30.0, 0.0);
                for (label, prim) in [
                    ("Box", Primitive::default_box()),
                    ("Sphere", Primitive::default_sphere()),
                    ("Cylinder", Primitive::default_cylinder()),
                ] {
                    if ui.add_sized([80.0, 22.0], egui::Button::new(label)).clicked() {
                        self.scene.add(prim, pos);
                        self.tab = PanelTab::Modify;
                    }
                }
            });
        });
    }

    fn modify_tab(&mut self, ui: &mut Ui) {
        let th = self.ui_theme;
        let Self { scene, sub, weld_threshold, icons, active_op, caddy_request, op_params, cut_on, cut_last, .. } = self;
        let Some(obj) = scene.selected_mut() else {
            ui.add_space(8.0);
            ui.label(RichText::new("Select an object to modify").color(Color32::from_gray(160)));
            return;
        };
        ui.horizontal(|ui| {
            ui.text_edit_singleline(&mut obj.name);
            let mut c = Color32::from_rgb(obj.color[0], obj.color[1], obj.color[2]);
            if ui.color_edit_button_srgba(&mut c).changed() {
                obj.color = [c.r(), c.g(), c.b()];
            }
        });
        ui.add_space(4.0);
        ui.label("Modifier List");
        ui.add_enabled(false, egui::Button::new("Select a modifier…").min_size(egui::vec2(220.0, 20.0)));
        ui.add_space(4.0);

        // Стек: сам объект и (для Editable Poly) уровни подобъектов.
        ui.group(|ui| {
            ui.label(RichText::new(obj.class_name()).strong());
            if obj.editable {
                ui.horizontal_wrapped(|ui| {
                    for (level, key, label) in [
                        (SubLevel::Vertex, "MainUI/EditVertices", "Vertex"),
                        (SubLevel::Edge, "MainUI/EditEdges", "Edge"),
                        (SubLevel::Border, "MainUI/EditBorders", "Border"),
                        (SubLevel::Polygon, "MainUI/EditPolygons", "Polygon"),
                        (SubLevel::Element, "MainUI/EditElements", "Element"),
                    ] {
                        if icons.button(ui, th, key, label, 24.0, sub.level == level, true, label).clicked() {
                            sub.set_level(if sub.level == level { SubLevel::Object } else { level });
                        }
                    }
                });
            }
        });
        ui.add_space(6.0);

        if !obj.editable {
            if ui.button("Convert to Editable Poly").clicked() {
                obj.convert_to_poly();
            }
            ui.add_space(4.0);
            let mut changed = false;
            egui::CollapsingHeader::new("Parameters").default_open(true).show(ui, |ui| {
                egui::Grid::new("params").num_columns(2).show(ui, |ui| match &mut obj.primitive {
                    Primitive::Box { length, width, height } => {
                        changed |= param(ui, "Length:", length);
                        changed |= param(ui, "Width:", width);
                        changed |= param(ui, "Height:", height);
                    }
                    Primitive::Sphere { radius, segments } => {
                        changed |= param(ui, "Radius:", radius);
                        changed |= param_u32(ui, "Segments:", segments, 4, 128);
                    }
                    Primitive::Cylinder { radius, height, sides } => {
                        changed |= param(ui, "Radius:", radius);
                        changed |= param(ui, "Height:", height);
                        changed |= param_u32(ui, "Sides:", sides, 3, 128);
                    }
                });
            });
            if changed {
                obj.rebuild();
            }
            return;
        }

        // ---- Editable Poly
        egui::CollapsingHeader::new("Selection").default_open(true).show(ui, |ui| {
            let cnt = sub.count_in(&obj.mesh);
            let one = cnt == 1;
            let noun = match (sub.level, one) {
                (SubLevel::Object, _) => "",
                (SubLevel::Vertex, true) => "Vertex",
                (SubLevel::Vertex, false) => "Vertices",
                (SubLevel::Edge, true) => "Edge",
                (SubLevel::Edge, false) => "Edges",
                (SubLevel::Border, true) => "Border",
                (SubLevel::Border, false) => "Borders",
                (SubLevel::Polygon, true) => "Polygon",
                (SubLevel::Polygon, false) => "Polygons",
                (SubLevel::Element, true) => "Element",
                (SubLevel::Element, false) => "Elements",
            };
            if sub.level != SubLevel::Object {
                ui.horizontal(|ui| {
                    let can = matches!(sub.level, SubLevel::Vertex | SubLevel::Edge | SubLevel::Polygon);
                    if ui.add_enabled(can && !sub.is_empty(), egui::Button::new("Shrink")).clicked() {
                        sub.shrink(&obj.mesh);
                    }
                    if ui.add_enabled(can && !sub.is_empty(), egui::Button::new("Grow")).clicked() {
                        sub.grow(&obj.mesh);
                    }
                    if sub.level == SubLevel::Edge {
                        if ui.add_enabled(!sub.is_empty(), egui::Button::new("Ring")).clicked() {
                            sub.ring(&obj.mesh, false);
                        }
                        if ui.add_enabled(!sub.is_empty(), egui::Button::new("Loop")).clicked() {
                            sub.ring(&obj.mesh, true);
                        }
                    }
                });
            }
            if sub.level == SubLevel::Object {
                ui.label(RichText::new("Choose a sub-object level: 1 Vertex, 2 Edge, 3 Border, 4 Polygon, 5 Element").color(Color32::from_gray(160)));
            } else {
                ui.label(format!("{cnt} {noun} Selected"));
            }
        });
        if sub.level != SubLevel::Object {
            let title = match sub.level {
                SubLevel::Vertex => "Edit Vertices",
                SubLevel::Edge => "Edit Edges",
                SubLevel::Border => "Edit Borders",
                SubLevel::Element => "Edit Elements",
                _ => "Edit Polygons",
            };
            egui::CollapsingHeader::new(title).default_open(true).show(ui, |ui| {
                // Как в Max: кнопка включает режим (мышь во вьюпорте крутит параметр, если команда интерактивная)
                // либо применяет сразу; маленькая кнопка рядом открывает плавающее окно параметров.
                for op in PolyOp::ALL {
                    if !op.available(sub.level) {
                        continue;
                    }
                    ui.horizontal(|ui| {
                        let on = *active_op == Some(op);
                        let b = ui.add_sized([110.0, 20.0], egui::Button::new(op.label()).selected(on));
                        if op.interactive() {
                            if b.on_hover_text("Click, then drag in the viewport").clicked() {
                                *active_op = if on { None } else { Some(op) };
                            }
                        } else if b.on_hover_text(op.title(sub.level)).clicked() {
                            let mut p = op_params[op.index()];
                            if op == PolyOp::Weld {
                                p.v[0] = *weld_threshold;
                            }
                            sub.apply_params(&mut obj.mesh, op, &p);
                        }
                        let sb = ui.add_enabled(!sub.is_empty(), egui::Button::new("").min_size(egui::vec2(20.0, 20.0)));
                        let c = sb.rect.center();
                        ui.painter().rect_stroke(
                            egui::Rect::from_center_size(c, egui::vec2(8.0, 8.0)),
                            0.0,
                            egui::Stroke::new(1.0_f32, Color32::from_gray(210)),
                            egui::StrokeKind::Inside,
                        );
                        if sb.on_hover_text("Settings").clicked() {
                            *caddy_request = Some(op);
                        }
                    });
                }
                if sub.level == SubLevel::Border && ui.add_enabled(!sub.is_empty(), egui::Button::new("Cap")).clicked() {
                    sub.cap(&mut obj.mesh);
                }
                if matches!(sub.level, SubLevel::Vertex | SubLevel::Edge)
                    && ui.add_enabled(!sub.is_empty(), egui::Button::new("Remove")).on_hover_text("Remove (Backspace)").clicked()
                {
                    sub.remove(&mut obj.mesh);
                }
                if sub.level.uses_faces() && ui.add_enabled(!sub.is_empty(), egui::Button::new("Flip")).clicked() {
                    sub.flip(&mut obj.mesh);
                }
                if matches!(sub.level, SubLevel::Vertex | SubLevel::Edge) {
                    ui.horizontal(|ui| {
                        ui.label("Weld Threshold");
                        ui.add(egui::DragValue::new(weld_threshold).speed(0.01).range(0.0..=1000.0).fixed_decimals(3));
                    });
                }
                if ui.add_enabled(!sub.is_empty(), egui::Button::new("Delete")).clicked() {
                    sub.delete_from(&mut obj.mesh);
                }
            });
        }
        // Edit Geometry: инструменты, доступные на любом уровне (Cut: ЛКМ — точка, ПКМ — конец цепочки / выход).
        egui::CollapsingHeader::new("Edit Geometry").default_open(true).show(ui, |ui| {
            let b = ui.add_sized([110.0, 20.0], egui::Button::new("Cut").selected(*cut_on));
            if b.on_hover_text("LMB: add point, RMB: end chain, RMB again: exit").clicked() {
                *cut_on = !*cut_on;
                *cut_last = None;
                if *cut_on {
                    *active_op = None;
                }
            }
        });
    }

    // ---- Extrude / Inset / Bevel: перетаскивание и caddy

    /// Применить операцию с текущими параметрами к базе (меш + выделение до операции).
    fn apply_op_from(&mut self, op: PolyOp, obj: usize, base: &max_geom::Mesh, base_sub: &SubSel) {
        let p = self.op_params[op.index()];
        if let Some(o) = self.scene.objects.get_mut(obj) {
            o.mesh = base.clone();
            self.sub = base_sub.clone();
            // Нулевое значение — исходный меш без вырожденных граней.
            // У команд с «высотой» нулевое значение — исходный меш; Connect/Bridge/Weld применяются всегда.
            let zero = match op {
                PolyOp::Extrude | PolyOp::Inset | PolyOp::Chamfer => p.v[0].abs() <= 1e-4,
                PolyOp::Bevel => p.v[0].abs() <= 1e-4 && p.v[1].abs() <= 1e-4,
                _ => false,
            };
            if !zero {
                self.sub.apply_params(&mut o.mesh, op, &p);
            }
        }
    }

    fn handle_op_events(&mut self, ev: &viewport::VpEvents) {
        let Some(op) = self.active_op else { return };
        if self.caddy.is_some() {
            return;
        }
        let Some(obj) = self.scene.selected else { return };
        if ev.op_drag_began && !self.sub.is_empty() {
            if let Some(o) = self.scene.objects.get(obj) {
                self.op_drag = Some((o.mesh.clone(), self.sub.clone()));
            }
        }
        if let (Some(d), Some((base, bsub))) = (ev.op_delta, self.op_drag.clone()) {
            // Вертикаль — высота (Inset — величина), для Bevel горизонталь — контур.
            let p = &mut self.op_params[op.index()];
            p.v[0] = if op == PolyOp::Chamfer { d.y.max(0.0) } else { d.y };
            if op == PolyOp::Bevel {
                p.v[1] = d.x;
            }
            self.apply_op_from(op, obj, &base, &bsub);
        }
        if ev.op_drag_end {
            self.op_drag = None;
        }
    }

    fn open_caddy(&mut self, op: PolyOp) {
        self.cancel_caddy();
        let Some(i) = self.scene.selected else { return };
        let Some(obj) = self.scene.objects.get(i) else { return };
        if !obj.editable || !op.available(self.sub.level) || (self.sub.is_empty() && op != PolyOp::Bridge) {
            return;
        }
        let p = &mut self.op_params[op.index()];
        if p.mode >= op.types().len().max(1) {
            p.mode = 0;
        }
        // Режим кнопки и caddy независимы: открытие caddy не включает режим.
        let c = Caddy { op, obj: i, base: obj.mesh.clone(), base_sub: self.sub.clone(), field: 0 };
        self.apply_op_from(op, i, &c.base, &c.base_sub);
        self.caddy = Some(c);
    }

    /// Клик по полигону при открытом caddy: меняет выделение базы, предпросмотр пересчитывается.
    /// Номера граней предпросмотра совпадают с базой (верхние грани заменяют исходные на месте),
    /// стенки (новые грани в конце) игнорируются.
    fn caddy_pick(&mut self, item: Option<max_core::SubItem>, op: max_core::SubOp) {
        let Some(mut c) = self.caddy.take() else { return };
        let valid = match item {
            Some(max_core::SubItem::Face(f)) => c.op.available(SubLevel::Polygon) && f < c.base.faces.len(),
            Some(_) => false,
            None => true,
        };
        if valid {
            c.base_sub.apply_in(&c.base, item, op);
            self.apply_op_from(c.op, c.obj, &c.base, &c.base_sub);
        }
        self.caddy = Some(c);
    }

    /// Закрыть caddy и вернуть меш и выделение к состоянию до предпросмотра.
    fn cancel_caddy(&mut self) {
        if let Some(c) = self.caddy.take() {
            if let Some(o) = self.scene.objects.get_mut(c.obj) {
                o.mesh = c.base;
                self.sub = c.base_sub;
            }
        }
    }

    fn caddy_ui(&mut self, ctx: &egui::Context) {
        let Some(mut c) = self.caddy.take() else { return };
        let bounds = self.active_rect.unwrap_or_else(|| ctx.screen_rect());
        let upp = self.viewports[self.active].units_per_pixel();
        let mut p = self.op_params[c.op.index()];
        let lvl = c.base_sub.level;
        let r = caddy::show(ctx, bounds, c.op, lvl, &mut p, &mut c.field, upp);
        self.op_params[c.op.index()] = p;
        match r {
            CaddyResult::None => self.caddy = Some(c),
            CaddyResult::Changed => {
                self.apply_op_from(c.op, c.obj, &c.base, &c.base_sub);
                self.caddy = Some(c);
            }
            CaddyResult::Ok => {} // результат уже в меше; Undo-шаг запишется в конце кадра
            CaddyResult::ApplyContinue => {
                // Применённое становится новой базой; предпросмотр повторяется поверх.
                if let Some(o) = self.scene.objects.get(c.obj) {
                    c.base = o.mesh.clone();
                    c.base_sub = self.sub.clone();
                }
                self.apply_op_from(c.op, c.obj, &c.base, &c.base_sub);
                self.caddy = Some(c);
            }
            CaddyResult::Cancel => {
                self.caddy = Some(c);
                self.cancel_caddy();
            }
        }
    }

    /// Ломаная предпросмотра Cut в мировых координатах: последняя точка цепочки и промежуточные.
    fn cut_preview_path(&self) -> Vec<glam::Vec3> {
        let Some(o) = self.scene.selected.and_then(|k| self.scene.objects.get(k)) else { return Vec::new() };
        let m = o.transform.matrix();
        match &self.cut_last {
            Some(max_geom::CutLast::Vertex(v)) => o.mesh.positions.get(*v as usize).map(|p| vec![m.transform_point3(*p)]).unwrap_or_default(),
            Some(max_geom::CutLast::Pending { p, .. }) => vec![m.transform_point3(*p)],
            None => Vec::new(),
        }
    }

    fn viewports_ui(&mut self, ui: &mut Ui) {
        let full = ui.available_rect_before_wrap();
        let gap = 2.0;
        let rects: Vec<(usize, egui::Rect)> = if self.maximized {
            vec![(self.active, full)]
        } else {
            let w = (full.width() - gap) / 2.0;
            let h = (full.height() - gap) / 2.0;
            (0..4)
                .map(|i| {
                    let (cx, cy) = ((i % 2) as f32, (i / 2) as f32);
                    let min = full.min + egui::vec2(cx * (w + gap), cy * (h + gap));
                    (i, egui::Rect::from_min_size(min, egui::vec2(w, h)))
                })
                .collect()
        };
        ui.allocate_rect(full, egui::Sense::hover());

        // Геометрия сцены одна на кадр; каждый вьюпорт рисуется со своей камерой.
        if let Some(gpu) = &mut self.gpu {
            gpu.renderer.upload_geometry(&build_frame_geometry(&self.scene));
        }
        let ppp = ui.ctx().pixels_per_point();

        for (i, rect) in rects {
            let aspect = (rect.width() / rect.height().max(1.0)).max(0.01);
            let params = self.viewports[i].render_params(aspect, self.show_grid);
            let size = ((rect.width() * ppp).round() as u32, (rect.height() * ppp).round() as u32);
            let tex = self.gpu.as_mut().map(|g| g.render(i, size, &params));

            let id = ui.id().with(("viewport", i));
            let view_op = if self.cut_on && self.caddy.is_none() {
                ViewOp::Cut
            } else if self.caddy.is_some() {
                ViewOp::Locked
            } else if self.active_op.is_some() {
                ViewOp::Interactive
            } else {
                ViewOp::Off
            };
            self.viewports[i].cut_path = self.cut_preview_path();
            let ev = self.viewports[i].show(ui, rect, id, self.active == i, self.tool, &self.scene, &self.sub, tex, view_op);
            if ev.activated {
                self.active = i;
            }
            if self.active == i {
                self.active_rect = Some(rect);
            }
            if let Some(p) = ev.pick {
                self.scene.selected = p;
            }
            if ev.convert_to_poly {
                self.scene.convert_selected_to_poly();
            }
            if let Some((idx, t)) = ev.transform {
                if let Some(o) = self.scene.objects.get_mut(idx) {
                    o.transform = t;
                }
            }
            if let Some(pt) = ev.cut_click {
                if let Some(o) = self.scene.selected.and_then(|k| self.scene.objects.get_mut(k)) {
                    let mut last = self.cut_last.take();
                    o.mesh.cut_step(&mut last, pt);
                    self.cut_last = last;
                    // Разрез меняет топологию — выделение подобъектов сбрасываем.
                    self.sub.clear();
                }
            }
            if ev.cut_rmb {
                if self.cut_last.take().is_none() {
                    self.cut_on = false;
                }
            }
            if let Some((item, op)) = ev.sub_pick {
                if self.caddy.is_some() {
                    self.caddy_pick(item, op);
                } else if let Some(o) = self.scene.selected.and_then(|i| self.scene.objects.get(i)) {
                    self.sub.apply_in(&o.mesh, item, op);
                }
            }
            if let Some((items, op)) = ev.sub_rect.clone() {
                if self.caddy.is_none() {
                    if let Some(o) = self.scene.selected.and_then(|i| self.scene.objects.get(i)) {
                        if op == max_core::SubOp::Replace {
                            self.sub.clear();
                        }
                        let add = if op == max_core::SubOp::Remove { op } else { max_core::SubOp::Add };
                        for it in items {
                            self.sub.apply_in(&o.mesh, Some(it), add);
                        }
                    }
                }
            }
            self.handle_op_events(&ev);
            if ev.sub_drag_began {
                self.sub_drag = self.scene.selected.and_then(|i| self.scene.objects.get(i)).map(|o| {
                    let orig = self
                        .sub
                        .vertex_indices(&o.mesh)
                        .into_iter()
                        .map(|v| (v, o.mesh.positions[v as usize]))
                        .collect();
                    let center_local = self.sub.center(&o.mesh).unwrap_or(Vec3::ZERO);
                    SubDrag { orig, center: o.transform.matrix().transform_point3(center_local) }
                });
            }
            if let (Some(t), Some(drag)) = (ev.sub_transform, &self.sub_drag) {
                if let Some(o) = self.scene.selected.and_then(|i| self.scene.objects.get_mut(i)) {
                    apply_sub_transform(o, drag, &t);
                }
            }
        }
    }

    fn timeline(&mut self, ui: &mut Ui) {
        let th = self.ui_theme;
        ui.horizontal(|ui| {
            ui.label(format!("{} / 100", self.frame));
            ui.spacing_mut().slider_width = (ui.available_width() - 20.0).max(50.0);
            ui.add(egui::Slider::new(&mut self.frame, 0..=100).show_value(false));
        });
        ui.horizontal(|ui| {
            ui.spacing_mut().item_spacing.x = 2.0;
            // Кнопки времени (пока только перемотка по кадрам; анимации ещё нет).
            if self.icons.button(ui, th, "StatusBar/TimePanel/GoToStart", "|<", 20.0, false, true, "Go to Start").clicked() {
                self.frame = 0;
            }
            if self.icons.button(ui, th, "StatusBar/TimePanel/Previous", "<", 20.0, false, true, "Previous Frame").clicked() {
                self.frame = self.frame.saturating_sub(1);
            }
            self.icons.button(ui, th, "StatusBar/TimePanel/Play", ">", 20.0, false, false, "Play Animation (скоро)");
            if self.icons.button(ui, th, "StatusBar/TimePanel/Next", ">", 20.0, false, true, "Next Frame").clicked() {
                self.frame = (self.frame + 1).min(100);
            }
            if self.icons.button(ui, th, "StatusBar/TimePanel/GoToEnd", ">|", 20.0, false, true, "Go to End").clicked() {
                self.frame = 100;
            }
            self.icons.button(ui, th, "StatusBar/TimePanel/TimeConfig", "Time Config", 20.0, false, false, "Time Configuration");
            ui.separator();
            // Навигация по вьюпортам (как панель справа внизу в Max).
            if self.icons.button(ui, th, "StatusBar/ViewControlPanel/ExtentsSelected", "Zoom Ext", 20.0, false, true, "Zoom Extents Selected (Z)").clicked() {
                self.run(ui.ctx(), Action::ZoomExtents);
            }
            for (key, name) in [
                ("StatusBar/ViewControlPanel/ExtentsAll", "Zoom Extents All"),
                ("StatusBar/ViewControlPanel/Region", "Zoom Region"),
                ("StatusBar/ViewControlPanel/CameraPan", "Pan View"),
                ("StatusBar/ViewControlPanel/CameraOrbit", "Orbit"),
                ("StatusBar/ViewControlPanel/MinMax", "Maximize Viewport Toggle"),
            ] {
                let max = key.ends_with("MinMax");
                if self.icons.button(ui, th, key, name, 20.0, max && self.maximized, max, name).clicked() && max {
                    self.run(ui.ctx(), Action::MaximizeViewport);
                }
            }
        });
    }

    fn status_bar(&mut self, ui: &mut Ui) {
        let tool = self.tool;
        ui.horizontal(|ui| {
            let has_sel = self.scene.selected.is_some_and(|i| i < self.scene.objects.len());
            ui.label(if has_sel { "1 Object Selected" } else { "None Selected" });
            ui.separator();

            // Поля X/Y/Z показывают то, что сейчас двигает активный инструмент
            // (как в Max): позицию, поворот в градусах или масштаб в процентах.
            ui.add_enabled_ui(has_sel, |ui| match self.scene.selected_mut() {
                Some(o) => {
                    let t = &mut o.transform;
                    match tool {
                        Tool::Scale => {
                            let mut v = t.scale * 100.0;
                            if xyz_fields(ui, &mut v, 1.0, 1) {
                                t.scale = v.max(Vec3::splat(1.0)) / 100.0;
                            }
                        }
                        Tool::Rotate => {
                            let (x, y, z) = t.rotation.to_euler(EulerRot::XYZ);
                            let mut v = Vec3::new(x.to_degrees(), y.to_degrees(), z.to_degrees());
                            if xyz_fields(ui, &mut v, 0.5, 2) {
                                t.rotation = Quat::from_euler(
                                    EulerRot::XYZ,
                                    v.x.to_radians(),
                                    v.y.to_radians(),
                                    v.z.to_radians(),
                                );
                            }
                        }
                        _ => {
                            xyz_fields(ui, &mut t.position, 0.1, 2);
                        }
                    }
                }
                None => {
                    let mut zero = Vec3::ZERO;
                    xyz_fields(ui, &mut zero, 0.1, 2);
                }
            });

            ui.separator();
            ui.label("Grid = 10.0");
            ui.separator();
            ui.toggle_value(&mut self.auto_key, "Auto Key");
            ui.separator();
            ui.label(match tool {
                Tool::Select => "Click or click-and-drag to select objects",
                Tool::Move => "Click and drag to select and move objects",
                Tool::Rotate => "Click and drag to select and rotate objects",
                Tool::Scale => "Click and drag to select and scale objects",
            });
        });
    }
}

/// Три поля X/Y/Z; true, если значение изменилось.
fn xyz_fields(ui: &mut Ui, v: &mut Vec3, speed: f64, decimals: usize) -> bool {
    let mut changed = false;
    for (label, c) in [("X:", &mut v.x), ("Y:", &mut v.y), ("Z:", &mut v.z)] {
        ui.label(label);
        changed |= ui.add(egui::DragValue::new(c).speed(speed).fixed_decimals(decimals)).changed();
    }
    changed
}

fn param(ui: &mut Ui, label: &str, v: &mut f32) -> bool {
    ui.label(label);
    let r = ui.add(egui::DragValue::new(v).speed(0.1).range(0.01..=100_000.0).fixed_decimals(2));
    ui.end_row();
    r.changed()
}

fn param_u32(ui: &mut Ui, label: &str, v: &mut u32, min: u32, max: u32) -> bool {
    ui.label(label);
    let r = ui.add(egui::DragValue::new(v).range(min..=max));
    ui.end_row();
    r.changed()
}

impl eframe::App for MaxApp {
    fn update(&mut self, ctx: &egui::Context, frame: &mut eframe::Frame) {
        // На Windows флаг maximized из настроек окна иногда не срабатывает — разворачиваем явно на первом кадре.
        if self.maximize_frames > 0 {
            self.maximize_frames -= 1;
            // Сначала снимаем, затем ставим флаг: окно пересчитывает рабочую область (без панели задач).
            ctx.send_viewport_cmd(egui::ViewportCommand::Maximized(self.maximize_frames % 2 == 0));
            ctx.request_repaint();
        }

        // Запасной путь: если GPU-состояние не создалось при старте.
        if self.gpu.is_none() {
            self.gpu = frame.wgpu_render_state().map(GpuState::new);
        }

        // Выделение подобъектов принадлежит одному объекту и только Editable Poly.
        if self.scene.selected != self.sub_owner {
            self.sub = SubSel::default();
            self.sub_owner = self.scene.selected;
        }
        let editable = self.scene.selected.and_then(|i| self.scene.objects.get(i)).is_some_and(|o| o.editable);
        if !editable && self.sub.level != SubLevel::Object {
            self.sub = SubSel::default();
        }

        // Caddy и интерактивный режим живут только пока выделены грани Editable Poly.
        if let Some(op) = self.caddy_request.take() {
            self.open_caddy(op);
        }
        let lvl = self.sub.level;
        if self.caddy.as_ref().is_some_and(|c| Some(c.obj) != self.scene.selected || !editable || !c.op.available(lvl)) {
            self.cancel_caddy();
        }
        if !editable || self.active_op.is_some_and(|o| !o.available(lvl)) {
            self.active_op = None;
        }
        if !editable || self.active_op.is_some() {
            self.cut_on = false;
        }
        if !self.cut_on {
            self.cut_last = None;
        }
        if ctx.input(|i| i.key_pressed(egui::Key::Escape)) && self.cut_on {
            self.cut_on = false;
        }
        if ctx.input(|i| i.key_pressed(egui::Key::Escape)) {
            // Как в Max: Esc закрывает только caddy; режим кнопки живёт отдельно (выключается кнопкой).
            if self.caddy.is_some() {
                self.cancel_caddy();
            }
        }

        // Хоткеи (таблица в actions.rs); не срабатывают при вводе текста.
        if !ctx.wants_keyboard_input() {
            for a in actions::poll_hotkeys(ctx) {
                self.run(ctx, a);
            }
        }

        egui::TopBottomPanel::top("menu").show(ctx, |ui| self.menu_bar(ctx, ui));
        egui::TopBottomPanel::top("toolbar").show(ctx, |ui| self.main_toolbar(ctx, ui));
        egui::TopBottomPanel::bottom("status").show(ctx, |ui| self.status_bar(ui));
        egui::TopBottomPanel::bottom("timeline").show(ctx, |ui| self.timeline(ui));
        egui::SidePanel::right("command_panel")
            .exact_width(260.0)
            .resizable(false)
            .show(ctx, |ui| self.command_panel(ui));
        egui::CentralPanel::default()
            .frame(egui::Frame::NONE.fill(Color32::from_gray(40)).inner_margin(2.0))
            .show(ctx, |ui| self.viewports_ui(ui));

        // Шаг Undo фиксируем, когда действие закончено: кнопка мыши отпущена
        // и пользователь не печатает в поле ввода.
        self.caddy_ui(ctx);
        let busy = ctx.input(|i| i.pointer.any_down()) || ctx.wants_keyboard_input() || self.caddy.is_some();
        if !busy {
            self.history.commit_if_changed(&self.scene);
        }
    }
}

const APP_NAME: &str = "3D SHADOW XR";

fn main() -> eframe::Result {
    let mut viewport = egui::ViewportBuilder::default()
        .with_inner_size([1000.0, 640.0])
        // Как Max: окно открывается на весь экран.
        .with_maximized(true)
        .with_title(APP_NAME)
        // Идентификатор окна для Linux (Wayland/X11): по нему подбирается иконка и группировка.
        .with_app_id("3d-shadow-xr");
    if let Some(icon) = icon::load() {
        viewport = viewport.with_icon(std::sync::Arc::new(icon));
    }
    let options = eframe::NativeOptions {
        viewport,
        renderer: eframe::Renderer::Wgpu,
        ..Default::default()
    };
    eframe::run_native(APP_NAME, options, Box::new(|cc| Ok(Box::new(MaxApp::new(cc)))))
}

#[cfg(test)]
mod tests {
    use super::*;
    use glam::Quat;
    use max_core::SubItem;
    use max_core::SubOp;

    /// Куб с поворотом и неравномерным масштабом, выделена верхняя грань.
    fn setup() -> (Scene, SubSel, SubDrag) {
        let mut scene = Scene::default();
        scene.add(Primitive::default_box(), Vec3::new(10.0, 0.0, 0.0));
        scene.convert_selected_to_poly();
        let o = &mut scene.objects[0];
        o.transform.rotation = Quat::from_rotation_z(std::f32::consts::FRAC_PI_2);
        o.transform.scale = Vec3::new(2.0, 1.0, 1.0);
        let mut sub = SubSel::default();
        sub.set_level(SubLevel::Polygon);
        sub.apply(Some(SubItem::Face(1)), SubOp::Replace);
        let o = &scene.objects[0];
        let orig = sub.vertex_indices(&o.mesh).into_iter().map(|v| (v, o.mesh.positions[v as usize])).collect();
        let center = o.transform.matrix().transform_point3(sub.center(&o.mesh).unwrap());
        (scene, sub, SubDrag { orig, center })
    }

    fn world_verts(scene: &Scene, sub: &SubSel) -> Vec<Vec3> {
        let o = &scene.objects[0];
        let m = o.transform.matrix();
        sub.vertex_indices(&o.mesh).iter().map(|&v| m.transform_point3(o.mesh.positions[v as usize])).collect()
    }

    #[test]
    fn move_is_applied_in_world_space_despite_object_rotation_and_scale() {
        let (mut scene, sub, drag) = setup();
        let before = world_verts(&scene, &sub);
        let t = Transform::from_position(drag.center + Vec3::new(3.0, -4.0, 7.0));
        apply_sub_transform(&mut scene.objects[0], &drag, &t);
        for (a, b) in before.iter().zip(world_verts(&scene, &sub)) {
            assert!((b - *a - Vec3::new(3.0, -4.0, 7.0)).length() < 1e-4, "{a:?} -> {b:?}");
        }
    }

    #[test]
    fn scale_grows_selection_about_its_center() {
        let (mut scene, sub, drag) = setup();
        let before = world_verts(&scene, &sub);
        let t = Transform { position: drag.center, rotation: Quat::IDENTITY, scale: Vec3::splat(2.0) };
        apply_sub_transform(&mut scene.objects[0], &drag, &t);
        let after = world_verts(&scene, &sub);
        for (a, b) in before.iter().zip(&after) {
            // Расстояние от центра удвоилось, направление то же.
            assert!(((*b - drag.center) - (*a - drag.center) * 2.0).length() < 1e-4);
        }
    }

    #[test]
    fn rotate_keeps_distances_to_center() {
        let (mut scene, sub, drag) = setup();
        let before = world_verts(&scene, &sub);
        let t = Transform {
            position: drag.center,
            rotation: Quat::from_rotation_x(0.8),
            scale: Vec3::ONE,
        };
        apply_sub_transform(&mut scene.objects[0], &drag, &t);
        for (a, b) in before.iter().zip(world_verts(&scene, &sub)) {
            assert!(((*a - drag.center).length() - (b - drag.center).length()).abs() < 1e-4);
        }
        // Центр выделения не сместился.
        let c: Vec3 = world_verts(&scene, &sub).iter().sum::<Vec3>() / 4.0;
        assert!((c - drag.center).length() < 1e-4);
    }

    #[test]
    fn stale_vertex_indices_do_not_panic() {
        let (mut scene, _, mut drag) = setup();
        drag.orig.push((9999, Vec3::ZERO));
        let t = Transform::from_position(drag.center);
        apply_sub_transform(&mut scene.objects[0], &drag, &t);
    }
}
