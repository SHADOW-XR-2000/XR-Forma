//! Плавающее окно параметров операции (caddy) во вьюпорте, как в 3ds Max:
//! заголовок с именем операции и выбранным параметром, список Type, поля-«крутилки»
//! (меняются движением мыши по вертикали при зажатой кнопке) и кнопки ✓ / + / ✕.

use eframe::egui::{self, Align2, Color32, FontId, Pos2, Rect, Sense, Stroke, Vec2};
use max_core::{OpParams, PolyOp, SubLevel};

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum CaddyResult {
    None,
    /// Параметры изменились — пересчитать предпросмотр.
    Changed,
    Ok,
    ApplyContinue,
    Cancel,
}

const BG: Color32 = Color32::from_gray(58);
const DARK: Color32 = Color32::from_gray(28);
const TEAL: Color32 = Color32::from_rgb(64, 196, 192);

/// Поле-«крутилка»: иконка + значение. Возвращает (кликнуто/тянется, изменение по вертикали в пикселях).
fn spinner(ui: &mut egui::Ui, active: bool, glyph: &str, value: f32, int: bool) -> (bool, f32) {
    let (rect, resp) = ui.allocate_exact_size(Vec2::new(132.0, 22.0), Sense::click_and_drag());
    let (fill, text) = if active {
        (Color32::from_gray(176), Color32::BLACK)
    } else {
        (Color32::from_gray(96), Color32::from_gray(235))
    };
    let p = ui.painter();
    p.rect_filled(rect, 11.0, fill);
    p.rect_stroke(rect, 11.0, Stroke::new(1.0_f32, Color32::from_gray(30)), egui::StrokeKind::Inside);
    p.text(rect.left_center() + Vec2::new(12.0, 0.0), Align2::CENTER_CENTER, glyph, FontId::proportional(13.0), text);
    p.text(rect.right_center() - Vec2::new(10.0, 0.0), Align2::RIGHT_CENTER, if int { format!("{}", value.round() as i64) } else { format!("{value:.3}") }, FontId::proportional(13.0), text);
    if resp.hovered() || resp.dragged() {
        ui.ctx().set_cursor_icon(egui::CursorIcon::ResizeVertical);
    }
    let dy = if resp.dragged() { resp.drag_delta().y } else { 0.0 };
    (resp.clicked() || resp.drag_started() || resp.dragged(), dy)
}

fn round_button(ui: &mut egui::Ui, kind: u8, tip: &str) -> bool {
    let (rect, resp) = ui.allocate_exact_size(Vec2::splat(22.0), Sense::click());
    let p = ui.painter();
    let fill = if resp.hovered() { Color32::from_gray(120) } else { Color32::from_gray(96) };
    p.circle_filled(rect.center(), 11.0, fill);
    let c = rect.center();
    let st = Stroke::new(2.0_f32, TEAL);
    match kind {
        0 => {
            p.line_segment([c + Vec2::new(-5.0, 0.0), c + Vec2::new(-1.5, 4.0)], st);
            p.line_segment([c + Vec2::new(-1.5, 4.0), c + Vec2::new(5.5, -4.5)], st);
        }
        1 => {
            p.line_segment([c + Vec2::new(-5.0, 0.0), c + Vec2::new(5.0, 0.0)], st);
            p.line_segment([c + Vec2::new(0.0, -5.0), c + Vec2::new(0.0, 5.0)], st);
        }
        _ => {
            p.line_segment([c + Vec2::new(-4.0, -4.0), c + Vec2::new(4.0, 4.0)], st);
            p.line_segment([c + Vec2::new(-4.0, 4.0), c + Vec2::new(4.0, -4.0)], st);
        }
    }
    resp.on_hover_text(tip).clicked()
}

/// Выпадающий список (значок + стрелка вниз). Возвращает true, если значение изменилось.
fn dropdown(ui: &mut egui::Ui, id: &str, items: &[&str], cur: &mut usize) -> bool {
    let mut changed = false;
    let label = format!("v  {}", items.get(*cur).copied().unwrap_or(""));
    ui.push_id(id, |ui| {
        ui.menu_button(egui::RichText::new(label).size(12.0), |ui| {
            for (i, name) in items.iter().enumerate() {
                if ui.selectable_label(*cur == i, *name).clicked() {
                    *cur = i;
                    changed = true;
                    ui.close_menu();
                }
            }
        });
    });
    changed
}

