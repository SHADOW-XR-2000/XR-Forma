//! Действия и горячие клавиши как в 3ds Max.
//!
//! Все команды описаны таблицей `HOTKEYS`; позже её можно загружать из файла
//! и редактировать в Customize → Hotkey Editor.

use eframe::egui::{Context, Event, Key, Modifiers};
use max_core::SubLevel;

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Action {
    ToolSelect,
    ToolMove,
    ToolRotate,
    ToolScale,
    MaximizeViewport,
    /// F3: Wireframe <-> Realistic.
    ToggleWireframe,
    /// F4: Edged Faces вкл/выкл.
    ToggleEdgedFaces,
    ToggleGrid,
    ZoomExtents,
    DeleteSelected,
    /// Backspace: Remove (рёбра / вершины Editable Poly).
    RemoveSelected,
    Undo,
    Redo,
    /// Уровень подобъектов Editable Poly (клавиши 1 / 2 / 3 / 4 / 5); повторное нажатие выходит на уровень объекта.
    SubObject(SubLevel),
    /// Convert To → Editable Poly.
    ConvertToPoly,
    Exit,
}

pub struct Hotkey {
    pub key: Key,
    pub mods: Modifiers,
    pub action: Action,
}

const NONE: Modifiers = Modifiers::NONE;
const ALT: Modifiers = Modifiers::ALT;
/// Ctrl на Windows/Linux (Cmd на macOS).
const CMD: Modifiers = Modifiers::COMMAND;

pub const HOTKEYS: &[Hotkey] = &[
    Hotkey { key: Key::Q, mods: NONE, action: Action::ToolSelect },
    Hotkey { key: Key::W, mods: NONE, action: Action::ToolMove },
    Hotkey { key: Key::E, mods: NONE, action: Action::ToolRotate },
    Hotkey { key: Key::R, mods: NONE, action: Action::ToolScale },
    Hotkey { key: Key::W, mods: ALT, action: Action::MaximizeViewport },
    Hotkey { key: Key::F3, mods: NONE, action: Action::ToggleWireframe },
    Hotkey { key: Key::F4, mods: NONE, action: Action::ToggleEdgedFaces },
    Hotkey { key: Key::G, mods: NONE, action: Action::ToggleGrid },
    Hotkey { key: Key::Z, mods: NONE, action: Action::ZoomExtents },
    Hotkey { key: Key::Backspace, mods: NONE, action: Action::RemoveSelected },
    Hotkey { key: Key::Delete, mods: NONE, action: Action::DeleteSelected },
    Hotkey { key: Key::Num1, mods: NONE, action: Action::SubObject(SubLevel::Vertex) },
    Hotkey { key: Key::Num2, mods: NONE, action: Action::SubObject(SubLevel::Edge) },
    Hotkey { key: Key::Num3, mods: NONE, action: Action::SubObject(SubLevel::Border) },
    Hotkey { key: Key::Num4, mods: NONE, action: Action::SubObject(SubLevel::Polygon) },
    Hotkey { key: Key::Num5, mods: NONE, action: Action::SubObject(SubLevel::Element) },
    Hotkey { key: Key::Z, mods: CMD, action: Action::Undo },
    Hotkey { key: Key::Y, mods: CMD, action: Action::Redo },
];

pub fn poll_hotkeys(ctx: &Context) -> Vec<Action> {
    ctx.input(|i| {
        let mut out = Vec::new();
        // Берём модификаторы из самого события клавиши, а не из `i.modifiers`:
        // тот показывает состояние на конец кадра, и при быстром нажатии
        // Ctrl+Z в одном кадре Ctrl уже «отпущен» (получился бы просто Z).
        for ev in &i.events {
            if let Event::Key { key, pressed: true, repeat: false, modifiers, .. } = ev {
                for h in HOTKEYS {
                    // Точное совпадение: Alt+W не вызывает W, Ctrl+Z — Z.
                    if h.key == *key && modifiers.matches_exact(h.mods) {
                        out.push(h.action);
                    }
                }
            }
        }
        out
    })
}
