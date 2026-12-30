"""Verify the exact native arrival pixel scope; no external image dependency.

A comparison parser only. It never creates or edits game assets or gameplay.
"""
import argparse
import hashlib
import json
import struct
import zlib
from pathlib import Path


def decode_png(data):
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("not PNG")
    pos = 8
    header = None
    content = []
    end = False
    while pos < len(data):
        if pos + 12 > len(data):
            raise ValueError("truncated PNG chunk")
        length = struct.unpack_from(">I", data, pos)[0]
        name = data[pos+4:pos+8]
        payload = data[pos+8:pos+8+length]
        if len(payload) != length or pos+12+length > len(data):
            raise ValueError("truncated PNG payload")
        expected = struct.unpack_from(">I", data, pos+8+length)[0]
        if (zlib.crc32(name+payload) & 0xFFFFFFFF) != expected:
            raise ValueError("PNG CRC mismatch")
        if name == b"IHDR":
            header = struct.unpack(">IIBBBBB", payload)
        elif name == b"IDAT":
            content.append(payload)
        elif name == b"IEND":
            end = True
            break
        pos += 12+length
    if not end or header is None:
        raise ValueError("incomplete PNG")
    width, height, depth, color, compression, filtering, interlace = header
    if (depth, compression, filtering, interlace) != (8, 0, 0, 0) or color not in (2, 6):
        raise ValueError("unexpected native PNG format")
    bpp = 4 if color == 6 else 3
    stride = width*bpp
    packed = zlib.decompress(b"".join(content))
    if len(packed) != height*(stride+1):
        raise ValueError("unexpected native PNG dimensions/data")
    prior = bytearray(stride)
    rgba = bytearray()
    for y in range(height):
        offset = y*(stride+1)
        mode = packed[offset]
        row = bytearray(packed[offset+1:offset+1+stride])
        if mode not in range(5):
            raise ValueError("unsupported PNG filter")
        for i in range(stride) if mode else ():
            left = row[i-bpp] if i >= bpp else 0
            up = prior[i]
            upper_left = prior[i-bpp] if i >= bpp else 0
            if mode == 1:
                predictor = left
            elif mode == 2:
                predictor = up
            elif mode == 3:
                predictor = (left+up)//2
            else:
                p = left+up-upper_left
                pa, pb, pc = abs(p-left), abs(p-up), abs(p-upper_left)
                predictor = left if pa <= pb and pa <= pc else up if pb <= pc else upper_left
            row[i] = (row[i]+predictor)&255
        if bpp == 4:
            rgba.extend(row)
        else:
            for i in range(0,stride,3):
                rgba.extend(row[i:i+3])
                rgba.append(255)
        prior = row
    return width, height, bytes(rgba)


def rect_mask(width, height, scopes):
    mask = bytearray(width*height)
    for scope in scopes:
        x,y,w,h = scope["rect"]
        if not all(type(v) is int for v in (x,y,w,h)) or min(x,y) < 0 or min(w,h) <= 0 or x+w > width or y+h > height:
            raise ValueError("invalid actual cue rectangle")
        for row in range(y,y+h):
            mask[row*width+x:row*width+x+w] = b"\x01"*w
    return mask


def compare_pixels(left,right,scopes,selected):
    w,h,a=left
    if (w,h) != right[:2]:
        raise ValueError("native frame dimensions differ")
    b=right[2]
    allowed=rect_mask(w,h,scopes)
    target=rect_mask(w,h,[selected])
    changed=inside=0
    outside=0
    for i in range(w*h):
        p=i*4
        if a[p:p+4] == b[p:p+4]:
            continue
        changed+=1
        inside+=int(target[i])
        outside+=int(not allowed[i])
    return {"changed_pixels":changed,"selected_cue_changed_pixels":inside,"outside_cue_scope_changed_pixels":outside}


