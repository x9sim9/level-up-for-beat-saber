# Third-party software
Two libraries are included as built files in `tools\levelkit`:

| Library | Version | Author | Licence | Source |
|---|---|---|---|---|
| AssetsTools.NET | 3.0.0 | nesrak1 | MIT | https://github.com/nesrak1/AssetsTools.NET |
| NVorbis | 0.10.5 | Andrew Ward | MIT | https://github.com/NVorbis/NVorbis |

SHA-256, checked by `tools\Check-Safety.ps1` (not yet compared with the packages on NuGet):
- `AssetsTools.NET.dll` 2eb5ea9e2114245efc3fb457d4c18253173ae1da2f62d87e960a2234d1fa4924
- `NVorbis.dll` d4fd7a6a7b8672b30f77de08c0256dbcbd0d3eee07b78554ebce97741aa7a819

For a level from a song, `tools\listen` uses Python packages that are not included here: Demucs (MIT; the licence of its trained model is not clear), Beat This (MIT), PyTorch, soundfile and psutil (BSD), soxr (LGPL) and NumPy (BSD). You install them yourself.

Beat Saber and its levels belong to Beat Games. This repo holds none of them. Levels built with the tools are reworked from Beat Games' maps, so this repo's licence does not cover them. This project is not made or endorsed by Beat Games.

## MIT License (both libraries)
AssetsTools.NET: Copyright (c) 2020 nesrak1
NVorbis: Copyright (c) 2020 Andrew Ward

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
