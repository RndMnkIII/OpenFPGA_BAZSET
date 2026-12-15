import pathlib,json,xml.etree.ElementTree as ET
r=pathlib.Path(__file__).resolve().parent.parent
out=r/"metadata_NOT_INSTALLABLE";out.mkdir(exist_ok=True)
def put(p,x):
    p.parent.mkdir(parents=True,exist_ok=True);p.write_text(json.dumps(x,indent=2)+"\n")
for mra in sorted((r/"verification/mra").glob("*.mra")):
    m=ET.parse(mra).getroot(); name=m.findtext("setname"); title=m.findtext("name")
    portrait="vertical" in m.findtext("rotation","").lower()
    ident=int(m.find("./rom[@index='1']/part").text,16)
    if ident in (7,8):
        keys=[("a","Right stick: Right",0),("b","Right stick: Down",1),("x","Right stick: Up",2),("y","Right stick: Left",3)]
    else:
        names=m.find("buttons").attrib["names"].split(",")
        keys=[("a",names[0],0)]
        if names[1] not in ("-",""):keys.append(("b",names[1],1))
    keys += [("start","Start",6),("select","Coin",7)]
    core=out/"Cores"/f"bazset.DoCastle_{name}"
    put(core/"core.json",{"core":{"magic":"APF_VER_1","metadata":{"platform_ids":[name],"shortname":title,"description":title+" (Universal)","author":"bazset (local platform adapter); board upstream: Meathax","url":"https://github.com/meathax/meatsauce","version":"0.0.1-dev","date_release":"2026-12-12"},"framework":{"target_product":"Analogue Pocket","version_required":"1.1","sleep_supported":False,"dock":{"supported":False,"analog_output":False},"hardware":{"link_port":False,"cartridge_adapter":-1}},"cores":[{"name":"default","id":0,"filename":"bitstream.rbf_r"}]}})
    put(core/"data.json",{"data":{"magic":"APF_VER_1","data_slots":[{"name":title+" ROM","id":16,"required":True,"parameters":8,"extensions":["rom"],"size_exact":0x48408,"size_maximum":0x48408,"address":"0x10000000","filename":name+".rom"}]}})
    put(core/"video.json",{"video":{"magic":"APF_VER_1","scaler_modes":[{"width":240,"height":192,"aspect_w":4,"aspect_h":3,"rotation":270 if portrait else 0,"mirror":0}]}})
    put(core/"input.json",{"input":{"magic":"APF_VER_1","controllers":[{"type":"default","mappings":[{"key":"pad_btn_"+k,"name":n,"id":i} for k,n,i in keys]}]}})
    print(name, "portrait" if portrait else "landscape", "slot16",0x48408, "controls", keys)
