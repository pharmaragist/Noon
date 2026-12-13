use std::ffi::{c_char, c_void, CStr, CString};
use std::fmt::Write as _;
use std::fs::{self, File};
use std::io::{BufRead, Write};
use std::os::unix::fs::FileExt;
use std::sync::atomic::{AtomicU64, Ordering::Relaxed};
use std::time::{Duration, Instant};

const MIB: f64 = 1048576.0;
const I915_QUERY: libc::c_ulong = 0xC0106479;
static IV: AtomicU64 = AtomicU64::new(2000);
static DIV: AtomicU64 = AtomicU64::new(600_000);

macro_rules! w { ($($a:tt)*) => {{ let _ = write!($($a)*); }}; }

struct F(File);
type Fs = Vec<F>;

impl F {
    fn new(p: &str) -> Option<Self> {
        File::open(p).ok().map(Self)
    }
    fn read<'a>(&self, b: &'a mut [u8]) -> &'a str {
        let n = self.0.read_at(b, 0).unwrap_or(0);
        std::str::from_utf8(&b[..n]).unwrap_or("").trim()
    }
    fn p<T: std::str::FromStr>(&self) -> Option<T> {
        self.read(&mut [0u8; 64]).parse().ok()
    }
}

fn val(f: &[F]) -> Option<f64> {
    f.iter().find_map(|f| f.p())
}
fn open(dirs: &[String], names: &[&str]) -> Fs {
    names
        .iter()
        .filter_map(|n| dirs.iter().find_map(|d| F::new(&format!("{d}/{n}"))))
        .collect()
}
fn rd(p: &str) -> Option<String> {
    fs::read_to_string(p).ok().map(|s| s.trim().to_owned())
}
fn esc(s: &str) -> String {
    s.chars()
        .filter(|c| !c.is_control())
        .collect::<String>()
        .replace('\\', "\\\\")
        .replace('"', "\\\"")
}
fn indexed(n: &str, pre: &str) -> bool {
    n.strip_prefix(pre)
        .is_some_and(|r| !r.is_empty() && r.bytes().all(|c| c.is_ascii_digit()))
}
fn hw(b: &str) -> Vec<String> {
    ls(&format!("{b}/hwmon"), |n| n.starts_with("hwmon"))
        .into_iter()
        .map(|h| format!("{b}/hwmon/{h}"))
        .collect()
}
fn ls(p: &str, f: impl Fn(&str) -> bool) -> Vec<String> {
    let mut v: Vec<String> = fs::read_dir(p)
        .into_iter()
        .flatten()
        .flatten()
        .filter_map(|e| e.file_name().into_string().ok())
        .filter(|n| f(n))
        .collect();
    v.sort();
    v
}

#[derive(Default)]
struct Gpu {
    vendor: &'static str,
    idx: usize,
    name: String,
    temp: f64,
    util: f64,
    mt: f64,
    mu: f64,
    pd: f64,
    pl: f64,
    fan: Option<(i64, f64)>,
}

impl Gpu {
    fn write(&self, o: &mut String) {
        let (r, p) = self.fan.unwrap_or((0, 0.0));
        w!(
            o,
            r#"{{"vendor":"{}","index":{},"name":"{}","temperature":{:.2},"utilization":{:.2},"memory_total":{:.2},"memory_used":{:.2},"power_draw":{:.2},"power_limit":{:.2},"has_fan":{},"fan_rpm":{r},"fan_percent":{p:.2}}}"#,
            self.vendor,
            self.idx,
            self.name,
            self.temp,
            self.util,
            self.mt,
            self.mu,
            self.pd,
            self.pl,
            self.fan.is_some()
        );
    }
}

type Dev = *mut c_void;
type G<A> = unsafe extern "C" fn(Dev, *mut A) -> i32;

struct Nvml {
    count: unsafe extern "C" fn(*mut u32) -> i32,
    handle: unsafe extern "C" fn(u32, *mut Dev) -> i32,
    name: unsafe extern "C" fn(Dev, *mut c_char, u32) -> i32,
    temp: unsafe extern "C" fn(Dev, u32, *mut u32) -> i32,
    util: G<[u32; 2]>,
    mem: G<[u64; 3]>,
    power: G<u32>,
    limit: G<u32>,
    fan: G<u32>,
}

