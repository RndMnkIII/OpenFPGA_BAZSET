using System;
using System.Net;
class TimedWebClient:WebClient {protected override WebRequest GetWebRequest(Uri address){var r=base.GetWebRequest(address);r.Timeout=18000;r.CachePolicy=new System.Net.Cache.RequestCachePolicy(System.Net.Cache.RequestCacheLevel.NoCacheNoStore);var h=r as HttpWebRequest;if(h!=null)h.ReadWriteTimeout=30000;return r;}}