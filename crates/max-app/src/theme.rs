//! Тёмно-серая тема в духе 3ds Max.

use eframe::egui::{self, Color32, CornerRadius, Stroke};

pub fn apply(ctx: &egui::Context, light: bool) {
    // Светлая тема Max — светло-серая, тёмная — тёмно-серая.
    let g = |dark: u8, lite: u8| Color32::from_gray(if light { lite } else { dark });
    let mut v = if light { egui::Visuals::light() } else { egui::Visuals::dark() };
    let bg = g(68, 196);
    v.panel_fill = bg;
    v.window_fill = bg;
    v.extreme_bg_color = Color32::from_gray(if light { 225 } else { 50 });
    v.faint_bg_color = g(74, 188);
    v.override_text_color = Some(g(225, 25));

    let r = CornerRadius::same(2);
    for w in [
        &mut v.widgets.noninteractive,
        &mut v.widgets.inactive,
        &mut v.widgets.hovered,
        &mut v.widgets.active,
        &mut v.widgets.open,
    ] {
        w.corner_radius = r;
    }
    v.widgets.noninteractive.bg_stroke = Stroke::new(1.0_f32, g(45, 150));
    v.widgets.inactive.bg_fill = g(88, 178);
    v.widgets.inactive.weak_bg_fill = g(88, 178);
    v.widgets.hovered.bg_fill = g(105, 210);
    v.widgets.hovered.weak_bg_fill = g(105, 210);
    // Активный инструмент — жёлтая подсветка, как в Max.
    v.selection.bg_fill = Color32::from_rgb(255, 214, 0);
    v.selection.stroke = Stroke::new(1.0_f32, Color32::BLACK);
    // Тема жёстко задана приложением: не зависит от светлой/тёмной темы ОС
    // (иначе при старте egui берёт системную и получается «третья» белая тема).
    let which = if light { egui::Theme::Light } else { egui::Theme::Dark };
    ctx.set_theme(egui::ThemePreference::from(which));
    ctx.set_visuals_of(which, v);

    ctx.all_styles_mut(|s| {
        s.spacing.item_spacing = egui::vec2(5.0, 3.0);
        s.spacing.button_padding = egui::vec2(6.0, 2.0);
    });
}
