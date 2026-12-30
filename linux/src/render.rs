//! GPU YCbCr 4:4:4 -> RGB renderer using wgpu (Vulkan) with exact BT.709 math matching PictureShader.swift.
//!
//! Round the picture it draws what Echo's window has there: a card under it, a ring over it, and layers of
//! pixels painted elsewhere (the bar, the notes, a menu). The picture keeps to a room inside the window, with
//! round corners; everything else is put at the pixels it is given.

use crate::decode::DecodedPicture;
use anyhow::{Context, Result};
use std::sync::Arc;
use wgpu::util::DeviceExt;
use winit::event_loop::OwnedDisplayHandle;
use winit::window::Window;

/// The least time between two remakings of a surface its display calls less than the best.
const REFIT_EVERY: std::time::Duration = std::time::Duration::from_secs(1);

/// A layer painted elsewhere, as it is. Its pixels are premultiplied.
const LAYER_WGSL: &str = r#"
struct LayerUniforms {
    rect_ndc: vec4<f32>, // x0, y0 (top-left NDC), x1, y1 (bottom-right NDC)
    opacity: f32,
    _pad0: f32,
    _pad1: f32,
    _pad2: f32,
};

@group(0) @binding(0) var tex_layer: texture_2d<f32>;
@group(0) @binding(1) var samp: sampler;
@group(0) @binding(2) var<uniform> lu: LayerUniforms;

struct LVsOut {
    @builtin(position) pos: vec4<f32>,
    @location(0) uv: vec2<f32>,
};

@vertex
fn lvs_main(@builtin(vertex_index) idx: u32) -> LVsOut {
    let x0 = lu.rect_ndc.x;
    let y0 = lu.rect_ndc.y;
    let x1 = lu.rect_ndc.z;
    let y1 = lu.rect_ndc.w;
    var pts = array<vec2<f32>, 6>(
        vec2<f32>(x0, y0),
        vec2<f32>(x1, y0),
        vec2<f32>(x0, y1),
        vec2<f32>(x1, y0),
        vec2<f32>(x1, y1),
        vec2<f32>(x0, y1),
    );
    var uvs = array<vec2<f32>, 6>(
        vec2<f32>(0.0, 0.0),
        vec2<f32>(1.0, 0.0),
        vec2<f32>(0.0, 1.0),
        vec2<f32>(1.0, 0.0),
        vec2<f32>(1.0, 1.0),
        vec2<f32>(0.0, 1.0),
    );
    var out: LVsOut;
    out.pos = vec4<f32>(pts[idx], 0.0, 1.0);
    out.uv = uvs[idx];
    return out;
}

@fragment
fn lfs_main(in: LVsOut) -> @location(0) vec4<f32> {
    return textureSample(tex_layer, samp, in.uv) * lu.opacity;
}
"#;

/// A rounded rectangle, filled, with a line just inside its edge. Colours are premultiplied.
const SHAPE_WGSL: &str = r#"
struct ShapeUniforms {
    rect_ndc: vec4<f32>, // the quad that holds it: x0, y0 (top-left NDC), x1, y1 (bottom-right NDC)
    rect_px: vec4<f32>,  // the shape: x, y, width, height in pixels
    fill: vec4<f32>,
    stroke: vec4<f32>,
    params: vec4<f32>,   // corner radius, line width, opacity, unused
};

@group(0) @binding(0) var<uniform> su: ShapeUniforms;

@vertex
fn svs_main(@builtin(vertex_index) idx: u32) -> @builtin(position) vec4<f32> {
    let x0 = su.rect_ndc.x;
    let y0 = su.rect_ndc.y;
    let x1 = su.rect_ndc.z;
    let y1 = su.rect_ndc.w;
    var pts = array<vec2<f32>, 6>(
        vec2<f32>(x0, y0),
        vec2<f32>(x1, y0),
        vec2<f32>(x0, y1),
        vec2<f32>(x1, y0),
        vec2<f32>(x1, y1),
        vec2<f32>(x0, y1),
    );
    return vec4<f32>(pts[idx], 0.0, 1.0);
}

@fragment
fn sfs_main(@builtin(position) pos: vec4<f32>) -> @location(0) vec4<f32> {
    let half = su.rect_px.zw * 0.5;
    let centre = su.rect_px.xy + half;
    let r = min(su.params.x, min(half.x, half.y));
    let q = abs(pos.xy - centre) - half + vec2<f32>(r);
    let d = length(max(q, vec2<f32>(0.0))) + min(max(q.x, q.y), 0.0) - r;
    let whole = clamp(0.5 - d, 0.0, 1.0);
    let within = clamp(0.5 - (d + su.params.y), 0.0, 1.0);
    let line = su.stroke * (whole - within);
    let c = line + su.fill * whole * (1.0 - line.a);
    return c * su.params.z;
}
"#;

const SHADER_WGSL: &str = r#"
struct Uniforms {
    rect_ndc: vec4<f32>, // x0, y0 (top-left NDC), x1, y1 (bottom-right NDC)
    clip_px: vec4<f32>,  // what of it shows: x, y, width, height in pixels
    params: vec4<f32>,   // corner radius of that, opacity, full range (0 or 1), unused
};

@group(0) @binding(0) var tex_y: texture_2d<f32>;
@group(0) @binding(1) var tex_u: texture_2d<f32>;
@group(0) @binding(2) var tex_v: texture_2d<f32>;
@group(0) @binding(3) var samp: sampler;
@group(0) @binding(4) var<uniform> u: Uniforms;

struct VsOut {
    @builtin(position) pos: vec4<f32>,
    @location(0) uv: vec2<f32>,
};