def verify_pause_isolation(directory, row):
    """Prove the independently changed real Pause control is isolated.

    This mask applies ONLY to the real control's visible/isolated A/B.
    The arrow candidate/predecessor comparison remains full-frame strict.
    """
    info = row["pause_isolation"]
    if (info["control"] != "Navigation.opener" or info["caption"] != "Pause"
            or info["original_visible"] is not True or not info["control_rect"]
            or info["original_alpha"] <= 0 or info["changed_pixels"] <= 0
            or info["outside_control_changed_pixels"] != 0
            or info["visible_restored_sha256"] != info["visible_sha256"]):
        raise ValueError("actual Pause isolation metadata incomplete")
    prefix = f"{row['route']}-{row['stage']}"
    visible_bytes = (directory/f"{prefix}-visible-pause.png").read_bytes()
    restored_bytes = (directory/f"{prefix}-visible-pause-restored.png").read_bytes()
    if visible_bytes != restored_bytes:
        raise ValueError("actual visible Pause restore PNG mismatch")
    visible = decode_png(visible_bytes)
    isolated = decode_png((directory/f"{prefix}-standard.png").read_bytes())
    if (hashlib.sha256(visible[2]).hexdigest() != info["visible_sha256"]
            or hashlib.sha256(isolated[2]).hexdigest() != info["isolated_sha256"]
            or info["isolated_sha256"] != row["restored_full_sha256"]):
        raise ValueError("actual Pause control frame hash mismatch")
    control = {"rect":info["pixel_rect"]}
    observed = compare_pixels(visible, isolated, [control], control)
    if (observed["changed_pixels"] != info["changed_pixels"]
            or observed["outside_cue_scope_changed_pixels"] != 0
            or observed["selected_cue_changed_pixels"] != observed["changed_pixels"]):
        raise ValueError("actual Pause isolation altered pixels outside its own control")
    return {"route":row["route"],"stage":row["stage"],"control":info["control"],
            "control_rect":info["control_rect"],"pixel_rect":info["pixel_rect"],
            "visible_sha256":info["visible_sha256"],"isolated_sha256":info["isolated_sha256"],
            "restored_exact":True,"changed_pixels":observed["changed_pixels"],"outside_control_changed_pixels":0}


