import copy
import hashlib
import json
from pathlib import Path
import struct
import tempfile
import unittest
import zlib

from verify_rc7_lazy_flagship_art import read

W,H=8,16
X,Y,RW,RH=0,3,8,6


def png(width,height,rgba):
    def chunk(tag,body):
        return struct.pack(">I",len(body))+tag+body+struct.pack(">I",zlib.crc32(tag+body)&0xffffffff)
    scan=b"".join(b"\x00"+rgba[4*width*y:4*width*(y+1)] for y in range(height))
    return (b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",width,height,8,6,0,0,0))+
            chunk(b"IDAT",zlib.compress(scan))+chunk(b"IEND",b""))


def write_log(out,row,marker=True):
    (out/"probe.log").write_text("LAZY FLAGSHIP RESULT "+json.dumps(row)+"\n"+
        (f"LAZY FLAGSHIP checks={row['checks']} failures=0\n" if marker else ""),encoding="utf-8")


def fixture(out):
    frame=bytes((pixel%251 for pixel in range(W*H*4)))
    pixels=frame[4*W*Y:4*W*(Y+RH)]
    row={"checks":21,"failures":0,"logic_only":False,"capture":{
        "viewport":[W,H],"roi":f"[P: ({X}, {Y}), S: ({RW}, {RH})]",
        "roi_sha256":hashlib.sha256(pixels.hex().encode("ascii")).hexdigest()}}
    (out/"boss.png").write_bytes(png(RW,RH,pixels))
    (out/"frame.png").write_bytes(png(W,H,frame))
    write_log(out,row)
    return row,frame,pixels


class LazyFlagshipEvidenceTests(unittest.TestCase):
    def test_exact_capture_and_crop_binding(self):
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp);row,frame,pixels=fixture(path);cache={}
            self.assertEqual(read(path,cache),row)
            self.assertEqual(len(cache),2)
            self.assertEqual(read(path,cache),row)
            self.assertEqual(len(cache),2)
            # A change outside the boss ROI is not a forbidden art change.
            outside=bytearray(frame);outside[0]^=1
            (path/"frame.png").write_bytes(png(W,H,bytes(outside)))
            self.assertEqual(read(path),row)
            # Same dimensions and valid PNG, but a different crop.
            inside=bytearray(frame);inside[4*W*Y]^=1
            (path/"frame.png").write_bytes(png(W,H,bytes(inside)))
            with self.assertRaisesRegex(ValueError,"not the actual full-frame crop"):
                read(path)

    def test_valid_but_substituted_png_pair_rejected(self):
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp);row,frame,pixels=fixture(path)
            # Both saved images can agree with each other while disagreeing
            # with the actual GDScript receipt. The previous header-only
            # check would accept this substitution.
            altered=bytearray(frame);altered[4*W*Y]^=1
            cropped=bytes(altered[4*W*Y:4*W*(Y+RH)])
            (path/"frame.png").write_bytes(png(W,H,bytes(altered)))
            (path/"boss.png").write_bytes(png(RW,RH,cropped))
            with self.assertRaisesRegex(ValueError,"pixel receipt differs"):
                read(path)
            (path/"boss.png").write_bytes(b"\x89PNG\r\n\x1a\n")
            with self.assertRaises(ValueError):
                read(path)

    def test_receipt_shape_dimensions_and_success_marker(self):
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp);row,frame,pixels=fixture(path)
            for change in (
                {"viewport":[W+1,H]}, {"viewport":[True,H]},
                {"roi":"[P: (0, 0), S: (8, 6)]"}, {"roi_sha256":"a"*63},
            ):
                candidate=copy.deepcopy(row);candidate["capture"].update(change)
                write_log(path,candidate)
                with self.assertRaises(ValueError):read(path)
            write_log(path,row,marker=False)
            with self.assertRaisesRegex(ValueError,"completed check marker"):
                read(path)


if __name__=="__main__":
    unittest.main()