@vertex
fn vs_main(@builtin(vertex_index) idx: u32) -> VsOut {
    let x0 = u.rect_ndc.x;
    let y0 = u.rect_ndc.y;
    let x1 = u.rect_ndc.z;
    let y1 = u.rect_ndc.w;
    var corners = array<vec2<f32>, 6>(
        vec2<f32>(x0, y0),
        vec2<f32>(x1, y0),
        vec2<f32>(x0, y1),
        vec2<f32>(x1, y0),
        vec2<f32>(x1, y1),
        vec2<f32>(x0, y1),
    );
    var uvs = array<vec2<f32>, 6>(
        vec2<f32>(0.0, 0.0),
        vec2<f32>(1.0, 0.0),
        vec2<f32>(0.0, 1.0),
        vec2<f32>(1.0, 0.0),
        vec2<f32>(1.0, 1.0),
        vec2<f32>(0.0, 1.0),
    );
    var out: VsOut;
    out.pos = vec4<f32>(corners[idx], 0.0, 1.0);
    out.uv = uvs[idx];
    return out;
}

@fragment
fn fs_main(in: VsOut) -> @location(0) vec4<f32> {
    let y_raw = textureSample(tex_y, samp, in.uv).r;
    let cb_raw = textureSample(tex_u, samp, in.uv).r;
    let cr_raw = textureSample(tex_v, samp, in.uv).r;

    var y: f32;
    var cb: f32;
    var cr: f32;

    if (u.params.z > 0.5) {
        y = y_raw;
        cb = cb_raw - 128.0 / 255.0;
        cr = cr_raw - 128.0 / 255.0;
    } else {
        // Exact BT.709 video-range coefficients from Echo's PictureShader.swift
        y = (y_raw - 16.0 / 255.0) * (255.0 / 219.0);
        cb = (cb_raw - 128.0 / 255.0) * (255.0 / 224.0);
        cr = (cr_raw - 128.0 / 255.0) * (255.0 / 224.0);
    }

    let r = clamp(y + 1.5748 * cr, 0.0, 1.0);
    let g = clamp(y - 0.1873 * cb - 0.4681 * cr, 0.0, 1.0);
    let b = clamp(y + 1.8556 * cb, 0.0, 1.0);

    // Round corners, and nothing past the room the picture is given.
    let half = u.clip_px.zw * 0.5;
    let centre = u.clip_px.xy + half;
    let radius = min(u.params.x, min(half.x, half.y));
    let q = abs(in.pos.xy - centre) - half + vec2<f32>(radius);
    let d = length(max(q, vec2<f32>(0.0))) + min(max(q.x, q.y), 0.0) - radius;
    let a = clamp(0.5 - d, 0.0, 1.0) * u.params.y;

    return vec4<f32>(r * a, g * a, b * a, a);
}
"#;

/// The bytes of what a shader is given.
fn bytes(values: &[f32]) -> &[u8] {
    unsafe { std::slice::from_raw_parts(values.as_ptr().cast::<u8>(), std::mem::size_of_val(values)) }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ScaleMode {
    /// Fit the Mac display cleanly inside the window (1 stream pixel = 1 screen pixel).
    Fit,
    /// Native 1:1 Mac pixels (centered if smaller than window, smooth cursor pan if larger).
    Native1to1,
}

/// Where in the window the picture may be, in physical pixels, and how round its corners are.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Room {
    pub x: f32,
    pub y: f32,
    pub w: f32,
    pub h: f32,
    pub radius: f32,
}

/// A rounded rectangle in physical pixels: a fill, and a line just inside its edge. Colours are as the
/// screen takes them, not premultiplied.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Shape {
    pub x: f32,
    pub y: f32,
    pub w: f32,
    pub h: f32,
    pub radius: f32,
    pub fill: [f32; 4],
    pub stroke: [f32; 4],
    pub stroke_width: f32,
    pub opacity: f32,
}

/// The shapes there are, and so their order from the back.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ShapeSlot {
    /// The card the picture lies on.
    Card = 0,
    /// The ring round a picture that is being controlled.
    Ring = 1,
    /// The ground of the bar that comes over a picture that has the whole screen.
    Bar = 2,
    /// What dims the window under a question.
    Scrim = 3,
}

/// The layers there are: pixels painted elsewhere, premultiplied, put where they are placed.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum LayerSlot {
    Hint = 0,
    Note = 1,
    Momentary = 2,
    Stats = 3,
    Sidebar = 4,
    Header = 5,
    Prompt = 6,
    Menu = 7,
    /// What stands in the card where there is no picture to show.
    Message = 8,
    /// The button that shows the sidebar, which stays above it.
    Toggle = 9,
    /// The files that go to the other computer.
    Files = 10,
    /// The button that plays the other computer's sound.
    Speaker = 11,
}

const SHAPE_SLOTS: usize = 4;
const LAYER_SLOTS: usize = 12;

enum Item {
    Shape(ShapeSlot),
    Picture,
    Layer(LayerSlot),
}

/// What is drawn, from the back.
const ORDER: [Item; 17] = [
    Item::Shape(ShapeSlot::Card),
    Item::Picture,
    Item::Layer(LayerSlot::Message),
    Item::Shape(ShapeSlot::Ring),
    Item::Layer(LayerSlot::Hint),
    Item::Layer(LayerSlot::Note),
    Item::Layer(LayerSlot::Momentary),
    Item::Layer(LayerSlot::Stats),
    Item::Layer(LayerSlot::Files),
    Item::Layer(LayerSlot::Speaker),
    // A question dims the card and stands on it, under the band.
    Item::Shape(ShapeSlot::Scrim),
    Item::Layer(LayerSlot::Prompt),
    Item::Shape(ShapeSlot::Bar),
    Item::Layer(LayerSlot::Header),
    // The sidebar comes over the card and the band's words, and its button stays above it.
    Item::Layer(LayerSlot::Sidebar),
    Item::Layer(LayerSlot::Toggle),
    Item::Layer(LayerSlot::Menu),
];

struct ShapeState {
    buf: wgpu::Buffer,
    bind_group: wgpu::BindGroup,
    shown: bool,
}

struct LayerState {
    buf: wgpu::Buffer,
    tex: Option<wgpu::Texture>,
    bind_group: Option<wgpu::BindGroup>,
    size: (u32, u32),
    shown: bool,
}

