//! Иконка самого .exe на Windows (видна в проводнике и на панели задач).
//!
//! Берётся `assets/icon.ico`, если он есть; иначе .ico собирается из
//! `assets/icon.png` (PNG внутри ICO поддерживает Windows Vista и новее).
//! Любая ошибка здесь не ломает сборку — просто exe останется без иконки.

use std::path::{Path, PathBuf};

fn main() {
    let assets = Path::new("../../assets");
    gen_icon_table(&assets.join("icons"));
    println!("cargo:rerun-if-changed=../../assets/icon.png");
    println!("cargo:rerun-if-changed=../../assets/icon.ico");
    println!("cargo:rerun-if-changed=build.rs");

    // Ресурсы Windows нужны только при сборке под Windows.
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() != Ok("windows") {
        return;
    }
    let ico = match prepare_ico(assets) {
        Ok(p) => p,
        Err(e) => {
            println!("cargo:warning=иконка exe пропущена: {e}");
            return;
        }
    };
    #[cfg(windows)]
    {
        let mut res = winresource::WindowsResource::new();
        res.set_icon(ico.to_str().expect("путь к иконке"));
        res.set("ProductName", "3D SHADOW XR");
        res.set("FileDescription", "3D SHADOW XR");
        if let Err(e) = res.compile() {
            println!("cargo:warning=не удалось вшить иконку в exe: {e}");
        }
    }
    #[cfg(not(windows))]
    let _ = ico;
}

fn prepare_ico(assets: &Path) -> Result<PathBuf, String> {
    let ico = assets.join("icon.ico");
    if ico.exists() {
        return Ok(ico);
    }
    let png = std::fs::read(assets.join("icon.png")).map_err(|e| format!("нет assets/icon.png: {e}"))?;
    let out = PathBuf::from(std::env::var("OUT_DIR").map_err(|e| e.to_string())?).join("icon.ico");
    std::fs::write(&out, png_to_ico(&png)?).map_err(|e| e.to_string())?;
    Ok(out)
}

/// ICO из одного PNG: заголовок (6 байт) + запись каталога (16 байт) + сам PNG.
fn png_to_ico(png: &[u8]) -> Result<Vec<u8>, String> {
    const SIGNATURE: &[u8] = b"\x89PNG\r\n\x1a\n";
    if png.len() < 24 || &png[..8] != SIGNATURE {
        return Err("assets/icon.png — не PNG".into());
    }
    let w = u32::from_be_bytes(png[16..20].try_into().unwrap());
    let h = u32::from_be_bytes(png[20..24].try_into().unwrap());
    if w == 0 || h == 0 || w > 256 || h > 256 {
        return Err(format!("размер иконки {w}×{h}: для .exe нужно не больше 256×256"));
    }
    // В ICO размер 256 записывается как 0.
    let dim = |v: u32| if v == 256 { 0u8 } else { v as u8 };
    let mut out = Vec::with_capacity(22 + png.len());
    out.extend_from_slice(&[0, 0, 1, 0, 1, 0]); // reserved, type = icon, count = 1
    out.extend_from_slice(&[dim(w), dim(h), 0, 0]); // ширина, высота, палитра, reserved
    out.extend_from_slice(&1u16.to_le_bytes()); // planes
    out.extend_from_slice(&32u16.to_le_bytes()); // bits per pixel
    out.extend_from_slice(&(png.len() as u32).to_le_bytes()); // размер данных
    out.extend_from_slice(&22u32.to_le_bytes()); // смещение данных
    out.extend_from_slice(png);
    Ok(out)
}

/// Собирает таблицу встроенных иконок интерфейса из `assets/icons/<тема>/<папка>/<Имя>_<размер>.png`.
/// Набор иконок заменяем: положите другие PNG с теми же именами — и пересоберите.
fn gen_icon_table(root: &Path) {
    println!("cargo:rerun-if-changed=../../assets/icons");
    let mut entries: Vec<(String, String, u32, PathBuf)> = Vec::new();
    for theme in ["dark", "light"] {
        walk(&root.join(theme), &root.join(theme), theme, &mut entries);
    }
    entries.sort();
    let mut out = String::from("pub static ICONS: &[(&str, &str, u32, &[u8])] = &[\n");
    for (theme, key, size, path) in &entries {
        let abs = std::fs::canonicalize(path).unwrap_or_else(|_| path.clone());
        out.push_str(&format!(
            "    ({theme:?}, {key:?}, {size}, include_bytes!({:?})),\n",
            abs.to_string_lossy()
        ));
    }
    out.push_str("];\n");
    let dest = PathBuf::from(std::env::var("OUT_DIR").expect("OUT_DIR")).join("icons_gen.rs");
    std::fs::write(dest, out).expect("запись icons_gen.rs");
}

fn walk(base: &Path, dir: &Path, theme: &str, out: &mut Vec<(String, String, u32, PathBuf)>) {
    let Ok(rd) = std::fs::read_dir(dir) else { return };
    for e in rd.flatten() {
        let p = e.path();
        if p.is_dir() {
            walk(base, &p, theme, out);
        } else if p.extension().is_some_and(|x| x == "png") {
            let stem = p.file_stem().and_then(|s| s.to_str()).unwrap_or("");
            let Some((name, size)) = stem.rsplit_once('_') else { continue };
            let Ok(size) = size.parse::<u32>() else { continue };
            let rel = p.parent().unwrap().strip_prefix(base).unwrap().join(name);
            let key = rel.to_string_lossy().replace('\\', "/");
            out.push((theme.to_string(), key, size, p.clone()));
        }
    }
}
