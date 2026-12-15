#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-3-Clause
# Mathematical adaptation of the SC-01 filter model in MAME (votrax.cpp).
# Upstream copyright holder: Olivier Galibert. Source:
# https://github.com/mamedev/mame/blob/master/src/devices/sound/votrax.cpp
# Copyright (c) 2026 BAZSET (generator and tests).
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
# 1. Redistributions of source code must retain the above copyright notice,
#    this list of conditions and the following disclaimer.
# 2. Redistributions in binary form must reproduce the above copyright notice,
#    this list of conditions and the following disclaimer in the documentation
#    and/or other materials provided with the distribution.
# 3. Neither the name of the copyright holder nor the names of its contributors
#    may be used to endorse or promote products derived from this software
#    without specific prior written permission.
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
# ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
# LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
# CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
# SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
# INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
# CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
# ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
# POSSIBILITY OF SUCH DAMAGE.

"""Generic coefficient builder. No chip ROM, game ROM or audio assets required.
Rows are [b0,b1,b2,b3,a1,a2,a3], feedback already negated, signed Q3.20
by default, compatible with speech_iir3.sv. Index for F2 is 16*f2+f2q.
The standard-filter transfer function contains a cancelling (1+z^-1)
factor. Both expanded and reduced realizations are emitted. They are
equivalent for static, exact arithmetic; changing coefficients and fixed
point rounding require independent waveform qualification.
"""
import argparse
import cmath
import json
import math
from pathlib import Path

def cap(index, base, weights):
    return base + sum(w for bit, w in enumerate(weights) if index & (1 << bit))

def warp(k, sample_hz):
    # k is a frequency in Hz; matched bilinear transform.
    return math.tau * k / math.tan(math.pi * k / sample_hz)

def normalize(numerator, denominator):
    scale = denominator[0]
    return [n / scale for n in numerator], [d / scale for d in denominator]

def standard(c, sample_hz, chip_hz):
    t, b, u, v, w, x = c
    p = t / (chip_hz * b)
    q = x * u / (chip_hz * b * w)
    r = x * v / (chip_hz**2 * b * w)
    omega = warp(math.sqrt(abs(p*q-r)) / (math.tau*r), sample_hz)
    p, q, r = omega*p, omega*q, omega**2*r
    return normalize([1+p, 2, 1-p], [1+q+r, 2*(1-r), 1-q+r])

def injection(c, sample_hz, chip_hz):
    b, u, v, w = c
    p = chip_hz*u
    q = chip_hz*(b*w/u+u)
    r = 2*sample_hz*v
    return normalize([p+r,p-r], [q+r,q-r])

def lowpass(sample_hz, chip_hz):
    t = 23131 / (chip_hz * 1122) * 150 / 4000
    p = warp(1/(math.tau*t), sample_hz)*t
    return normalize([1], [1+p,1-p])

def noise(sample_hz, chip_hz):
    c1, c2t, c2b, c3, c4 = (15500,14854,8450,9523,14083)
    p = c2t*c3*c2b/c4
    q = c2t*chip_hz*c2b
    r = c1*c2t*c3/(chip_hz*c4)
    omega = warp(1/(math.tau*math.sqrt(r)),sample_hz)
    p,q,r = omega*p,omega*q,omega**2*r
    # The floating-point noise shaper has a DC zero, and a pole
    # extraordinarily close to DC (Q3.20 rounds it to exactly 1).
    # Cancel this pair in the fixed-point realization instead of
    # risking an integrator; retain the other pole and verify the
    # resulting transfer function in the audible band.
    n,d=normalize([p,0,-p], [1+q+r,2*(1-r),1-q+r])
    roots=poles(d)
    dc=min(roots,key=lambda x:abs(x-1))
    other=min(roots,key=lambda x:abs(x+1))
    assert abs(dc-1)<1e-9, (dc,other)
    nr,dr=[n[0],n[0]],[1,-other.real]
    for hz in (20,100,500,1000,4000,8000,16000):
        if hz>=sample_hz/2: continue
        z=cmath.exp(-1j*math.tau*hz/sample_hz)
        h=lambda a,b: sum(v*z**i for i,v in enumerate(a))/sum(v*z**i for i,v in enumerate(b))
        ref,approx=h(n,d),h(nr,dr)
        assert abs(approx-ref)<=max(abs(ref)*1e-8,1e-12), (hz,ref,approx)
    return nr,dr

