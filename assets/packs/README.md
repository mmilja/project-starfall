# Asset packs

The ZIP files in this directory can be downloaded and opened directly. Two larger packs are stored in parts. Each part and the final ZIP have a recorded SHA-256 checksum.

From a checkout of this repository with Python 3.8 or later, run:

```sh
python assets/packs/reassemble_pack.py Project_Starfall_All_Variants.zip
python assets/packs/reassemble_pack.py Project_Starfall_Texture_Variations.zip
```

Each command checks the parts before creating the original ZIP in your working directory. The resulting archive has the same bytes as the original download.
