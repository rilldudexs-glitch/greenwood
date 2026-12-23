# Materials and UVs

Prepare predictable materials and textures for game engines.

- Use UV maps with sensible texel density and minimal stretching.
- Pack islands with adequate padding for mipmaps.
- Name UV maps, materials, and image textures clearly.
- Prefer Principled BSDF workflows that export reliably to glTF.
- Bake complex effects when real-time shader equivalents are unavailable.
- Apply or document color-space settings: color textures as sRGB; data maps as Non-Color.
- Pack resources into the .blend when portability is required.
- Check normal-map tangent space and texture orientation after export.
- Re-import GLB/GLTF and inspect materials under a neutral lighting setup.
