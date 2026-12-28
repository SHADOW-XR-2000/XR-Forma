//! Иконки интерфейса из оригинального набора 3ds Max 2024 (тёмная и светлая темы).
//!
//! PNG встроены в exe (таблица генерируется в build.rs из `assets/icons`).
//! Для каждой иконки есть несколько размеров под разный DPI; берётся ближайший
//! к `логический размер × pixels_per_point`.

use std::collections::HashMap;

use eframe::egui::{self, ColorImage, Context, Image, TextureHandle, TextureOptions, Vec2};

include!(concat!(env!("OUT_DIR"), "/icons_gen.rs"));

#[derive(Clone, Copy, PartialEq, Eq, Hash, Debug)]
pub enum UiTheme {
    Dark,
    Light,
}

impl UiTheme {
    fn dir(self) -> &'static str {
        match self {
            UiTheme::Dark => "dark",
            UiTheme::Light => "light",
        }
    }
}

#[derive(Default)]
pub struct Icons {
    cache: HashMap<(UiTheme, &'static str, u32), Option<TextureHandle>>,
}

/// Размер из доступных, ближайший к желаемому.
fn best_size(theme: UiTheme, key: &str, want: f32) -> Option<u32> {
    ICONS
        .iter()
        .filter(|(t, k, _, _)| *t == theme.dir() && *k == key)
        .map(|(_, _, s, _)| *s)
        .min_by(|a, b| (*a as f32 - want).abs().total_cmp(&(*b as f32 - want).abs()))
}

fn decode(bytes: &[u8]) -> Option<ColorImage> {
    let mut r = png::Decoder::new(bytes).read_info().ok()?;
    let mut buf = vec![0; r.output_buffer_size()];
    let info = r.next_frame(&mut buf).ok()?;
    if info.color_type != png::ColorType::Rgba || info.bit_depth != png::BitDepth::Eight {
        return None;
    }
    Some(ColorImage::from_rgba_unmultiplied(
        [info.width as usize, info.height as usize],
        &buf[..info.buffer_size()],
    ))
}

impl Icons {
    /// Иконка `key` (например `"MainUI/Move"`), нарисованная в `logical` пунктов.
    /// None, если такой иконки нет в наборе — вызывающий код рисует текст.
    pub fn image(&mut self, ctx: &Context, theme: UiTheme, key: &'static str, logical: f32) -> Option<Image<'static>> {
        let size = best_size(theme, key, logical * ctx.pixels_per_point())?;
        let tex = self
            .cache
            .entry((theme, key, size))
            .or_insert_with(|| {
                let bytes = ICONS
                    .iter()
                    .find(|(t, k, s, _)| *t == theme.dir() && *k == key && *s == size)?
                    .3;
                let img = decode(bytes)?;
                Some(ctx.load_texture(format!("icon:{key}:{size}"), img, TextureOptions::LINEAR))
            })
            .as_ref()?;
        Some(Image::new(egui::load::SizedTexture::new(tex.id(), tex.size_vec2())).fit_to_exact_size(Vec2::splat(logical)))
    }

    /// Кнопка-иконка; `on` — подсвеченное (нажатое) состояние. Без иконки — текстовая кнопка.
    pub fn button(
        &mut self,
        ui: &mut egui::Ui,
        theme: UiTheme,
        key: &'static str,
        fallback: &str,
        logical: f32,
        on: bool,
        enabled: bool,
        tip: &str,
    ) -> egui::Response {
        let ctx = ui.ctx().clone();
        let r = match self.image(&ctx, theme, key, logical) {
            Some(img) => {
                let img = if enabled { img } else { img.tint(egui::Color32::from_white_alpha(90)) };
                ui.add_enabled(enabled, egui::Button::image(img).selected(on).min_size(Vec2::splat(logical + 6.0)))
            }
            None => ui.add_enabled(enabled, egui::Button::new(fallback).selected(on)),
        };
        r.on_hover_text(tip)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn table_has_both_themes_and_decodes() {
        for t in [UiTheme::Dark, UiTheme::Light] {
            let s = best_size(t, "MainUI/Move", 24.0).expect("Move есть");
            assert_eq!(s, 24);
            let bytes = ICONS.iter().find(|(th, k, sz, _)| *th == t.dir() && *k == "MainUI/Move" && *sz == s).unwrap().3;
            let img = decode(bytes).expect("PNG декодируется");
            assert_eq!(img.size, [24, 24]);
        }
    }

    #[test]
    fn picks_nearest_size_for_dpi() {
        assert_eq!(best_size(UiTheme::Dark, "MainUI/Move", 24.0 * 1.5), Some(36));
        assert_eq!(best_size(UiTheme::Dark, "MainUI/Nope", 24.0), None);
        assert_eq!(best_size(UiTheme::Dark, "CommandPanel/Create", 20.0), Some(20));
    }
}