/// Rect of the aspect-fitted picture inside the window surface (in physical pixels).
#[derive(Debug, Clone, Copy)]
pub struct PictureRect {
    pub x: f64,
    pub y: f64,
    pub width: f64,
    pub height: f64,
}

impl PictureRect {
    /// How far across it and down it a point is, of 65535: at its edge for one outside it.
    pub fn share(&self, x: f64, y: f64) -> (u16, u16) {
        if self.width <= 0.0 || self.height <= 0.0 {
            return (0, 0);
        }
        let of = |share: f64| (share.clamp(0.0, 1.0) * 65535.0).round() as u16;
        (of((x - self.x) / self.width), of((y - self.y) / self.height))
    }
}

pub struct Renderer {
    surface: wgpu::Surface<'static>,
    device: wgpu::Device,
    queue: wgpu::Queue,
    config: wgpu::SurfaceConfiguration,
    /// The largest picture and window the graphics take, in pixels across.
    largest: u32,
    pipeline: wgpu::RenderPipeline,
    bind_group_layout: wgpu::BindGroupLayout,
    sampler: wgpu::Sampler,
    uniform_buf: wgpu::Buffer,
    tex_y: Option<wgpu::Texture>,
    tex_u: Option<wgpu::Texture>,
    tex_v: Option<wgpu::Texture>,
    bind_group: Option<wgpu::BindGroup>,
    pic_size: (u32, u32),
    uv_size: (u32, u32),
    full_range: bool,
    scale_mode: ScaleMode,
    pan_norm: (f64, f64),
    layer_bgl: wgpu::BindGroupLayout,
    /// When the surface was last made anew because the display said it no longer suited it.
    refitted: Option<std::time::Instant>,
    room: Option<Room>,
    picture_opacity: f32,
    clear: wgpu::Color,
    shape_pipeline: wgpu::RenderPipeline,
    shapes: Vec<ShapeState>,
    layer_pipeline: wgpu::RenderPipeline,
    layers: Vec<LayerState>,
}

