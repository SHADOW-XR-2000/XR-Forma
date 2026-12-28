//! Рендер вьюпортов на wgpu.
//!
//! Каждый вьюпорт рисуется в собственную текстуру (4x MSAA + depth), которую
//! UI потом показывает как обычную картинку. Крейт не зависит от окна/egui,
//! поэтому его можно запускать «без экрана» (см. examples/headless.rs).
//!
//! Режимы как в 3ds Max: Wireframe, Realistic (Shaded), Realistic + Edged Faces.

mod geometry;

pub use geometry::{build_frame_geometry, FrameGeometry};

use bytemuck::{Pod, Zeroable};
use glam::{Mat4, Vec3};

pub const MSAA: u32 = 4;
/// egui требует для «родных» текстур именно sRGB-формат: запись в него сама
/// кодирует линейный цвет в sRGB, а egui при показе декодирует обратно.
const COLOR_FORMAT: wgpu::TextureFormat = wgpu::TextureFormat::Rgba8UnormSrgb;
const DEPTH_FORMAT: wgpu::TextureFormat = wgpu::TextureFormat::Depth32Float;

#[repr(C)]
#[derive(Clone, Copy, Debug, Pod, Zeroable)]
pub struct Vertex {
    pub pos: [f32; 3],
    pub normal: [f32; 3],
    pub color: [f32; 4],
}

#[repr(C)]
#[derive(Clone, Copy, Pod, Zeroable)]
struct Uniforms {
    view_proj: [[f32; 4]; 4],
    /// Направление «к свету» (xyz) в мировых координатах.
    light: [f32; 4],
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum ShadeMode {
    Wireframe,
    Shaded,
    EdgedFaces,
}

/// Плоскость сетки вьюпорта.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum GridPlane {
    XY,
    XZ,
    YZ,
}

impl GridPlane {
    fn index(self) -> usize {
        self as usize
    }
}

#[derive(Clone, Copy, Debug)]
pub struct ViewParams {
    pub view_proj: Mat4,
    /// Направление к источнику света в мировых координатах.
    pub light_dir: Vec3,
    /// Цвет фона (sRGB, 0..1).
    pub clear: [f32; 3],
    pub mode: ShadeMode,
    pub grid: Option<GridPlane>,
}

const SHADER: &str = r#"
struct U { view_proj: mat4x4<f32>, light: vec4<f32> };
@group(0) @binding(0) var<uniform> u: U;

struct VIn {
    @location(0) pos: vec3<f32>,
    @location(1) normal: vec3<f32>,
    @location(2) color: vec4<f32>,
};
struct VOut {
    @builtin(position) clip: vec4<f32>,
    @location(0) normal: vec3<f32>,
    @location(1) color: vec4<f32>,
};

@vertex
fn vs(v: VIn) -> VOut {
    var o: VOut;
    o.clip = u.view_proj * vec4<f32>(v.pos, 1.0);
    o.normal = v.normal;
    o.color = v.color;
    return o;
}

// Цвета в вершинах заданы в sRGB (как их выбирает художник), считаем в линейном.
fn srgb_to_linear(c: vec3<f32>) -> vec3<f32> {
    let lo = c / 12.92;
    let hi = pow((c + vec3<f32>(0.055)) / 1.055, vec3<f32>(2.4));
    return select(hi, lo, c <= vec3<f32>(0.04045));
}

@fragment
fn fs_lit(i: VOut) -> @location(0) vec4<f32> {
    let n = normalize(i.normal);
    let d = abs(dot(n, normalize(u.light.xyz)));
    let k = 0.22 + 0.78 * d;
    return vec4<f32>(srgb_to_linear(i.color.rgb) * k, 1.0);
}

@fragment
fn fs_flat(i: VOut) -> @location(0) vec4<f32> {
    return vec4<f32>(srgb_to_linear(i.color.rgb), 1.0);
}
"#;

/// Вершинный буфер, который растёт по необходимости.
#[derive(Default)]
struct GpuBuf {
    buf: Option<wgpu::Buffer>,
    capacity: u64,
    count: u32,
}

impl GpuBuf {
    fn upload(&mut self, device: &wgpu::Device, queue: &wgpu::Queue, data: &[Vertex]) {
        self.count = data.len() as u32;
        if data.is_empty() {
            return;
        }
        let bytes: &[u8] = bytemuck::cast_slice(data);
        let need = bytes.len() as u64;
        if self.buf.is_none() || self.capacity < need {
            let cap = (need * 2).max(4096);
            self.buf = Some(device.create_buffer(&wgpu::BufferDescriptor {
                label: Some("vertices"),
                size: cap,
                usage: wgpu::BufferUsages::VERTEX | wgpu::BufferUsages::COPY_DST,
                mapped_at_creation: false,
            }));
            self.capacity = cap;
        }
        queue.write_buffer(self.buf.as_ref().unwrap(), 0, bytes);
    }

