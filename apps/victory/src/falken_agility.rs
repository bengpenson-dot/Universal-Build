pub fn check() -> anyhow::Result<()> {
    use std::ffi::c_void;
    use std::ptr::{null, null_mut};
    #[repr(C)]
    struct Guid { a: u32, b: u16, c: u16, d: [u8; 8] }
    #[repr(C)]
    struct Desc { parameter_count: u32, parameters: *const c_void,
        sampler_count: u32, samplers: *const c_void, flags: u32 }
    #[repr(C)]
    struct VersionedDesc { version: u32, desc: Desc }
    #[link(name = "d3d12")]
    unsafe extern "system" {
        fn D3D12CreateDevice(adapter: *const c_void, level: u32, iid: *const Guid, device: *mut *mut c_void) -> i32;
        fn D3D12SerializeVersionedRootSignature(desc: *const VersionedDesc, blob: *mut *mut c_void, error: *mut *mut c_void) -> i32;
    }
    #[link(name = "kernel32")]
    unsafe extern "system" {
        fn GetModuleHandleW(name: *const u16) -> *mut c_void;
        fn GetModuleFileNameW(module: *mut c_void, path: *mut u16, count: u32) -> u32;
    }
    unsafe fn release(ptr: *mut c_void) {
        if !ptr.is_null() {
            // SAFETY: successful COM outputs expose IUnknown::Release at slot 2.
            let table = unsafe { *(ptr as *const *const usize) };
            let call: unsafe extern "system" fn(*mut c_void) -> u32 = unsafe { std::mem::transmute(*table.add(2)) };
            unsafe { call(ptr) };
        }
    }
    let iid = Guid { a: 0x189819f1, b: 0x1db6, c: 0x4b57, d: [0xbe,0x54,0x18,0x21,0x33,0x9b,0x85,0xf7] };
    let mut device = null_mut();
    // SAFETY: null adapter selects the default adapter; IID and output are valid.
    let hr = unsafe { D3D12CreateDevice(null(), 0xb000, &iid, &mut device) };
    let made_device = !device.is_null();
    unsafe { release(device); }
    anyhow::ensure!(hr >= 0 && made_device, "D3D12CreateDevice failed: {:#x}", hr as u32);
    let name: Vec<u16> = "D3D12Core.dll".encode_utf16().chain([0]).collect();
    let mut path = [0u16; 2048];
    let module = unsafe { GetModuleHandleW(name.as_ptr()) };
    anyhow::ensure!(!module.is_null(), "D3D12Core.dll not loaded");
    let len = unsafe { GetModuleFileNameW(module, path.as_mut_ptr(), path.len() as u32) } as usize;
    anyhow::ensure!(len > 0 && len < path.len(), "Could not identify D3D12Core.dll path");
    println!("D3D12 runtime: {}", String::from_utf16_lossy(&path[..len]));
    for flags in [0x401, 0xc00, 0xc01] {
        let desc = VersionedDesc { version: 2, desc: Desc { parameter_count: 0, parameters: null(), sampler_count: 0, samplers: null(), flags } };
        let (mut blob, mut error) = (null_mut(), null_mut());
        let hr = unsafe { D3D12SerializeVersionedRootSignature(&desc, &mut blob, &mut error) };
        let made_blob = !blob.is_null();
        unsafe { release(blob); release(error); }
        anyhow::ensure!(hr >= 0 && made_blob, "Root signature {flags:#x} rejected: {:#x}", hr as u32);
        println!("PASS root-signature flags {flags:#x}");
    }
    Ok(())
}