impl Renderer {
    pub fn new(window: Arc<Window>, display: OwnedDisplayHandle) -> Result<Self> {
        let size = window.inner_size();

        // Prefer pure Vulkan first (avoids initializing an unused Mesa EGL/Wayland display
        // context alongside Vulkan); fall back to GL only if no Vulkan adapter exists.
        let (surface, adapter) = {
            let vk_instance = wgpu::Instance::new(wgpu::InstanceDescriptor {
                backends: wgpu::Backends::VULKAN,
                ..wgpu::InstanceDescriptor::new_without_display_handle()
            });
            let vk_surface = vk_instance.create_surface(window.clone()).ok();
            let vk_adapter = vk_surface.as_ref().and_then(|s| {
                pollster::block_on(vk_instance.request_adapter(&wgpu::RequestAdapterOptions {
                    power_preference: wgpu::PowerPreference::HighPerformance,
                    compatible_surface: Some(s),
                    force_fallback_adapter: false,
                }))
                .ok()
            });
            if let (Some(surface), Some(adapter)) = (vk_surface, vk_adapter) {
                (surface, adapter)
            } else {
                let gl_instance = wgpu::Instance::new(wgpu::InstanceDescriptor {
                    backends: wgpu::Backends::GL,
                    // Echo draws nothing indirectly, and readying the check of it fails on OpenGL before 4.3.
                    flags: wgpu::InstanceFlags::default().difference(wgpu::InstanceFlags::VALIDATION_INDIRECT_CALL),
                    ..wgpu::InstanceDescriptor::new_with_display_handle(Box::new(display))
                });
                let surface = gl_instance
                    .create_surface(window)
                    .context("creating wgpu window surface")?;
                let adapter = pollster::block_on(gl_instance.request_adapter(
                    &wgpu::RequestAdapterOptions {
                        power_preference: wgpu::PowerPreference::HighPerformance,
                        compatible_surface: Some(&surface),
                        force_fallback_adapter: false,
                    },
                ))
                .context("no compatible GPU adapter found")?;
                (surface, adapter)
            }
        };

        let (device, queue) = pollster::block_on(adapter.request_device(
            &wgpu::DeviceDescriptor {
                label: Some("echo-device"),
                required_features: wgpu::Features::empty(),
                // What the window draws with, which older graphics have too, and pictures as large as these take.
                required_limits: wgpu::Limits::downlevel_webgl2_defaults().using_resolution(adapter.limits()),
                memory_hints: wgpu::MemoryHints::Performance,
                ..Default::default()
            },
        ))
        .context("requesting wgpu device")?;
        // Left to itself, an error in the graphics ends the program, and the visit with it.
        device.on_uncaptured_error(Arc::new(|error| tracing::warn!("the graphics failed: {error}")));
        let largest = device.limits().max_texture_dimension_2d;

        let caps = surface.get_capabilities(&adapter);
        // Prefer a standard 8-bit non-sRGB surface format so our already-gamma-encoded BT.709 RGB
        // values display identically to macOS Metal without double gamma conversion, and never pick
        // a 16-bit format that requires `TEXTURE_FORMAT_16BIT_NORM` on Mesa Vulkan (RADV/ANV).
        let format = choose_surface_format(&caps.formats);

        // Lowest-latency presentation mode available: Mailbox (zero tear, latest frame wins)
        // -> Immediate -> Fifo.
        let present_mode = if caps.present_modes.contains(&wgpu::PresentMode::Mailbox) {
            wgpu::PresentMode::Mailbox
        } else if caps.present_modes.contains(&wgpu::PresentMode::Immediate) {
            wgpu::PresentMode::Immediate
        } else {
            wgpu::PresentMode::Fifo
        };

        let config = wgpu::SurfaceConfiguration {
            usage: wgpu::TextureUsages::RENDER_ATTACHMENT,
            format,
            width: size.width.clamp(1, largest),
            height: size.height.clamp(1, largest),
            present_mode,
            alpha_mode: caps.alpha_modes[0],
            view_formats: vec![],
            desired_maximum_frame_latency: 1,
        };
        surface.configure(&device, &config);

        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("echo-yuv444-shader"),
            source: wgpu::ShaderSource::Wgsl(SHADER_WGSL.into()),
        });

        let bind_group_layout = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: Some("echo-bgl"),
            entries: &[
                tex_entry(0),
                tex_entry(1),
                tex_entry(2),
                wgpu::BindGroupLayoutEntry {
                    binding: 3,
                    visibility: wgpu::ShaderStages::FRAGMENT,
                    ty: wgpu::BindingType::Sampler(wgpu::SamplerBindingType::Filtering),
                    count: None,
                },
                wgpu::BindGroupLayoutEntry {
                    binding: 4,
                    visibility: wgpu::ShaderStages::VERTEX_FRAGMENT,
                    ty: wgpu::BindingType::Buffer {
                        ty: wgpu::BufferBindingType::Uniform,
                        has_dynamic_offset: false,
                        min_binding_size: None,
                    },
                    count: None,
                },
            ],
        });

        let pipeline_layout = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
            label: Some("echo-pipeline-layout"),
            bind_group_layouts: &[Some(&bind_group_layout)],
            immediate_size: 0,
        });

        let pipeline = device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
            label: Some("echo-pipeline"),
            layout: Some(&pipeline_layout),
            vertex: wgpu::VertexState {
                module: &shader,
                entry_point: Some("vs_main"),
                buffers: &[],
                compilation_options: Default::default(),
            },
            fragment: Some(wgpu::FragmentState {
                module: &shader,
                entry_point: Some("fs_main"),
                targets: &[Some(wgpu::ColorTargetState {
                    format,
                    blend: Some(wgpu::BlendState::PREMULTIPLIED_ALPHA_BLENDING),
                    write_mask: wgpu::ColorWrites::ALL,
                })],
                compilation_options: Default::default(),
            }),
            primitive: wgpu::PrimitiveState::default(),
            depth_stencil: None,
            multisample: wgpu::MultisampleState::default(),
            multiview_mask: None,
            cache: None,
        });

        let sampler = device.create_sampler(&wgpu::SamplerDescriptor {
            label: Some("echo-sampler"),
            mag_filter: wgpu::FilterMode::Linear,
            min_filter: wgpu::FilterMode::Linear,
            ..Default::default()
        });

        let initial_uniforms: [f32; 12] = [
            -1.0, 1.0, 1.0, -1.0, //
            0.0, 0.0, config.width as f32, config.height as f32, //
            0.0, 1.0, 0.0, 0.0,
        ];
        let uniform_buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
            label: Some("echo-uniforms"),
            contents: bytes(&initial_uniforms),
            usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
        });

        let layer_shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("echo-layer-shader"),
            source: wgpu::ShaderSource::Wgsl(LAYER_WGSL.into()),
        });
        let layer_bgl = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: Some("echo-layer-bgl"),
            entries: &[
                tex_entry(0),
                wgpu::BindGroupLayoutEntry {
                    binding: 1,
                    visibility: wgpu::ShaderStages::FRAGMENT,
                    ty: wgpu::BindingType::Sampler(wgpu::SamplerBindingType::Filtering),
                    count: None,
                },
                wgpu::BindGroupLayoutEntry {
                    binding: 2,
                    visibility: wgpu::ShaderStages::VERTEX_FRAGMENT,
                    ty: wgpu::BindingType::Buffer {
                        ty: wgpu::BufferBindingType::Uniform,
                        has_dynamic_offset: false,
                        min_binding_size: None,
                    },
                    count: None,
                },
            ],
        });
        let layer_pl = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
            label: Some("echo-layer-pl"),
            bind_group_layouts: &[Some(&layer_bgl)],
            immediate_size: 0,
        });
        let layer_pipeline = device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
            label: Some("echo-layer-pipeline"),
            layout: Some(&layer_pl),
            vertex: wgpu::VertexState {
                module: &layer_shader,
                entry_point: Some("lvs_main"),
                buffers: &[],
                compilation_options: Default::default(),
            },
            fragment: Some(wgpu::FragmentState {
                module: &layer_shader,
                entry_point: Some("lfs_main"),
                targets: &[Some(wgpu::ColorTargetState {
                    format,
                    blend: Some(wgpu::BlendState::PREMULTIPLIED_ALPHA_BLENDING),
                    write_mask: wgpu::ColorWrites::ALL,
                })],
                compilation_options: Default::default(),
            }),
            primitive: wgpu::PrimitiveState::default(),
            depth_stencil: None,
            multisample: wgpu::MultisampleState::default(),
            multiview_mask: None,
            cache: None,
        });
        let layers = (0..LAYER_SLOTS)
            .map(|_| LayerState {
                buf: device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                    label: Some("echo-layer-uniforms"),
                    contents: bytes(&[0.0f32; 8]),
                    usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
                }),
                tex: None,
                bind_group: None,
                size: (0, 0),
                shown: false,
            })
            .collect();

        let shape_shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("echo-shape-shader"),
            source: wgpu::ShaderSource::Wgsl(SHAPE_WGSL.into()),
        });
        let shape_bgl = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
            label: Some("echo-shape-bgl"),
            entries: &[wgpu::BindGroupLayoutEntry {
                binding: 0,
                visibility: wgpu::ShaderStages::VERTEX_FRAGMENT,
                ty: wgpu::BindingType::Buffer {
                    ty: wgpu::BufferBindingType::Uniform,
                    has_dynamic_offset: false,
                    min_binding_size: None,
                },
                count: None,
            }],
        });
        let shape_pl = device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
            label: Some("echo-shape-pl"),
            bind_group_layouts: &[Some(&shape_bgl)],
            immediate_size: 0,
        });
        let shape_pipeline = device.create_render_pipeline(&wgpu::RenderPipelineDescriptor {
            label: Some("echo-shape-pipeline"),
            layout: Some(&shape_pl),
            vertex: wgpu::VertexState {
                module: &shape_shader,
                entry_point: Some("svs_main"),
                buffers: &[],
                compilation_options: Default::default(),
            },
            fragment: Some(wgpu::FragmentState {
                module: &shape_shader,
                entry_point: Some("sfs_main"),
                targets: &[Some(wgpu::ColorTargetState {
                    format,
                    blend: Some(wgpu::BlendState::PREMULTIPLIED_ALPHA_BLENDING),
                    write_mask: wgpu::ColorWrites::ALL,
                })],
                compilation_options: Default::default(),
            }),
            primitive: wgpu::PrimitiveState::default(),
            depth_stencil: None,
            multisample: wgpu::MultisampleState::default(),
            multiview_mask: None,
            cache: None,
        });
        let shapes = (0..SHAPE_SLOTS)
            .map(|_| {
                let buf = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                    label: Some("echo-shape-uniforms"),
                    contents: bytes(&[0.0f32; 20]),
                    usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
                });
                let bind_group = device.create_bind_group(&wgpu::BindGroupDescriptor {
                    label: Some("echo-shape-bg"),
                    layout: &shape_bgl,
                    entries: &[wgpu::BindGroupEntry {
                        binding: 0,
                        resource: buf.as_entire_binding(),
                    }],
                });
                ShapeState {
                    buf,
                    bind_group,
                    shown: false,
                }
            })
            .collect();

        Ok(Self {
            surface,
            device,
            queue,
            config,
            largest,
            pipeline,
            bind_group_layout,
            sampler,
            uniform_buf,
            tex_y: None,
            tex_u: None,
            tex_v: None,
            bind_group: None,
            pic_size: (0, 0),
            uv_size: (0, 0),
            full_range: false,
            scale_mode: ScaleMode::Fit,
            pan_norm: (0.5, 0.5),
            layer_bgl,
            refitted: None,
            room: None,
            picture_opacity: 1.0,
            clear: wgpu::Color {
                r: 0.04,
                g: 0.04,
                b: 0.05,
                a: 1.0,
            },
            shape_pipeline,
            shapes,
            layer_pipeline,
            layers,
        })
    }

    /// The colour of the window where nothing is drawn.
    pub fn set_clear(&mut self, rgb: [f32; 3]) {
        self.clear = wgpu::Color {
            r: f64::from(rgb[0]),
            g: f64::from(rgb[1]),
            b: f64::from(rgb[2]),
            a: 1.0,
        };
    }

    /// Where the picture may be. Until it is told, it has the whole window.
    pub fn set_room(&mut self, room: Room) {
        if self.room != Some(room) {
            self.room = Some(room);
            self.update_uniforms();
        }
    }

    /// The room the picture has, in physical pixels: x, y, width, height, corner radius.
    fn room_rect(&self) -> (f64, f64, f64, f64, f64) {
        match self.room {
            Some(room) => (
                f64::from(room.x),
                f64::from(room.y),
                f64::from(room.w).max(1.0),
                f64::from(room.h).max(1.0),
                f64::from(room.radius),
            ),
            None => (
                0.0,
                0.0,
                f64::from(self.config.width.max(1)),
                f64::from(self.config.height.max(1)),
                0.0,
            ),
        }
    }

    /// How much of the picture shows through: it comes in as a visit's first picture arrives.
    pub fn set_picture_opacity(&mut self, opacity: f32) {
        let opacity = opacity.clamp(0.0, 1.0);
        if (self.picture_opacity - opacity).abs() > f32::EPSILON {
            self.picture_opacity = opacity;
            self.update_uniforms();
        }
    }

    pub fn has_picture(&self) -> bool {
        self.bind_group.is_some()
    }

    /// The size of the picture the other computer sends, in its own pixels.
    pub fn picture_size(&self) -> Option<(u32, u32)> {
        (self.pic_size.0 > 0 && self.pic_size.1 > 0).then_some(self.pic_size)
    }

    /// Puts a shape in its place, or takes it away.
    pub fn set_shape(&mut self, slot: ShapeSlot, shape: Option<Shape>) {
        let state = &mut self.shapes[slot as usize];
        let Some(shape) = shape.filter(|s| s.opacity > 0.001 && s.w > 0.0 && s.h > 0.0) else {
            state.shown = false;
            return;
        };
        state.shown = true;
        let sw = self.config.width.max(1) as f32;
        let sh = self.config.height.max(1) as f32;
        // A pixel more all round, for the edge's soft half.
        let x0 = ((shape.x - 1.0) / sw) * 2.0 - 1.0;
        let x1 = ((shape.x + shape.w + 1.0) / sw) * 2.0 - 1.0;
        let y0 = 1.0 - ((shape.y - 1.0) / sh) * 2.0;
        let y1 = 1.0 - ((shape.y + shape.h + 1.0) / sh) * 2.0;
        let premultiplied = |c: [f32; 4]| [c[0] * c[3], c[1] * c[3], c[2] * c[3], c[3]];
        let fill = premultiplied(shape.fill);
        let stroke = premultiplied(shape.stroke);
        let values: [f32; 20] = [
            x0, y0, x1, y1, //
            shape.x, shape.y, shape.w, shape.h, //
            fill[0], fill[1], fill[2], fill[3], //
            stroke[0], stroke[1], stroke[2], stroke[3], //
            shape.radius, shape.stroke_width, shape.opacity, 0.0,
        ];
        self.queue.write_buffer(&state.buf, 0, bytes(&values));
    }

    /// Gives a layer its pixels: premultiplied RGBA, `width` by `height`.
    pub fn set_layer(&mut self, slot: LayerSlot, width: u32, height: u32, rgba: &[u8]) {
        if width == 0 || height == 0 || rgba.len() < (width * height * 4) as usize {
            return;
        }
        let state = &mut self.layers[slot as usize];
        if state.size != (width, height) || state.bind_group.is_none() {
            let tex = self.device.create_texture(&wgpu::TextureDescriptor {
                label: Some("echo-layer-tex"),
                size: wgpu::Extent3d {
                    width,
                    height,
                    depth_or_array_layers: 1,
                },
                mip_level_count: 1,
                sample_count: 1,
                dimension: wgpu::TextureDimension::D2,
                format: wgpu::TextureFormat::Rgba8Unorm,
                usage: wgpu::TextureUsages::TEXTURE_BINDING | wgpu::TextureUsages::COPY_DST,
                view_formats: &[],
            });
            let view = tex.create_view(&Default::default());
            let bind_group = self.device.create_bind_group(&wgpu::BindGroupDescriptor {
                label: Some("echo-layer-bg"),
                layout: &self.layer_bgl,
                entries: &[
                    wgpu::BindGroupEntry {
                        binding: 0,
                        resource: wgpu::BindingResource::TextureView(&view),
                    },
                    wgpu::BindGroupEntry {
                        binding: 1,
                        resource: wgpu::BindingResource::Sampler(&self.sampler),
                    },
                    wgpu::BindGroupEntry {
                        binding: 2,
                        resource: state.buf.as_entire_binding(),
                    },
                ],
            });
            state.tex = Some(tex);
            state.bind_group = Some(bind_group);
            state.size = (width, height);
        }
        if let Some(tex) = &state.tex {
            self.queue.write_texture(
                wgpu::TexelCopyTextureInfo {
                    texture: tex,
                    mip_level: 0,
                    origin: wgpu::Origin3d::ZERO,
                    aspect: wgpu::TextureAspect::All,
                },
                &rgba[..(width * height * 4) as usize],
                wgpu::TexelCopyBufferLayout {
                    offset: 0,
                    bytes_per_row: Some(width * 4),
                    rows_per_image: Some(height),
                },
                wgpu::Extent3d {
                    width,
                    height,
                    depth_or_array_layers: 1,
                },
            );
        }
    }

    /// Puts a layer's top-left corner at a pixel of the window, pixel for pixel.
    pub fn place_layer(&mut self, slot: LayerSlot, x: f32, y: f32, opacity: f32) {
        let sw = self.config.width.max(1) as f32;
        let sh = self.config.height.max(1) as f32;
        let state = &mut self.layers[slot as usize];
        if opacity <= 0.001 || state.bind_group.is_none() {
            state.shown = false;
            return;
        }
        state.shown = true;
        let (w, h) = (state.size.0 as f32, state.size.1 as f32);
        let x0 = (x / sw) * 2.0 - 1.0;
        let x1 = ((x + w) / sw) * 2.0 - 1.0;
        let y0 = 1.0 - (y / sh) * 2.0;
        let y1 = 1.0 - ((y + h) / sh) * 2.0;
        let values: [f32; 8] = [x0, y0, x1, y1, opacity.clamp(0.0, 1.0), 0.0, 0.0, 0.0];
        self.queue.write_buffer(&state.buf, 0, bytes(&values));
    }

    pub fn hide_layer(&mut self, slot: LayerSlot) {
        self.layers[slot as usize].shown = false;
    }

    pub fn resize(&mut self, width: u32, height: u32) {
        if width == 0 || height == 0 {
            return;
        }
        self.config.width = width.min(self.largest);
        self.config.height = height.min(self.largest);
        self.surface.configure(&self.device, &self.config);
        self.update_uniforms();
    }

    pub fn surface_size(&self) -> (u32, u32) {
        (self.config.width, self.config.height)
    }

    pub fn set_scale_mode(&mut self, mode: ScaleMode) {
        self.scale_mode = mode;
        self.update_uniforms();
    }

    /// Updates cursor-driven pan for `ScaleMode::Native1to1` when the native Mac frame is larger
    /// than the local window. Returns true if the viewport shifted and needs a redraw.
    pub fn update_pan_for_cursor(&mut self, cx: f64, cy: f64) -> bool {
        if self.scale_mode != ScaleMode::Native1to1 {
            return false;
        }
        let (room_x, room_y, win_w, win_h, _) = self.room_rect();
        let (pw, ph) = (self.pic_size.0 as f64, self.pic_size.1 as f64);
        if pw <= win_w && ph <= win_h {
            return false;
        }
        // Gentle 8% edge margin so every corner (Apple menu, Dock, menu bar) is easily reachable.
        let margin = 0.08;
        let nx = ((((cx - room_x) / win_w) - margin) / (1.0 - 2.0 * margin)).clamp(0.0, 1.0);
        let ny = ((((cy - room_y) / win_h) - margin) / (1.0 - 2.0 * margin)).clamp(0.0, 1.0);
        let changed = (nx - self.pan_norm.0).abs() > 0.0005 || (ny - self.pan_norm.1).abs() > 0.0005;
        self.pan_norm = (nx, ny);
        if changed {
            self.update_uniforms();
        }
        changed
    }

    /// Where the picture is drawn, in physical pixels: fitted in its room, or pixel for pixel.
    pub fn picture_rect(&self) -> PictureRect {
        let (room_x, room_y, win_w, win_h, _) = self.room_rect();
        let (pw, ph) = self.pic_size;
        if pw == 0 || ph == 0 {
            return PictureRect {
                x: room_x,
                y: room_y,
                width: win_w,
                height: win_h,
            };
        }
        if self.scale_mode == ScaleMode::Native1to1 {
            let w = pw as f64;
            let h = ph as f64;
            let x = if w <= win_w {
                ((win_w - w) * 0.5).floor()
            } else {
                (-(w - win_w) * self.pan_norm.0).round()
            };
            let y = if h <= win_h {
                ((win_h - h) * 0.5).floor()
            } else {
                (-(h - win_h) * self.pan_norm.1).round()
            };
            return PictureRect {
                x: room_x + x,
                y: room_y + y,
                width: w,
                height: h,
            };
        }
        let (w, h) = (pw as f64, ph as f64);
        let fit = (win_w / w).min(win_h / h);
        // A picture sent at the room's size, short of it by the rounding of a pixel or two, is shown pixel
        // for pixel: stretched over that last pixel it would be soft.
        if (1.0..1.01).contains(&fit) {
            return PictureRect {
                x: room_x + ((win_w - w) * 0.5).floor(),
                y: room_y + ((win_h - h) * 0.5).floor(),
                width: w,
                height: h,
            };
        }
        PictureRect {
            x: room_x + (win_w - w * fit) * 0.5,
            y: room_y + (win_h - h * fit) * 0.5,
            width: w * fit,
            height: h * fit,
        }
    }

    /// The part of the picture that shows: what of it is in its room.
    pub fn shown_rect(&self) -> PictureRect {
        let rect = self.picture_rect();
        let (room_x, room_y, room_w, room_h, _) = self.room_rect();
        let x0 = rect.x.max(room_x);
        let y0 = rect.y.max(room_y);
        let x1 = (rect.x + rect.width).min(room_x + room_w);
        let y1 = (rect.y + rect.height).min(room_y + room_h);
        PictureRect {
            x: x0,
            y: y0,
            width: (x1 - x0).max(0.0),
            height: (y1 - y0).max(0.0),
        }
    }

    /// Takes a picture to draw. Whether the graphics take one so large.
    pub fn upload_picture(&mut self, pic: &DecodedPicture) -> bool {
        if pic.width.max(pic.height) > self.largest {
            return false;
        }
        let need_recreate = self.pic_size != (pic.width, pic.height)
            || self.uv_size != (pic.uv_width, pic.uv_height)
            || self.bind_group.is_none();

        if need_recreate {
            let ty = create_r8_texture(&self.device, "echo-y", pic.width, pic.height);
            let tu = create_r8_texture(&self.device, "echo-u", pic.uv_width, pic.uv_height);
            let tv = create_r8_texture(&self.device, "echo-v", pic.uv_width, pic.uv_height);

            let vy = ty.create_view(&Default::default());
            let vu = tu.create_view(&Default::default());
            let vv = tv.create_view(&Default::default());

            let bg = self.device.create_bind_group(&wgpu::BindGroupDescriptor {
                label: Some("echo-bg"),
                layout: &self.bind_group_layout,
                entries: &[
                    wgpu::BindGroupEntry {
                        binding: 0,
                        resource: wgpu::BindingResource::TextureView(&vy),
                    },
                    wgpu::BindGroupEntry {
                        binding: 1,
                        resource: wgpu::BindingResource::TextureView(&vu),
                    },
                    wgpu::BindGroupEntry {
                        binding: 2,
                        resource: wgpu::BindingResource::TextureView(&vv),
                    },
                    wgpu::BindGroupEntry {
                        binding: 3,
                        resource: wgpu::BindingResource::Sampler(&self.sampler),
                    },
                    wgpu::BindGroupEntry {
                        binding: 4,
                        resource: self.uniform_buf.as_entire_binding(),
                    },
                ],
            });

            self.tex_y = Some(ty);
            self.tex_u = Some(tu);
            self.tex_v = Some(tv);
            self.bind_group = Some(bg);
            self.pic_size = (pic.width, pic.height);
            self.uv_size = (pic.uv_width, pic.uv_height);
        }

        self.full_range = pic.full_range;
        self.update_uniforms();

        if let (Some(ty), Some(tu), Some(tv)) = (&self.tex_y, &self.tex_u, &self.tex_v) {
            upload_r8(&self.queue, ty, &pic.y, pic.width, pic.height);
            upload_r8(&self.queue, tu, &pic.u, pic.uv_width, pic.uv_height);
            upload_r8(&self.queue, tv, &pic.v, pic.uv_width, pic.uv_height);
        }
        true
    }

    fn update_uniforms(&mut self) {
        let rect = self.picture_rect();
        let sw = self.config.width.max(1) as f32;
        let sh = self.config.height.max(1) as f32;
        let x0 = (rect.x as f32 / sw) * 2.0 - 1.0;
        let x1 = ((rect.x + rect.width) as f32 / sw) * 2.0 - 1.0;
        let y0 = 1.0 - (rect.y as f32 / sh) * 2.0;
        let y1 = 1.0 - ((rect.y + rect.height) as f32 / sh) * 2.0;
        let shown = self.shown_rect();
        let radius = self.room_rect().4 as f32;
        let uniforms: [f32; 12] = [
            x0,
            y0,
            x1,
            y1,
            shown.x as f32,
            shown.y as f32,
            shown.width as f32,
            shown.height as f32,
            radius,
            self.picture_opacity,
            f32::from(u8::from(self.full_range)),
            0.0,
        ];
        self.queue
            .write_buffer(&self.uniform_buf, 0, bytes(&uniforms));
    }

    pub fn draw(&mut self) -> Result<()> {
        use wgpu::CurrentSurfaceTexture::{Lost, Occluded, Outdated, Suboptimal, Success, Timeout, Validation};
        let mut taken = self.surface.get_current_texture();
        if matches!(taken, Lost | Outdated) {
            // What is drawn may stand a long while with nothing to draw after it, so it is tried once more on
            // the surface made anew.
            self.surface.configure(&self.device, &self.config);
            taken = self.surface.get_current_texture();
        }
        let (frame, suboptimal) = match taken {
            Success(frame) => (frame, false),
            Suboptimal(frame) => (frame, true),
            Timeout | Occluded | Outdated | Lost => return Ok(()),
            Validation => anyhow::bail!("the window's surface was refused"),
        };
        let view = frame.texture.create_view(&Default::default());
        let mut encoder = self
            .device
            .create_command_encoder(&wgpu::CommandEncoderDescriptor {
                label: Some("echo-encoder"),
            });

        {
            let mut pass = encoder.begin_render_pass(&wgpu::RenderPassDescriptor {
                label: Some("echo-pass"),
                color_attachments: &[Some(wgpu::RenderPassColorAttachment {
                    view: &view,
                    resolve_target: None,
                    depth_slice: None,
                    ops: wgpu::Operations {
                        load: wgpu::LoadOp::Clear(self.clear),
                        store: wgpu::StoreOp::Store,
                    },
                })],
                depth_stencil_attachment: None,
                timestamp_writes: None,
                occlusion_query_set: None,
                multiview_mask: None,
            });

            for item in &ORDER {
                match item {
                    Item::Picture => {
                        if self.picture_opacity > 0.001
                            && let Some(bg) = &self.bind_group
                        {
                            pass.set_pipeline(&self.pipeline);
                            pass.set_bind_group(0, bg, &[]);
                            pass.draw(0..6, 0..1);
                        }
                    }
                    Item::Shape(slot) => {
                        let shape = &self.shapes[*slot as usize];
                        if shape.shown {
                            pass.set_pipeline(&self.shape_pipeline);
                            pass.set_bind_group(0, &shape.bind_group, &[]);
                            pass.draw(0..6, 0..1);
                        }
                    }
                    Item::Layer(slot) => {
                        let layer = &self.layers[*slot as usize];
                        if layer.shown
                            && let Some(bg) = &layer.bind_group
                        {
                            pass.set_pipeline(&self.layer_pipeline);
                            pass.set_bind_group(0, bg, &[]);
                            pass.draw(0..6, 0..1);
                        }
                    }
                }
            }
        }

        self.queue.submit(Some(encoder.finish()));
        frame.present();
        // A surface that still draws but no longer suits its display is made anew: not more than once a second,
        // since some displays say so of every frame.
        if suboptimal {
            let now = std::time::Instant::now();
            if self.refitted.is_none_or(|at| now.duration_since(at) >= REFIT_EVERY) {
                self.refitted = Some(now);
                self.surface.configure(&self.device, &self.config);
            }
        }
        Ok(())
    }
}

