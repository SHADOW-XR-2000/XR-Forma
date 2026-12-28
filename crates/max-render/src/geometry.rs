//! Сборка вершин для рендера из сцены (CPU-сторона).

use crate::Vertex;
use glam::{Mat3, Vec3};
use max_core::Scene;

const WHITE: [f32; 4] = [1.0, 1.0, 1.0, 1.0];
const EDGE_DARK: [f32; 4] = [0.07, 0.07, 0.07, 1.0];
/// Угол автосглаживания нормалей, как «Auto Smooth» в Max.
const SMOOTH_ANGLE: f32 = 45.0;

/// Вершины всей сцены в мировых координатах.
#[derive(Default)]
pub struct FrameGeometry {
    /// Треугольники с цветом объекта и нормалями (режим Realistic).
    pub tris: Vec<Vertex>,
    /// Рёбра цветом объекта (Wireframe), выделенный — белый.
    pub lines_wire: Vec<Vertex>,
    /// Рёбра тёмные поверх граней (Edged Faces), выделенный — белый.
    pub lines_edged: Vec<Vertex>,
    /// Только рёбра выделенного объекта (подсветка в Realistic).
    pub lines_sel: Vec<Vertex>,
}

fn v(pos: Vec3, normal: Vec3, color: [f32; 4]) -> Vertex {
    Vertex { pos: pos.to_array(), normal: normal.to_array(), color }
}

pub fn build_frame_geometry(scene: &Scene) -> FrameGeometry {
    let mut g = FrameGeometry::default();
    for (i, o) in scene.objects.iter().enumerate() {
        let selected = scene.selected == Some(i);
        let m = o.transform.matrix();
        // Нормали преобразуются обратной транспонированной матрицей.
        let nm = Mat3::from_mat4(m).inverse().transpose();
        let col = [
            o.color[0] as f32 / 255.0,
            o.color[1] as f32 / 255.0,
            o.color[2] as f32 / 255.0,
            1.0,
        ];

        for rv in o.mesh.triangulate(SMOOTH_ANGLE) {
            let n = (nm * rv.normal).normalize_or_zero();
            g.tris.push(v(m.transform_point3(rv.pos), n, col));
        }

        let wire = if selected { WHITE } else { col };
        let edged = if selected { WHITE } else { EDGE_DARK };
        for e in &o.mesh.edges {
            let a = m.transform_point3(o.mesh.positions[e[0] as usize]);
            let b = m.transform_point3(o.mesh.positions[e[1] as usize]);
            g.lines_wire.push(v(a, Vec3::ZERO, wire));
            g.lines_wire.push(v(b, Vec3::ZERO, wire));
            g.lines_edged.push(v(a, Vec3::ZERO, edged));
            g.lines_edged.push(v(b, Vec3::ZERO, edged));
            if selected {
                g.lines_sel.push(v(a, Vec3::ZERO, WHITE));
                g.lines_sel.push(v(b, Vec3::ZERO, WHITE));
            }
        }
    }
    g
}

#[cfg(test)]
mod tests {
    use super::*;
    use max_core::Primitive;

    #[test]
    fn box_geometry_counts() {
        let mut s = Scene::default();
        s.add(Primitive::default_box(), Vec3::new(5.0, 0.0, 0.0));
        let g = build_frame_geometry(&s);
        assert_eq!(g.tris.len(), 36);
        assert_eq!(g.lines_wire.len(), 24);
        assert_eq!(g.lines_sel.len(), 24, "объект выделен после add");
        s.selected = None;
        assert!(build_frame_geometry(&s).lines_sel.is_empty());
    }

    #[test]
    fn world_transform_applied() {
        let mut s = Scene::default();
        s.add(Primitive::default_box(), Vec3::new(100.0, 0.0, 0.0));
        let g = build_frame_geometry(&s);
        assert!(g.tris.iter().all(|t| t.pos[0] >= 90.0 && t.pos[0] <= 110.0));
    }
}