impl Nvml {
    fn load() -> Option<Self> {
        unsafe {
            let h = libc::dlopen(c"libnvidia-ml.so.1".as_ptr(), libc::RTLD_NOW);
            if h.is_null() {
                return None;
            }
            macro_rules! s {
                ($n:literal) => {{
                    let p = libc::dlsym(h, concat!($n, "\0").as_ptr().cast());
                    if p.is_null() {
                        return None;
                    }
                    std::mem::transmute(p)
                }};
            }
            let init: unsafe extern "C" fn() -> i32 = s!("nvmlInit_v2");
            if init() != 0 {
                return None;
            }
            Some(Nvml {
                count: s!("nvmlDeviceGetCount_v2"),
                handle: s!("nvmlDeviceGetHandleByIndex_v2"),
                name: s!("nvmlDeviceGetName"),
                temp: s!("nvmlDeviceGetTemperature"),
                util: s!("nvmlDeviceGetUtilizationRates"),
                mem: s!("nvmlDeviceGetMemoryInfo"),
                power: s!("nvmlDeviceGetPowerUsage"),
                limit: s!("nvmlDeviceGetEnforcedPowerLimit"),
                fan: s!("nvmlDeviceGetFanSpeed"),
            })
        }
    }

    fn devices(&self) -> Vec<(Dev, String)> {
        unsafe {
            let mut n = 0u32;
            if (self.count)(&mut n) != 0 {
                return vec![];
            }
            (0..n)
                .filter_map(|i| {
                    let mut d: Dev = std::ptr::null_mut();
                    if (self.handle)(i, &mut d) != 0 {
                        return None;
                    }
                    let mut nm = [0 as c_char; 96];
                    (self.name)(d, nm.as_mut_ptr(), 96);
                    Some((d, esc(&CStr::from_ptr(nm.as_ptr()).to_string_lossy())))
                })
                .collect()
        }
    }

    fn read(&self, d: Dev, g: &mut Gpu) {
        unsafe {
            let (mut v, mut u, mut m) = (0u32, [0u32; 2], [0u64; 3]);
            if (self.temp)(d, 0, &mut v) == 0 {
                g.temp = v as f64
            }
            if (self.util)(d, &mut u) == 0 {
                g.util = u[0] as f64
            }
            if (self.mem)(d, &mut m) == 0 {
                g.mt = m[0] as f64 / MIB;
                g.mu = m[2] as f64 / MIB
            }
            if (self.power)(d, &mut v) == 0 {
                g.pd = v as f64 / 1e3
            }
            if (self.limit)(d, &mut v) == 0 {
                g.pl = v as f64 / 1e3
            }
            if (self.fan)(d, &mut v) == 0 {
                g.fan = Some((0, v as f64))
            }
        }
    }
}

struct Amd {
    t: Fs,
    pw: Fs,
    cap: Fs,
    fan: Fs,
    fmax: Fs,
    busy: Fs,
    vt: Fs,
    vu: Fs,
}

impl Amd {
    fn read(&self, g: &mut Gpu) {
        if let Some(v) = val(&self.t) {
            g.temp = v / 1e3
        }
        if let Some(v) = val(&self.pw) {
            g.pd = v / 1e6
        }
        if let Some(v) = val(&self.cap) {
            g.pl = v / 1e6
        }
        if let Some(r) = val(&self.fan) {
            let m = val(&self.fmax).map_or(4000.0, |m| m.max(1.0));
            g.fan = Some((r as i64, (r * 100.0 / m).clamp(0.0, 100.0)));
        }
        if let Some(v) = val(&self.busy) {
            g.util = v
        }
        if let Some(v) = val(&self.vt) {
            g.mt = v / MIB
        }
        if let Some(v) = val(&self.vu) {
            g.mu = v / MIB
        }
    }
}

#[repr(C)]
struct Item {
    id: u64,
    len: i32,
    flags: u32,
    ptr: u64,
}
#[repr(C)]
struct Query {
    n: u32,
    flags: u32,
    items: u64,
}
struct Eng {
    b: F,
    a: Option<F>,
    p: Option<(u64, u64)>,
}
struct Intel {
    fd: i32,
    buf: Vec<u8>,
    t: Fs,
    pw: Fs,
    eng: Vec<Eng>,
}

