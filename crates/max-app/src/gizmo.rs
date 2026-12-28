//! Гизмо Move / Rotate / Scale: математика и попадание курсором.
//!
//! Модуль не зависит от egui — только glam, поэтому всё покрыто обычными тестами.
//! Идея: перетаскивание считаем по лучу из камеры через курсор. Для оси ищем
//! ближайшую к лучу точку на оси, для плоскости — пересечение луча с плоскостью.
//! Так одинаково работает и в перспективе, и в ортографических видах.

use glam::{Mat4, Quat, Vec2, Vec3, Vec4};
use max_core::Transform;

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Mode {
    Move,
    Rotate,
    Scale,
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Handle {
    X,
    Y,
    Z,
    /// Плоскости: XY, YZ, ZX.
    XY,
    YZ,
    ZX,
    /// Центр (равномерный Scale).
    Center,
    /// Свободное перемещение по плоскости вида (перетаскивание за сам объект).
    Free,
}

impl Handle {
    pub fn axis(self) -> Option<usize> {
        match self {
            Handle::X => Some(0),
            Handle::Y => Some(1),
            Handle::Z => Some(2),
            _ => None,
        }
    }
    /// Индексы двух осей плоскости и индекс нормали.
    pub fn plane(self) -> Option<(usize, usize, usize)> {
        match self {
            Handle::XY => Some((0, 1, 2)),
            Handle::YZ => Some((1, 2, 0)),
            Handle::ZX => Some((2, 0, 1)),
            _ => None,
        }
    }
}

#[derive(Clone, Copy, Debug)]
pub struct Ray {
    pub origin: Vec3,
    pub dir: Vec3,
}

/// Соответствие «мир → экран» для одного вьюпорта.
#[derive(Clone, Copy, Debug)]
pub struct ScreenMap {
    pub view_proj: Mat4,
    /// Левый верхний угол вьюпорта и его размер в экранных единицах.
    pub min: Vec2,
    pub size: Vec2,
}

impl ScreenMap {
    pub fn project(&self, p: Vec3) -> Option<Vec2> {
        let c = self.view_proj * Vec4::new(p.x, p.y, p.z, 1.0);
        if c.w <= 1e-4 {
            return None;
        }
        let n = c.truncate() / c.w;
        Some(Vec2::new(
            self.min.x + (n.x + 1.0) * 0.5 * self.size.x,
            self.min.y + (1.0 - n.y) * 0.5 * self.size.y,
        ))
    }

    /// Луч из камеры через точку экрана.
    pub fn ray(&self, screen: Vec2) -> Ray {
        let ndc_x = (screen.x - self.min.x) / self.size.x * 2.0 - 1.0;
        let ndc_y = 1.0 - (screen.y - self.min.y) / self.size.y * 2.0;
        let inv = self.view_proj.inverse();
        let near = inv.project_point3(Vec3::new(ndc_x, ndc_y, 0.0));
        let far = inv.project_point3(Vec3::new(ndc_x, ndc_y, 1.0));
        Ray { origin: near, dir: (far - near).normalize_or_zero() }
    }
}

/// Параметр `t` ближайшей к лучу точки прямой `p + axis * t`.
/// `None`, если луч почти параллелен оси (смотрим вдоль неё).
pub fn closest_axis_param(ray: &Ray, p: Vec3, axis: Vec3) -> Option<f32> {
    let w0 = p - ray.origin;
    let b = axis.dot(ray.dir);
    let d = axis.dot(w0);
    let e = ray.dir.dot(w0);
    let denom = 1.0 - b * b; // axis и dir — единичные
    if denom.abs() < 1e-4 {
        return None;
    }
    Some((b * e - d) / denom)
}

pub fn ray_plane(ray: &Ray, p: Vec3, n: Vec3) -> Option<Vec3> {
    let denom = n.dot(ray.dir);
    if denom.abs() < 1e-5 {
        return None;
    }
    let t = n.dot(p - ray.origin) / denom;
    (t > 0.0).then(|| ray.origin + ray.dir * t)
}

// ---------------------------------------------------------------- форма гизмо

/// Двумерная форма ручки на экране — для попадания курсором и отрисовки.
#[derive(Clone, Debug)]
pub enum Shape2D {
    Seg(Vec2, Vec2),
    Quad([Vec2; 4]),
    Poly(Vec<Vec2>),
    Dot(Vec2, f32),
}

fn dist_to_segment(p: Vec2, a: Vec2, b: Vec2) -> f32 {
    let ab = b - a;
    let len2 = ab.length_squared();
    if len2 < 1e-6 {
        return p.distance(a);
    }
    let t = ((p - a).dot(ab) / len2).clamp(0.0, 1.0);
    p.distance(a + ab * t)
}

fn inside_quad(p: Vec2, q: &[Vec2; 4]) -> bool {
    let mut sign = 0.0f32;
    for i in 0..4 {
        let (a, b) = (q[i], q[(i + 1) % 4]);
        let c = (b - a).perp_dot(p - a);
        if c.abs() < 1e-6 {
            continue;
        }
        if sign == 0.0 {
            sign = c.signum();
        } else if c.signum() != sign {
            return false;
        }
    }
    true
}

impl Shape2D {
    /// Расстояние от точки до формы в пикселях (0 внутри четырёхугольника).
    pub fn distance(&self, p: Vec2) -> f32 {
        match self {
            Shape2D::Seg(a, b) => dist_to_segment(p, *a, *b),
            Shape2D::Quad(q) => {
                if inside_quad(p, q) {
                    0.0
                } else {
                    (0..4).map(|i| dist_to_segment(p, q[i], q[(i + 1) % 4])).fold(f32::MAX, f32::min)
                }
            }
            Shape2D::Poly(pts) => pts
                .windows(2)
                .map(|w| dist_to_segment(p, w[0], w[1]))
                .fold(f32::MAX, f32::min),
            Shape2D::Dot(c, r) => (p.distance(*c) - r).max(0.0),
        }
    }
}

/// Геометрия гизмо в мире: начало, оси и длина.
#[derive(Clone, Copy, Debug)]
pub struct GizmoFrame {
    pub origin: Vec3,
    pub axes: [Vec3; 3],
    /// Длина оси в мировых единицах.
    pub len: f32,
}

impl GizmoFrame {
    /// Для Move и Rotate оси мировые, для Scale — локальные оси объекта.
    pub fn new(mode: Mode, t: &Transform, len: f32) -> Self {
        let axes = match mode {
            Mode::Scale => [t.rotation * Vec3::X, t.rotation * Vec3::Y, t.rotation * Vec3::Z],
            _ => [Vec3::X, Vec3::Y, Vec3::Z],
        };
        GizmoFrame { origin: t.position, axes, len }
    }

    /// Мировые точки кольца Rotate для оси `i`.
    pub fn ring_points(&self, i: usize, segments: usize) -> Vec<Vec3> {
        let (u, v) = basis(self.axes[i]);
        let r = self.len * 0.9;
        (0..=segments)
            .map(|k| {
                let a = std::f32::consts::TAU * k as f32 / segments as f32;
                self.origin + (u * a.cos() + v * a.sin()) * r
            })
            .collect()
    }

    /// Четыре угла квадратика-ручки плоскости (в мире).
    pub fn plane_corners(&self, h: Handle) -> Option<[Vec3; 4]> {
        let (i, j, _) = h.plane()?;
        let (a, b) = (self.axes[i] * self.len, self.axes[j] * self.len);
        let (s0, s1) = (0.25, 0.5);
        Some([
            self.origin + a * s0 + b * s0,
            self.origin + a * s1 + b * s0,
            self.origin + a * s1 + b * s1,
            self.origin + a * s0 + b * s1,
        ])
    }

    /// Все ручки режима с экранными формами. Вырожденные (смотрим вдоль оси) пропускаются.
    pub fn shapes(&self, mode: Mode, map: &ScreenMap) -> Vec<(Handle, Shape2D)> {
        let mut out = Vec::new();
        let Some(o) = map.project(self.origin) else { return out };
        match mode {
            Mode::Move | Mode::Scale => {
                for (i, h) in [Handle::X, Handle::Y, Handle::Z].into_iter().enumerate() {
                    if let Some(tip) = map.project(self.origin + self.axes[i] * self.len) {
                        if tip.distance(o) >= 10.0 {
                            out.push((h, Shape2D::Seg(o, tip)));
                        }
                    }
                }
                for h in [Handle::XY, Handle::YZ, Handle::ZX] {
                    let corners = self.plane_corners(h).unwrap().map(|c| map.project(c));
                    if let [Some(a), Some(b), Some(c), Some(d)] = corners {
                        let area = (b - a).perp_dot(d - a).abs();
                        if area >= 40.0 {
                            out.push((h, Shape2D::Quad([a, b, c, d])));
                        }
                    }
                }
                if mode == Mode::Scale {
                    out.push((Handle::Center, Shape2D::Dot(o, 8.0)));
                }
            }
            Mode::Rotate => {
                for (i, h) in [Handle::X, Handle::Y, Handle::Z].into_iter().enumerate() {
                    let pts: Vec<Vec2> =
                        self.ring_points(i, 64).into_iter().filter_map(|p| map.project(p)).collect();
                    if pts.len() > 8 {
                        out.push((h, Shape2D::Poly(pts)));
                    }
                }
            }
        }
        out
    }
}

/// Ручка под курсором (если есть). Плоскости приоритетнее осей.
pub fn hit_test(shapes: &[(Handle, Shape2D)], p: Vec2) -> Option<Handle> {
    const TOL: f32 = 7.0;
    for (h, s) in shapes {
        if matches!(s, Shape2D::Quad(_)) && s.distance(p) == 0.0 {
            return Some(*h);
        }
    }
    shapes
        .iter()
        .filter(|(h, _)| !matches!(h, Handle::XY | Handle::YZ | Handle::ZX))
        .map(|(h, s)| (*h, s.distance(p)))
        .filter(|(_, d)| *d <= TOL)
        .min_by(|a, b| a.1.total_cmp(&b.1))
        .map(|(h, _)| h)
}

/// Два перпендикулярных вектора к `axis`.
pub fn basis(axis: Vec3) -> (Vec3, Vec3) {
    let u = axis.any_orthonormal_vector();
    (u, axis.cross(u))
}

// ------------------------------------------------------------- перетаскивание

#[derive(Clone, Copy, Debug)]
enum Grab {
    Param(f32),
    Point(Vec3),
    Angle,
    Screen(Vec2),
}

/// Состояние перетаскивания: запоминаем начальное состояние и считаем
/// результат от него (не накапливая ошибку по кадрам).
#[derive(Clone, Debug)]
pub struct DragState {
    pub obj: usize,
    pub mode: Mode,
    pub handle: Handle,
    pub start: Transform,
    frame: GizmoFrame,
    free_normal: Vec3,
    grab: Grab,
    last_angle: f32,
    accum_angle: f32,
}

fn wrap_pi(a: f32) -> f32 {
    let mut a = a % std::f32::consts::TAU;
    if a > std::f32::consts::PI {
        a -= std::f32::consts::TAU;
    } else if a < -std::f32::consts::PI {
        a += std::f32::consts::TAU;
    }
    a
}

impl DragState {
    /// Начать перетаскивание. `None`, если ручка недоступна под этим углом
    /// (например, ось направлена прямо в камеру).
    pub fn begin(
        obj: usize,
        mode: Mode,
        handle: Handle,
        start: Transform,
        frame: GizmoFrame,
        free_normal: Vec3,
        ray: &Ray,
        pointer: Vec2,
    ) -> Option<Self> {
        let p = frame.origin;
        let (grab, angle) = match (mode, handle) {
            (_, Handle::Free) => (Grab::Point(ray_plane(ray, p, free_normal)?), 0.0),
            (Mode::Rotate, h) => {
                let i = h.axis()?;
                let hit = ray_plane(ray, p, frame.axes[i])?;
                let a = angle_in_plane(frame.axes[i], hit - p);
                (Grab::Angle, a)
            }
            (_, Handle::Center) => (Grab::Screen(pointer), 0.0),
            (_, h) if h.axis().is_some() => {
                let i = h.axis()?;
                (Grab::Param(closest_axis_param(ray, p, frame.axes[i])?), 0.0)
            }
            (_, h) => {
                let (_, _, k) = h.plane()?;
                (Grab::Point(ray_plane(ray, p, frame.axes[k])?), 0.0)
            }
        };
        Some(DragState {
            obj,
            mode,
            handle,
            start,
            frame,
            free_normal,
            grab,
            last_angle: angle,
            accum_angle: 0.0,
        })
    }

    /// Новый Transform для текущего положения курсора.
    pub fn update(&mut self, ray: &Ray, pointer: Vec2) -> Option<Transform> {
        let p = self.frame.origin;
        let mut t = self.start;
        match (self.mode, self.handle, self.grab) {
            (Mode::Move, Handle::Free, Grab::Point(g)) => {
                let hit = ray_plane(ray, p, self.free_normal)?;
                t.position = self.start.position + (hit - g);
            }
            (Mode::Move, h, Grab::Param(t0)) => {
                let i = h.axis()?;
                let now = closest_axis_param(ray, p, self.frame.axes[i])?;
                t.position = self.start.position + self.frame.axes[i] * (now - t0);
            }
            (Mode::Move, h, Grab::Point(g)) => {
                let (_, _, k) = h.plane()?;
                let hit = ray_plane(ray, p, self.frame.axes[k])?;
                t.position = self.start.position + (hit - g);
            }
            (Mode::Rotate, h, Grab::Angle) => {
                let i = h.axis()?;
                let axis = self.frame.axes[i];
                let hit = ray_plane(ray, p, axis)?;
                let a = angle_in_plane(axis, hit - p);
                self.accum_angle += wrap_pi(a - self.last_angle);
                self.last_angle = a;
                t.rotation = (Quat::from_axis_angle(axis, self.accum_angle) * self.start.rotation)
                    .normalize();
            }
            (Mode::Scale, Handle::Center, Grab::Screen(p0)) => {
                let d = pointer - p0;
                let f = ((d.x - d.y) * 0.01).exp();
                t.scale = self.start.scale * f;
            }
            (Mode::Scale, h, Grab::Param(t0)) => {
                let i = h.axis()?;
                let now = closest_axis_param(ray, p, self.frame.axes[i])?;
                let f = (1.0 + (now - t0) / self.frame.len).max(0.01);
                t.scale[i] = self.start.scale[i] * f;
            }
            (Mode::Scale, h, Grab::Point(g)) => {
                let (i, j, k) = h.plane()?;
                let hit = ray_plane(ray, p, self.frame.axes[k])?;
                let dir = (self.frame.axes[i] + self.frame.axes[j]).normalize();
                let f = (1.0 + (hit - g).dot(dir) / self.frame.len).max(0.01);
                t.scale[i] = self.start.scale[i] * f;
                t.scale[j] = self.start.scale[j] * f;
            }
            _ => return None,
        }
        Some(t)
    }

    /// Накопленный угол поворота (для подсказки в статусной строке).
    pub fn angle(&self) -> f32 {
        self.accum_angle
    }
}

fn angle_in_plane(axis: Vec3, v: Vec3) -> f32 {
    let (u, w) = basis(axis);
    v.dot(w).atan2(v.dot(u))
}

#[cfg(test)]
mod tests {
    use super::*;
    use glam::Mat4;

    /// Ортографическая камера сверху: экран 800×600, 1 мировая единица = 4 пикселя.
    fn top_map() -> ScreenMap {
        let view = Mat4::look_at_rh(Vec3::new(0.0, 0.0, 100.0), Vec3::ZERO, Vec3::Y);
        let proj = Mat4::orthographic_rh(-100.0, 100.0, -75.0, 75.0, 0.1, 500.0);
        ScreenMap { view_proj: proj * view, min: Vec2::ZERO, size: Vec2::new(800.0, 600.0) }
    }

    /// Перспективная камера, смотрит на начало координат под углом.
    fn persp_map() -> ScreenMap {
        let view = Mat4::look_at_rh(Vec3::new(60.0, -80.0, 50.0), Vec3::ZERO, Vec3::Z);
        let proj = Mat4::perspective_rh(45f32.to_radians(), 800.0 / 600.0, 0.5, 5000.0);
        ScreenMap { view_proj: proj * view, min: Vec2::ZERO, size: Vec2::new(800.0, 600.0) }
    }

    #[test]
    fn project_and_ray_roundtrip() {
        for map in [top_map(), persp_map()] {
            let p = Vec3::new(12.0, -7.0, 3.0);
            let s = map.project(p).unwrap();
            let ray = map.ray(s);
            // Точка p должна лежать на луче.
            let to_p = p - ray.origin;
            let off = to_p - ray.dir * to_p.dot(ray.dir);
            assert!(off.length() < 1e-2, "луч промахнулся на {}", off.length());
        }
    }

    #[test]
    fn closest_param_on_axis() {
        let map = top_map();
        // Курсор над точкой x = 20 на оси X, проходящей через начало координат.
        let s = map.project(Vec3::new(20.0, 0.0, 0.0)).unwrap();
        let t = closest_axis_param(&map.ray(s), Vec3::ZERO, Vec3::X).unwrap();
        assert!((t - 20.0).abs() < 1e-2);
        // Смотрим вдоль оси Z сверху: ось вырождена.
        assert!(closest_axis_param(&map.ray(s), Vec3::ZERO, Vec3::Z).is_none());
    }

    #[test]
    fn move_along_axis_ignores_perpendicular_motion() {
        let map = persp_map();
        let start = Transform::from_position(Vec3::new(5.0, 5.0, 0.0));
        let frame = GizmoFrame::new(Mode::Move, &start, 30.0);
        let grab_pt = start.position + Vec3::X * 10.0;
        let s0 = map.project(grab_pt).unwrap();
        let mut d = DragState::begin(0, Mode::Move, Handle::X, start, frame, Vec3::Z, &map.ray(s0), s0).unwrap();
        // Курсор над точкой, сдвинутой на +15 по X и на +9 по Y: ось X ограничивает движение.
        let target = grab_pt + Vec3::new(15.0, 0.0, 0.0);
        let s1 = map.project(target).unwrap();
        let t = d.update(&map.ray(s1), s1).unwrap();
        assert!((t.position - Vec3::new(20.0, 5.0, 0.0)).length() < 0.05, "{:?}", t.position);
    }

    #[test]
    fn move_in_plane_follows_cursor() {
        let map = top_map();
        let start = Transform::from_position(Vec3::ZERO);
        let frame = GizmoFrame::new(Mode::Move, &start, 30.0);
        let s0 = map.project(Vec3::new(8.0, 8.0, 0.0)).unwrap();
        let mut d = DragState::begin(0, Mode::Move, Handle::XY, start, frame, Vec3::Z, &map.ray(s0), s0).unwrap();
        let s1 = map.project(Vec3::new(18.0, -2.0, 0.0)).unwrap();
        let t = d.update(&map.ray(s1), s1).unwrap();
        assert!((t.position - Vec3::new(10.0, -10.0, 0.0)).length() < 1e-2);
    }

    #[test]
    fn rotate_around_z_by_90_degrees() {
        let map = top_map();
        let start = Transform::IDENTITY;
        let frame = GizmoFrame::new(Mode::Rotate, &start, 30.0);
        let s0 = map.project(Vec3::new(20.0, 0.0, 0.0)).unwrap();
        let mut d = DragState::begin(0, Mode::Rotate, Handle::Z, start, frame, Vec3::Z, &map.ray(s0), s0).unwrap();
        // Двигаем курсор по дуге через 45° к 90°: накопление угла идёт по шагам.
        for deg in [45.0f32, 90.0] {
            let a = deg.to_radians();
            let s = map.project(Vec3::new(20.0 * a.cos(), 20.0 * a.sin(), 0.0)).unwrap();
            d.update(&map.ray(s), s);
        }
        let s_end = map.project(Vec3::new(0.0, 20.0, 0.0)).unwrap();
        let t = d.update(&map.ray(s_end), s_end).unwrap();
        let rotated = t.rotation * Vec3::X;
        assert!((rotated - Vec3::Y).length() < 1e-3, "{rotated:?}");
    }

    #[test]
    fn rotate_accumulates_past_180_degrees() {
        let map = top_map();
        let start = Transform::IDENTITY;
        let frame = GizmoFrame::new(Mode::Rotate, &start, 30.0);
        let s0 = map.project(Vec3::new(20.0, 0.0, 0.0)).unwrap();
        let mut d = DragState::begin(0, Mode::Rotate, Handle::Z, start, frame, Vec3::Z, &map.ray(s0), s0).unwrap();
        let mut last = None;
        for deg in (30..=270).step_by(30) {
            let a = (deg as f32).to_radians();
            let s = map.project(Vec3::new(20.0 * a.cos(), 20.0 * a.sin(), 0.0)).unwrap();
            last = d.update(&map.ray(s), s);
        }
        assert!((d.angle() - 270f32.to_radians()).abs() < 1e-2, "угол {}", d.angle());
        // 270° вокруг Z: X -> -Y
        let v = last.unwrap().rotation * Vec3::X;
        assert!((v - (-Vec3::Y)).length() < 1e-3);
    }

    #[test]
    fn scale_along_axis_doubles() {
        let map = top_map();
        let start = Transform::IDENTITY;
        let frame = GizmoFrame::new(Mode::Scale, &start, 20.0);
        let s0 = map.project(Vec3::new(10.0, 0.0, 0.0)).unwrap();
        let mut d = DragState::begin(0, Mode::Scale, Handle::X, start, frame, Vec3::Z, &map.ray(s0), s0).unwrap();
        // Сдвиг на длину гизмо (20) => множитель 2.
        let s1 = map.project(Vec3::new(30.0, 0.0, 0.0)).unwrap();
        let t = d.update(&map.ray(s1), s1).unwrap();
        assert!((t.scale - Vec3::new(2.0, 1.0, 1.0)).length() < 1e-3, "{:?}", t.scale);
    }

    #[test]
    fn scale_never_flips_or_collapses() {
        let map = top_map();
        let start = Transform::IDENTITY;
        let frame = GizmoFrame::new(Mode::Scale, &start, 20.0);
        let s0 = map.project(Vec3::new(10.0, 0.0, 0.0)).unwrap();
        let mut d = DragState::begin(0, Mode::Scale, Handle::X, start, frame, Vec3::Z, &map.ray(s0), s0).unwrap();
        let s1 = map.project(Vec3::new(-50.0, 0.0, 0.0)).unwrap();
        let t = d.update(&map.ray(s1), s1).unwrap();
        assert!(t.scale.x >= 0.01);
    }

    #[test]
    fn hit_test_prefers_plane_then_nearest_axis() {
        let map = top_map();
        let start = Transform::IDENTITY;
        let frame = GizmoFrame::new(Mode::Move, &start, 30.0);
        let shapes = frame.shapes(Mode::Move, &map);
        // Сверху ось Z вырождена и пропущена.
        assert!(shapes.iter().all(|(h, _)| *h != Handle::Z));
        // Внутри квадрата XY (0.25..0.5 длины).
        let inside = map.project(Vec3::new(10.0, 10.0, 0.0)).unwrap();
        assert_eq!(hit_test(&shapes, inside), Some(Handle::XY));
        // На конце оси X.
        let on_x = map.project(Vec3::new(25.0, 0.5, 0.0)).unwrap();
        assert_eq!(hit_test(&shapes, on_x), Some(Handle::X));
        // Далеко от всего.
        let far = map.project(Vec3::new(-40.0, 40.0, 0.0)).unwrap();
        assert_eq!(hit_test(&shapes, far), None);
    }

    #[test]
    fn rotate_rings_hit_test() {
        let map = persp_map();
        let start = Transform::IDENTITY;
        let frame = GizmoFrame::new(Mode::Rotate, &start, 30.0);
        let shapes = frame.shapes(Mode::Rotate, &map);
        assert_eq!(shapes.len(), 3);
        let on_ring_z = map.project(frame.ring_points(2, 64)[10]).unwrap();
        assert!(hit_test(&shapes, on_ring_z).is_some());
    }
}
