"""Run reproducible synthetic openFPGA interface checks, not a gameplay test."""
from pathlib import Path
import argparse, hashlib, json, re, subprocess, sys, tempfile, time

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--iverilog", default="iverilog")
    parser.add_argument("--vvp", default="vvp")
    parser.add_argument("--donor",type=Path,help="local compatible APF donor Pocket directory")
    parser.add_argument("--require-host-tests",action="store_true")
    parser.add_argument("--receipt",type=Path)
    parser.add_argument("--min-python-tests",type=int,default=138,
                        help="refuse an accidentally shortened test suite")

    args=parser.parse_args()
    base=Path(__file__).resolve().parent
    if args.min_python_tests < 1:
        parser.error("--min-python-tests must be positive")
    rows=[]
    python_count=0
    donor_hashes={}
    source_hashes={p.name: hashlib.sha256(p.read_bytes()).hexdigest()
                   for p in sorted(base.iterdir()) if p.is_file() and p.suffix in (".py", ".sv")}
    def run(name, command, expect=None, python_suite=False):
        nonlocal python_count
        start=time.monotonic()
        try:
            cp=subprocess.run([str(x) for x in command], cwd=base, capture_output=True,
                              text=True, encoding="utf-8", errors="replace", timeout=120)
            output=cp.stdout+cp.stderr
            status=cp.returncode
        except (OSError, subprocess.TimeoutExpired) as exc:
            output=str(exc)
            status=-1
        ok=status==0 and (expect is None or expect in output)
        if python_suite:
            match=re.search(r"(?m)^Ran (\d+) tests? in ",output)
            python_count=int(match.group(1)) if match else 0
            ok=ok and python_count>=args.min_python_tests and bool(re.search(r"(?m)^OK\s*$",output))
        rows.append({"name":name,"pass":ok,"exit":status,"seconds":round(time.monotonic()-start,3),
                     "summary":output.strip()[-1500:]})
        print(("PASS" if ok else "FAIL")+": "+name)
        if not ok:
            print(output)
        return ok
    common=["external_word_store.sv","apf_external_asset_adapter.sv"]
    with tempfile.TemporaryDirectory(prefix="bazset_platform_verify_") as temp:
        out=Path(temp)/"fixture.vvp"
        def hdl(name, top, sources, params=(), extra=()):
            cmd=[args.iverilog,"-g2012","-s",top,"-o",out]
            cmd.extend("-P"+top+"."+p for p in params)
            cmd.extend(base/s for s in sources)
            cmd.extend(extra)
            if run(name+" compile",cmd):
                run(name+" simulate",[args.vvp,out],"PASS:")
            else:
                rows.append({"name":name+" simulate","pass":False,"exit":None,
                             "seconds":0,"summary":"blocked by compilation failure"})
        run("Python synthetic interface tests",[sys.executable,"-B","-m","unittest","discover","-v"],python_suite=True)
        hdl("Asset byte-loader","tb_asset_loader_fixture",["asset_loader_fixture.sv","tb_asset_loader_fixture.sv"])
        hdl("Dual-clock word store","tb_external_word_store",["external_word_store.sv","tb_external_word_store.sv"])
        for b,c in ((5,7),(3,11),(11,3),(5,5)):
            hdl(f"One-slot {b}/{c}","tb_apf_external_asset_adapter",common+["tb_apf_external_asset_adapter.sv"],[f"B_HALF={b}",f"C_HALF={c}"])
            hdl(f"Two-slot {b}/{c}","tb_apf_two_asset_barrier",common+["apf_two_asset_barrier.sv","tb_apf_two_asset_barrier.sv"],[f"BH={b}",f"CH={c}"])
        for b,c in ((3,31),(5,7),(31,3),(5,5)):
            hdl(f"Rapid reset {b}/{c}","tb_apf_rapid_reset",
                common+["tb_apf_rapid_reset.sv"],[f"B_HALF={b}",f"C_HALF={c}"])
        for b,c in ((3,11),(5,7),(11,3),(5,5)):
            hdl(f"Two-slot reset/reload {b}/{c}","tb_p006_two_slot_reset_reload",
                common+["apf_two_asset_barrier.sv","tb_p006_two_slot_reset_reload.sv"],
                [f"BH={b}",f"CH={c}"])
        for words,byte_count,a,b in ((13,4,3,11),(13,4,11,3),(16,2,5,5),(1,1,5,7)):
            hdl(f"Generic byte RAM {words}/{byte_count} clocks {a}/{b}","tb_pocket_byte_ram",
                ["pocket_byte_ram.sv","tb_pocket_byte_ram.sv"],
                [f"WORDS={words}",f"BYTES={byte_count}",f"AH={a}",f"BH={b}"])
        if args.donor:
            donor=args.donor.resolve()
            files=[donor/"apf/src/fpga/core/core_bridge_cmd.v",
                   donor/"apf/src/fpga/apf/common.v",
                   donor/"verification/apf_scaffold/sim_primitives.sv"]
            if not all(p.is_file() for p in files):
                parser.error("Required donor APF command RTL or simulation model not found")
            donor_hashes={p.relative_to(donor).as_posix():hashlib.sha256(p.read_bytes()).hexdigest()
                          for p in files}
            for little in (0,1):
                hdl(f"Actual handler one-slot endian {little}","tb_apf_command_asset_integration",
                    common+["tb_apf_command_asset_integration.sv"],[f"LITTLE={little}"],files)
                hdl(f"Actual handler two-slot endian {little}","tb_apf_two_slot_command_integration",
                    common+["apf_two_asset_barrier.sv","tb_apf_two_slot_command_integration.sv"],
                    [f"LITTLE={little}"],files)
            for little in (0,1):
                for c in (101,151):
                    hdl(f"Actual handler rapid two-slot endian {little} C_HALF {c}",
                        "tb_apf_two_slot_rapid_commands",
                        common+["apf_two_asset_barrier.sv","tb_apf_two_slot_rapid_commands.sv"],
                        [f"LITTLE={little}",f"C_HALF={c}"],files)
        elif args.require_host_tests:
            parser.error("--donor is required for actual host-command tests")
        else:
            print("SKIP: Actual host-command handler tests (no donor supplied)")
    result={"scope":"synthetic platform interface only; not a playable hardware or release qualification",
            "host_tests_included":bool(args.donor),"python_tests_run":python_count,
            "source_sha256":source_hashes,"donor_source_sha256":donor_hashes,"checks":len(rows),
            "passed":sum(r["pass"] for r in rows),"results":rows}
    if args.receipt:
        args.receipt.write_text(json.dumps(result,indent=2)+"\n",encoding="utf-8",newline="\n")
    print(f"{result['passed']}/{result['checks']} compile/test checks passed")
    return 0 if result["passed"]==result["checks"] else 1

if __name__=="__main__":
    sys.exit(main())