/// Рисует caddy. `field` — номер выбранного параметра (0 — первый). `bounds` — вьюпорт, в пределах которого окно можно двигать.
/// `upp` — единицы мира на пиксель (для полей-длин).
pub fn show(
    ctx: &egui::Context,
    bounds: Rect,
    op: PolyOp,
    level: SubLevel,
    params: &mut OpParams,
    field: &mut usize,
    upp: f32,
) -> CaddyResult {
    let mut result = CaddyResult::None;
    let fields: Vec<_> = op.fields(level).into_iter().filter(|f| f.only_mode.is_none_or(|m| m == params.mode)).collect();
    *field = (*field).min(fields.len().saturating_sub(1));
    let types = op.types();
    let types2 = op.types2(level);
    let flags = op.flag_labels();
    let width = if op == PolyOp::Chamfer || op == PolyOp::Bridge { 170.0 } else { 132.0 };

    egui::Area::new(egui::Id::new("caddy"))
        .order(egui::Order::Foreground)
        .movable(true)
        .constrain_to(bounds)
        .default_pos(Pos2::new(bounds.right() - width - 40.0, bounds.top() + 40.0))
        .show(ctx, |ui| {
            egui::Frame::new()
                .fill(BG)
                .corner_radius(8.0)
                .stroke(Stroke::new(1.0_f32, Color32::from_gray(20)))
                .inner_margin(8.0)
                .show(ui, |ui| {
                    ui.spacing_mut().item_spacing = Vec2::new(4.0, 6.0);
                    // Заголовок: тёмная область — за неё удобно таскать окно.
                    let (r, _) = ui.allocate_exact_size(Vec2::new(width, 40.0), Sense::hover());
                    ui.painter().rect_filled(r, 6.0, DARK);
                    ui.painter().text(r.left_top() + Vec2::new(8.0, 8.0), Align2::LEFT_TOP, "||", FontId::proportional(12.0), Color32::from_gray(150));
                    ui.painter().text(r.left_top() + Vec2::new(30.0, 6.0), Align2::LEFT_TOP, op.title(level), FontId::proportional(12.0), Color32::from_gray(235));
                    if let Some(f) = fields.get(*field) {
                        ui.painter().text(r.left_top() + Vec2::new(30.0, 22.0), Align2::LEFT_TOP, f.name, FontId::proportional(11.0), TEAL);
                    }

                    if !types.is_empty() && dropdown(ui, "type", types, &mut params.mode) {
                        result = CaddyResult::Changed;
                    }
                    if !types2.is_empty() && op != PolyOp::Chamfer && dropdown(ui, "type2", types2, &mut params.mode2) {
                        result = CaddyResult::Changed;
                    }

                    // Поля Chamfer: сначала длины/сегменты, затем флажки и Smooth Type — как в Max.
                    for (i, fs) in fields.iter().enumerate() {
                        let val = params.v[fs.slot];
                        let (touched, dy) = spinner(ui, *field == i, if fs.int { "#" } else { "↕" }, val, fs.int);
                        if touched {
                            *field = i;
                        }
                        if dy != 0.0 {
                            let per_px = if fs.step == 0.0 { upp } else { fs.step };
                            let nv = val - dy * per_px;
                            let nv = if fs.int { val - dy * per_px * 1.0 } else { nv };
                            params.v[fs.slot] = nv.clamp(fs.min, fs.max);
                            result = CaddyResult::Changed;
                        }
                    }
                    for (i, name) in flags.iter().enumerate() {
                        let mut on = params.flag(i);
                        if ui.checkbox(&mut on, egui::RichText::new(*name).size(12.0)).changed() {
                            params.flags = (params.flags & !(1 << i)) | ((on as u8) << i);
                            result = CaddyResult::Changed;
                        }
                    }
                    if op == PolyOp::Chamfer && dropdown(ui, "type2", types2, &mut params.mode2) {
                        result = CaddyResult::Changed;
                    }

                    ui.horizontal(|ui| {
                        ui.add_space(12.0);
                        if round_button(ui, 0, "OK") {
                            result = CaddyResult::Ok;
                        }
                        if round_button(ui, 1, "Apply and Continue") {
                            result = CaddyResult::ApplyContinue;
                        }
                        if round_button(ui, 2, "Cancel") {
                            result = CaddyResult::Cancel;
                        }
                    });
                });
        });
    result
}
