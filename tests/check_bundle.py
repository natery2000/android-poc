"""Release bundle integrity, device ABI and 16 KiB native segment check."""
import sys,struct,zipfile,re
from pathlib import Path
p=Path(sys.argv[1])
with zipfile.ZipFile(p) as z:
    assert z.testzip() is None
    libs=[n for n in z.namelist() if n.startswith("base/lib/") and n.endswith(".so")]
    assert libs and {n.split("/")[2] for n in libs}=={"arm64-v8a"},libs
    for name in libs:
        data=z.read(name)
        assert data[:5]==b"\x7fELF\x02",name
        off=struct.unpack_from("<Q",data,32)[0]
        size,count=struct.unpack_from("<HH",data,54)
        align=[struct.unpack_from("<Q",data,off+i*size+48)[0] for i in range(count) if struct.unpack_from("<I",data,off+i*size)[0]==1]
        assert align and min(align)>=16384,(name,align)
        print(name,align)
manifest=Path(sys.argv[2]).read_text()
assert 'package="com.natery2000.gravenwake"' in manifest
assert re.search(r'android:targetSdkVersion="36"',manifest)
assert 'android:debuggable="true"' not in manifest
assert 'android.permission.INTERNET' not in manifest
print("Signed bundle native ABI, target SDK, no debug flag or INTERNET permission, and 16 KiB ELF alignment verified.")