fn tex_entry(binding: u32) -> wgpu::BindGroupLayoutEntry {
    wgpu::BindGroupLayoutEntry {
        binding,
        visibility: wgpu::ShaderStages::FRAGMENT,
        ty: wgpu::BindingType::Texture {
            sample_type: wgpu::TextureSampleType::Float { filterable: true },
            view_dimension: wgpu::TextureViewDimension::D2,
            multisampled: false,
        },
        count: None,
    }
}

fn create_r8_texture(device: &wgpu::Device, label: &str, width: u32, height: u32) -> wgpu::Texture {
    device.create_texture(&wgpu::TextureDescriptor {
        label: Some(label),
        size: wgpu::Extent3d {
            width,
            height,
            depth_or_array_layers: 1,
        },
        mip_level_count: 1,
        sample_count: 1,
        dimension: wgpu::TextureDimension::D2,
        format: wgpu::TextureFormat::R8Unorm,
        usage: wgpu::TextureUsages::TEXTURE_BINDING | wgpu::TextureUsages::COPY_DST,
        view_formats: &[],
    })
}

fn upload_r8(queue: &wgpu::Queue, tex: &wgpu::Texture, data: &[u8], width: u32, height: u32) {
    queue.write_texture(
        wgpu::TexelCopyTextureInfo {
            texture: tex,
            mip_level: 0,
            origin: wgpu::Origin3d::ZERO,
            aspect: wgpu::TextureAspect::All,
        },
        data,
        wgpu::TexelCopyBufferLayout {
            offset: 0,
            bytes_per_row: Some(width),
            rows_per_image: Some(height),
        },
        wgpu::Extent3d {
            width,
            height,
            depth_or_array_layers: 1,
        },
    );
}