impl Intel {
    fn open() -> Option<Self> {
        for n in ls("/dev/dri", |n| n.starts_with("renderD")) {
            let dev = format!("/sys/class/drm/{n}/device");
            let Some(d) = fs::read_link(format!("{dev}/driver"))
                .ok()
                .and_then(|p| p.file_name().map(|s| s.to_string_lossy().into_owned()))
            else {
                continue;
            };
            if d != "i915" && d != "xe" {
                continue;
            }
            let Ok(c) = CString::new(format!("/dev/dri/{n}")) else {
                continue;
            };
            let fd = unsafe { libc::open(c.as_ptr(), libc::O_RDWR) };
            if fd < 0 {
                continue;
            }
            let mut buf = vec![];
            if d == "i915" {
                let mut it = Item {
                    id: 4,
                    len: 0,
                    flags: 0,
                    ptr: 0,
                };
                let mut q = Query {
                    n: 1,
                    flags: 0,
                    items: &raw mut it as u64,
                };
                if unsafe { libc::ioctl(fd, I915_QUERY as _, &mut q) } == 0 && it.len > 0 {
                    buf = vec![0; it.len as usize]
                }
            }
            let h = hw(&dev);
            let eng = ["rcs0", "vcs0", "bcs0"]
                .iter()
                .filter_map(|e| {
                    Some(Eng {
                        b: F::new(&format!("{dev}/engine/{e}/busy"))?,
                        a: F::new(&format!("{dev}/engine/{e}/active")),
                        p: None,
                    })
                })
                .collect();
            return Some(Intel {
                fd,
                buf,
                t: open(&h, &["temp1_input"]),
                pw: open(&h, &["power1_input"]),
                eng,
            });
        }
        None
    }

    fn read(&mut self, g: &mut Gpu) {
        if !self.buf.is_empty() {
            let mut it = Item {
                id: 4,
                len: self.buf.len() as i32,
                flags: 0,
                ptr: self.buf.as_mut_ptr() as u64,
            };
            let mut q = Query {
                n: 1,
                flags: 0,
                items: &raw mut it as u64,
            };
            if unsafe { libc::ioctl(self.fd, I915_QUERY as _, &mut q) } == 0 {
                let b = &self.buf;
                let at = |o: usize| u64::from_ne_bytes(b[o..o + 8].try_into().unwrap());
                for r in 0..u32::from_ne_bytes(b[..4].try_into().unwrap()) as usize {
                    let o = 16 + 88 * r;
                    if o + 88 > b.len() {
                        break;
                    }
                    let c = u16::from_ne_bytes([b[o], b[o + 1]]);
                    if c > 1 {
                        continue;
                    }
                    let (p, u) = (at(o + 8), at(o + 16));
                    g.mt = p as f64 / MIB;
                    g.mu = p.saturating_sub(u) as f64 / MIB;
                    if c == 1 {
                        break;
                    }
                }
            }
        }
        if let Some(v) = val(&self.t) {
            g.temp = v / 1e3
        }
        if let Some(v) = val(&self.pw) {
            g.pd = v / 1e6
        }
        let (mut bd, mut ad) = (0f64, 0f64);
        for e in &mut self.eng {
            let Some(bn) = e.b.p::<u64>() else { continue };
            let an = e.a.as_ref().and_then(|f| f.p::<u64>()).unwrap_or(0);
            if let Some((pb, pa)) = e.p {
                bd += bn.saturating_sub(pb) as f64;
                ad += an.saturating_sub(pa) as f64
            }
            e.p = Some((bn, an));
        }
        if ad > 0.0 {
            g.util = 100.0 * bd / ad
        }
    }
}

enum Probe {
    Nv(Dev),
    Amd(Amd),
    Intel(Intel),
}

#[derive(Clone, Copy, PartialEq)]
enum Kind {
    Rpm,
    Pwm,
    Thinkpad,
    Cooling,
}
struct Fan {
    kind: Kind,
    label: String,
    f: F,
    max: i64,
    gpu: bool,
}

impl Fan {
    fn read(&self) -> Option<(i64, f64, bool)> {
        let mut b = [0u8; 256];
        let s = self.f.read(&mut b);
        match self.kind {
            Kind::Rpm => {
                let r: i64 = s.parse().ok()?;
                Some((
                    r,
                    r as f64 * 100.0
                        / if self.max > 0 {
                            self.max as f64
                        } else {
                            6000.0
                        },
                    true,
                ))
            }
            Kind::Pwm => Some((0, s.parse::<f64>().ok()? * 100.0 / 255.0, false)),
            Kind::Cooling => Some((0, s.parse::<f64>().ok()? * 100.0 / self.max as f64, false)),
            Kind::Thinkpad => {
                let (mut r, mut p) = (-1i64, 0f64);
                for l in s.lines() {
                    if let Some(v) = l.strip_prefix("speed:") {
                        r = v.trim().parse().unwrap_or(0)
                    } else if let Some(v) = l.strip_prefix("level:") {
                        if let Ok(n) = v.trim().parse::<f64>() {
                            p = n * 100.0 / 7.0
                        }
                    }
                }
                if r < 0 {
                    return None;
                }
                if p == 0.0 && r > 0 {
                    p = r as f64 * 100.0 / 6000.0
                }
                Some((r, p, true))
            }
        }
    }
}