    fn draw<'a>(&'a self, pass: &mut wgpu::RenderPass<'a>) {
        if let (Some(buf), true) = (&self.buf, self.count > 0) {
            pass.set_vertex_buffer(0, buf.slice(..self.count as u64 * std::mem::size_of::<Vertex>() as u64));
            pass.draw(0..self.count, 0..1);
        }
    }
}

struct ViewTarget {
    size: (u32, u32),
    generation: u64,
    msaa_view: wgpu::TextureView,
    resolve_tex: wgpu::Texture,
    resolve_view: wgpu::TextureView,
    depth_view: wgpu::TextureView,
    uniform_buf: wgpu::Buffer,
    bind_group: wgpu::BindGroup,
}

pub struct Renderer {
    device: wgpu::Device,
    queue: wgpu::Queue,
    bgl: wgpu::BindGroupLayout,
    tri_pipe: wgpu::RenderPipeline,
    line_pipe: wgpu::RenderPipeline,
    grid_pipe: wgpu::RenderPipeline,
    targets: Vec<Option<ViewTarget>>,
    next_generation: u64,
    tris: GpuBuf,
    lines_wire: GpuBuf,
    lines_edged: GpuBuf,
    lines_sel: GpuBuf,
    grids: [GpuBuf; 3],
}

