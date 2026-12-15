# Generated resources

Signed dictionary resources are generated reproducibly by the build-time compiler. Runtime code
must treat this directory as read-only.

## Pinned Pinyin build input

`ThirdParty/rime-pinyin-simp/pinyin_simp.dict.yaml` is pinned to
`rime/rime-pinyin-simp` commit `0c6861ef7420ee780270ca6d993d18d4101049d0` and has SHA-256
`e341598343a0f0f2035bb1aafc34a7f3bb7887deeecb3f60796262aaa2983e6b`.
Its exact upstream `LICENSE` and `AUTHORS` are preserved in the same directory; the dictionary is
redistributed under Apache-2.0. See `ThirdParty/rime-pinyin-simp/SOURCE.md` for URLs and individual
file checksums.

This YAML is accepted only by the pure-Swift build-time compiler. The shipping input path must use the
generated, read-only `MWPY` binary and must not contain a YAML parser, Rime runtime, third-party dynamic
library, network lookup, or update check.

After building the `MacWubiDictionaryCompiler` Release target, reproduce the checked-in image and
manifest from the repository root with:

```sh
.build/xcode/Build/Products/Release/macwubi-dictionary-compiler pinyin \
  --input Sources/Resources/ThirdParty/rime-pinyin-simp/pinyin_simp.dict.yaml \
  --wubi-image Sources/Resources/wb86.bin \
  --script-conversion Sources/Resources/script-conversion.bin \
  --output Sources/Resources/pinyin-simp.bin \
  --manifest Sources/Resources/pinyin-simp.manifest.json \
  --license-id Apache-2.0 \
  --source-revision 0c6861ef7420ee780270ca6d993d18d4101049d0 \
  --upstream-sha256 e341598343a0f0f2035bb1aafc34a7f3bb7887deeecb3f60796262aaa2983e6b
```

Run the command twice to separate temporary outputs and require `cmp` equality for both the image and
manifest before updating either checked-in artifact.

## Syllable boundary extension

The compiler keeps the pinned Apache-2.0 input and its original spacing. It indexes lowercase
continuous keys and stores the source syllable breaks of each winning key/text pair in the
existing 32-byte candidate record. MWPY v1 feature bit 0 at header offset 80 marks this extension.
The little-endian UInt32 at candidate offset 28 uses bit n for a break after n letters. The loader
rejects breaks outside the key, unknown features and nonzero masks in legacy records.

The resulting 2,856,609-byte image contains 38,999 keys and 60,742 candidates. Its SHA-256 is
`022b333d4fe062500e4aaaeec3ba451f36d6ff75898a62bcb761ffccaad83abd`.
The upstream authors, license and source SHA-256 in [SOURCE.md](ThirdParty/rime-pinyin-simp/SOURCE.md)
remain unchanged.
