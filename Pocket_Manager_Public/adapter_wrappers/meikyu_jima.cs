// BAZSET local-file Meikyu Jima conversion adapter. No embedded game data and no network access.
// Recipe matches Meikyu_Jima_ROM_Builder.py; input is a user-supplied original Japanese arcade ZIP.
using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Security.Cryptography;
class MeikyuJimaAdapter {
    static readonly int[] Sizes = {0x8000,0x10000,0x10000,0x10000,0x10000,0x10000,0x10000,0x40000,0x40000};
    static readonly uint[] Crcs = {0x9cef394aU,0xd9bcf4cdU,0x54a0abe1U,0xbbcf3582U,0x54762956U,0x975585c5U,0x49d9936dU,0x7fb0c58fU,0x3a189205U};
    static uint Crc(byte[] bytes) {
        uint c=0xffffffffU;
        foreach(byte b in bytes) {
            c ^= b;
            for(int i=0;i<8;i++) c=(c>>1)^((c&1)!=0 ? 0xedb88320U : 0U);
        }
        return c^0xffffffffU;
    }
    static byte[] ReadExact(ZipArchiveEntry entry,int size) {
        var r=new byte[size];
        using(var s=entry.Open()) {
            int offset=0;
            while(offset<size) {int n=s.Read(r,offset,size-offset); if(n==0)throw new InvalidDataException("Truncated ZIP member.");offset+=n;}
            if(s.ReadByte()!=-1)throw new InvalidDataException("Unexpected ZIP member size.");
        }
        return r;
    }
    static byte[][] Load(string input) {
        var chips=new byte[9][];
        using(var z=ZipFile.OpenRead(input)) {
            for(int i=0;i<Sizes.Length;i++) {
                foreach(var f in z.Entries.Where(e=>e.Length==Sizes[i]&&!String.IsNullOrEmpty(e.Name))) {
                    var data=ReadExact(f,Sizes[i]);
                    if(Crc(data)!=Crcs[i])continue;
                    if(chips[i]!=null)throw new InvalidDataException("Ambiguous Japanese chip "+(i+1));
                    chips[i]=data;
                }
                if(chips[i]==null)throw new InvalidDataException("Missing verified original Japanese chip "+(i+1));
            }
        }
        return chips;
    }
    static void SortWeave(byte[] outp,int baseAddr,byte[] a,byte[] b,int width,int rot) {
        int mask=(1<<width)-1;
        for(int i=0;i<a.Length*2;i++) {
            int field=(i>>1)&mask;
            int dest=(i&~(mask<<1))|((((field<<rot)|(field>>(width-rot)))&mask)<<1);
            outp[baseAddr+dest]=(i&1)==0?a[i>>1]:b[i>>1];
        }
    }
    static int Main(string[] args) {
        try {
            if(args.Length!=2)throw new ArgumentException("Usage: meikyu_jima.exe ORIGINAL_JAPANESE_ZIP OUTPUT_ROM");
            if(File.Exists(args[1]))throw new IOException("Output already exists; refusing overwrite.");
            var c=Load(args[0]);var data=new byte[0xf0000];
            Buffer.BlockCopy(c[0],0,data,0,0x8000);
            Buffer.BlockCopy(c[1],0,data,0x8000,0x10000);
            Buffer.BlockCopy(c[2],0,data,0x18000,0x10000);
            for(int i=0x28000;i<0x30000;i++)data[i]=255;
            Buffer.BlockCopy(c[3],0,data,0x30000,0x10000);
            Buffer.BlockCopy(c[4],0,data,0x40000,0x10000);
            SortWeave(data,0x50000,c[5],c[6],4,1);
            SortWeave(data,0x70000,c[7],c[8],6,2);
            using(var s=SHA256.Create()) {
                var hash=BitConverter.ToString(s.ComputeHash(data)).Replace("-","").ToLowerInvariant();
                if(hash!="4e1fe2b164697a21b421762e94e5887e2bb5fa8f7a7bf03ac0b0a33c3c211b64")throw new InvalidDataException("Japanese board image checksum mismatch.");
            }
            using(var output=new FileStream(args[1],FileMode.CreateNew,FileAccess.Write))output.Write(data,0,data.Length);
            Console.WriteLine("Verified 983040-byte original Japanese board image.");return 0;
        } catch(Exception ex){Console.Error.WriteLine(ex.Message);return 1;}
    }
}