fn fans() -> Vec<Fan> {
    let mut v = vec![];
    let is_gpu = |l: &str| {
        let l = l.to_lowercase();
        l.contains("gpu") || l.contains("video")
    };
    for h in ls("/sys/class/hwmon", |n| n.starts_with("hwmon")) {
        let b = format!("/sys/class/hwmon/{h}");
        if matches!(
            rd(&format!("{b}/name")).as_deref(),
            Some("amdgpu" | "nouveau" | "i915" | "xe")
        ) {
            continue;
        }
        let label = |p: &str| rd(&format!("{b}/{p}_label")).unwrap_or_default();
        let rpms = ls(&b, |n| n.starts_with("fan") && n.ends_with("_input"));
        for i in &rpms {
            let p = i.trim_end_matches("_input");
            let (l, Some(f)) = (label(p), F::new(&format!("{b}/{i}"))) else {
                continue;
            };
            v.push(Fan {
                kind: Kind::Rpm,
                gpu: is_gpu(&l),
                label: esc(&l),
                f,
                max: rd(&format!("{b}/{p}_max"))
                    .and_then(|m| m.parse().ok())
                    .unwrap_or(0),
            });
        }
        if rpms.is_empty() {
            for p in ls(&b, |n| n.starts_with("pwm") && !n.contains('_')) {
                let (l, Some(f)) = (label(&p), F::new(&format!("{b}/{p}"))) else {
                    continue;
                };
                v.push(Fan {
                    kind: Kind::Pwm,
                    gpu: is_gpu(&l),
                    label: esc(&l),
                    f,
                    max: 255,
                });
            }
        }
    }
    if v.is_empty() {
        if let Some(f) = F::new("/proc/acpi/ibm/fan") {
            v.push(Fan {
                kind: Kind::Thinkpad,
                label: String::new(),
                f,
                max: 0,
                gpu: false,
            })
        }
    }
    if v.is_empty() {
        for d in ls("/sys/class/thermal", |n| n.starts_with("cooling_device")) {
            let b = format!("/sys/class/thermal/{d}");
            let t = rd(&format!("{b}/type")).unwrap_or_default().to_lowercase();
            let m: i64 = rd(&format!("{b}/max_state"))
                .and_then(|m| m.parse().ok())
                .unwrap_or(0);
            let Some(f) = F::new(&format!("{b}/cur_state")) else {
                continue;
            };
            if t.contains("fan") && m > 0 {
                v.push(Fan {
                    kind: Kind::Cooling,
                    label: String::new(),
                    f,
                    max: m,
                    gpu: t.contains("gpu"),
                })
            }
        }
    }
    v
}

fn gpus(nv: &Option<Nvml>) -> Vec<(Probe, Gpu)> {
    let mut v: Vec<(Probe, Gpu)> = nv
        .iter()
        .flat_map(|n| n.devices())
        .enumerate()
        .map(|(i, (d, name))| {
            (
                Probe::Nv(d),
                Gpu {
                    vendor: "nvidia",
                    idx: i,
                    name,
                    ..Default::default()
                },
            )
        })
        .collect();
    for c in ls("/sys/class/drm", |n| indexed(n, "card")) {
        let b = format!("/sys/class/drm/{c}/device");
        if rd(&format!("{b}/vendor")).as_deref() != Some("0x1002") {
            continue;
        }
        let (h, d) = (hw(&b), std::slice::from_ref(&b));
        let a = Amd {
            t: open(&h, &["temp1_input"]),
            pw: open(&h, &["power1_average", "power1_input"]),
            cap: open(&h, &["power1_cap"]),
            fan: open(&h, &["fan1_input"]),
            fmax: open(&h, &["fan1_max"]),
            busy: open(d, &["gpu_busy_percent"]),
            vt: open(d, &["mem_info_vram_total"]),
            vu: open(d, &["mem_info_vram_used"]),
        };
        v.push((
            Probe::Amd(a),
            Gpu {
                vendor: "amd",
                idx: v.len(),
                name: esc(&rd(&format!("{b}/product_name")).unwrap_or("AMD GPU".into())),
                ..Default::default()
            },
        ));
    }
    if let Some(i) = Intel::open() {
        v.push((
            Probe::Intel(i),
            Gpu {
                vendor: "intel",
                idx: v.len(),
                name: "Intel GPU".into(),
                ..Default::default()
            },
        ))
    }
    v
}