def compare(proof, mode):
    load=lambda kind: json.loads((proof/kind/"arrival-lead-witness.json").read_text(encoding="utf-8-sig"))
    baseline,candidate=load("baseline"),load("candidate")
    if baseline["sources"] != candidate["sources"] or baseline["route_sweeps"] != candidate["route_sweeps"] or not baseline["profile_unchanged"] or not candidate["profile_unchanged"] or baseline["failures"] or candidate["failures"]:
        raise ValueError("actual arrival source/coverage/profile mismatch")
    rows=[]
    pause_controls=[]
    for old in baseline["witnesses"]:
        matches=[new for new in candidate["witnesses"] if (new["route"],new["stage"]) == (old["route"],old["stage"])]
        if len(matches)!=1:
            raise ValueError("actual matched cue missing")
        new=matches[0]
        # Verify the separate UI constituent on each pack before any
        # whole-frame arrival comparison. Never ignore a non-cue pixel.
        for pack,row in (("baseline",old),("candidate",new)):
            pause_controls.append({"pack":pack,**verify_pause_isolation(proof/pack,row)})
        keys=("route","stage","source","source_id","wave_index","scheduled_at","time","origin","direction","anchor","lead","cue_count","isolated","concealed_ambush","receipts_sha256","active_cue_scopes")
        if any(old[k]!=new[k] for k in keys) or old["concealed_ambush"] or len(old["active_cue_scopes"])!=old["cue_count"]:
            raise ValueError("actual arrival source or geometry changed")
        scopes=old["active_cue_scopes"]
        selected=[cue for cue in scopes if cue["id"]==old["source_id"]]
        if len(selected)!=1:
            raise ValueError("actual selected cue geometry missing")
        for style in ("standard","contrast","reduced","low"):
            prior=next(x for x in old["styles"] if x["style"]==style)
            after=next(x for x in new["styles"] if x["style"]==style)
            name=f"{old['route']}-{old['stage']}-{style}.png"
            left_bytes=(proof/"baseline"/name).read_bytes()
            right_bytes=(proof/"candidate"/name).read_bytes()
            if style!="standard" or mode=="same-authoring":
                # Exact PNG bytes plus every recorded native pixel hash and
                # sample field are stronger than a decoded equality check;
                # avoid a redundant PNG decode for unchanged styles.
                if left_bytes!=right_bytes or prior!=after:
                    raise ValueError("unchanged arrival style pixel/measurement mismatch")
                diff={"changed_pixels":0,"selected_cue_changed_pixels":0,"outside_cue_scope_changed_pixels":0}
            else:
                left=decode_png(left_bytes)
                right=decode_png(right_bytes)
                if hashlib.sha256(left[2]).hexdigest()!=prior["full_sha256"] or hashlib.sha256(right[2]).hexdigest()!=after["full_sha256"]:
                    raise ValueError("decoded native frame hash mismatch")
                diff=compare_pixels(left,right,scopes,selected[0])
                t=1-max(0,min(1,old["lead"]/0.65))
                if abs(prior["actual_strength"]-(0.20+(0.53-0.20)*t))>1e-6 or abs(after["actual_strength"]-(0.42+(0.53-0.42)*t))>1e-6:
                    raise ValueError("actual Standard floor candidate strengths not exact")
                if diff["outside_cue_scope_changed_pixels"] or diff["selected_cue_changed_pixels"]<=0:
                    raise ValueError("arrival pixel change outside intended local cue or selected cue absent")
                gain=after["min_ratio"]-prior["min_ratio"]
                if (old["stage"] in ("early","mid") and gain<=1e-6) or gain < -1e-6:
                    raise ValueError("actual conservative shaft contrast did not improve")
            rows.append({"route":old["route"],"stage":old["stage"],"style":style,
                         "baseline_min_ratio":prior["min_ratio"],"candidate_min_ratio":after["min_ratio"],**diff})
    if len(baseline["witnesses"]) != len(candidate["witnesses"]):
        raise ValueError("actual arrival witness count changed")
    complete=all(row["early"] and row["mid"] and row["late"] for row in candidate["route_sweeps"])
    if mode=="floor-improvement" and (not complete or len(rows)!=24):
        raise ValueError("the proposed floor needs both actual complete lead sweeps")
    return {"schema":1,"comparison_mode":mode,"exact_source_geometry_receipt_profile":True,
            "complete_actual_lead_coverage":complete,"human_readability_qualified":False,
            "actual_pause_control_isolation":pause_controls,"rows":rows}


def self_test():
    # Parser/scope unit fixture only, not a native scene witness.
    left=(3,2,bytes(24))
    raw=bytearray(24);raw[4:8]=b"\x01\x02\x03\xff"
    cue={"rect":[1,0,1,1]}
    assert compare_pixels(left,(3,2,bytes(raw)),[cue],cue)=={"changed_pixels":1,"selected_cue_changed_pixels":1,"outside_cue_scope_changed_pixels":0}
    raw[20:24]=b"\x04\x05\x06\xff"
    assert compare_pixels(left,(3,2,bytes(raw)),[cue],cue)["outside_cue_scope_changed_pixels"]==1
    def chunk(name,payload):
        return struct.pack(">I",len(payload))+name+payload+struct.pack(">I",zlib.crc32(name+payload)&0xFFFFFFFF)
    png=b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",2,1,8,6,0,0,0))+chunk(b"IDAT",zlib.compress(b"\x00"+bytes(range(8))))+chunk(b"IEND",b"")
    assert decode_png(png)==(2,1,bytes(range(8)))
    print("arrival pixel-scope verifier unit checks passed")


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--proof",type=Path)
    parser.add_argument("--mode",choices=("same-authoring","floor-improvement"))
    parser.add_argument("--self-test",action="store_true")
    args=parser.parse_args()
    if args.self_test:
        self_test()
        return
    if args.proof is None or args.mode is None:
        parser.error("--proof and --mode are required")
    result=compare(args.proof,args.mode)
    (args.proof/"verified-arrival-pixel-scope.json").write_text(json.dumps(result,indent=2),encoding="utf-8")
    print("Actual arrival pixel-scope rows verified:",len(result["rows"]),result["comparison_mode"])


if __name__=="__main__":
    main()