def table_source(master_hz):
    s, c = master_hz/18, master_hz/36
    f1 = [standard((11247,11797,949,52067,
        cap(i,2280,(2546,4973,9861,19724)),166272),s,c) for i in range(16)]
    f2v, f2n = [], []
    for f2 in range(32):
        for q in range(16):
            u = cap(q,829,(1390,2965,5875,11297))
            w = cap(f2,2352,(833,1663,3164,6327,12654))
            f2v.append(standard((24840,29154,u,38180,w,34270),s,c))
            f2n.append(injection((29154,u,38180,w),s,c))
    f3 = [standard((0,17594,868,18828,
        cap(i,8480,(2226,4485,9056,18111)),50019),s,c) for i in range(16)]
    return {"f1":f1,"f2v":f2v,"f2n":f2n,"f3":f3,
        "f4":[standard((0,28810,1165,21457,8558,7289),s,c)],
        "fx":[lowpass(s,c)],"fn":[noise(s,c)]}

def pack(n,d):
    n = list(n)+[0]*(4-len(n))
    d = list(d)+[0]*(4-len(d))
    return n + [-x for x in d[1:]]

def expand(n):
    # Multiply by (1 + z^-1), exactly even after quantization.
    return [a+b for a,b in zip([0]+n,n+[0])]

def poles(d):
    if len(d)==1: return []
    p = d[1]/d[0]
    if len(d)==2: return [-p]
    assert len(d)==3
    q = d[2]/d[0]
    disc = cmath.sqrt(p*p-4*q)
    return [(-p+disc)/2,(-p-disc)/2]

def impulse(n,d,count=256):
    history = [0.0]*(len(d)-1)
    peak = 0.0
    for k in range(count):
        y = (n[k] if k<len(n) else 0)-sum(v*h for v,h in zip(d[1:],history))
        assert math.isfinite(y), "non-finite impulse"
        peak = max(peak,abs(y))
        history = [y]+history[:-1]
    return peak

def check_fixed_impulses(coeff,width,frac,count=512):
    # Match speech_iir3.sv arithmetic (arithmetic shift, saturation).
    scale,limit=1<<frac,1<<(width-1)
    x,y=[0]*4,[0]*3
    xref,yref=[0.0]*4,[0.0]*3
    error=0.0
    for tick in range(count):
        value=scale if tick==0 else 0
        x=[value]+x[:3]
        xref=[value/scale]+xref[:3]
        acc=sum(a*b for a,b in zip(coeff,x+y))
        out=acc>>frac
        assert -limit<=out<limit, ("unexpected clipping",out)
        reference=sum(a*b/scale for a,b in zip(coeff,xref+yref))
        y=[out]+y[:2]
        yref=[reference]+yref[:2]
        error=max(error,abs(out/scale-reference))
    return error,abs(y[0])