fn disks() -> String {
    let mut o = String::from("[");
    for l in rd("/proc/mounts").unwrap_or_default().lines() {
        let p: Vec<&str> = l.split_whitespace().collect();
        if p.len() < 3 {
            continue;
        }
        let (dev, path, ty) = (p[0], p[1], p[2]);
        let phys = dev.starts_with("/dev/")
            || path == "/"
            || path.starts_with("/run/media")
            || path.starts_with("/mnt");
        if !phys
            || dev.starts_with("/dev/loop")
            || matches!(
                ty,
                "tmpfs" | "devtmpfs" | "squashfs" | "proc" | "sysfs" | "overlay"
            )
        {
            continue;
        }
        let Ok(c) = CString::new(path) else { continue };
        let mut v: libc::statvfs = unsafe { std::mem::zeroed() };
        if unsafe { libc::statvfs(c.as_ptr(), &mut v) } != 0 {
            continue;
        }
        let (t, a) = (
            v.f_blocks as u64 * v.f_frsize as u64,
            v.f_bavail as u64 * v.f_frsize as u64,
        );
        if t == 0 {
            continue;
        }
        if o.len() > 1 {
            o.push(',')
        }
        w!(
            o,
            r#"{{"device":"{}","mount":"{}","type":"{}","total":{t},"used":{},"free":{a}}}"#,
            esc(dev),
            esc(path),
            esc(ty),
            t.saturating_sub(a)
        );
    }
    o.push(']');
    o
}

struct Watcher {
    stat: F,
    mem: F,
    pt: u64,
    pi: u64,
    freq: Fs,
    maxf: f64,
    temp: Fs,
    fans: Vec<Fan>,
    gpus: Vec<(Probe, Gpu)>,
    nv: Option<Nvml>,
}

impl Watcher {
    fn new() -> Self {
        let nv = Nvml::load();
        let cores = ls("/sys/devices/system/cpu", |n| indexed(n, "cpu"));
        let cf = |c: &String, n: &str| format!("/sys/devices/system/cpu/{c}/cpufreq/{n}");
        Watcher {
            stat: F::new("/proc/stat").unwrap(),
            mem: F::new("/proc/meminfo").unwrap(),
            pt: 0,
            pi: 0,
            freq: cores
                .iter()
                .filter_map(|c| F::new(&cf(c, "scaling_cur_freq")))
                .collect(),
            maxf: cores
                .iter()
                .filter_map(|c| rd(&cf(c, "cpuinfo_max_freq"))?.parse::<f64>().ok())
                .fold(0.0, f64::max)
                / 1e6,
            temp: ls("/sys/class/hwmon", |_| true)
                .iter()
                .find_map(|d| {
                    let b = format!("/sys/class/hwmon/{d}");
                    matches!(
                        rd(&format!("{b}/name")).as_deref(),
                        Some("coretemp" | "k10temp" | "cpu_thermal" | "soc_thermal")
                    )
                    .then(|| F::new(&format!("{b}/temp1_input")))?
                })
                .into_iter()
                .collect(),
            fans: fans(),
            gpus: gpus(&nv),
            nv,
        }
    }

