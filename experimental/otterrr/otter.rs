use std::{ffi::c_void,sync::{OnceLock,atomic::{AtomicU64,AtomicBool,Ordering::Relaxed}}};
use windows::{core::Interface,Win32::Graphics::Direct3D12::{ID3D12Resource,ID3D12CommandAllocator}};
type Ptr=*mut c_void;
unsafe extern "C" {
 fn ot_load()->bool;
 fn ot_event(op:i32,a:Ptr,b:Ptr);
 fn ot_record(list:Ptr,tex:*const Ptr,dims:*const u32,params:*const f32,flags:u32,matrix:*const f32)->i32;
}
pub fn enabled()->bool{
 static ON:OnceLock<bool>=OnceLock::new();
 *ON.get_or_init(||{
  if std::env::var("LARP_OTTER").as_deref()!=Ok("1"){return false;}
  let ok=unsafe{ot_load()}; tracing::info!(ok,"OtterRR API 4");ok
 })
}
pub fn event<T:Interface>(op:i32,item:&T,alloc:Option<&ID3D12CommandAllocator>){
 if enabled(){unsafe{ot_event(op,item.as_raw(),alloc.map_or(std::ptr::null_mut(),Interface::as_raw))}}
}
static PREV:AtomicBool=AtomicBool::new(false);
pub fn fallback_reset()->bool{PREV.swap(false,Relaxed)}
pub fn record(list:&crate::host::HostList,flags:u32,r:[u32;2],o:[u32;2],j:[f32;2],m:[f32;2],reset:bool,h:[&ID3D12Resource;4])->bool{
 if !enabled(){return false}
 static N:AtomicU64=AtomicU64::new(0);
 static GOOD:AtomicU64=AtomicU64::new(0);
 let n=N.fetch_add(1,Relaxed);
 if n%120==0 { tracing::info!(n,recorded=GOOD.load(Relaxed),compute=list.compute,flags,"OtterRR dispatch"); }
 let Some(g)=crate::rr::gather(list,r,flags,Some(h[0])) else{return false};
 if !g.converted|| !g.packed{return false}
 let tex=[h[0].as_raw(),h[1].as_raw(),h[2].as_raw(),h[3].as_raw(),g.albedo.as_raw(),g.specular.as_raw(),g.normals.as_raw(),g.hit.as_ref().map_or(std::ptr::null_mut(),Interface::as_raw)];
 let f=18 | u32::from(reset|| !PREV.load(Relaxed)) | ((flags & 4)<<1) | ((flags & 8)>>1);
 let rc=unsafe{ot_record(list.list.as_raw(),tex.as_ptr(),[r[0],r[1],o[0],o[1]].as_ptr(),[j[0],j[1],m[0],m[1]].as_ptr(),f,g.view.as_ref().map_or(std::ptr::null(),|v|v.world_to_view.as_ptr().cast()))};
 list.hold(Box::new(g));
 if rc!=0{return false}
 PREV.store(true,Relaxed);
 if GOOD.fetch_add(1,Relaxed)==0{tracing::info!("OtterRR recorded first frame");}
 crate::rr::eval_succeeded();true
}