def generate(master_hz,width,frac):
    full, reduced = {}, {}
    peaks, errors, max_coeff, max_pole = {}, {}, 0, 0.0
    fixed_error={label:{} for label in ('expanded','reduced')}
    fixed_tail={label:{} for label in ('expanded','reduced')}
    scale = 1 << frac
    bounded = lambda q: -(1<<(width-1)) <= q < (1<<(width-1))
    def quant(coeff): return [round(v*scale) for v in coeff]
    for name,rows in table_source(master_hz).items():
        full[name], reduced[name] = [], []
        peak,err=0.0,0.0
        for n,d in rows:
            qn,qd=quant(n),quant(d)
            assert qd[0]==scale
            # Test effective denominator, not an analytically cancelled pole.
            radius=max((abs(p) for p in poles(qd)),default=0.0)
            assert radius<1, (name,qd,radius)
            max_pole=max(max_pole,radius)
            peak=max(peak,impulse([v/scale for v in qn],[v/scale for v in qd]))
            err=max(err,max(abs(a-b/scale) for a,b in zip(n+d,qn+qd)))
            low=pack(qn,qd)
            high=pack(expand(qn),expand(qd)) if name in {"f1","f2v","f3","f4"} else low
            if name in {"f1","f2v","f3","f4"}:
                assert sum((-1)**i*high[i] for i in range(4))==0
                assert scale+high[4]-high[5]+high[6]==0
            assert len(low)==len(high)==7
            assert all(bounded(v) for v in low+high), (name,low,high)
            max_coeff=max(max_coeff,max(abs(v) for v in low+high))
            for label,row in (("expanded",high),("reduced",low)):
                e,t=check_fixed_impulses(row,width,frac)
                fixed_error[label][name]=max(fixed_error[label].get(name,0),e)
                fixed_tail[label][name]=max(fixed_tail[label].get(name,0),t)
                assert e<0.01,(label,name,e)
            full[name].append(high)
            reduced[name].append(low)
        peaks[name]=peak
        errors[name]=err
    assert sum(map(len,full.values()))==1059
    return full,reduced,{"rows":1059,"max_effective_pole_radius":max_pole,
        "max_abs_quantized_coefficient":max_coeff,"coefficient_quantization_max_abs_error":errors,
        "reduced_impulse_peak_by_bank":peaks,
        "fixed_point_512sample_impulse_max_error":fixed_error,
        "fixed_point_512sample_impulse_tail_lsb":fixed_tail}

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--master-hz",type=int,default=720000)
    parser.add_argument("--width",type=int,default=24)
    parser.add_argument("--fraction",type=int,default=20)
    parser.add_argument("--out",type=Path,default=None,
        help="optional output directory; without it, just test and print metrics")
    args=parser.parse_args()
    assert args.master_hz>0 and args.width>args.fraction>0
    full,reduced,metrics=generate(args.master_hz,args.width,args.fraction)
    if args.out:
        args.out.mkdir(parents=True,exist_ok=True)
        for label,tables in (("expanded",full),("reduced",reduced)):
            for name,rows in tables.items():
                mask=(1<<args.width)-1
                digits=(args.width+3)//4
                data="".join(f"{v&mask:0{digits}x}\n" for row in rows for v in row)
                (args.out/f"{label}_{name}.hex").write_text(data,encoding="ascii")
                # One 7*width-bit bundle per row, coefficient 0 at LSB.
                bundles=[sum((v&mask)<<(i*args.width) for i,v in enumerate(row)) for row in rows]
                bundle_digits=(7*args.width+3)//4
                data="".join(f"{v:0{bundle_digits}x}\n" for v in bundles)
                (args.out/f"{label}_{name}_bundle.hex").write_text(data,encoding="ascii")
        (args.out/"filter_coeffs.json").write_text(json.dumps({
            "master_hz":args.master_hz,"sample_hz":args.master_hz/18,
            "width":args.width,"fraction":args.fraction,"metrics":metrics,
            "layout":["b0","b1","b2","b3","a1","a2","a3"],
            "f2_index":"16*f2+f2q","expanded":full,"reduced":reduced},indent=2))
    print(json.dumps(metrics,indent=2))
    print("PASS: coefficient bounds / exact cancellation / effective pole stability / impulse finiteness")
    print("Not waveform-qualified; dynamic coefficients and FPGA rounding still need testing.")

if __name__=="__main__":
    main()