    fn tick(&mut self, o: &mut String, ds: &str) {
        let mut b = [0u8; 256];
        let mut it = self
            .stat
            .read(&mut b)
            .split_whitespace()
            .skip(1)
            .map(|x| x.parse::<u64>().unwrap_or(0));
        let v: [u64; 5] = std::array::from_fn(|_| it.next().unwrap_or(0));
        let (idle, tot) = (v[3], v.iter().sum::<u64>());
        let (dt, di) = (
            tot.saturating_sub(self.pt) as f64,
            idle.saturating_sub(self.pi) as f64,
        );
        let cp = if self.pt != 0 && dt > 0.0 {
            100.0 * (dt - di) / dt
        } else {
            0.0
        };
        (self.pt, self.pi) = (tot, idle);
        let (s, n) = self
            .freq
            .iter()
            .filter_map(|f| f.p::<f64>())
            .fold((0.0, 0), |(s, n), v| (s + v, n + 1));
        let cf = if n > 0 { s / n as f64 / 1e6 } else { 0.0 };
        let ct = val(&self.temp).map_or(0.0, |t| t / 1e3);
        let mut m = [0u64; 4];
        for l in self.mem.read(&mut [0u8; 4096]).lines() {
            let mut p = l.split_whitespace();
            if let (Some(k), Some(v)) = (p.next(), p.next()) {
                if let Some(i) = ["MemTotal:", "MemAvailable:", "SwapTotal:", "SwapFree:"]
                    .iter()
                    .position(|&x| x == k)
                {
                    m[i] = v.parse::<u64>().unwrap_or(0) * 1024
                }
            }
        }
        let nv = &self.nv;
        for (p, g) in &mut self.gpus {
            g.fan = None;
            match p {
                Probe::Nv(d) => {
                    if let Some(n) = nv {
                        n.read(*d, g)
                    }
                }
                Probe::Amd(a) => a.read(g),
                Probe::Intel(i) => i.read(g),
            }
        }
        w!(
            o,
            r#"{{"cpu_percent":{cp:.2},"cpu_freq_ghz":{cf:.2},"cpu_total_freq_ghz":{:.2},"cpu_temp":{ct:.2},"mem_total":{},"mem_available":{},"swap_total":{},"swap_free":{},"cpu_fans":["#,
            self.maxf,
            m[0],
            m[1],
            m[2],
            m[3]
        );
        let mut dg = self
            .gpus
            .iter()
            .position(|(_, g)| matches!(g.vendor, "nvidia" | "amd") && g.fan.is_none());
        let mut k = 0;
        for (i, f) in self.fans.iter().enumerate() {
            let Some((rpm, pct, has)) = f.read() else {
                continue;
            };
            let pct = pct.clamp(0.0, 100.0);
            if let Some(d) = dg.filter(|_| f.gpu || (self.fans.len() >= 2 && i == 1)) {
                self.gpus[d].1.fan = Some((rpm, pct));
                dg = None;
                continue;
            }
            if k > 0 {
                o.push(',')
            }
            match (f.label.is_empty(), k) {
                (false, _) => w!(o, r#"{{"label":"{}""#, f.label),
                (true, 0) => w!(o, r#"{{"label":"Fan""#),
                (true, _) => w!(o, r#"{{"label":"Fan {}""#, k + 1),
            }
            w!(o, r#","rpm":{rpm},"percent":{pct:.2},"has_rpm":{has}}}"#);
            k += 1;
        }
        o.push_str("],\"gpus\":[");
        for (i, (_, g)) in self.gpus.iter().enumerate() {
            if i > 0 {
                o.push(',')
            }
            g.write(o);
        }
        w!(o, "],\"disks\":{ds}}}\n");
    }
}

fn set(k: &str, v: u64) {
    if v > 0 {
        match k {
            "interval" | "--interval" => IV.store(v, Relaxed),
            "disk" | "--disk-interval" => DIV.store(v, Relaxed),
            _ => {}
        }
    }
}

fn main() {
    for a in std::env::args().collect::<Vec<_>>().windows(2) {
        set(&a[0], a[1].parse().unwrap_or(0))
    }
    let main = std::thread::current();
    std::thread::spawn(move || {
        for l in std::io::stdin().lock().lines().map_while(Result::ok) {
            let mut p = l.split_whitespace();
            if let (Some(k), Some(v)) = (p.next(), p.next()) {
                set(k, v.parse().unwrap_or(0));
                main.unpark()
            }
        }
    });
    let mut w = Watcher::new();
    let (mut cur, mut prev, mut ds, mut dt) = (
        String::with_capacity(4096),
        String::with_capacity(4096),
        String::new(),
        None::<Instant>,
    );
    let mut out = std::io::stdout().lock();
    loop {
        if dt.is_none_or(|t| t.elapsed() >= Duration::from_millis(DIV.load(Relaxed))) {
            ds = disks();
            dt = Some(Instant::now())
        }
        cur.clear();
        w.tick(&mut cur, &ds);
        if cur != prev {
            if out.write_all(cur.as_bytes()).is_err() {
                return;
            }
            std::mem::swap(&mut cur, &mut prev);
        }
        let t = Instant::now();
        loop {
            let r = Duration::from_millis(IV.load(Relaxed)).saturating_sub(t.elapsed());
            if r.is_zero() {
                break;
            }
            std::thread::park_timeout(r);
        }
    }
}
