//! Рендер сцены в PNG без окна: проверка, что wgpu-рендер работает.
//!
//! Запуск:  cargo run -p max-render --example headless --release -- out_dir
//! Бэкенд можно выбрать переменной окружения: WGPU_BACKEND=gl|vulkan|dx12

use glam::{Mat4, Vec3};
use max_core::{Primitive, Scene};
use max_render::{build_frame_geometry, GridPlane, Renderer, ShadeMode, ViewParams};

fn main() {
    let out_dir = std::env::args().nth(1).unwrap_or_else(|| ".".into());
    let instance = wgpu::Instance::new(&wgpu::InstanceDescriptor {
        backends: wgpu::Backends::from_env().unwrap_or(wgpu::Backends::all()),
        ..Default::default()
    });
    let adapter = pollster::block_on(instance.request_adapter(&wgpu::RequestAdapterOptions {
        power_preference: wgpu::PowerPreference::default(),
        force_fallback_adapter: false,
        compatible_surface: None,
    }))
    .expect("нет подходящего GPU/драйвера");
    println!("адаптер: {:?}", adapter.get_info());
    let (device, queue) = pollster::block_on(adapter.request_device(
        &wgpu::DeviceDescriptor {
            label: None,
            required_features: wgpu::Features::empty(),
            required_limits: wgpu::Limits::downlevel_defaults(),
            memory_hints: Default::default(),
        },
        None,
    ))
    .expect("не удалось создать устройство");

    let mut scene = Scene::default();
    scene.add(Primitive::default_box(), Vec3::new(-25.0, 0.0, 0.0));
    scene.add(Primitive::default_sphere(), Vec3::new(25.0, 0.0, 0.0));
    scene.add(Primitive::default_cylinder(), Vec3::new(0.0, 35.0, 0.0));
    scene.selected = Some(1);

    let mut r = Renderer::new(device, queue);
    r.upload_geometry(&build_frame_geometry(&scene));

    let (w, h) = (800u32, 560u32);
    let target = Vec3::new(0.0, 10.0, 10.0);
    let dir = Vec3::new(0.6, -0.8, 0.5).normalize();
    let eye = target + dir * 150.0;
    let vp = Mat4::perspective_rh(45f32.to_radians(), w as f32 / h as f32, 0.5, 20000.0)
        * Mat4::look_at_rh(eye, target, Vec3::Z);

    for (name, mode) in [
        ("wire", ShadeMode::Wireframe),
        ("shaded", ShadeMode::Shaded),
        ("edged", ShadeMode::EdgedFaces),
    ] {
        r.render_view(0, (w, h), &ViewParams {
            view_proj: vp,
            light_dir: (dir + Vec3::new(-0.3, 0.2, 0.6)).normalize(),
            clear: [98.0 / 255.0; 3],
            mode,
            grid: Some(GridPlane::XY),
        });
        let (pw, ph, px) = r.read_pixels(0).expect("readback");
        let path = format!("{out_dir}/{name}.png");
        let file = std::fs::File::create(&path).unwrap();
        let mut enc = png::Encoder::new(std::io::BufWriter::new(file), pw, ph);
        enc.set_color(png::ColorType::Rgba);
        enc.set_depth(png::BitDepth::Eight);
        enc.write_header().unwrap().write_image_data(&px).unwrap();
        println!("записано {path}");
    }
}
