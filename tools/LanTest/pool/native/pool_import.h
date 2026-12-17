#pragma once
static void* patch(HMODULE module,const char* symbol,WORD ordinal,void* replacement){
 if(!module)return nullptr;BYTE* base=(BYTE*)module;
 auto nt=(IMAGE_NT_HEADERS*)(base+((IMAGE_DOS_HEADER*)base)->e_lfanew);
 DWORD rva=nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT].VirtualAddress;if(!rva)return nullptr;
 for(auto d=(IMAGE_IMPORT_DESCRIPTOR*)(base+rva);d->Name;++d){
  if(!d->OriginalFirstThunk)continue;
  const char* lib=(char*)(base+d->Name);
  bool socketLib=!_stricmp(lib,"ws2_32.dll")||!_stricmp(lib,"wsock32.dll");
  auto names=(IMAGE_THUNK_DATA*)(base+d->OriginalFirstThunk);auto slots=(IMAGE_THUNK_DATA*)(base+d->FirstThunk);
  for(;names->u1.AddressOfData;++names,++slots){
   bool match=IMAGE_SNAP_BY_ORDINAL(names->u1.Ordinal)?(ordinal && socketLib && IMAGE_ORDINAL(names->u1.Ordinal)==ordinal):!strcmp((char*)((IMAGE_IMPORT_BY_NAME*)(base+names->u1.AddressOfData))->Name,symbol);
   if(!match)continue;void* old=(void*)slots->u1.Function;if(old==replacement)return nullptr;
   DWORD protection;if(!VirtualProtect(&slots->u1.Function,sizeof(void*),PAGE_READWRITE,&protection))return nullptr;
   InterlockedExchange((LONG*)&slots->u1.Function,(LONG)replacement);DWORD unused;VirtualProtect(&slots->u1.Function,sizeof(void*),protection,&unused);return old;
  }
 }
 return nullptr;
}
