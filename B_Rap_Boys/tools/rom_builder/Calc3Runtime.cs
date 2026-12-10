// SPDX-License-Identifier: BSD-3-Clause
// Port of the donor CALC3 transform implementation. The pinned MAME reference
// and game data are supplied locally by the user; no tables are embedded.
using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Text;
using System.Text.RegularExpressions;

static class Calc3Runtime {
 const int Prefix = 0xF60000, McuOffset = 0x40000, McuSize = 0x20000;
 const int DataSize = 34474, TableCount = 44;
 const string RefHash = "1830f0202b0d6e4c71a1b01b27a0a09f9e8958618315c5aa267121e7b3decb68";
 const string EeHash = "37b6a13cf2cfa72fb299a73800ba9e1ae2308978c8a7ae706ba05612e1cad1a0";
 const string DataHexHash = "db1bcad7a3c29f90e947296b37c4ec218332b397be9214d48baf0e076c98c24d";
 const string MetaHexHash = "dedb66558fd646e49318709f0ea61cefa60e8940509f1478809d8f0cf00004fc";
 static int[] ParseNumbers(string row) {
  return Regex.Matches(row, @"(?<![\w])(?:-1|0x[0-9a-fA-F]+|\d+)").Cast<Match>()
   .Select(m=>m.Value.StartsWith("0x")?Convert.ToInt32(m.Value.Substring(2),16):Int32.Parse(m.Value)).ToArray();
 }
 static int[][] Keys(string text) {
  const string marker="static const int16_t f_calc3_keydata[0x100][0x40] =";
  int s=text.IndexOf(marker,StringComparison.Ordinal);
  if(s<0)throw new Exception("CALC3 reference does not contain the expected key table.");
  s=text.IndexOf('{',s+marker.Length);int depth=0,e=s;
  if(s<0)throw new Exception("CALC3 key table missing.");
  for(;e<text.Length;e++){if(text[e]=='{')depth++;if(text[e]=='}'&&--depth==0)break;}
  if(e==text.Length)throw new Exception("CALC3 key table incomplete.");
  var keys=Regex.Matches(text.Substring(s,e-s+1),@"\{([^{}]+)\}").Cast<Match>()
   .Select(m=>ParseNumbers(m.Groups[1].Value)).Where(r=>r.Length==64).ToArray();
  if(keys.Length!=256)throw new Exception("CALC3 reference table size does not match.");
  return keys;
 }
 static int[] Extra(string text,string name) {
  var m=Regex.Match(text,@"uint8_t\s+"+Regex.Escape(name)+@"\[\]\s*=\s*\{([^{}]+)\}");
  if(!m.Success)throw new Exception("CALC3 reference is missing an inline transform table.");
  var result=ParseNumbers(m.Groups[1].Value);
  if(result.Length!=(name=="extra"?31:30))throw new Exception("CALC3 inline transform table size does not match.");
  return result;
 }
 static int Rot(int v,int n){v&=255;n&=7;return ((v<<n)|(v>>(8-n)))&255;}
 static byte Transform(int src,int key,int ind,int i,int size,int sub,int alt,int shift,int[] extra,int[] extra2) {
  int pos=size>0?i%size:0, group=size>0?(i/size)&1:0, p=pos>>1;
  int ex=size>0&&p<extra.Length?extra[p]:0, ex2=size>0&&p<extra2.Length?extra2[p]:0;
  int d=src;
  if(size==0) {
   if(sub==1)d+=(i&1)!=0?key:-key;
   else if(sub==2)d+=(i&1)!=0?-key:key;
   else if(sub==3)d-=key;
   if(alt==0||alt==3)d=Rot(d,(i&1)!=0?shift:8-shift);
   else if(alt==1)d=Rot(d,8-shift);
   else if(alt==2)d=Rot(d,shift);
  } else if(sub==3&&alt==0) {
   d=src-ind;if((pos&1)==0)d-=ex;
  } else if(group==0) {
   if((pos&1)!=0)d=Rot(src-ind,shift);
   else d=Rot(sub==2?src+ind+ex:src-ind-ex,8-shift);
  } else {
   if((pos&1)==0)d=Rot(src-ind,shift);
   else d=Rot(sub==2?src+ex2:src-ex2,8-shift);
  }
  return (byte)(d&255);
 }
 static byte[] Eeprom(string path) {
  if(String.IsNullOrWhiteSpace(path)||!File.Exists(path))throw new Exception("Select a matching local 128-byte factory EEPROM dump or 64-word .hex file.");
  byte[] b=File.ReadAllBytes(path);
  if(b.Length==128&&Engine.Hash(b)==EeHash)return b;
  if(b.Length==128){var swapped=(byte[])b.Clone();for(int i=0;i<128;i+=2){swapped[i]=b[i+1];swapped[i+1]=b[i];}if(Engine.Hash(swapped)==EeHash)return swapped;}
  if(b.Length>4*1024*1024)throw new Exception("EEPROM input is too large.");
  string contents=File.ReadAllText(path);
  var factory=Regex.Match(contents,@"brapboys_default_eeprom\s*\[64\]\s*=\s*\{([^{}]+)\}");
  if(factory.Success){
   string row=Regex.Replace(factory.Groups[1].Value,@"//[^\r\n]*|/\*[\s\S]*?\*/","");
   int[] values=ParseNumbers(row);
   if(values.Length==64&&values.All(v=>v>=0&&v<=65535)){
    b=new byte[128];for(int i=0;i<64;i++){b[2*i]=(byte)values[i];b[2*i+1]=(byte)(values[i]>>8);}
    if(Engine.Hash(b)==EeHash)return b;
   }
   throw new Exception("MAME source EEPROM values do not match the tested World factory initialization.");
  }
  var words=Regex.Split(contents.Trim(),@"\s+");
  if(words.Length==64&&words.All(w=>Regex.IsMatch(w,@"^[0-9a-fA-F]{4}$"))){
   b=new byte[128];for(int i=0;i<64;i++){int w=Convert.ToInt32(words[i],16);b[2*i]=(byte)w;b[2*i+1]=(byte)(w>>8);}
   if(Engine.Hash(b)==EeHash)return b;
  }
  throw new Exception("EEPROM does not match the tested World factory initialization. No ROM was written.");
 }
 public static byte[] Append(byte[] prefix,string reference,string eeprom) {
  if(prefix.Length!=Prefix)throw new Exception("M14 prefix length mismatch.");
  if(String.IsNullOrWhiteSpace(reference)||!File.Exists(reference))throw new Exception("Select the pinned local MAME kaneko_calc3.cpp reference.");
  byte[] src=File.ReadAllBytes(reference);
  if(Engine.Hash(src)!=RefHash)throw new Exception("CALC3 source reference SHA-256 mismatch. Use the pinned version listed in README.");
  string text=File.ReadAllText(reference);var keys=Keys(text);var extra=Extra(text,"extra");var extra2=Extra(text,"extra2");
  byte[] rom=prefix.Skip(McuOffset).Take(McuSize).ToArray(), ee=Eeprom(eeprom);
  if(rom.Length!=McuSize||rom[0]!=TableCount)throw new Exception("Unexpected CALC3 MCU layout.");
  var data=new List<byte>(DataSize);var meta=new List<byte>(TableCount*6);
  var dataHex=new StringBuilder();var metaHex=new StringBuilder();
  int off=0,checksum=0;foreach(byte b in rom)checksum=(checksum+b)&65535;
  for(int tab=0;tab<TableCount;tab++){
   int at=1+off;if(at+3>=rom.Length)throw new Exception("CALC3 table header out of range.");
   int bso=rom[at],mode=rom[at+1],flags=rom[at+2],keyid=rom[at+3];
   int shift=(flags>>4)&15, sub=flags&3,alt=(flags>>2)&3,ins=Math.Max(0,bso-3);
   int q=at+bso+1,ib=at+4;if(q+1>=rom.Length)throw new Exception("CALC3 table length out of range.");
   int len=rom[q]|(rom[q+1]<<8),start=data.Count;
   if(q+2+len>rom.Length||start+len>DataSize)throw new Exception("CALC3 table data out of range.");
   for(int i=0;i<len;i++){
    int ind=ins!=0?rom[ib+i%ins]:0,key=ins!=0?0:keys[keyid][i&63];
    byte b=Transform(rom[q+2+i],key,ind,i,ins,sub,alt,shift,extra,extra2);
    data.Add(b);dataHex.Append(b.ToString("x2")).Append('\n');
   }
   ulong word=((ulong)start<<24)|((ulong)len<<8)|(ulong)(uint)mode;
   for(int i=0;i<6;i++)meta.Add((byte)(word>>(8*i)));
   metaHex.Append(start.ToString("x5")).Append(len.ToString("x4")).Append(mode.ToString("x2")).Append('\n');
   off+=bso+1+len+2;
  }
  if(data.Count!=DataSize||meta.Count!=264||
     Engine.Hash(Encoding.ASCII.GetBytes(dataHex.ToString()))!=DataHexHash||
     Engine.Hash(Encoding.ASCII.GetBytes(metaHex.ToString()))!=MetaHexHash)
   throw new Exception("CALC3 runtime tables do not match the tested M14 reference. " + data.Count + "/"+meta.Count+" "+Engine.Hash(Encoding.ASCII.GetBytes(dataHex.ToString()))+" "+Engine.Hash(Encoding.ASCII.GetBytes(metaHex.ToString())));
  using(var ms=new MemoryStream()){
   ms.Write(prefix,0,prefix.Length);byte[] d=data.ToArray(),m=meta.ToArray();
   ms.Write(d,0,d.Length);ms.Write(m,0,m.Length);ms.Write(ee,0,ee.Length);
   ms.WriteByte((byte)checksum);ms.WriteByte((byte)(checksum>>8));
   return ms.ToArray();
  }
 }
}