impl Renderer {
    pub fn new(device: wgpu::Device, queue: wgpu::Queue) -> Self {
        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("max-shader"),
            source: wgpu::ShaderSource::Wgsl(SHADER.into()),
        });
        let bgl = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: Some("max-bgl"),
            entries: &[wgpu::BindGroupLayoutEntry {
                binding: 0,
                visibility: wgpu::ShaderStages::VERTEX | wgpu::ShaderStages::FRAGMENT,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Uniform,
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            }],
        });
        let layout = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
            label: Some("max-layout"),
            bind_group_layouts: &[&bgl],
            push_constant_ranges: &[],
        });

        // Грани чуть отодвигаем назад по глубине, чтобы рёбра поверх них не мерцали.
        let face_bias = wgpu::DepthBiasState { constant: 2, slope_scale: 2.0, clamp: 0.0 };
        let no_bias = wgpu::DepthBiasState::default();
        let tri_pipe = make_pipeline(
            &device, &layout, &shader, "fs_lit",
            wgpu::PrimitiveTopology::TriangleList, true, wgpu::CompareFunction::Less, face_bias,
        );
        let line_pipe = make_pipeline(
            &device, &layout, &shader, "fs_flat",
            wgpu::PrimitiveTopology::LineList, true, wgpu::CompareFunction::LessEqual, no_bias,
        );
        // Сетка не пишет глубину: объекты, нарисованные после неё, всегда закрывают её.
        let grid_pipe = make_pipeline(
            &device, &layout, &shader, "fs_flat",
            wgpu::PrimitiveTopology::LineList, false, wgpu::CompareFunction::LessEqual, no_bias,
        );

        let mut grids: [GpuBuf; 3] = Default::default();
        for plane in [GridPlane::XY, GridPlane::XZ, GridPlane::YZ] {
            grids[plane.index()].upload(&device, &queue, &grid_vertices(plane));
        }

        Renderer {
            device,
            queue,
            bgl,
            tri_pipe,
            line_pipe,
            grid_pipe,
            targets: Vec::new(),
            next_generation: 1,
            tris: GpuBuf::default(),
            lines_wire: GpuBuf::default(),
            lines_edged: GpuBuf::default(),
            lines_sel: GpuBuf::default(),
            grids,
        }
    }

    /// Загрузить геометрию кадра (один раз на кадр, общая для всех вьюпортов).
    pub fn upload_geometry(&mut self, g: &FrameGeometry) {
        self.tris.upload(&self.device, &self.queue, &g.tris);
        self.lines_wire.upload(&self.device, &self.queue, &g.lines_wire);
        self.lines_edged.upload(&self.device, &self.queue, &g.lines_edged);
        self.lines_sel.upload(&self.device, &self.queue, &g.lines_sel);
    }

    /// Нарисовать вьюпорт `slot` в текстуру `size` пикселей.
    /// Возвращает «поколение» текстуры: оно меняется при её пересоздании
    /// (тогда UI должен заново привязать текстуру).
    pub fn render_view(&mut self, slot: usize, size: (u32, u32), p: &ViewParams) -> u64 {
        let max_dim = self.device.limits().max_texture_dimension_2d;
        let size = (size.0.clamp(1, max_dim), size.1.clamp(1, max_dim));
        if self.targets.len() <= slot {
            self.targets.resize_with(slot + 1, || None);
        }
        let stale = self.targets[slot].as_ref().map_or(true, |t| t.size != size);
        if stale {
            let generation = self.next_generation;
            self.next_generation += 1;
            self.targets[slot] = Some(self.make_target(size, generation));
        }
        let t = self.targets[slot].as_ref().unwrap();

        let uniforms = Uniforms {
            view_proj: p.view_proj.to_cols_array_2d(),
            light: [p.light_dir.x, p.light_dir.y, p.light_dir.z, 0.0],
        };
        self.queue.write_buffer(&t.uniform_buf, 0, bytemuck::bytes_of(&uniforms));

        let mut encoder = self
            .device
            .create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("viewport") });
        {
            let mut pass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                label: Some("viewport-pass"),
                color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                    view: &t.msaa_view,
                    resolve_target: Some(&t.resolve_view),
                    ops: wgpu::Operations {
                        load: wgpu::LoadOp::Clear(wgpu::Color {
                            r: srgb_to_linear(p.clear[0]),
                            g: srgb_to_linear(p.clear[1]),
                            b: srgb_to_linear(p.clear[2]),
                            a: 1.0,
                        }),
                        store: wgpu::StoreOp::Discard,
                    },
                })],
                depth_stencil_attachment: Some(wgpu::RenderPassDepthStencilAttachment {
                    view: &t.depth_view,
                    depth_ops: Some(wgpu::Operations {
                        load: wgpu::LoadOp::Clear(1.0),
                        store: wgpu::StoreOp::Discard,
                    }),
                    stencil_ops: None,
                }),
                timestamp_writes: None,
                occlusion_query_set: None,
            });
            pass.set_bind_group(0, &t.bind_group, &[]);

            if let Some(plane) = p.grid {
                pass.set_pipeline(&self.grid_pipe);
                self.grids[plane.index()].draw(&mut pass);
            }
            match p.mode {
                ShadeMode::Wireframe => {
                    pass.set_pipeline(&self.line_pipe);
                    self.lines_wire.draw(&mut pass);
                }
                ShadeMode::Shaded | ShadeMode::EdgedFaces => {
                    pass.set_pipeline(&self.tri_pipe);
                    self.tris.draw(&mut pass);
                    pass.set_pipeline(&self.line_pipe);
                    if p.mode == ShadeMode::Shaded {
                        self.lines_sel.draw(&mut pass);
                    } else {
                        self.lines_edged.draw(&mut pass);
                    }
                }
            }
        }
        self.queue.submit(Some(encoder.finish()));
        t.generation
    }

    /// Готовая текстура вьюпорта (для показа в UI).
    pub fn target_view(&self, slot: usize) -> Option<&wgpu::TextureView> {
        self.targets.get(slot)?.as_ref().map(|t| &t.resolve_view)
    }

    /// Прочитать пиксели вьюпорта (RGBA8). Нужна для тестов и скриншотов.
    pub fn read_pixels(&self, slot: usize) -> Option<(u32, u32, Vec<u8>)> {
        let t = self.targets.get(slot)?.as_ref()?;
        let (w, h) = t.size;
        let bytes_per_row = (w * 4 + 255) / 256 * 256;
        let buffer = self.device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("readback"),
            size: (bytes_per_row * h) as u64,
            usage: wgpu::BufferUsages::MAP_READ | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let mut encoder = self
            .device
            .create_command_encoder(&wgpu::CommandEncoderDescriptor { label: Some("readback") });
        encoder.copy_texture_to_buffer(
            wgpu::TexelCopyTextureInfo {
                texture: &t.resolve_tex,
                mip_level: 0,
                origin: wgpu::Origin3d::ZERO,
                aspect: wgpu::TextureAspect::All,
            },
            wgpu::TexelCopyBufferInfo {
                buffer: &buffer,
                layout: wgpu::TexelCopyBufferLayout {
                    offset: 0,
                    bytes_per_row: Some(bytes_per_row),
                    rows_per_image: Some(h),
                },
            },
            wgpu::Extent3d { width: w, height: h, depth_or_array_layers: 1 },
        );
        self.queue.submit(Some(encoder.finish()));

        let slice = buffer.slice(..);
        let (tx, rx) = std::sync::mpsc::channel();
        slice.map_async(wgpu::MapMode::Read, move |r| {
            let _ = tx.send(r);
        });
        self.device.poll(wgpu::Maintain::Wait);
        rx.recv().ok()?.ok()?;

        let data = slice.get_mapped_range();
        let mut out = Vec::with_capacity((w * h * 4) as usize);
        for row in 0..h {
            let start = (row * bytes_per_row) as usize;
            out.extend_from_slice(&data[start..start + (w * 4) as usize]);
        }
        drop(data);
        buffer.unmap();
        Some((w, h, out))
    }

    fn make_target(&self, size: (u32, u32), generation: u64) -> ViewTarget {
        let extent = wgpu::Extent3d { width: size.0, height: size.1, depth_or_array_layers: 1 };
        let tex = |label, format, samples, usage| {
            self.device.create_texture(&wgpu::TextureDescriptor {
                label: Some(label),
                size: extent,
                mip_level_count: 1,
                sample_count: samples,
                dimension: wgpu::TextureDimension::D2,
                format,
                usage,
                view_formats: &[],
            })
        };
        let msaa = tex("vp-msaa", COLOR_FORMAT, MSAA, wgpu::TextureUsages::RENDER_ATTACHMENT);
        let resolve = tex(
            "vp-resolve",
            COLOR_FORMAT,
            1,
            wgpu::TextureUsages::RENDER_ATTACHMENT
                | wgpu::TextureUsages::TEXTURE_BINDING
                | wgpu::TextureUsages::COPY_SRC,
        );
        let depth = tex("vp-depth", DEPTH_FORMAT, MSAA, wgpu::TextureUsages::RENDER_ATTACHMENT);
        let uniform_buf = self.device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("vp-uniforms"),
            size: std::mem::size_of::<Uniforms>() as u64,
            usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let bind_group = self.device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: Some("vp-bind"),
            layout: &self.bgl,
            entries: &[wgpu::BindGroupEntry { binding: 0, resource: uniform_buf.as_entire_binding() }],
        });
        ViewTarget {
            size,
            generation,
            msaa_view: msaa.create_view(&Default::default()),
            resolve_view: resolve.create_view(&Default::default()),
            resolve_tex: resolve,
            depth_view: depth.create_view(&Default::default()),
            uniform_buf,
            bind_group,
        }
    }
}