fn choose_surface_format(formats: &[wgpu::TextureFormat]) -> wgpu::TextureFormat {
    [wgpu::TextureFormat::Bgra8Unorm, wgpu::TextureFormat::Rgba8Unorm]
        .into_iter()
        .find(|f| formats.contains(f))
        .or_else(|| {
            formats
                .iter()
                .copied()
                .find(|f| !f.is_srgb() && f.required_features().is_empty())
        })
        .or_else(|| {
            formats
                .iter()
                .copied()
                .find(|f| f.required_features().is_empty())
        })
        .unwrap_or(formats[0])
}

#[cfg(test)]
mod tests {
    use super::{PictureRect, choose_surface_format};

    #[test]
    fn a_point_is_told_by_its_share_of_the_picture_not_of_the_window() {
        // Between bars at its sides, and larger than the window and moved up in it.
        let barred = PictureRect { x: 100.0, y: 0.0, width: 200.0, height: 100.0 };
        for ((x, y), share) in [
            ((100.0, 0.0), (0, 0)),
            ((200.0, 50.0), (32768, 32768)),
            ((300.0, 100.0), (65535, 65535)),
            ((5.0, 50.0), (0, 32768)),
        ] {
            assert_eq!(barred.share(x, y), share);
        }
        let panned = PictureRect { x: 0.0, y: -300.0, width: 400.0, height: 400.0 };
        assert_eq!(panned.share(100.0, 0.0), (16384, 49151));
    }

    #[test]
    fn surface_format_skips_16bit_formats_that_need_extra_device_features() {
        let mesa_order = [
            wgpu::TextureFormat::Rgba16Unorm,
            wgpu::TextureFormat::Bgra8UnormSrgb,
            wgpu::TextureFormat::Bgra8Unorm,
            wgpu::TextureFormat::Rgba8Unorm,
        ];
        assert_eq!(choose_surface_format(&mesa_order), wgpu::TextureFormat::Bgra8Unorm);

        let only_srgb_and_16bit = [
            wgpu::TextureFormat::Rgba16Unorm,
            wgpu::TextureFormat::Bgra8UnormSrgb,
        ];
        assert_eq!(
            choose_surface_format(&only_srgb_and_16bit),
            wgpu::TextureFormat::Bgra8UnormSrgb
        );
    }
}
