#define NOMINMAX
#include <windows.h>
#include <d3d12.h>
#include <cstdio>
#include <string>
#include <mutex>
#include "opennr_rr_api.h"
static OnrRrApi4 api{};
static auto& core=api.v3.v2.v1;
static decltype(&OnrRrNotifyD3d12ListReset) lr;
static decltype(&OnrRrNotifyD3d12AllocatorReset) ar;
static decltype(&OnrRrNotifyD3d12ListReleased) ld;
static decltype(&OnrRrNotifyD3d12AllocatorReleased) ad;
static std::wstring dir;
extern "C" bool ot_load(){
 static const bool ok=[](){
  wchar_t name[32768]; if(!GetModuleFileNameW(nullptr,name,32768))return false;
  dir=std::wstring(name);dir.resize(dir.find_last_of(L"\\/")+1);
  auto m=LoadLibraryExW((dir+L"OtterRR.asi").c_str(),nullptr,LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR|LOAD_LIBRARY_SEARCH_DEFAULT_DIRS);
  if(!m)return false;
  auto get=(decltype(&OnrRrGetApi))GetProcAddress(m,"OnrRrGetApi");
  lr=(decltype(lr))GetProcAddress(m,"OnrRrNotifyD3d12ListReset");
  ar=(decltype(ar))GetProcAddress(m,"OnrRrNotifyD3d12AllocatorReset");
  ld=(decltype(ld))GetProcAddress(m,"OnrRrNotifyD3d12ListReleased");
  ad=(decltype(ad))GetProcAddress(m,"OnrRrNotifyD3d12AllocatorReleased");
  return get && lr && ar && ld && ad && !get(4,&core) && api.Record;
 }();return ok;
}
extern "C" void ot_event(int op,void* a,void* b){
 switch(op){case 0:lr(a,b);break;case 1:ar(a);break;case 2:ld(a);break;case 3:ad(a);break;}
}
extern "C" int ot_record(ID3D12GraphicsCommandList* l,void** tex,unsigned* dims,float* params,unsigned flags,float* matrix){
 static std::mutex lock; std::lock_guard<std::mutex> guard(lock);
 static void* ctx=nullptr;
 static unsigned w,h,x,y;
 static bool bad=false;
 if(bad)return -1;
 auto fail=[](const char* stage,int code){
  char msg[2048]={};core.GetLastError(msg,sizeof(msg));fprintf(stderr,"OtterRR %s failed %d %s\n",stage,code,msg);bad=true;return -1;};
 if(!ctx){
  ID3D12Device* dev=nullptr;if(FAILED(l->GetDevice(IID_PPV_ARGS(&dev))))return -1;
  auto path=dir+L"dlss\\nvngx_dlssd.dll",data=dir+L"OtterRR",cache=dir+L"rr-cache",log=dir+L"rr.log";
  CreateDirectoryW(cache.c_str(),nullptr);
  OnrRrCreateInfo i{};i.size=sizeof(i);i.d3d12_device=dev;
  i.max_render_width=w=dims[0];i.max_render_height=h=dims[1];i.output_width=x=dims[2];i.output_height=y=dims[3];
  i.backend=ONR_RR_BACKEND_CHOICE_D3D12;i.dlssd_path=path.c_str();i.data_dir=data.c_str();i.cache_dir=cache.c_str();i.log_path=log.c_str();
  auto luid=dev->GetAdapterLuid();int r=core.Check(&luid,path.c_str());
  if(!r)r=core.Create(&i,&ctx);dev->Release();
  if(r||!ctx)return fail("initialization",r);
  unsigned backend=0;if(api.GetBackend(ctx,&backend)||backend!=ONR_RR_BACKEND_D3D12)return fail("backend",backend);
  fprintf(stderr,"OtterRR D3D12 ready %ux%u -> %ux%u\n",w,h,x,y);
 }
 if(w!=dims[0]||h!=dims[1]||x!=dims[2]||y!=dims[3])return -1;
 OnrRrFrame f{};f.size=sizeof(f);f.flags=flags;f.render_width=w;f.render_height=h;
 f.jitter_x=params[0];f.jitter_y=params[1];f.mv_scale_x=params[2];f.mv_scale_y=params[3];
 if(matrix)memcpy(f.world_to_view,matrix,64);
 auto input=[&](int n){return OnrRrTexture{tex[n],uint32_t(n>=4?D3D12_RESOURCE_STATE_ALL_SHADER_RESOURCE:D3D12_RESOURCE_STATE_NON_PIXEL_SHADER_RESOURCE),0,0};};
 f.color=input(0);f.depth=input(1);f.motion=input(2);f.output={tex[3],D3D12_RESOURCE_STATE_UNORDERED_ACCESS,0,0};
 f.diffuse_albedo=input(4);f.specular_albedo=input(5);f.normals=input(6);
 if(tex[7])f.specular_hit_distance=input(7);
 void* job=nullptr;int r=api.Record(ctx,&f,l,0,nullptr,&job);
 if(r||job)return fail("record",r);
 return 0;
}