fn srgb_to_linear(c: f32) -> f64 {
    let c = c as f64;
    if c <= 0.04045 {
        c / 12.92
    } else {
        ((c + 0.055) / 1.055).powf(2.4)
    }
}

#[allow(clippy::too_many_arguments)]
fn make_pipeline(
    device: &wgpu::Device,
    layout: &wgpu::PipelineLayout,
    shader: &wgpu::ShaderModule,
    fs_entry: &str,
    topology: wgpu::PrimitiveTopology,
    depth_write: bool,
    depth_compare: wgpu::CompareFunction,
    bias: wgpu::DepthBiasState,
) -> wgpu::RenderPipeline {
    let attrs = wgpu::vertex_attr_array![0 => Float32x3, 1 => Float32x3, 2 => Float32x4];
    device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
        label: Some(fs_entry),
        layout: Some(layout),
        vertex: wgpu::VertexState {
            module: shader,
            entry_point: Some("vs"),
            compilation_options: Default::default(),
            buffers: &[wgpu::VertexBufferLayout {
                array_stride: std::mem::size_of::<Vertex>() as u64,
                step_mode: wgpu::VertexStepMode::Vertex,
                attributes: &attrs,
            }],
        },
        fragment: Some(wgpu::FragmentState {
            module: shader,
            entry_point: Some(fs_entry),
            compilation_options: Default::default(),
            targets: &[Some(wgpu::ColorTargetState {
                format: COLOR_FORMAT,
                blend: None,
                write_mask: wgpu::ColorWrites::ALL,
            })],
        }),
        primitive: wgpu::PrimitiveState { topology, cull_mode: None, ..Default::default() },
        depth_stencil: Some(wgpu::DepthStencilState {
            format: DEPTH_FORMAT,
            depth_write_enabled: depth_write,
            depth_compare,
            stencil: wgpu::StencilState::default(),
            bias,
        }),
        multisample: wgpu::MultisampleState { count: MSAA, mask: !0, alpha_to_coverage_enabled: false },
        multiview: None,
        cache: None,
    })
}

/// Линии сетки как в Max: шаг 10, каждая пятая линия темнее, ось — самая тёмная.
fn grid_vertices(plane: GridPlane) -> Vec<Vertex> {
    let (a, b) = match plane {
        GridPlane::XY => (Vec3::X, Vec3::Y),
        GridPlane::XZ => (Vec3::X, Vec3::Z),
        GridPlane::YZ => (Vec3::Y, Vec3::Z),
    };
    let step = 10.0;
    let half = 200.0;
    let n = (half / step) as i32;
    let gray = |g: f32| [g / 255.0, g / 255.0, g / 255.0, 1.0];
    let mut out = Vec::new();
    for i in -n..=n {
        let t = i as f32 * step;
        let color = if i == 0 {
            gray(30.0)
        } else if i % 5 == 0 {
            gray(128.0)
        } else {
            gray(112.0)
        };
        for (p0, p1) in [
            (a * t - b * half, a * t + b * half),
            (b * t - a * half, b * t + a * half),
        ] {
            out.push(Vertex { pos: p0.to_array(), normal: [0.0; 3], color });
            out.push(Vertex { pos: p1.to_array(), normal: [0.0; 3], color });
        }
    }
    out
}
