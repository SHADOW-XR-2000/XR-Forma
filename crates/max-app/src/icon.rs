//! Иконка окна. Файл `assets/icon.png` вшивается в программу при сборке.
//! Чтобы сменить иконку: положите свой PNG на его место и пересоберите.

use eframe::egui::IconData;

const ICON_PNG: &[u8] = include_bytes!("../../../assets/icon.png");

/// Иконка окна; `None`, если PNG не удалось прочитать (тогда окно без иконки).
pub fn load() -> Option<IconData> {
    decode(ICON_PNG)
        .map_err(|e| eprintln!("не удалось прочитать assets/icon.png: {e}"))
        .ok()
}

fn decode(bytes: &[u8]) -> Result<IconData, png::DecodingError> {
    let mut decoder = png::Decoder::new(bytes);
    // Приводим любые форматы (палитра, 16 бит, серый) к 8-битному RGB(A).
    decoder.set_transformations(png::Transformations::EXPAND | png::Transformations::STRIP_16);
    let mut reader = decoder.read_info()?;
    let mut buf = vec![0; reader.output_buffer_size()];
    let info = reader.next_frame(&mut buf)?;
    buf.truncate(info.buffer_size());

    let rgba = match info.color_type {
        png::ColorType::Rgba => buf,
        png::ColorType::Rgb => buf.chunks_exact(3).flat_map(|p| [p[0], p[1], p[2], 255]).collect(),
        png::ColorType::GrayscaleAlpha => buf.chunks_exact(2).flat_map(|p| [p[0], p[0], p[0], p[1]]).collect(),
        png::ColorType::Grayscale => buf.iter().flat_map(|&g| [g, g, g, 255]).collect(),
        png::ColorType::Indexed => unreachable!("EXPAND разворачивает палитру"),
    };
    Ok(IconData { rgba, width: info.width, height: info.height })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn embedded_icon_decodes() {
        let icon = load().expect("иконка должна читаться");
        assert!(icon.width > 0 && icon.height > 0);
        assert_eq!(icon.rgba.len(), (icon.width * icon.height * 4) as usize);
        assert!(icon.rgba.chunks_exact(4).any(|p| p[3] > 0), "иконка не должна быть пустой");
    }

    #[test]
    fn garbage_is_rejected_not_panicking() {
        assert!(decode(b"not a png").is_err());
    }
}
