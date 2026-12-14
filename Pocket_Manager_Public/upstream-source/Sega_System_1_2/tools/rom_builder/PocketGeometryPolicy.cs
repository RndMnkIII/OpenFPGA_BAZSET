using System;
using System.Collections.Generic;
using System.Security.Cryptography;
internal static class PocketGeometryPolicy{
 static readonly Dictionary<string,string[]> Policy=new Dictionary<string,string[]>(StringComparer.OrdinalIgnoreCase){
 {"4dwarrio",new string[]{"dff58ee920325cc080b18544347e41d5a26da14f1188e0db6be76f393937dfb5","5d79d46dc469655639c9964dc25fdaca6fd5dbe1bda2c3247ab8c0dc6a9697bc","a5c808d3867215f683a1620f5d3d8581a9c1dd9174133b120a903b8afe085e40","04000000"}},
 {"imsorry",new string[]{"6630dec308d632c52060ad61e96cd27d1ec6bbdbe1d47f505c0eb816edb840f3","ffe8716098d122ebe8d7d659baaf0888bd76209176f40fb484bc61a5b9d06198","f616da980a6fd6fec2186c74a8ec6c61d1b8011973cd0aa0f1b8b2a616954b2e","04000000"}},
 {"imsorryj",new string[]{"a1ac5a0e6fb6ade7f1e89a84670b75c807701917e22668755ebd80fb237fb530","e2f9917ad3ab1c6af3a50e4c4dc312f39ef4ccae6c7e05c5f4d3dd7648856d09","0f0ac69787d1cf1327d8862da68ce751835b4b764b0cf1efeb30d863cf1d4ac2","04000000"}},
 {"upndown",new string[]{"edd06cfb8818dee1e7af37a94931f6b6fcfb68f6a2699369d1b8974ceffa909b","3926113101864cf5e4f94ee33debb18bfac173214c8f49d9675e30d754eea7da","7496638284a500b48ebd46db08b7a3382a4593d34dc7a8302c4abd9336e58320","06000000"}},
 {"upndownu",new string[]{"964b99914c7bdb95840dd267cb606a028cc827ab9fd8befa127152581d99ff35","fb31e677f01172493a52ff75c7b05d3d708e485463cea276b0489323bd019743","1fb3295bb77d477f4c198ca0c1a2600a732ff8bfbde2674d5bb1c0b5e550b9f8","06000000"}},
 {"wbdeluxe",new string[]{"2d13b8101950449cfeb43d294a156867155e7a1883ace0cb7982c9934c144345","5d2af51225db435815de98f0a46c8b9bab961029ba50d1a7f0c23f200a38cb7e","9b4d06025581af2b9c7b5ca5b077a6c2799717ec6e833882803e528dbadc5fc5","840000a1"}},
 {"wboy",new string[]{"e651cbe4345d1561183d2695a1931034f924df4aa67a13d55ee2d3a4ea519f92","96587084ae175d30aecf68498df7c2b0ff75ec01daabe69efa7b440bf3bb10b2","c1d1e6092c2436b58780d8f0536d6c8ec2eedde8bfaef570ab7feb291ba3d2b0","840000a1"}},
 {"wboy2",new string[]{"3cc2d17ff5a6209a743f695548201fdc1b277b057abc7a0a7c72ab2cdfcaba52","0e09e288365f314d06de382667b4689b8e3502f0639b437340ebb25175ed8019","e92d80d1cd2fe28f97f4848734632ee16a57d8db46680df55623913f0ec8c38d","840000a1"}},
 {"wboy3",new string[]{"14e11d6af4444bab19b5c233d1ce63b2741440aef4e1f97924fde100a6c898f3","3d8c9ded3cc445c258a27a87dc7c729cf5e14e03a9f1aefe4eac14f5576a9ea3","8b3bbc795ee468b8b34245321ea3328faee869a2cc758f7420f6f72fe145277e","840000a1"}},
 {"wboy4",new string[]{"36b471b5759752cae5fb5aa6b7e80e272d02a702408f4b7136850db4723bc8e8","7dfba5cdc91b215ec0e46fb5ff426c61bd56692119d320d6f072a00d78d150cf","0267956769755aa28e40a13fcde93d228c11a7526c66ad1472281d7965779b6f","840000a1"}},
 {"wboyo",new string[]{"0fc232aa0c99b33acb631b03f9f79458776c48b79580fcb44d7f8709930a091a","a23a6ea4d2c8aa9124c92aca354dcb72d508b821e387f5b4a713ce1979d2b8d4","c2f3dce75f97b6e6f06507e430dda6260d73ea7dbdc59ec103bd2085d0a16ae8","840000a1"}},
 {"wboyu",new string[]{"3131b003caa89291afb5694b110325fa6bbc52c37400998e6d95d41a2287122e","68ed7e911dc45fe25f1d0a18c94a8e7d9d800801b56acbcdfa5c5443d193feb1","cab2dd589ec16c15aa43b13f4696d64c4d2a05d11ff50f90575745d0f1664913","840000a1"}}
 };
 private static string Hash(byte[] b){using(var h=SHA256.Create()){return BitConverter.ToString(h.ComputeHash(b)).Replace("-","").ToLowerInvariant();}}
 public static byte[] Apply(string setname,string fingerprint,byte[] packed,out bool changed){
  changed=false; string[] p; if(!Policy.TryGetValue(setname,out p))return packed;
  if(fingerprint!=p[0]||packed.Length!=524296||packed[0]!=83||packed[1]!=49||BitConverter.ToString(packed,2,4).Replace("-","").ToLowerInvariant()!=p[3]||Hash(packed)!=p[1])
   throw new Exception("Geometry policy: unapproved original profile or post-decrypt SHA256");
  byte[] result=(byte[])packed.Clone();result[2]=(byte)(result[2]&251);
  if(Hash(result)!=p[2])throw new Exception("Geometry policy: corrected SHA256 mismatch");
  changed=true;return result;
 }
}
